import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

/// Accès aux données. Deux implémentations :
/// - [SupabaseRepository] : la vraie base Supabase ;
/// - `DemoRepository` : données fictives en mémoire (mode démo, sans compte).
abstract class Repository {
  /// Choisie au démarrage dans `main.dart`.
  static late Repository instance;

  bool get estDemo => false;

  // ---------------------------------------------------------------- Auth

  bool get connecte;
  String? get telephoneConnecte;

  /// Émet un évènement à chaque connexion / déconnexion.
  Stream<void> get changementsSession;

  Future<void> envoyerCodeSms(String telephone);
  Future<void> verifierCodeSms(String telephone, String code);
  Future<void> deconnexion();
  Future<void> enregistrerProfil({required String role, String? telephone});

  // ---------------------------------------------------------------- Recherche

  Future<List<ResultatRecherche>> rechercher(
    String terme,
    LatLng position, {
    int rayonM = 5000,
  });

  // ---------------------------------------------------------------- Catalogue

  Future<List<Categorie>> categories();
  Future<Boutique?> boutique(String id);
  Future<Boutique?> maBoutique();
  Future<Boutique> enregistrerBoutique(Boutique b);
  Future<List<Produit>> produits(String boutiqueId);
  Future<void> ajouterProduit(Produit p);
  Future<void> changerStock(String produitId, bool enStock);
  Future<void> supprimerProduit(String produitId);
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
  Future<List<ResultatRecherche>> rechercher(
    String terme,
    LatLng position, {
    int rayonM = 5000,
  }) async {
    final lignes = await _db.rpc('rechercher_a_proximite', params: {
      'q': terme,
      'lat': position.latitude,
      'lng': position.longitude,
      'rayon_m': rayonM,
    }) as List<dynamic>;
    return lignes
        .map((l) => ResultatRecherche.fromMap(l as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Categorie>> categories() async {
    final lignes = await _db.from('categories').select().order('nom');
    return lignes.map(Categorie.fromMap).toList();
  }

  @override
  Future<Boutique?> boutique(String id) async {
    final ligne =
        await _db.from('boutiques').select().eq('id', id).maybeSingle();
    return ligne == null ? null : Boutique.fromMap(ligne);
  }

  @override
  Future<Boutique?> maBoutique() async {
    final id = _utilisateurId;
    if (id == null) return null;
    final ligne = await _db
        .from('boutiques')
        .select()
        .eq('proprietaire_id', id)
        .limit(1)
        .maybeSingle();
    return ligne == null ? null : Boutique.fromMap(ligne);
  }

  @override
  Future<Boutique> enregistrerBoutique(Boutique b) async {
    final donnees = {...b.toMap(), 'proprietaire_id': _utilisateurId};
    final ligne = b.id == null
        ? await _db.from('boutiques').insert(donnees).select().single()
        : await _db
            .from('boutiques')
            .update(donnees)
            .eq('id', b.id!)
            .select()
            .single();
    return Boutique.fromMap(ligne);
  }

  @override
  Future<List<Produit>> produits(String boutiqueId) async {
    final lignes = await _db
        .from('produits')
        .select()
        .eq('boutique_id', boutiqueId)
        .order('nom');
    return lignes.map(Produit.fromMap).toList();
  }

  @override
  Future<void> ajouterProduit(Produit p) =>
      _db.from('produits').insert(p.toMap());

  @override
  Future<void> changerStock(String produitId, bool enStock) =>
      _db.from('produits').update({'en_stock': enStock}).eq('id', produitId);

  @override
  Future<void> supprimerProduit(String produitId) =>
      _db.from('produits').delete().eq('id', produitId);
}
