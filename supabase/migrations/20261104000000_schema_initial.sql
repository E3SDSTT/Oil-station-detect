-- ProxiMarket : schéma initial (V1)
-- À exécuter dans Supabase : SQL Editor > New query > coller > Run
-- (ou `supabase db push` si vous utilisez la CLI Supabase).

-- ---------------------------------------------------------------------------
-- Extensions
-- ---------------------------------------------------------------------------
create extension if not exists postgis with schema extensions;
create extension if not exists pg_trgm with schema extensions;
create extension if not exists unaccent with schema extensions;

-- ---------------------------------------------------------------------------
-- Profils (1 ligne par utilisateur authentifié)
-- ---------------------------------------------------------------------------
create table public.profils (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null check (role in ('acheteur', 'commercant')),
  nom text,
  telephone text,
  cree_le timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Catégories (hiérarchiques : parent_id null = catégorie racine)
-- ---------------------------------------------------------------------------
create table public.categories (
  id serial primary key,
  nom text not null unique,
  parent_id integer references public.categories (id) on delete set null
);

-- ---------------------------------------------------------------------------
-- Boutiques
-- lat / lng sont saisis par l'application ; `position` est calculée
-- automatiquement et indexée pour les recherches de proximité.
-- ---------------------------------------------------------------------------
create table public.boutiques (
  id uuid primary key default gen_random_uuid(),
  proprietaire_id uuid not null references auth.users (id) on delete cascade,
  nom text not null check (char_length(nom) between 2 and 120),
  description text,
  categorie_id integer references public.categories (id) on delete set null,
  adresse text,
  telephone text not null,
  whatsapp text,
  horaires text,
  ouvert boolean not null default true,
  ambulant boolean not null default false,
  verifie boolean not null default false,
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180),
  position extensions.geography(Point, 4326)
    generated always as (
      extensions.st_setsrid(extensions.st_makepoint(lng, lat), 4326)::extensions.geography
    ) stored,
  cree_le timestamptz not null default now(),
  maj_le timestamptz not null default now()
);

create index boutiques_position_idx on public.boutiques using gist (position);
create index boutiques_proprietaire_idx on public.boutiques (proprietaire_id);

-- ---------------------------------------------------------------------------
-- Produits
-- ---------------------------------------------------------------------------
create table public.produits (
  id uuid primary key default gen_random_uuid(),
  boutique_id uuid not null references public.boutiques (id) on delete cascade,
  categorie_id integer references public.categories (id) on delete set null,
  nom text not null check (char_length(nom) between 1 and 120),
  prix numeric(12, 2) check (prix is null or prix >= 0),
  photo_url text,
  en_stock boolean not null default true,
  maj_le timestamptz not null default now()
);

create index produits_boutique_idx on public.produits (boutique_id);
create index produits_nom_trgm_idx on public.produits using gin (nom extensions.gin_trgm_ops);

-- Mise à jour automatique de maj_le
create or replace function public.toucher_maj_le()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.maj_le := now();
  return new;
end;
$$;

create trigger boutiques_maj_le before update on public.boutiques
  for each row execute function public.toucher_maj_le();
create trigger produits_maj_le before update on public.produits
  for each row execute function public.toucher_maj_le();

-- ---------------------------------------------------------------------------
-- Recherche à proximité
-- Renvoie une ligne par boutique (le produit le plus pertinent),
-- triée par distance croissante. Tolère les fautes de frappe, les
-- pluriels et les accents ("pagnes" trouve "Pagne wax").
-- ---------------------------------------------------------------------------
create or replace function public.rechercher_a_proximite(
  q text,
  lat double precision,
  lng double precision,
  rayon_m integer default 5000,
  max_resultats integer default 50
)
returns table (
  boutique_id uuid,
  boutique_nom text,
  adresse text,
  telephone text,
  whatsapp text,
  ouvert boolean,
  verifie boolean,
  boutique_lat double precision,
  boutique_lng double precision,
  produit_id uuid,
  produit_nom text,
  prix numeric,
  distance_m double precision
)
language sql
stable
security invoker
set search_path = public, extensions
as $$
  with params as (
    select
      unaccent(lower(trim(q))) as terme,
      st_setsrid(st_makepoint(lng, lat), 4326)::geography as point
  ),
  correspondances as (
    select distinct on (b.id)
      b.id as boutique_id,
      b.nom as boutique_nom,
      b.adresse,
      b.telephone,
      b.whatsapp,
      b.ouvert,
      b.verifie,
      b.lat as boutique_lat,
      b.lng as boutique_lng,
      p.id as produit_id,
      p.nom as produit_nom,
      p.prix,
      st_distance(b.position, params.point) as distance_m
    from public.produits p
    join public.boutiques b on b.id = p.boutique_id
    left join public.categories c on c.id = coalesce(p.categorie_id, b.categorie_id)
    cross join params
    where p.en_stock
      and char_length(params.terme) >= 2
      and st_dwithin(b.position, params.point, least(greatest(rayon_m, 100), 50000))
      and (
        unaccent(lower(p.nom)) like '%' || params.terme || '%'
        or word_similarity(params.terme, unaccent(lower(p.nom))) > 0.45
        or unaccent(lower(coalesce(c.nom, ''))) like '%' || params.terme || '%'
      )
    order by b.id, word_similarity(params.terme, unaccent(lower(p.nom))) desc
  )
  select *
  from correspondances
  order by distance_m
  limit least(greatest(max_resultats, 1), 100);
$$;

grant execute on function public.rechercher_a_proximite(text, double precision, double precision, integer, integer)
  to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Sécurité (Row Level Security)
-- Tout le monde peut lire les boutiques, produits et catégories ;
-- seul le propriétaire peut modifier sa boutique et ses produits.
-- ---------------------------------------------------------------------------
alter table public.profils enable row level security;
alter table public.categories enable row level security;
alter table public.boutiques enable row level security;
alter table public.produits enable row level security;

create policy "profil : lecture du sien" on public.profils
  for select using (auth.uid() = id);
create policy "profil : création du sien" on public.profils
  for insert with check (auth.uid() = id);
create policy "profil : modification du sien" on public.profils
  for update using (auth.uid() = id) with check (auth.uid() = id);

create policy "categories : lecture publique" on public.categories
  for select using (true);

create policy "boutiques : lecture publique" on public.boutiques
  for select using (true);
create policy "boutiques : création par le propriétaire" on public.boutiques
  for insert with check (auth.uid() = proprietaire_id);
create policy "boutiques : modification par le propriétaire" on public.boutiques
  for update using (auth.uid() = proprietaire_id) with check (auth.uid() = proprietaire_id);
create policy "boutiques : suppression par le propriétaire" on public.boutiques
  for delete using (auth.uid() = proprietaire_id);

-- Le commerçant ne peut pas se déclarer lui-même "vérifié" :
-- seul l'administrateur (éditeur SQL / tableau de bord) peut changer ce champ.
create or replace function public.proteger_verifie()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if current_user in ('anon', 'authenticated') then
    if tg_op = 'INSERT' then
      new.verifie := false;
    else
      new.verifie := old.verifie;
    end if;
  end if;
  return new;
end;
$$;

create trigger boutiques_proteger_verifie before insert or update on public.boutiques
  for each row execute function public.proteger_verifie();

create policy "produits : lecture publique" on public.produits
  for select using (true);
create policy "produits : gestion par le propriétaire" on public.produits
  for all
  using (exists (
    select 1 from public.boutiques b
    where b.id = boutique_id and b.proprietaire_id = auth.uid()
  ))
  with check (exists (
    select 1 from public.boutiques b
    where b.id = boutique_id and b.proprietaire_id = auth.uid()
  ));

-- ---------------------------------------------------------------------------
-- Catégories de départ
-- ---------------------------------------------------------------------------
insert into public.categories (nom) values
  ('Alimentation'),
  ('Boissons'),
  ('Fruits et légumes'),
  ('Viande et poisson'),
  ('Vêtements et pagnes'),
  ('Chaussures'),
  ('Beauté et cosmétiques'),
  ('Téléphones et accessoires'),
  ('Électronique'),
  ('Quincaillerie'),
  ('Pharmacie et santé'),
  ('Maison et cuisine'),
  ('Papeterie'),
  ('Gaz et charbon'),
  ('Services');
