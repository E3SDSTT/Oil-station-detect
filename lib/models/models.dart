import 'package:latlong2/latlong.dart';

class Categorie {
  final int id;
  final String nom;

  const Categorie({required this.id, required this.nom});

  factory Categorie.fromMap(Map<String, dynamic> m) =>
      Categorie(id: m['id'] as int, nom: m['nom'] as String);
}

class Boutique {
  final String? id;
  final String nom;
  final String? description;
  final int? categorieId;
  final String? adresse;
  final String telephone;
  final String? whatsapp;
  final String? horaires;
  final bool ouvert;
  final bool verifie;
  final double lat;
  final double lng;

  const Boutique({
    this.id,
    required this.nom,
    this.description,
    this.categorieId,
    this.adresse,
    required this.telephone,
    this.whatsapp,
    this.horaires,
    this.ouvert = true,
    this.verifie = false,
    required this.lat,
    required this.lng,
  });

  LatLng get position => LatLng(lat, lng);

  factory Boutique.fromMap(Map<String, dynamic> m) => Boutique(
        id: m['id'] as String?,
        nom: m['nom'] as String,
        description: m['description'] as String?,
        categorieId: m['categorie_id'] as int?,
        adresse: m['adresse'] as String?,
        telephone: m['telephone'] as String,
        whatsapp: m['whatsapp'] as String?,
        horaires: m['horaires'] as String?,
        ouvert: m['ouvert'] as bool? ?? true,
        verifie: m['verifie'] as bool? ?? false,
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
      );

  /// Champs modifiables par le commerçant (sans id, verifie, position calculée).
  Map<String, dynamic> toMap() => {
        'nom': nom,
        'description': description,
        'categorie_id': categorieId,
        'adresse': adresse,
        'telephone': telephone,
        'whatsapp': whatsapp,
        'horaires': horaires,
        'ouvert': ouvert,
        'lat': lat,
        'lng': lng,
      };
}

class Produit {
  final String? id;
  final String boutiqueId;
  final String nom;
  final double? prix;
  final bool enStock;

  const Produit({
    this.id,
    required this.boutiqueId,
    required this.nom,
    this.prix,
    this.enStock = true,
  });

  factory Produit.fromMap(Map<String, dynamic> m) => Produit(
        id: m['id'] as String?,
        boutiqueId: m['boutique_id'] as String,
        nom: m['nom'] as String,
        prix: (m['prix'] as num?)?.toDouble(),
        enStock: m['en_stock'] as bool? ?? true,
      );

  Map<String, dynamic> toMap() => {
        'boutique_id': boutiqueId,
        'nom': nom,
        'prix': prix,
        'en_stock': enStock,
      };
}

/// Une ligne renvoyée par la fonction SQL `rechercher_a_proximite`.
class ResultatRecherche {
  final String boutiqueId;
  final String boutiqueNom;
  final String? adresse;
  final String telephone;
  final String? whatsapp;
  final bool ouvert;
  final bool verifie;
  final LatLng position;
  final String produitNom;
  final double? prix;
  final double distanceM;

  const ResultatRecherche({
    required this.boutiqueId,
    required this.boutiqueNom,
    this.adresse,
    required this.telephone,
    this.whatsapp,
    required this.ouvert,
    required this.verifie,
    required this.position,
    required this.produitNom,
    this.prix,
    required this.distanceM,
  });

  factory ResultatRecherche.fromMap(Map<String, dynamic> m) =>
      ResultatRecherche(
        boutiqueId: m['boutique_id'] as String,
        boutiqueNom: m['boutique_nom'] as String,
        adresse: m['adresse'] as String?,
        telephone: m['telephone'] as String,
        whatsapp: m['whatsapp'] as String?,
        ouvert: m['ouvert'] as bool? ?? true,
        verifie: m['verifie'] as bool? ?? false,
        position: LatLng(
          (m['boutique_lat'] as num).toDouble(),
          (m['boutique_lng'] as num).toDouble(),
        ),
        produitNom: m['produit_nom'] as String,
        prix: (m['prix'] as num?)?.toDouble(),
        distanceM: (m['distance_m'] as num).toDouble(),
      );
}
