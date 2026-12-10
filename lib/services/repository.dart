import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/models.dart';

/// Accès aux données. Deux implémentations :
/// - [SupabaseRepository] : la vraie base Supabase ;
/// - `DemoRepository` : données fictives en mémoire (mode démo, sans compte).
abstract class Repository {
  /// Choisie au démarrage dans `main.dart`.
  static late Repository instance;

  bool get estDemo => false;

  // ---------------------------------------------------------------- Auth (gérant)

  bool get connecte;
  String? get telephoneConnecte;

  /// Émet un évènement à chaque connexion / déconnexion.
  Stream<void> get changementsSession;

  Future<void> envoyerCodeSms(String telephone);
  Future<void> verifierCodeSms(String telephone, String code);
  Future<void> deconnexion();
  Future<void> enregistrerProfil({required String role, String? telephone});

  // ---------------------------------------------------------------- Automobiliste

  /// Les [max] stations les plus proches de [position], sans limite de
  /// distance (tout le Togo). Avec [carburant] : seulement celles où le
  /// gérant l'indique disponible. Avec [region] : seulement cette région.
  Future<List<ResultatStation>> stationsProches(
    LatLng position, {
    Carburant? carburant,
    String? region,
    int max = AppConfig.maxResultats,
  });

  Future<Station?> station(String id);
  Future<List<EtatCarburant>> carburants(String stationId);

  /// Signalement anonyme d'un automobiliste : « il y en a » / « rupture ».
  Future<void> signaler(String stationId, Carburant c, {required bool disponible});

  // ---------------------------------------------------------------- Gérant

  Future<Station?> maStation();
  Future<Station> enregistrerStation(Station s);

  /// Crée ou met à jour l'état d'un carburant de la station du gérant.
  /// Remet à zéro les signalements en cours pour ce carburant.
  Future<void> majCarburant(
    String stationId,
    Carburant c, {
    required bool disponible,
    double? prix,
  });

  /// Le carburant n'est plus proposé par la station.
  Future<void> retirerCarburant(String stationId, Carburant c);
}

class SupabaseRepository extends Repository {
  SupabaseClient get _db => Supabase.instance.client;

  String? get _utilisateurId => _db.auth.currentUser?.id;

  @override
  bool get connecte => _db.auth.currentSession != null;

  @override
  String? get telephoneConnecte => _db.auth.currentUser?.phone;

  @override
  Stream<void> get changementsSession => _db.auth.onAuthStateChange;

  @override
  Future<void> envoyerCodeSms(String telephone) =>
      _db.auth.signInWithOtp(phone: telephone);

  @override
  Future<void> verifierCodeSms(String telephone, String code) =>
      _db.auth.verifyOTP(phone: telephone, token: code, type: OtpType.sms);

  @override
  Future<void> deconnexion() => _db.auth.signOut();

  @override
  Future<void> enregistrerProfil({required String role, String? telephone}) =>
      _db.from('profils').upsert({
        'id': _utilisateurId,
        'role': role,
        'telephone': telephone,
      });

  @override
  Future<List<ResultatStation>> stationsProches(
    LatLng position, {
    Carburant? carburant,
    String? region,
    int max = AppConfig.maxResultats,
  }) async {
    final lignes = await _db.rpc('stations_proches', params: {
      'p_lat': position.latitude,
      'p_lng': position.longitude,
      'p_carburant': carburant?.code,
      'p_region': region,
      'p_max': max,
    }) as List<dynamic>;
    return lignes
        .map((l) => ResultatStation.fromMap(l as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Station?> station(String id) async {
    final ligne =
        await _db.from('stations').select().eq('id', id).maybeSingle();
    return ligne == null ? null : Station.fromMap(ligne);
  }

  @override
  Future<List<EtatCarburant>> carburants(String stationId) async {
    final lignes = await _db
        .rpc('etat_carburants', params: {'p_station': stationId});
    return EtatCarburant.listeDepuis(lignes);
  }

  @override
  Future<void> signaler(String stationId, Carburant c,
          {required bool disponible}) =>
      _db.rpc('signaler', params: {
        'p_station': stationId,
        'p_carburant': c.code,
        'p_disponible': disponible,
      });

  @override
  Future<Station?> maStation() async {
    final id = _utilisateurId;
    if (id == null) return null;
    final ligne = await _db
        .from('stations')
        .select()
        .eq('gerant_id', id)
        .order('cree_le')
        .limit(1)
        .maybeSingle();
    return ligne == null ? null : Station.fromMap(ligne);
  }

  @override
  Future<Station> enregistrerStation(Station s) async {
    final donnees = {...s.toMap(), 'gerant_id': _utilisateurId};
    final ligne = s.id == null
        ? await _db.from('stations').insert(donnees).select().single()
        : await _db
            .from('stations')
            .update(donnees)
            .eq('id', s.id!)
            .select()
            .single();
    return Station.fromMap(ligne);
  }

  @override
  Future<void> majCarburant(
    String stationId,
    Carburant c, {
    required bool disponible,
    double? prix,
  }) =>
      _db.from('carburants_station').upsert({
        'station_id': stationId,
        'carburant': c.code,
        'disponible': disponible,
        'prix': prix,
      });

  @override
  Future<void> retirerCarburant(String stationId, Carburant c) => _db
      .from('carburants_station')
      .delete()
      .eq('station_id', stationId)
      .eq('carburant', c.code);
}
