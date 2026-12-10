import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../config.dart';
import '../../models/models.dart';
import '../../services/location_service.dart';
import '../../services/repository.dart';
import '../../widgets/selecteur_position.dart';

/// Création ou modification de la station du gérant connecté.
class FormulaireStationScreen extends StatefulWidget {
  final Station? station;

  const FormulaireStationScreen({super.key, this.station});

  @override
  State<FormulaireStationScreen> createState() =>
      _FormulaireStationScreenState();
}

class _FormulaireStationScreenState extends State<FormulaireStationScreen> {
  final _repo = Repository.instance;
  final _form = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.station?.nom);
  late final _compagnie =
      TextEditingController(text: widget.station?.compagnie);
  late final _adresse = TextEditingController(text: widget.station?.adresse);
  late final _ville = TextEditingController(text: widget.station?.ville);
  late final _telephone = TextEditingController(
    text: widget.station?.telephone ?? Repository.instance.telephoneConnecte,
  );
  late final _whatsapp = TextEditingController(text: widget.station?.whatsapp);
  late final _horaires = TextEditingController(text: widget.station?.horaires);

  late LatLng _position =
      widget.station?.position ?? AppConfig.positionParDefaut;
  late String? _region = widget.station?.region;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    if (widget.station == null) {
      LocationService.positionActuelle().then((r) {
        if (mounted) setState(() => _position = r.position);
      });
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nom, _compagnie, _adresse, _ville, _telephone, _whatsapp, _horaires,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _texte(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _enregistrer() async {
    if (!_form.currentState!.validate()) return;
    if (!BornesTogo.contient(_position)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Placez l'épingle sur votre station, au Togo.")));
      return;
    }
    setState(() => _enregistrement = true);
    try {
      final s = await _repo.enregistrerStation(Station(
        id: widget.station?.id,
        nom: _nom.text.trim(),
        compagnie: _texte(_compagnie),
        adresse: _texte(_adresse),
        ville: _texte(_ville),
        region: _region!,
        telephone: _telephone.text.trim(),
        whatsapp: _texte(_whatsapp),
        horaires: _texte(_horaires),
        ouvert: widget.station?.ouvert ?? true,
        lat: _position.latitude,
        lng: _position.longitude,
      ));
      if (mounted) Navigator.of(context).pop(s);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("L'enregistrement a échoué. Réessayez.")),
        );
      }
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  InputDecoration _deco(String label) =>
      InputDecoration(labelText: label, border: const OutlineInputBorder());

  @override
  Widget build(BuildContext context) {
    const espace = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(
            widget.station == null ? 'Ma station' : 'Modifier ma station'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nom,
              textCapitalization: TextCapitalization.words,
              decoration: _deco('Nom de la station *'),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Indiquez le nom de la station'
                  : null,
            ),
            espace,
            TextFormField(
              controller: _compagnie,
              textCapitalization: TextCapitalization.words,
              decoration: _deco('Compagnie / enseigne'),
            ),
            espace,
            DropdownButtonFormField<String>(
              initialValue: _region,
              isExpanded: true,
              decoration: _deco('Région *'),
              items: [
                for (final r in regionsTogo)
                  DropdownMenuItem(value: r, child: Text(r)),
              ],
              validator: (v) => v == null ? 'Choisissez la région' : null,
              onChanged: (v) => setState(() => _region = v),
            ),
            espace,
            TextFormField(
              controller: _ville,
              textCapitalization: TextCapitalization.words,
              decoration: _deco('Ville / localité (ex. Kpalimé)'),
            ),
            espace,
            TextFormField(
              controller: _adresse,
              decoration: _deco('Repère / adresse (ex. carrefour du marché)'),
            ),
            espace,
            TextFormField(
              controller: _telephone,
              keyboardType: TextInputType.phone,
              decoration: _deco('Téléphone *'),
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'Numéro de téléphone requis'
                  : null,
            ),
            espace,
            TextFormField(
              controller: _whatsapp,
              keyboardType: TextInputType.phone,
              decoration: _deco('Numéro WhatsApp (avec indicatif, ex. +228…)'),
            ),
            espace,
            TextFormField(
              controller: _horaires,
              decoration: _deco('Horaires (ex. 24h/24, 6h–22h)'),
            ),
            const SizedBox(height: 20),
            Text('Emplacement de la station',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text("Touchez la carte pour placer l'épingle sur la station."),
            const SizedBox(height: 8),
            SelecteurPosition(
              position: _position,
              onChanged: (p) => setState(() => _position = p),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _enregistrement ? null : _enregistrer,
              child: _enregistrement
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
