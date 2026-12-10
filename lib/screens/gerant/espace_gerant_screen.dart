import 'package:flutter/material.dart';

import '../../config.dart';
import '../../models/models.dart';
import '../../services/repository.dart';
import '../../utils.dart';
import '../changer_profil.dart';
import 'connexion_screen.dart';
import 'formulaire_station_screen.dart';

/// Point d'entrée du gérant : connexion, puis gestion de sa station.
class EspaceGerantScreen extends StatelessWidget {
  const EspaceGerantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = Repository.instance;
    return StreamBuilder<void>(
      stream: repo.changementsSession,
      builder: (context, _) {
        final connecte = repo.connecte;
        return Scaffold(
          appBar: AppBar(
            title: const Text('${AppConfig.nomAppli} – Gérant'),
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
  Station? _station;
  Map<Carburant, EtatCarburant> _etats = {};

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _chargement = true);
    try {
      final s = await _repo.maStation();
      final e = s == null ? <EtatCarburant>[] : await _repo.carburants(s.id!);
      if (mounted) {
        setState(() {
          _station = s;
          _etats = {for (final x in e) x.carburant: x};
        });
      }
    } catch (_) {
      _message('Chargement impossible. Vérifiez votre connexion.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  Future<void> _editerStation() async {
    final s = await Navigator.of(context).push<Station>(MaterialPageRoute(
      builder: (_) => FormulaireStationScreen(station: _station),
    ));
    if (s != null) _charger();
  }

  Future<void> _basculerOuvert(bool ouvert) async {
    try {
      final maj =
          await _repo.enregistrerStation(_station!.copyWith(ouvert: ouvert));
      if (mounted) setState(() => _station = maj);
    } catch (_) {
      _message('Mise à jour impossible.');
    }
  }

  Future<void> _action(Future<void> Function() action) async {
    try {
      await action();
      _charger();
    } catch (_) {
      _message('Action impossible.');
    }
  }

  Future<void> _editerCarburant(Carburant c) async {
    final etat = _etats[c];
    final choix = await showDialog<_ChoixCarburant>(
      context: context,
      builder: (_) => _DialogueCarburant(carburant: c, etat: etat),
    );
    if (choix == null) return;
    final id = _station!.id!;
    await _action(() => choix.retirer
        ? _repo.retirerCarburant(id, c)
        : _repo.majCarburant(id, c,
            disponible: choix.disponible, prix: choix.prix));
  }

  @override
  Widget build(BuildContext context) {
    if (_chargement && _station == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final s = _station;
    if (s == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.local_gas_station_outlined, size: 56),
              const SizedBox(height: 12),
              const Text(
                'Inscrivez votre station pour apparaître auprès des '
                'automobilistes de tout le Togo.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Inscrire ma station'),
                onPressed: _editerStation,
              ),
            ],
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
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
                        child: Text(s.nom,
                            style: theme.textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold)),
                      ),
                      IconButton(
                        tooltip: 'Modifier',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: _editerStation,
                      ),
                    ],
                  ),
                  Text([
                    if (s.ville != null) s.ville!,
                    'Région ${s.region}',
                  ].join(' · ')),
                  Text(s.telephone),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.ouvert ? 'Ouverte maintenant' : 'Fermée'),
                    subtitle: const Text('Visible par les automobilistes'),
                    value: s.ouvert,
                    onChanged: _basculerOuvert,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('Mes carburants', style: theme.textTheme.titleMedium),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              'Mettez à jour dès qu\'un carburant arrive ou manque : '
              'les signalements des automobilistes repartent alors de zéro.',
            ),
          ),
          for (final c in Carburant.values) _ligne(c),
        ],
      ),
    );
  }

  Widget _ligne(Carburant c) {
    final e = _etats[c];
    if (e == null) {
      return ListTile(
        title: Text(c.libelle),
        subtitle: const Text('Non proposé'),
        trailing: const Icon(Icons.add_circle_outline),
        onTap: () => _editerCarburant(c),
      );
    }
    final details = [
      if (e.prix != null) '${formaterPrix(e.prix)}/${c.unite}',
      e.disponible ? 'Disponible' : 'Rupture',
      if (e.majLe != null) 'maj ${formaterIlYa(e.majLe!)}',
      if (e.signalementsRupture > 0) '⚠ ${e.signalementsRupture} rupture(s) signalée(s)',
    ].join(' · ');
    return ListTile(
      title: Text(c.libelle),
      subtitle: Text(details),
      leading: Switch(
        value: e.disponible,
        onChanged: (v) => _action(() => _repo.majCarburant(
            _station!.id!, c,
            disponible: v, prix: e.prix)),
      ),
      trailing: const Icon(Icons.edit_outlined),
      onTap: () => _editerCarburant(c),
    );
  }
}

class _ChoixCarburant {
  final bool disponible;
  final double? prix;
  final bool retirer;

  const _ChoixCarburant(this.disponible, this.prix, {this.retirer = false});
}

class _DialogueCarburant extends StatefulWidget {
  final Carburant carburant;
  final EtatCarburant? etat;

  const _DialogueCarburant({required this.carburant, this.etat});

  @override
  State<_DialogueCarburant> createState() => _DialogueCarburantState();
}

class _DialogueCarburantState extends State<_DialogueCarburant> {
  late final _prix = TextEditingController(
    text: widget.etat?.prix?.round().toString() ?? '',
  );
  late bool _disponible = widget.etat?.disponible ?? true;

  @override
  void dispose() {
    _prix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.carburant;
    return AlertDialog(
      title: Text(c.libelle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_disponible ? 'Disponible' : 'Rupture'),
            value: _disponible,
            onChanged: (v) => setState(() => _disponible = v),
          ),
          TextField(
            controller: _prix,
            autofocus: widget.etat == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Prix (facultatif)',
              suffixText: 'FCFA/${c.unite}',
            ),
          ),
        ],
      ),
      actions: [
        if (widget.etat != null)
          TextButton(
            onPressed: () => Navigator.of(context)
                .pop(const _ChoixCarburant(false, null, retirer: true)),
            child: const Text('Ne plus proposer'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context)
              .pop(_ChoixCarburant(_disponible, lirePrix(_prix.text))),
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}
