import 'dart:async';

import 'package:latlong2/latlong.dart';

import '../config.dart';
import '../models/models.dart';
import 'repository.dart';

/// Mode démo : stations FICTIVES réparties dans les 5 régions du Togo,
/// gardées en mémoire (noms et prix inventés). Code SMS accepté : 123456.
/// Rien n'est envoyé sur Internet (hors tuiles de carte).
class DemoRepository extends Repository {
  static const codeDemo = '123456';
  static const _moi = 'demo-moi';

  /// Horloge injectable (tests des signalements).
  final DateTime Function() maintenant;

  DemoRepository({DateTime Function()? horloge})
      : maintenant = horloge ?? DateTime.now {
    final t0 = maintenant().subtract(const Duration(minutes: 40));
    for (final (id, c, dispo, prix) in _etatsInitiaux) {
      _etats[(id, c)] = _Etat(dispo, prix, t0);
    }
  }

  final _session = StreamController<void>.broadcast();
  final _distance = const Distance();
  String? _telephone;
  int _compteur = 0;

  final Map<String, (String gerant, Station)> _stations = {
    for (final s in const [
      Station(
        id: 's1',
        nom: 'Station Démo Bè',
        adresse: 'Bè, boulevard du Mono',
        ville: 'Lomé',
        region: 'Maritime',
        telephone: '+22890112233',
        whatsapp: '+22890112233',
        horaires: '24h/24',
        verifie: true,
        lat: 6.1352,
        lng: 1.2311,
      ),
      Station(
        id: 's2',
        nom: 'Station Démo Tokoin',
        adresse: 'Tokoin, boulevard du 13 Janvier',
        ville: 'Lomé',
        region: 'Maritime',
        telephone: '+22891223344',
        horaires: '6h–22h',
        lat: 6.1495,
        lng: 1.2160,
      ),
      Station(
        id: 's3',
        nom: 'Station Démo Agoè',
        adresse: 'Agoè-Nyivé, carrefour',
        ville: 'Lomé',
        region: 'Maritime',
        telephone: '+22892334455',
        ouvert: false,
        lat: 6.2190,
        lng: 1.2050,
      ),
      Station(
        id: 's4',
        nom: 'Station Démo Tsévié',
        ville: 'Tsévié',
        region: 'Maritime',
        telephone: '+22893445566',
        lat: 6.4261,
        lng: 1.2133,
      ),
      Station(
        id: 's5',
        nom: 'Station Démo Kpalimé',
        ville: 'Kpalimé',
        region: 'Plateaux',
        telephone: '+22890556677',
        whatsapp: '+22890556677',
        lat: 6.9000,
        lng: 0.6333,
      ),
      Station(
        id: 's6',
        nom: 'Station Démo Atakpamé',
        ville: 'Atakpamé',
        region: 'Plateaux',
        telephone: '+22890667788',
        lat: 7.5333,
        lng: 1.1333,
      ),
      Station(
        id: 's7',
        nom: 'Station Démo Sokodé',
        ville: 'Sokodé',
        region: 'Centrale',
        telephone: '+22890778899',
        verifie: true,
        lat: 8.9833,
        lng: 1.1333,
      ),
      Station(
        id: 's8',
        nom: 'Station Démo Kara',
        ville: 'Kara',
        region: 'Kara',
        telephone: '+22890889900',
        lat: 9.5511,
        lng: 1.1861,
      ),
      Station(
        id: 's9',
        nom: 'Station Démo Dapaong',
        ville: 'Dapaong',
        region: 'Savanes',
        telephone: '+22890990011',
        lat: 10.8623,
        lng: 0.2076,
      ),
    ])
      s.id!: ('autre', s),
  };

  // Prix fictifs (FCFA) : à ne pas prendre pour des prix réels.
  static const _etatsInitiaux = [
    ('s1', Carburant.superSansPlomb, true, 700.0),
    ('s1', Carburant.gasoil, true, 690.0),
    ('s1', Carburant.gaz, true, 5000.0),
    ('s2', Carburant.superSansPlomb, false, 700.0),
    ('s2', Carburant.gasoil, true, 690.0),
    ('s2', Carburant.petrole, true, 550.0),
    ('s3', Carburant.superSansPlomb, true, 700.0),
    ('s4', Carburant.superSansPlomb, true, 700.0),
    ('s4', Carburant.gasoil, false, 690.0),
    ('s5', Carburant.superSansPlomb, true, 705.0),
    ('s5', Carburant.gasoil, true, 695.0),
    ('s6', Carburant.gasoil, true, 695.0),
    ('s7', Carburant.superSansPlomb, true, 710.0),
    ('s7', Carburant.gasoil, true, 700.0),
    ('s7', Carburant.petrole, true, 560.0),
    ('s8', Carburant.superSansPlomb, true, 710.0),
    ('s8', Carburant.gaz, false, 5100.0),
    ('s9', Carburant.superSansPlomb, true, 715.0),
    ('s9', Carburant.gasoil, true, 705.0),
  ];

  final Map<(String, Carburant), _Etat> _etats = {};
  final List<(String, Carburant, bool, DateTime)> _signalements = [];

  @override
  bool get estDemo => true;

  // ---------------------------------------------------------------- Auth

  @override
  bool get connecte => _telephone != null;

  @override
  String? get telephoneConnecte => _telephone;

  @override
  Stream<void> get changementsSession => _session.stream;

  @override
  Future<void> envoyerCodeSms(String telephone) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
  }

  @override
  Future<void> verifierCodeSms(String telephone, String code) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (code != codeDemo) {
      throw Exception('Code incorrect (mode démo : $codeDemo)');
    }
    _telephone = telephone;
    _session.add(null);
  }

  @override
  Future<void> deconnexion() async {
    _telephone = null;
    _session.add(null);
  }

  @override
  Future<void> enregistrerProfil({required String role, String? telephone}) async {}

  // ---------------------------------------------------------------- Automobiliste

  /// Même règle que la fonction SQL `etat_carburants`.
  List<EtatCarburant> _etatsDe(String stationId) {
    final limite = maintenant().subtract(AppConfig.dureeSignalement);
    return [
      for (final c in Carburant.values)
        if (_etats[(stationId, c)] case final e?)
          () {
            final depuis = e.majLe.isAfter(limite) ? e.majLe : limite;
            final recents = _signalements.where((s) =>
                s.$1 == stationId && s.$2 == c && s.$4.isAfter(depuis));
            return EtatCarburant(
              carburant: c,
              disponible: e.disponible,
              prix: e.prix,
              majLe: e.majLe,
              signalementsRupture: recents.where((s) => !s.$3).length,
              signalementsDispo: recents.where((s) => s.$3).length,
            );
          }(),
    ];
  }

  @override
  Future<List<ResultatStation>> stationsProches(
    LatLng position, {
    Carburant? carburant,
    String? region,
    int max = AppConfig.maxResultats,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final resultats = <ResultatStation>[];
    for (final (_, s) in _stations.values) {
      if (region != null && s.region != region) continue;
      if (carburant != null && _etats[(s.id!, carburant)]?.disponible != true) {
        continue;
      }
      resultats.add(ResultatStation(
        station: s,
        distanceM: _distance.as(LengthUnit.Meter, position, s.position),
        carburants: _etatsDe(s.id!),
      ));
    }
    resultats.sort((a, b) => a.distanceM.compareTo(b.distanceM));
    return resultats.take(max.clamp(1, 100)).toList();
  }

  @override
  Future<Station?> station(String id) async => _stations[id]?.$2;

  @override
  Future<List<EtatCarburant>> carburants(String stationId) async =>
      _etatsDe(stationId);

  @override
  Future<void> signaler(String stationId, Carburant c,
      {required bool disponible}) async {
    if (!_stations.containsKey(stationId)) {
      throw Exception('Station inconnue');
    }
    _signalements.add((stationId, c, disponible, maintenant()));
  }

  // ---------------------------------------------------------------- Gérant

  @override
  Future<Station?> maStation() async => _stations.values
      .where((e) => e.$1 == _moi)
      .map((e) => e.$2)
      .firstOrNull;

  @override
  Future<Station> enregistrerStation(Station s) async {
    if (!BornesTogo.contient(s.position)) {
      throw Exception('La station doit être au Togo');
    }
    final id = s.id ?? 'ma-station-${++_compteur}';
    // Comme en base : le gérant ne peut pas se déclarer « vérifié ».
    final ancienne = _stations[id]?.$2;
    final enregistree =
        s.copyWith(id: id, verifie: ancienne?.verifie ?? false);
    _stations[id] = (_moi, enregistree);
    return enregistree;
  }

  void _verifierProprietaire(String stationId) {
    if (_stations[stationId]?.$1 != _moi) {
      throw Exception("Cette station n'est pas la vôtre");
    }
  }

  @override
  Future<void> majCarburant(
    String stationId,
    Carburant c, {
    required bool disponible,
    double? prix,
  }) async {
    _verifierProprietaire(stationId);
    _etats[(stationId, c)] = _Etat(disponible, prix, maintenant());
  }

  @override
  Future<void> retirerCarburant(String stationId, Carburant c) async {
    _verifierProprietaire(stationId);
    _etats.remove((stationId, c));
  }
}

class _Etat {
  final bool disponible;
  final double? prix;
  final DateTime majLe;

  const _Etat(this.disponible, this.prix, this.majLe);
}
