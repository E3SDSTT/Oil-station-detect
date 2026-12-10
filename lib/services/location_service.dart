import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../config.dart';

class ResultatPosition {
  final LatLng position;

  /// Message à afficher quand on a dû se rabattre sur la position par défaut.
  final String? avertissement;

  const ResultatPosition(this.position, [this.avertissement]);
}

class LocationService {
  /// Source de la position : le GPS par défaut, remplaçable dans les tests.
  static Future<ResultatPosition> Function() source = _positionGps;

  /// Position actuelle de l'appareil, ou Lomé si le GPS est indisponible.
  /// La position n'est jamais enregistrée côté serveur pour l'automobiliste.
  static Future<ResultatPosition> positionActuelle() => source();

  static Future<ResultatPosition> _positionGps() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const ResultatPosition(
          AppConfig.positionParDefaut,
          'Localisation désactivée : position par défaut (Lomé).',
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const ResultatPosition(
          AppConfig.positionParDefaut,
          'Autorisation de localisation refusée : position par défaut (Lomé).',
        );
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return ResultatPosition(LatLng(p.latitude, p.longitude));
    } catch (_) {
      return const ResultatPosition(
        AppConfig.positionParDefaut,
        'Position introuvable : position par défaut (Lomé).',
      );
    }
  }
}
