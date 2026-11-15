# ProxiMarket — V1

Application mobile (Flutter + Supabase) qui met en relation les acheteurs et les commerçants proches.

- **Acheteur** : cherche un produit, voit les commerçants qui le vendent, triés par distance (liste ou carte), puis peut les appeler, leur écrire sur WhatsApp ou lancer l'itinéraire.
- **Commerçant** : se connecte par SMS, crée sa boutique (position épinglée sur la carte, catégorie, contacts, horaires), gère ses produits (prix, en stock / rupture) et indique s'il est ouvert.

## Mode démo (sans compte Supabase)

Sans fichier `.env`, l'appli démarre en **mode démo** (bandeau « DÉMO ») avec 6 boutiques fictives à Lomé (`lib/services/demo_repository.dart`) :
```bash
flutter run
```
Essayez « riz », « pagne », « gaz » ou « écouteurs ». Côté commerçant, n'importe quel numéro fonctionne et le code SMS est **123456**. Les données disparaissent quand on ferme l'appli.

## Mise en route

### 1. Créer le projet Supabase (gratuit)
1. Créez un compte sur https://supabase.com, puis un projet (région la plus proche : *West EU* par exemple).
2. Ouvrez **SQL Editor**, collez le contenu de `supabase/migrations/20261104000000_schema_initial.sql`, puis cliquez sur **Run**.
3. Ouvrez **Authentication › Sign In / Providers › Phone** et activez-le :
   - pour la production, configurez un fournisseur SMS (Twilio, MessageBird, Vonage…) ;
   - pour les tests, ajoutez des **numéros de test** avec un code fixe (*Test Phone Numbers*) : aucun SMS n'est envoyé.

### 2. Brancher l'application
1. Copiez `.env.example` en `.env`.
2. Dans **Project Settings › API Keys**, copiez l'URL du projet et la clé **publishable** (ou l'ancienne clé *anon*) dans `.env`. Ne mettez jamais la clé secrète (*service_role*) dans l'application.

### 3. Lancer
```bash
flutter run --dart-define-from-file=.env
```
Sur un téléphone Android, activez au préalable le *mode développeur* et le *débogage USB*. Sinon, créez un émulateur dans Android Studio (Device Manager).

## Structure

```
lib/
  main.dart                      démarrage, thème, choix de l'écran d'accueil
  config.dart                    URL et clé Supabase, position par défaut (Lomé)
  utils.dart                     formatage, liens Appeler / WhatsApp / Itinéraire
  models/models.dart             Categorie, Boutique, Produit, ResultatRecherche
  services/repository.dart       accès à Supabase (auth, recherche, CRUD)
  services/location_service.dart GPS avec repli sur Lomé
  screens/choix_profil_screen.dart
  screens/acheteur/              recherche (liste + carte) et fiche boutique
  screens/commercant/            connexion SMS, tableau de bord, formulaire boutique
  widgets/                       fond de carte OSM, sélecteur de position
supabase/migrations/             schéma SQL (PostGIS, pg_trgm, RLS, catégories)
```

## Notes
- La recherche (`rechercher_a_proximite`) tolère les fautes, les pluriels et les accents, et cherche aussi dans le nom de la catégorie.
- Le badge « vérifié » ne peut être activé que par l'administrateur (éditeur SQL ou Table Editor de Supabase).
- Les tuiles OpenStreetMap conviennent pour le développement. Pour la production, passez à un fournisseur de tuiles (MapTiler, Stadia…) : voir `lib/widgets/fond_carte.dart`.
