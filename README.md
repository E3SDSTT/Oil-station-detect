# Oil Station Detect

Application mobile (Flutter + Supabase) pour trouver la **station d'essence la plus proche qui a le carburant voulu**, partout au Togo.

- **Automobiliste** (sans compte) : voit les stations les plus proches de sa position, **sans limite de distance**, filtrables par carburant disponible (super, gasoil, pétrole, gaz butane) et par région (Maritime, Plateaux, Centrale, Kara, Savanes). Liste ou carte, prix, heure de la dernière mise à jour, Itinéraire / Appeler / WhatsApp. Sur place, il peut **signaler** « il y en a » ou « rupture ».
- **Gérant** (connexion par SMS) : inscrit sa station (position épinglée, contrôlée sur le territoire togolais), indique pour chaque carburant s'il est disponible et son prix, et si la station est ouverte.

### Règle des signalements
Ce qu'affiche l'appli est **l'état déclaré par le gérant**. Les signalements des automobilistes sont affichés à côté (⚠ quand ils le contredisent), sans le remplacer. Un signalement compte pendant **3 h** et seulement s'il est postérieur à la dernière mise à jour du gérant pour ce carburant. Durée réglable : `AppConfig.dureeSignalement` (Dart) et `interval '3 hours'` (SQL).

## Mode démo (sans compte Supabase)

Sans fichier `.env`, l'appli démarre en **mode démo** (bandeau « DÉMO ») avec 9 stations **fictives** (noms et prix inventés) dans les 5 régions (`lib/services/demo_repository.dart`) :
```bash
flutter run
```
Côté gérant, n'importe quel numéro fonctionne et le code SMS est **123456**. Les données disparaissent quand on ferme l'appli.

## Mise en route

### 1. Créer le projet Supabase (gratuit)
1. Créez un compte sur https://supabase.com, puis un projet **neuf**.
2. Ouvrez **SQL Editor**, collez le contenu de `supabase/migrations/20261210000000_schema_stations.sql`, puis cliquez sur **Run**.
3. Ouvrez **Authentication › Sign In / Providers › Phone** et activez-le (fournisseur SMS pour la production, *Test Phone Numbers* pour les tests).

### 2. Brancher l'application
1. Copiez `.env.example` en `.env`.
2. Dans **Project Settings › API Keys**, copiez l'URL du projet et la clé **publishable** (ou *anon*) dans `.env`. Jamais la clé secrète (*service_role*).

### 3. Lancer
```bash
flutter run --dart-define-from-file=.env
```

### Tests
```bash
flutter analyze
flutter test
```

## Architecture

```
lib/
  main.dart                          démarrage, thème, écran d'accueil selon le rôle
  config.dart                        clés Supabase, nom de l'appli, régions, bornes du Togo,
                                     nb de résultats, durée de validité des signalements
  utils.dart                         formatage (distance, prix, « il y a »), liens de contact
  models/models.dart                 Carburant (enum), Station, EtatCarburant, ResultatStation
  services/repository.dart           interface Repository + SupabaseRepository
  services/demo_repository.dart      mêmes règles, en mémoire (mode démo et tests)
  services/location_service.dart     GPS avec repli sur Lomé (source remplaçable en test)
  screens/choix_profil_screen.dart
  screens/automobiliste/             stations proches (liste + carte), fiche station + signalements
  screens/gerant/                    connexion SMS, tableau de bord (carburants), formulaire station
  widgets/                           fond de carte OSM, sélecteur de position, badge carburant
supabase/migrations/                 schéma SQL : PostGIS, RLS, fonctions
test/                                modèles, règles métier (démo), écrans
```

Côté base (`supabase/migrations/…_schema_stations.sql`) :
- tables `stations`, `carburants_station` (pas de ligne = carburant non proposé), `signalements`, `profils` ;
- `stations_proches(p_lat, p_lng, p_carburant, p_region, p_max)` : les plus proches par index spatial (KNN), sans rayon ;
- `etat_carburants(p_station)` : état + nombre de signalements valides ;
- `signaler(...)` : seul moyen d'écrire un signalement (anonyme), limité à 20 par station et carburant sur 10 min ;
- RLS : lecture publique des stations ; seul le gérant modifie sa station ; le badge « vérifié » n'est modifiable que par l'administrateur.

Ajouter un carburant : l'ajouter à l'enum `Carburant` **et** aux deux contraintes `check (carburant in …)` du SQL.

## Notes
- Les tuiles OpenStreetMap conviennent pour le développement. Pour la production, passez à un fournisseur de tuiles (MapTiler, Stadia…) : voir `lib/widgets/fond_carte.dart`.
- Le paquet Dart et l'identifiant Android restent `proximarket` / `com.proximarket.proximarket` (à changer avant toute publication sur le Play Store si besoin).
