-- Oil Station Detect : schéma initial (stations d'essence du Togo)
-- À exécuter dans un projet Supabase NEUF : SQL Editor > New query > coller > Run
-- (ou `supabase db push` avec la CLI Supabase).
--
-- Remplace l'ancien schéma ProxiMarket (boutiques / produits). Si celui-ci a
-- déjà été exécuté sur un projet, repartir d'un projet neuf.

-- ---------------------------------------------------------------------------
-- Extensions
-- ---------------------------------------------------------------------------
create extension if not exists postgis with schema extensions;

-- ---------------------------------------------------------------------------
-- Profils (1 ligne par utilisateur authentifié : les gérants)
-- ---------------------------------------------------------------------------
create table public.profils (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null check (role in ('automobiliste', 'gerant')),
  nom text,
  telephone text,
  cree_le timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Stations
-- lat / lng sont saisis par l'application (contrôlés : territoire togolais) ;
-- `position` est calculée automatiquement et indexée (recherche des plus
-- proches).
-- ---------------------------------------------------------------------------
create table public.stations (
  id uuid primary key default gen_random_uuid(),
  gerant_id uuid not null references auth.users (id) on delete cascade,
  nom text not null check (char_length(nom) between 2 and 120),
  compagnie text,
  adresse text,
  ville text,
  region text not null
    check (region in ('Maritime', 'Plateaux', 'Centrale', 'Kara', 'Savanes')),
  telephone text not null,
  whatsapp text,
  horaires text,
  ouvert boolean not null default true,
  verifie boolean not null default false,
  lat double precision not null check (lat between 5.9 and 11.2),
  lng double precision not null check (lng between -0.2 and 1.9),
  position extensions.geography(Point, 4326)
    generated always as (
      extensions.st_setsrid(extensions.st_makepoint(lng, lat), 4326)::extensions.geography
    ) stored,
  cree_le timestamptz not null default now(),
  maj_le timestamptz not null default now()
);

create index stations_position_idx on public.stations using gist (position);
create index stations_gerant_idx on public.stations (gerant_id);
create index stations_region_idx on public.stations (region);

-- ---------------------------------------------------------------------------
-- Carburants proposés par chaque station (déclarés par le gérant).
-- Pas de ligne = carburant non proposé.
-- Codes : doivent correspondre à l'enum Carburant de lib/models/models.dart.
-- ---------------------------------------------------------------------------
create table public.carburants_station (
  station_id uuid not null references public.stations (id) on delete cascade,
  carburant text not null check (carburant in ('super', 'gasoil', 'petrole', 'gaz')),
  disponible boolean not null default true,
  prix numeric(10, 2) check (prix is null or prix >= 0),
  maj_le timestamptz not null default now(),
  primary key (station_id, carburant)
);

-- ---------------------------------------------------------------------------
-- Signalements des automobilistes (anonymes) : « il y en a » / « rupture ».
-- Écriture uniquement via la fonction `signaler` ; jamais lisibles en direct.
-- ---------------------------------------------------------------------------
create table public.signalements (
  id bigint generated always as identity primary key,
  station_id uuid not null references public.stations (id) on delete cascade,
  carburant text not null check (carburant in ('super', 'gasoil', 'petrole', 'gaz')),
  disponible boolean not null,
  auteur uuid references auth.users (id) on delete set null,
  cree_le timestamptz not null default now()
);

create index signalements_recents_idx
  on public.signalements (station_id, carburant, cree_le desc);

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

create trigger stations_maj_le before update on public.stations
  for each row execute function public.toucher_maj_le();
create trigger carburants_station_maj_le before update on public.carburants_station
  for each row execute function public.toucher_maj_le();

-- ---------------------------------------------------------------------------
-- État des carburants d'une station.
-- Un signalement compte s'il a moins de 3 h ET s'il est postérieur à la
-- dernière mise à jour du gérant pour ce carburant (même règle que
-- AppConfig.dureeSignalement côté appli).
-- security definer : lit `signalements`, qui n'est pas lisible en direct.
-- ---------------------------------------------------------------------------
create or replace function public.etat_carburants(p_station uuid)
returns table (
  carburant text,
  disponible boolean,
  prix numeric,
  maj_le timestamptz,
  signalements_rupture integer,
  signalements_dispo integer
)
language sql
stable
security definer
set search_path = public
as $$
  select
    c.carburant,
    c.disponible,
    c.prix,
    c.maj_le,
    count(g.id) filter (where not g.disponible)::integer,
    count(g.id) filter (where g.disponible)::integer
  from public.carburants_station c
  left join public.signalements g
    on g.station_id = c.station_id
   and g.carburant = c.carburant
   and g.cree_le > greatest(now() - interval '3 hours', c.maj_le)
  where c.station_id = p_station
  group by c.carburant, c.disponible, c.prix, c.maj_le;
$$;

-- ---------------------------------------------------------------------------
-- Stations les plus proches, sans limite de distance (tout le Togo).
-- p_carburant : seulement les stations où le gérant l'indique disponible.
-- p_region    : seulement cette région.
-- ---------------------------------------------------------------------------
create or replace function public.stations_proches(
  p_lat double precision,
  p_lng double precision,
  p_carburant text default null,
  p_region text default null,
  p_max integer default 30
)
returns table (
  id uuid,
  nom text,
  compagnie text,
  adresse text,
  ville text,
  region text,
  telephone text,
  whatsapp text,
  horaires text,
  ouvert boolean,
  verifie boolean,
  lat double precision,
  lng double precision,
  distance_m double precision,
  carburants jsonb
)
language sql
stable
security definer
set search_path = public, extensions
as $$
  with point as (
    select st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography as g
  ),
  proches as (
    select s.*, st_distance(s.position, point.g) as distance_m
    from public.stations s
    cross join point
    where (p_region is null or s.region = p_region)
      and (p_carburant is null or exists (
        select 1 from public.carburants_station c
        where c.station_id = s.id
          and c.carburant = p_carburant
          and c.disponible
      ))
    order by s.position <-> point.g
    limit least(greatest(coalesce(p_max, 30), 1), 100)
  )
  select
    p.id, p.nom, p.compagnie, p.adresse, p.ville, p.region, p.telephone,
    p.whatsapp, p.horaires, p.ouvert, p.verifie, p.lat, p.lng, p.distance_m,
    coalesce(
      (select jsonb_agg(to_jsonb(e)) from public.etat_carburants(p.id) e),
      '[]'::jsonb
    )
  from proches p
  order by p.distance_m;
$$;

-- ---------------------------------------------------------------------------
-- Signalement d'un automobiliste (anonyme ou connecté).
-- Garde-fou contre l'abus : au plus 20 signalements par station et par
-- carburant sur 10 minutes.
-- ---------------------------------------------------------------------------
create or replace function public.signaler(
  p_station uuid,
  p_carburant text,
  p_disponible boolean
)
returns void
language plpgsql
volatile
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1 from public.carburants_station
    where station_id = p_station and carburant = p_carburant
  ) then
    raise exception 'Carburant non proposé par cette station';
  end if;

  if (
    select count(*) from public.signalements
    where station_id = p_station
      and carburant = p_carburant
      and cree_le > now() - interval '10 minutes'
  ) >= 20 then
    raise exception 'Trop de signalements, réessayez plus tard';
  end if;

  insert into public.signalements (station_id, carburant, disponible, auteur)
  values (p_station, p_carburant, p_disponible, auth.uid());
end;
$$;

-- Droits d'exécution des fonctions security definer : seulement anon et
-- authenticated (pas le rôle public par défaut).
revoke execute on function public.etat_carburants(uuid) from public;
revoke execute on function public.stations_proches(double precision, double precision, text, text, integer) from public;
revoke execute on function public.signaler(uuid, text, boolean) from public;
grant execute on function public.etat_carburants(uuid) to anon, authenticated;
grant execute on function public.stations_proches(double precision, double precision, text, text, integer) to anon, authenticated;
grant execute on function public.signaler(uuid, text, boolean) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Sécurité (Row Level Security)
-- Tout le monde peut lire les stations et leurs carburants ;
-- seul le gérant modifie sa station et ses carburants.
-- `signalements` : RLS activée sans politique = aucun accès direct.
-- ---------------------------------------------------------------------------
alter table public.profils enable row level security;
alter table public.stations enable row level security;
alter table public.carburants_station enable row level security;
alter table public.signalements enable row level security;

create policy "profil : lecture du sien" on public.profils
  for select using (auth.uid() = id);
create policy "profil : création du sien" on public.profils
  for insert with check (auth.uid() = id);
create policy "profil : modification du sien" on public.profils
  for update using (auth.uid() = id) with check (auth.uid() = id);

create policy "stations : lecture publique" on public.stations
  for select using (true);
create policy "stations : création par le gérant" on public.stations
  for insert with check (auth.uid() = gerant_id);
create policy "stations : modification par le gérant" on public.stations
  for update using (auth.uid() = gerant_id) with check (auth.uid() = gerant_id);
create policy "stations : suppression par le gérant" on public.stations
  for delete using (auth.uid() = gerant_id);

-- Le gérant ne peut pas se déclarer lui-même « vérifié » :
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

create trigger stations_proteger_verifie before insert or update on public.stations
  for each row execute function public.proteger_verifie();

create policy "carburants : lecture publique" on public.carburants_station
  for select using (true);
create policy "carburants : gestion par le gérant" on public.carburants_station
  for all
  using (exists (
    select 1 from public.stations s
    where s.id = station_id and s.gerant_id = auth.uid()
  ))
  with check (exists (
    select 1 from public.stations s
    where s.id = station_id and s.gerant_id = auth.uid()
  ));
