import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../models/models.dart';
import '../../services/repository.dart';
import '../../utils.dart';
import '../../widgets/fond_carte.dart';

class FicheBoutiqueScreen extends StatefulWidget {
  final String boutiqueId;
  final double? distanceM;

  const FicheBoutiqueScreen({
    super.key,
    required this.boutiqueId,
    this.distanceM,
  });

  @override
  State<FicheBoutiqueScreen> createState() => _FicheBoutiqueScreenState();
}

class _FicheBoutiqueScreenState extends State<FicheBoutiqueScreen> {
  final _repo = Repository.instance;
  late final Future<(Boutique?, List<Produit>)> _donnees = _charger();

  Future<(Boutique?, List<Produit>)> _charger() async {
    final resultats = await Future.wait([
      _repo.boutique(widget.boutiqueId),
      _repo.produits(widget.boutiqueId),
    ]);
    return (resultats[0] as Boutique?, resultats[1] as List<Produit>);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _donnees,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final boutique = snap.data?.$1;
        if (snap.hasError || boutique == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Boutique introuvable.')),
          );
        }
        return _contenu(context, boutique, snap.data!.$2);
      },
    );
  }

  Widget _contenu(BuildContext context, Boutique b, List<Produit> produits) {
    final theme = Theme.of(context);
    final whatsapp = b.whatsapp?.isNotEmpty == true ? b.whatsapp! : null;
    final infos = [
      if (widget.distanceM != null) 'À ${formaterDistance(widget.distanceM!)}',
      b.ouvert ? 'Ouvert' : 'Fermé',
      if (b.horaires?.isNotEmpty == true) b.horaires!,
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(title: Text(b.nom)),
      body: ListView(
        children: [
          SizedBox(
            height: 180,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: b.position,
                initialZoom: 16,
                interactionOptions:
                    const InteractionOptions(flags: InteractiveFlag.none),
              ),
              children: [
                fondCarte(),
                MarkerLayer(markers: [
                  Marker(
                    point: b.position,
                    width: 44,
                    height: 44,
                    child: Icon(Icons.location_on,
                        size: 44, color: theme.colorScheme.error),
                  ),
                ]),
                attributionOsm,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(b.nom,
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold)),
                    ),
                    if (b.verifie) ...[
                      const SizedBox(width: 6),
                      const Tooltip(
                        message: 'Commerçant vérifié',
                        child: Icon(Icons.verified, color: Colors.blue),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(infos, style: theme.textTheme.bodyMedium),
                if (b.adresse?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(b.adresse!, style: theme.textTheme.bodyMedium),
                ],
                if (b.description?.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  Text(b.description!),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.call),
                      label: const Text('Appeler'),
                      onPressed: () => ouvrirLien(context, lienAppel(b.telephone)),
                    ),
                    if (whatsapp != null)
                      FilledButton.tonalIcon(
                        icon: const Icon(Icons.chat),
                        label: const Text('WhatsApp'),
                        onPressed: () => ouvrirLien(
                          context,
                          lienWhatsApp(
                            whatsapp,
                            message:
                                'Bonjour, je vous ai trouvé sur ProxiMarket.',
                          ),
                        ),
                      ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.directions),
                      label: const Text('Itinéraire'),
                      onPressed: () =>
                          ouvrirLien(context, lienItineraire(b.position)),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Produits', style: theme.textTheme.titleMedium),
              ],
            ),
          ),
          if (produits.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('Aucun produit renseigné.'),
            ),
          for (final p in produits)
            ListTile(
              title: Text(p.nom),
              subtitle: p.enStock ? null : const Text('Rupture de stock'),
              trailing: Text(formaterPrix(p.prix)),
              enabled: p.enStock,
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
