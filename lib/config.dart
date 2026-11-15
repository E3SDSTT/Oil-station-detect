import 'package:latlong2/latlong.dart';

/// Configuration injectée au lancement :
///   flutter run --dart-define-from-file=.env
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get estConfigure =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;

  /// Position par défaut si le GPS est indisponible : Lomé (Togo).
  static const positionParDefaut = LatLng(6.1319, 1.2228);

  /// Indicatif téléphonique par défaut (Togo).
  static const indicatifPays = '+228';

  /// Identifiant envoyé aux serveurs de tuiles OpenStreetMap.
  static const userAgent = 'com.proximarket.proximarket';
}
