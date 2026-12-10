import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../config.dart';
import '../../models/models.dart';
import '../../services/repository.dart';
import '../../utils.dart';
import '../../widgets/fond_carte.dart';

class FicheStationScreen extends StatefulWidget {
  final String stationId;
  final double? distanceM;

  const FicheStationScreen({
    super.key,
    required this.stationId,
    this.distanceM,
  });

  @override
  State<FicheStationScreen> createState() => _FicheStationScreenState();
}

class _FicheStationScreenState extends State<FicheStationScreen> {
  final _repo = Repository.instance;
  late Future<(Station?, List<EtatCarburant>)> _donnees = _charger();

  /// Un seul signalement par carburant et par visite de la fiche.
  final _dejaSignales = <Carburant>{};

  Future<(Station?, List<EtatCarburant>)> _charger() async {
    final r = await Future.wait([
      _repo.station(widget.stationId),
      _repo.carburants(widget.stationId),
    ]);
    return (r[0] as Station?, r[1] as List<EtatCarburant>);
  }

  Future<void> _signaler(Carburant c, bool disponible) async {
    setState(() => _dejaSignales.add(c));
    try {
      await _repo.signaler(widget.stationId, c, disponible: disponible);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Merci ! Votre signalement aide les autres.')));
      setState(() {
        _donnees = _charger();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _dejaSignales.remove(c));
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Le signalement n'a pas pu être envoyé.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _donnees,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done && !snap.hasData) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final station = snap.data?.$1;
        if (snap.hasError || station == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Station introuvable.')),
          );
        }
        return _contenu(context, station, snap.data!.$2);
      },
    );
  }

  Widget _contenu(BuildContext context, Station s, List<EtatCarburant> etats) {
    final theme = Theme.of(context);
    final whatsapp = s.whatsapp?.isNotEmpty == true ? s.whatsapp! : null;
    final infos = [
      if (widget.distanceM != null) 'À ${formaterDistance(widget.distanceM!)}',
      s.ouvert ? 'Ouverte' : 'Fermée',
      if (s.horaires?.isNotEmpty == true) s.horaires!,
    ].join(' · ');
    final lieu = [
      if (s.adresse?.isNotEmpty == true) s.adresse!,
      if (s.ville?.isNotEmpty == true) s.ville!,
      'Région ${s.region}',
    ].join(', ');

    return Scaffold(
      appBar: AppBar(title: Text(s.nom)),
      body: ListView(
        children: [
          SizedBox(
            height: 180,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: s.position,
                initialZoom: 16,
                interactionOptions:
                    const InteractionOptions(flags: InteractiveFlag.none),
              ),
              children: [
                fondCarte(),
                MarkerLayer(markers: [
                  Marker(
                    point: s.position,
                    width: 44,
                    height: 44,
                    child: Icon(Icons.local_gas_station,
                        size: 40, color: theme.colorScheme.error),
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
                      child: Text(s.nom,
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold)),
                    ),
                    if (s.verifie) ...[
                      const SizedBox(width: 6),
                      const Tooltip(
                        message: 'Station vérifiée',
                        child: Icon(Icons.verified, color: Colors.blue),
                      ),
                    ],
                  ],
                ),
                if (s.compagnie?.isNotEmpty == true) Text(s.compagnie!),
                const SizedBox(height: 4),
                Text(infos, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(lieu, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.directions),
                      label: const Text('Itinéraire'),
                      onPressed: () =>
                          ouvrirLien(context, lienItineraire(s.position)),
                    ),
                    FilledButton.tonalIcon(
                      icon: const Icon(Icons.call),
                      label: const Text('Appeler'),
                      onPressed: () =>
                          ouvrirLien(context, lienAppel(s.telephone)),
                    ),
                    if (whatsapp != null)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.chat),
                        label: const Text('WhatsApp'),
                        onPressed: () => ouvrirLien(
                          context,
                          lienWhatsApp(
                            whatsapp,
                            message: 'Bonjour, je vous ai trouvé sur '
                                '${AppConfig.nomAppli}.',
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Carburants', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Selon le gérant. Vous êtes sur place ? Signalez ce que vous '
                  'constatez.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (etats.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('Aucun carburant renseigné par la station.'),
            ),
          for (final e in etats) _ligneCarburant(context, e),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _ligneCarburant(BuildContext context, EtatCarburant e) {
    final scheme = Theme.of(context).colorScheme;
    final details = [
      e.disponible ? 'Disponible' : 'Rupture',
      if (e.prix != null) '${formaterPrix(e.prix)}/${e.carburant.unite}',
      if (e.majLe != null) 'maj ${formaterIlYa(e.majLe!)}',
    ].join(' · ');
    final signalements = [
      if (e.signalementsRupture > 0)
        '${e.signalementsRupture} signalement(s) de rupture',
      if (e.signalementsDispo > 0)
        '${e.signalementsDispo} confirmation(s) de disponibilité',
    ].join(', ');
    final dejaSignale = _dejaSignales.contains(e.carburant);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    e.disponible ? Icons.check_circle : Icons.cancel,
                    color: e.disponible ? scheme.primary : scheme.error,
                  ),
                  const SizedBox(width: 8),
                  Text(e.carburant.libelle,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 4),
              Text(details),
              if (signalements.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (e.contredit)
                      Icon(Icons.warning_amber, size: 16, color: scheme.error),
                    if (e.contredit) const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Automobilistes (dernières '
                        '${AppConfig.dureeSignalement.inHours} h) : $signalements',
                        style: TextStyle(
                            color: e.contredit ? scheme.error : null,
                            fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              if (dejaSignale)
                const Text('Signalement envoyé, merci.')
              else
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () => _signaler(e.carburant, true),
                      child: const Text('Il y en a'),
                    ),
                    OutlinedButton(
                      onPressed: () => _signaler(e.carburant, false),
                      child: const Text('Rupture'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
