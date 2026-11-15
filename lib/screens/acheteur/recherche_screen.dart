import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../models/models.dart';
import '../../services/location_service.dart';
import '../../services/repository.dart';
import '../../utils.dart';
import '../../widgets/fond_carte.dart';
import '../changer_profil.dart';
import 'fiche_boutique_screen.dart';

class RechercheScreen extends StatefulWidget {
  const RechercheScreen({super.key});

  @override
  State<RechercheScreen> createState() => _RechercheScreenState();
}

class _RechercheScreenState extends State<RechercheScreen> {
  static const _rayonsKm = [1, 5, 10, 25];

  final _repo = Repository.instance;
  final _champ = TextEditingController();

  LatLng? _position;
  int _rayonKm = 5;
  bool _vueCarte = false;
  bool _chargement = false;
  String? _erreur;
  List<ResultatRecherche>? _resultats;

  @override
  void initState() {
    super.initState();
    _localiser();
  }

  @override
  void dispose() {
    _champ.dispose();
    super.dispose();
  }

  Future<void> _localiser() async {
    final r = await LocationService.positionActuelle();
    if (!mounted) return;
    setState(() => _position = r.position);
    if (r.avertissement != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(r.avertissement!)));
    }
  }

  Future<void> _rechercher() async {
    final terme = _champ.text.trim();
    if (terme.length < 2 || _position == null) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final r =
          await _repo.rechercher(terme, _position!, rayonM: _rayonKm * 1000);
      if (mounted) setState(() => _resultats = r);
    } catch (e) {
      if (mounted) {
        setState(() => _erreur = 'La recherche a échoué. Vérifiez votre connexion.');
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  void _ouvrirFiche(ResultatRecherche r) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => FicheBoutiqueScreen(
        boutiqueId: r.boutiqueId,
        distanceM: r.distanceM,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Que cherchez-vous ?'),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _champ,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _rechercher(),
              decoration: InputDecoration(
                hintText: 'Ex. riz, pagne, recharge, gaz…',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _rechercher,
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                for (final km in _rayonsKm)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('$km km'),
                      selected: _rayonKm == km,
                      onSelected: (_) {
                        setState(() => _rayonKm = km);
                        if (_resultats != null) _rechercher();
                      },
                    ),
                  ),
              ],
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
      return const _Message(
        icone: Icons.travel_explore,
        texte: 'Tapez le nom d\'un produit pour voir les commerçants proches.',
      );
    }
    if (resultats.isEmpty) {
      return _Message(
        icone: Icons.search_off,
        texte: 'Aucun commerçant trouvé dans un rayon de $_rayonKm km.\n'
            'Essayez un rayon plus large ou un autre mot.',
      );
    }
    return _vueCarte ? _carte(resultats) : _liste(resultats);
  }

  Widget _liste(List<ResultatRecherche> resultats) {
    return ListView.separated(
      itemCount: resultats.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final r = resultats[i];
        final prix = formaterPrix(r.prix);
        return ListTile(
          leading: CircleAvatar(
            child: Icon(r.ouvert ? Icons.storefront : Icons.store_outlined),
          ),
          title: Row(
            children: [
              Flexible(child: Text(r.boutiqueNom, overflow: TextOverflow.ellipsis)),
              if (r.verifie) ...[
                const SizedBox(width: 4),
                const Icon(Icons.verified, size: 16, color: Colors.blue),
              ],
            ],
          ),
          subtitle: Text(
            [r.produitNom, if (prix.isNotEmpty) prix, if (!r.ouvert) 'Fermé']
                .join(' · '),
          ),
          trailing: Text(
            formaterDistance(r.distanceM),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          onTap: () => _ouvrirFiche(r),
        );
      },
    );
  }

  Widget _carte(List<ResultatRecherche> resultats) {
    final scheme = Theme.of(context).colorScheme;
    return FlutterMap(
      options: MapOptions(initialCenter: _position!, initialZoom: 14),
      children: [
        fondCarte(),
        MarkerLayer(markers: [
          Marker(
            point: _position!,
            child: Icon(Icons.my_location, color: scheme.primary),
          ),
          for (final r in resultats)
            Marker(
              point: r.position,
              width: 44,
              height: 44,
              child: GestureDetector(
                onTap: () => _ouvrirFiche(r),
                child: Icon(Icons.location_on, size: 44, color: scheme.error),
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
