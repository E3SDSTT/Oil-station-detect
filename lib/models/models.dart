import 'package:latlong2/latlong.dart';

/// Carburants gérés. Le `code` est celui stocké en base (contrainte CHECK
/// dans le schéma SQL) : ajouter un carburant = l'ajouter ici ET en SQL.
enum Carburant {
  superSansPlomb('super', 'Super', 'L'),
  gasoil('gasoil', 'Gasoil', 'L'),
  petrole('petrole', 'Pétrole', 'L'),
  gaz('gaz', 'Gaz butane', 'bouteille');

  final String code;
  final String libelle;

  /// Unité du prix affiché (FCFA par litre ou par bouteille).
  final String unite;

  const Carburant(this.code, this.libelle, this.unite);

  static Carburant? depuisCode(String? code) {
    for (final c in values) {
      if (c.code == code) return c;
    }
    return null;
  }
}

class Station {
  final String? id;
  final String nom;

  /// Enseigne / compagnie pétrolière (facultatif).
  final String? compagnie;
  final String? adresse;
  final String? ville;
  final String region;
  final String telephone;
  final String? whatsapp;
  final String? horaires;
  final bool ouvert;
  final bool verifie;
  final double lat;
  final double lng;

  const Station({
    this.id,
    required this.nom,
    this.compagnie,
    this.adresse,
    this.ville,
    required this.region,
    required this.telephone,
    this.whatsapp,
    this.horaires,
    this.ouvert = true,
    this.verifie = false,
    required this.lat,
    required this.lng,
  });

  LatLng get position => LatLng(lat, lng);

  factory Station.fromMap(Map<String, dynamic> m) => Station(
        id: m['id'] as String?,
        nom: m['nom'] as String,
        compagnie: m['compagnie'] as String?,
        adresse: m['adresse'] as String?,
        ville: m['ville'] as String?,
        region: m['region'] as String,
        telephone: m['telephone'] as String,
        whatsapp: m['whatsapp'] as String?,
        horaires: m['horaires'] as String?,
        ouvert: m['ouvert'] as bool? ?? true,
        verifie: m['verifie'] as bool? ?? false,
        lat: (m['lat'] as num).toDouble(),
        lng: (m['lng'] as num).toDouble(),
      );

  /// Champs modifiables par le gérant (sans id, verifie, position calculée).
  Map<String, dynamic> toMap() => {
        'nom': nom,
        'compagnie': compagnie,
        'adresse': adresse,
        'ville': ville,
        'region': region,
        'telephone': telephone,
        'whatsapp': whatsapp,
        'horaires': horaires,
        'ouvert': ouvert,
        'lat': lat,
        'lng': lng,
      };

  Station copyWith({String? id, bool? ouvert, bool? verifie}) => Station(
        id: id ?? this.id,
        nom: nom,
        compagnie: compagnie,
        adresse: adresse,
        ville: ville,
        region: region,
        telephone: telephone,
        whatsapp: whatsapp,
        horaires: horaires,
        ouvert: ouvert ?? this.ouvert,
        verifie: verifie ?? this.verifie,
        lat: lat,
        lng: lng,
      );
}

/// État d'un carburant dans une station : ce que dit le gérant, plus les
/// signalements récents des automobilistes (postérieurs à sa mise à jour).
class EtatCarburant {
  final Carburant carburant;
  final bool disponible;
  final double? prix;
  final DateTime? majLe;
  final int signalementsRupture;
  final int signalementsDispo;

  const EtatCarburant({
    required this.carburant,
    required this.disponible,
    this.prix,
    this.majLe,
    this.signalementsRupture = 0,
    this.signalementsDispo = 0,
  });

  /// Les automobilistes contredisent le gérant (plus de signalements
  /// contraires que de confirmations).
  bool get contredit => disponible
      ? signalementsRupture > signalementsDispo
      : signalementsDispo > signalementsRupture;

  /// `null` si le code carburant est inconnu de cette version de l'appli.
  static EtatCarburant? fromMap(Map<String, dynamic> m) {
    final c = Carburant.depuisCode(m['carburant'] as String?);
    if (c == null) return null;
    final maj = m['maj_le'];
    return EtatCarburant(
      carburant: c,
      disponible: m['disponible'] as bool? ?? false,
      prix: (m['prix'] as num?)?.toDouble(),
      majLe: maj == null ? null : DateTime.parse(maj as String),
      signalementsRupture: (m['signalements_rupture'] as num?)?.toInt() ?? 0,
      signalementsDispo: (m['signalements_dispo'] as num?)?.toInt() ?? 0,
    );
  }

  static List<EtatCarburant> listeDepuis(dynamic lignes) => [
        for (final l in (lignes as List<dynamic>? ?? const []))
          ?EtatCarburant.fromMap(l as Map<String, dynamic>),
      ]..sort((a, b) => a.carburant.index.compareTo(b.carburant.index));
}

/// Une ligne renvoyée par la fonction SQL `stations_proches`.
class ResultatStation {
  final Station station;
  final double distanceM;
  final List<EtatCarburant> carburants;

  const ResultatStation({
    required this.station,
    required this.distanceM,
    required this.carburants,
  });

  EtatCarburant? etat(Carburant c) {
    for (final e in carburants) {
      if (e.carburant == c) return e;
    }
    return null;
  }

  factory ResultatStation.fromMap(Map<String, dynamic> m) => ResultatStation(
        station: Station.fromMap(m),
        distanceM: (m['distance_m'] as num).toDouble(),
        carburants: EtatCarburant.listeDepuis(m['carburants']),
      );
}
