import 'package:latlong2/latlong.dart';

/// Configuration injectée au lancement :
///   flutter run --dart-define-from-file=.env
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get estConfigure =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  /// Nom affiché dans l'appli (penser aussi à android:label du manifeste).
  static const nomAppli = 'Oil Station Detect';

  /// Position par défaut si le GPS est indisponible : Lomé (Togo).
  static const positionParDefaut = LatLng(6.1319, 1.2228);

  /// Indicatif téléphonique par défaut (Togo).
  static const indicatifPays = '+228';

  /// Nombre de stations renvoyées par une recherche (les plus proches,
  /// sans limite de distance).
  static const maxResultats = 30;

  /// Un signalement d'automobiliste compte pendant cette durée, et seulement
  /// s'il est postérieur à la dernière mise à jour du gérant.
  static const dureeSignalement = Duration(hours: 3);

  /// Identifiant envoyé aux serveurs de tuiles OpenStreetMap.
  static const userAgent = 'com.proximarket.proximarket';
}

/// Les 5 régions administratives du Togo.
const regionsTogo = ['Maritime', 'Plateaux', 'Centrale', 'Kara', 'Savanes'];

/// Rectangle englobant le territoire togolais (avec une petite marge).
/// Une station doit être placée à l'intérieur.
class BornesTogo {
  static const latMin = 5.9;
  static const latMax = 11.2;
  static const lngMin = -0.2;
  static const lngMax = 1.9;

  static bool contient(LatLng p) =>
      p.latitude >= latMin &&
      p.latitude <= latMax &&
      p.longitude >= lngMin &&
      p.longitude <= lngMax;
}
