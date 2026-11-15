import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/repository.dart';
import '../../utils.dart';
import '../changer_profil.dart';
import 'connexion_screen.dart';
import 'formulaire_boutique_screen.dart';

/// Point d'entrée du commerçant : connexion, puis gestion de sa boutique.
class EspaceCommercantScreen extends StatelessWidget {
  const EspaceCommercantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = Repository.instance;
    return StreamBuilder<void>(
      stream: repo.changementsSession,
      builder: (context, _) {
        final connecte = repo.connecte;
        return Scaffold(
          appBar: AppBar(
            title: const Text('ProxiMarket – Commerçant'),
            actions: [
              PopupMenuButton<String>(
                onSelected: (choix) async {
                  if (choix == 'deconnexion') {
                    await repo.deconnexion();
                  } else if (context.mounted) {
                    await changerProfil(context);
                  }
                },
                itemBuilder: (_) => [
                  if (connecte)
                    const PopupMenuItem(
                        value: 'deconnexion', child: Text('Se déconnecter')),
                  const PopupMenuItem(
                      value: 'profil', child: Text('Changer de profil')),
                ],
              ),
            ],
          ),
          body: connecte
              ? _TableauDeBord(key: ValueKey(repo.telephoneConnecte))
              : const ConnexionScreen(),
        );
      },
    );
  }
}

class _TableauDeBord extends StatefulWidget {
  const _TableauDeBord({super.key});

  @override
  State<_TableauDeBord> createState() => _TableauDeBordState();
}

class _TableauDeBordState extends State<_TableauDeBord> {
  final _repo = Repository.instance;
  bool _chargement = true;
  Boutique? _boutique;
  List<Produit> _produits = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    try {
      final b = await _repo.maBoutique();
      final p = b == null ? <Produit>[] : await _repo.produits(b.id!);
      if (mounted) {
        setState(() {
          _boutique = b;
          _produits = p;
        });
      }
    } catch (_) {
      _signaler('Chargement impossible. Vérifiez votre connexion.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  void _signaler(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editerBoutique() async {
    final b = await Navigator.of(context).push<Boutique>(MaterialPageRoute(
      builder: (_) => FormulaireBoutiqueScreen(boutique: _boutique),
    ));
    if (b != null) _charger();
  }

  Future<void> _basculerOuvert(bool ouvert) async {
    final b = _boutique!;
    try {
      final maj = await _repo.enregistrerBoutique(Boutique(
        id: b.id,
        nom: b.nom,
        description: b.description,
        categorieId: b.categorieId,
        adresse: b.adresse,
        telephone: b.telephone,
        whatsapp: b.whatsapp,
        horaires: b.horaires,
        ouvert: ouvert,
        verifie: b.verifie,
        lat: b.lat,
        lng: b.lng,
      ));
      if (mounted) setState(() => _boutique = maj);
    } catch (_) {
      _signaler('Mise à jour impossible.');
    }
  }

  Future<void> _ajouterProduit() async {
    final produit = await showDialog<Produit>(
      context: context,
      builder: (_) => _DialogueProduit(boutiqueId: _boutique!.id!),
    );
    if (produit == null) return;
    try {
      await _repo.ajouterProduit(produit);
      _charger();
    } catch (_) {
      _signaler("Impossible d'ajouter le produit.");
    }
  }

  Future<void> _action(Future<void> Function() action) async {
    try {
      await action();
      _charger();
    } catch (_) {
      _signaler('Action impossible.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement && _boutique == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final b = _boutique;
    if (b == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add_business_outlined, size: 56),
              const SizedBox(height: 12),
              const Text(
                'Créez votre boutique pour apparaître dans les recherches '
                'des acheteurs proches de vous.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Créer ma boutique'),
                onPressed: _editerBoutique,
              ),
            ],
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Produit'),
        onPressed: _ajouterProduit,
      ),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(b.nom,
                              style: theme.textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                        ),
                        IconButton(
                          tooltip: 'Modifier',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: _editerBoutique,
                        ),
                      ],
                    ),
                    if (b.adresse != null) Text(b.adresse!),
                    Text(b.telephone),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(b.ouvert ? 'Ouvert maintenant' : 'Fermé'),
                      subtitle: const Text('Visible par les acheteurs'),
                      value: b.ouvert,
                      onChanged: _basculerOuvert,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Mes produits (${_produits.length})',
                  style: theme.textTheme.titleMedium),
            ),
            if (_produits.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Ajoutez les produits que vous vendez : ce sont eux que '
                  'les acheteurs recherchent.',
                ),
              ),
            for (final p in _produits)
              ListTile(
                title: Text(p.nom),
                subtitle: Text([
                  if (p.prix != null) formaterPrix(p.prix),
                  p.enStock ? 'En stock' : 'Rupture',
                ].join(' · ')),
                leading: Switch(
                  value: p.enStock,
                  onChanged: (v) => _action(() => _repo.changerStock(p.id!, v)),
                ),
                trailing: IconButton(
                  tooltip: 'Supprimer',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _action(() => _repo.supprimerProduit(p.id!)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DialogueProduit extends StatefulWidget {
  final String boutiqueId;

  const _DialogueProduit({required this.boutiqueId});

  @override
  State<_DialogueProduit> createState() => _DialogueProduitState();
}

class _DialogueProduitState extends State<_DialogueProduit> {
  final _nom = TextEditingController();
  final _prix = TextEditingController();

  @override
  void dispose() {
    _nom.dispose();
    _prix.dispose();
    super.dispose();
  }

  void _valider() {
    final nom = _nom.text.trim();
    if (nom.isEmpty) return;
    final prix = double.tryParse(
        _prix.text.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.'));
    Navigator.of(context)
        .pop(Produit(boutiqueId: widget.boutiqueId, nom: nom, prix: prix));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nouveau produit'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nom,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nom (ex. Riz parfumé 25 kg)'),
          ),
          TextField(
            controller: _prix,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Prix (facultatif)',
              suffixText: 'FCFA',
            ),
            onSubmitted: (_) => _valider(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _valider, child: const Text('Ajouter')),
      ],
    );
  }
}
