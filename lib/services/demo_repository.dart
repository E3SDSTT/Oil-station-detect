import 'dart:async';

import 'package:latlong2/latlong.dart';

import '../models/models.dart';
import 'repository.dart';

/// Mode démo : boutiques fictives autour de Lomé, gardées en mémoire.
/// Code SMS accepté : 123456. Rien n'est envoyé sur Internet (hors carte).
class DemoRepository extends Repository {
  static const codeDemo = '123456';
  static const _moi = 'demo-moi';

  final _session = StreamController<void>.broadcast();
  final _distance = const Distance();
  String? _telephone;
  int _compteur = 0;

  final _categories = const [
    Categorie(id: 1, nom: 'Alimentation'),
    Categorie(id: 2, nom: 'Boissons'),
    Categorie(id: 3, nom: 'Fruits et légumes'),
    Categorie(id: 5, nom: 'Vêtements et pagnes'),
    Categorie(id: 7, nom: 'Beauté et cosmétiques'),
    Categorie(id: 8, nom: 'Téléphones et accessoires'),
    Categorie(id: 11, nom: 'Pharmacie et santé'),
    Categorie(id: 14, nom: 'Gaz et charbon'),
  ];

  final Map<String, (String proprietaire, Boutique)> _boutiques = {
    for (final b in const [
      Boutique(
        id: 'b1',
        nom: 'Boutique Chez Afi',
        description: 'Alimentation générale, produits de première nécessité.',
        categorieId: 1,
        adresse: 'Bè, près du marché',
        telephone: '+22890112233',
        whatsapp: '+22890112233',
        horaires: 'Lun–Sam 6h–21h',
        verifie: true,
        lat: 6.1352,
        lng: 1.2311,
      ),
      Boutique(
        id: 'b2',
        nom: 'Pagnes Vlisco Mama Kossiwa',
        description: 'Wax, pagnes hollandais, tissus de fête.',
        categorieId: 5,
        adresse: 'Grand Marché d\'Adawlato',
        telephone: '+22891223344',
        whatsapp: '+22891223344',
        horaires: 'Lun–Sam 8h–18h',
        verifie: true,
        lat: 6.1288,
        lng: 1.2195,
      ),
      Boutique(
        id: 'b3',
        nom: 'Tokoin Phone Center',
        description: 'Téléphones, chargeurs, recharges T-Money et Flooz.',
        categorieId: 8,
        adresse: 'Tokoin, boulevard du 13 Janvier',
        telephone: '+22892334455',
        whatsapp: '+22892334455',
        horaires: 'Tous les jours 8h–20h',
        lat: 6.1495,
        lng: 1.2160,
      ),
      Boutique(
        id: 'b4',
        nom: 'Dépôt de gaz Kodjo',
        categorieId: 14,
        adresse: 'Nyékonakpoè',
        telephone: '+22893445566',
        horaires: 'Lun–Sam 7h–19h',
        ouvert: false,
        lat: 6.1330,
        lng: 1.2080,
      ),
      Boutique(
        id: 'b5',
        nom: 'Supérette Agoè',
        description: 'Riz, huile, boissons fraîches.',
        categorieId: 1,
        adresse: 'Agoè-Nyivé, carrefour',
        telephone: '+22890556677',
        whatsapp: '+22890556677',
        lat: 6.2190,
        lng: 1.2050,
      ),
      Boutique(
        id: 'b6',
        nom: 'Pharmacie du Boulevard',
        categorieId: 11,
        adresse: 'Boulevard circulaire',
        telephone: '+22822210000',
        horaires: '24h/24',
        verifie: true,
        lat: 6.1405,
        lng: 1.2265,
      ),
    ])
      b.id!: ('autre', b),
  };

  final List<Produit> _produits = [
    for (final (b, nom, prix) in const [
      ('b1', 'Riz parfumé 25 kg', 17500.0),
      ('b1', 'Huile Dinor 5 L', 8000.0),
      ('b1', 'Sucre en morceaux', 900.0),
      ('b1', 'Lait Bonnet Rouge', 650.0),
      ('b2', 'Pagne wax hollandais', 25000.0),
      ('b2', 'Pagne Woodin', 15000.0),
      ('b2', 'Tissu bazin', 12000.0),
      ('b3', 'Chargeur USB-C', 2500.0),
      ('b3', 'Écouteurs Bluetooth', 7500.0),
      ('b3', 'Recharge T-Money', null),
      ('b3', 'Smartphone Tecno Spark', 65000.0),
      ('b4', 'Bouteille de gaz 6 kg', 6500.0),
      ('b4', 'Charbon de bois (sac)', 4000.0),
      ('b5', 'Riz local Kovié 5 kg', 3500.0),
      ('b5', 'Coca-Cola 1,5 L', 800.0),
      ('b5', 'Eau minérale Voltic', 300.0),
      ('b6', 'Paracétamol', 500.0),
      ('b6', 'Moustiquaire imprégnée', 3000.0),
    ])
      Produit(id: 'p${b}_$nom', boutiqueId: b, nom: nom, prix: prix),
  ];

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

  // ---------------------------------------------------------------- Recherche

  static String _normaliser(String s) {
    const accents = {
      'à': 'a', 'â': 'a', 'ä': 'a', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'î': 'i', 'ï': 'i', 'ô': 'o', 'ö': 'o', 'ù': 'u', 'û': 'u', 'ü': 'u',
      'ç': 'c',
    };
    return s
        .toLowerCase()
        .split('')
        .map((c) => accents[c] ?? c)
        .join()
        .trim();
  }

  /// Approximation de la recherche SQL : sous-chaîne, pluriel simple ou
  /// nom de catégorie.
  bool _correspond(String terme, Produit p, Boutique b) {
    final nom = _normaliser(p.nom);
    final singulier =
        terme.endsWith('s') ? terme.substring(0, terme.length - 1) : terme;
    final categorie = _categories
        .where((c) => c.id == b.categorieId)
        .map((c) => _normaliser(c.nom))
        .firstOrNull;
    return nom.contains(terme) ||
        nom.contains(singulier) ||
        (categorie?.contains(singulier) ?? false);
  }

  @override
  Future<List<ResultatRecherche>> rechercher(
    String terme,
    LatLng position, {
    int rayonM = 5000,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final t = _normaliser(terme);
    final parBoutique = <String, ResultatRecherche>{};
    for (final p in _produits.where((p) => p.enStock)) {
      final b = _boutiques[p.boutiqueId]?.$2;
      if (b == null || !_correspond(t, p, b)) continue;
      final d = _distance.as(LengthUnit.Meter, position, b.position);
      if (d > rayonM) continue;
      parBoutique.putIfAbsent(
        b.id!,
        () => ResultatRecherche(
          boutiqueId: b.id!,
          boutiqueNom: b.nom,
          adresse: b.adresse,
          telephone: b.telephone,
          whatsapp: b.whatsapp,
          ouvert: b.ouvert,
          verifie: b.verifie,
          position: b.position,
          produitNom: p.nom,
          prix: p.prix,
          distanceM: d,
        ),
      );
    }
    return parBoutique.values.toList()
      ..sort((a, b) => a.distanceM.compareTo(b.distanceM));
  }

  // ---------------------------------------------------------------- Catalogue

  @override
  Future<List<Categorie>> categories() async => _categories;

  @override
  Future<Boutique?> boutique(String id) async => _boutiques[id]?.$2;

  @override
  Future<Boutique?> maBoutique() async => _boutiques.values
      .where((e) => e.$1 == _moi)
      .map((e) => e.$2)
      .firstOrNull;

  @override
  Future<Boutique> enregistrerBoutique(Boutique b) async {
    final id = b.id ?? 'ma-boutique-${++_compteur}';
    final enregistree = Boutique(
      id: id,
      nom: b.nom,
      description: b.description,
      categorieId: b.categorieId,
      adresse: b.adresse,
      telephone: b.telephone,
      whatsapp: b.whatsapp,
      horaires: b.horaires,
      ouvert: b.ouvert,
      lat: b.lat,
      lng: b.lng,
    );
    _boutiques[id] = (_moi, enregistree);
    return enregistree;
  }

  @override
  Future<List<Produit>> produits(String boutiqueId) async =>
      _produits.where((p) => p.boutiqueId == boutiqueId).toList()
        ..sort((a, b) => a.nom.compareTo(b.nom));

  @override
  Future<void> ajouterProduit(Produit p) async {
    _produits.add(Produit(
      id: 'p${++_compteur}',
      boutiqueId: p.boutiqueId,
      nom: p.nom,
      prix: p.prix,
    ));
  }

  @override
  Future<void> changerStock(String produitId, bool enStock) async {
    final i = _produits.indexWhere((p) => p.id == produitId);
    if (i < 0) return;
    final p = _produits[i];
    _produits[i] = Produit(
      id: p.id,
      boutiqueId: p.boutiqueId,
      nom: p.nom,
      prix: p.prix,
      enStock: enStock,
    );
  }

  @override
  Future<void> supprimerProduit(String produitId) async =>
      _produits.removeWhere((p) => p.id == produitId);
}
