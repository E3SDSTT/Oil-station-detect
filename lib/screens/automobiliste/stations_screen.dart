import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../config.dart';
import '../../models/models.dart';
import '../../services/location_service.dart';
import '../../services/repository.dart';
import '../../utils.dart';
import '../../widgets/badge_carburant.dart';
import '../../widgets/fond_carte.dart';
import '../changer_profil.dart';
import 'fiche_station_screen.dart';

/// Écran principal de l'automobiliste : stations les plus proches, partout
/// au Togo, filtrables par carburant disponible et par région.
class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key});

  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  final _repo = Repository.instance;

  LatLng? _position;
  Carburant? _carburant;
  String? _region;
  bool _vueCarte = false;
  bool _chargement = false;
  String? _erreur;
  List<ResultatStation>? _resultats;

  @override
  void initState() {
    super.initState();
    _localiser();
  }

  Future<void> _localiser() async {
    final r = await LocationService.positionActuelle();
    if (!mounted) return;
    setState(() => _position = r.position);
    if (r.avertissement != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(r.avertissement!)));
    }
    await _charger();
  }

  Future<void> _charger() async {
    final position = _position;
    if (position == null) return;
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final r = await _repo.stationsProches(
        position,
        carburant: _carburant,
        region: _region,
      );
      if (mounted) setState(() => _resultats = r);
    } catch (_) {
      if (mounted) {
        setState(() =>
            _erreur = 'Chargement impossible. Vérifiez votre connexion.');
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _ouvrirFiche(ResultatStation r) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => FicheStationScreen(
        stationId: r.station.id!,
        distanceM: r.distanceM,
      ),
    ));
    // L'automobiliste a pu signaler une rupture : on rafraîchit.
    _charger();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stations proches'),
        actions: [
          IconButton(
            tooltip: _vueCarte ? 'Vue liste' : 'Vue carte',
            icon: Icon(_vueCarte ? Icons.list : Icons.map_outlined),
            onPressed: () => setState(() => _vueCarte = !_vueCarte),
          ),
          PopupMenuButton<String>(
            onSelected: (_) => changerProfil(context),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'profil', child: Text('Changer de profil')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                for (final c in <Carburant?>[null, ...Carburant.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c?.libelle ?? 'Toutes'),
                      selected: _carburant == c,
                      onSelected: (_) {
                        setState(() => _carburant = c);
                        _charger();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: DropdownButtonFormField<String?>(
              initialValue: _region,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Région',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                    value: null, child: Text('Tout le Togo (les plus proches)')),
                for (final r in regionsTogo)
                  DropdownMenuItem(value: r, child: Text(r)),
              ],
              onChanged: (r) {
                setState(() => _region = r);
                _charger();
              },
            ),
          ),
          if (_chargement) const LinearProgressIndicator(),
          Expanded(child: _corps()),
        ],
      ),
    );
  }

  Widget _corps() {
    if (_position == null) {
      return const Center(child: Text('Localisation en cours…'));
    }
    if (_erreur != null) {
      return _Message(icone: Icons.wifi_off, texte: _erreur!);
    }
    final resultats = _resultats;
    if (resultats == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (resultats.isEmpty) {
      return _Message(
        icone: Icons.local_gas_station_outlined,
        texte: _carburant == null
            ? 'Aucune station trouvée.'
            : 'Aucune station n\'indique de ${_carburant!.libelle.toLowerCase()} '
                'disponible${_region == null ? '' : ' dans la région $_region'}.',
      );
    }
    return _vueCarte ? _carte(resultats) : _liste(resultats);
  }

  Widget _liste(List<ResultatStation> resultats) {
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView.separated(
        itemCount: resultats.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final r = resultats[i];
          final s = r.station;
          final choisi = _carburant == null ? null : r.etat(_carburant!);
          final lieu = [
            if (s.ville != null) s.ville!,
            if (choisi?.prix != null)
              '${formaterPrix(choisi!.prix)}/${choisi.carburant.unite}',
            if (!s.ouvert) 'Fermée',
          ].join(' · ');
          return ListTile(
            leading: CircleAvatar(
              child: Icon(s.ouvert
                  ? Icons.local_gas_station
                  : Icons.local_gas_station_outlined),
            ),
            title: Row(
              children: [
                Flexible(child: Text(s.nom, overflow: TextOverflow.ellipsis)),
                if (s.verifie) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.verified, size: 16, color: Colors.blue),
                ],
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (lieu.isNotEmpty) Text(lieu),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [for (final e in r.carburants) BadgeCarburant(e)],
                ),
              ],
            ),
            isThreeLine: true,
            trailing: Text(
              formaterDistance(r.distanceM),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            onTap: () => _ouvrirFiche(r),
          );
        },
      ),
    );
  }

  Widget _carte(List<ResultatStation> resultats) {
    final scheme = Theme.of(context).colorScheme;
    return FlutterMap(
      options: MapOptions(initialCenter: _position!, initialZoom: 12),
      children: [
        fondCarte(),
        MarkerLayer(markers: [
          Marker(
            point: _position!,
            child: Icon(Icons.my_location, color: scheme.primary),
          ),
          for (final r in resultats)
            Marker(
              point: r.station.position,
              width: 44,
              height: 44,
              child: GestureDetector(
                onTap: () => _ouvrirFiche(r),
                child: Icon(Icons.local_gas_station,
                    size: 36,
                    color: r.station.ouvert ? scheme.error : scheme.outline),
              ),
            ),
        ]),
        attributionOsm,
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icone;
  final String texte;

  const _Message({required this.icone, required this.texte});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(texte, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
