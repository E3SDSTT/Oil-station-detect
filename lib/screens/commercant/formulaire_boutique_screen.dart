import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../config.dart';
import '../../models/models.dart';
import '../../services/location_service.dart';
import '../../services/repository.dart';
import '../../widgets/selecteur_position.dart';

/// Création ou modification de la boutique du commerçant connecté.
class FormulaireBoutiqueScreen extends StatefulWidget {
  final Boutique? boutique;

  const FormulaireBoutiqueScreen({super.key, this.boutique});

  @override
  State<FormulaireBoutiqueScreen> createState() =>
      _FormulaireBoutiqueScreenState();
}

class _FormulaireBoutiqueScreenState extends State<FormulaireBoutiqueScreen> {
  final _repo = Repository.instance;
  final _form = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.boutique?.nom);
  late final _description =
      TextEditingController(text: widget.boutique?.description);
  late final _adresse = TextEditingController(text: widget.boutique?.adresse);
  late final _telephone = TextEditingController(
    text: widget.boutique?.telephone ??
        Repository.instance.telephoneConnecte,
  );
  late final _whatsapp = TextEditingController(text: widget.boutique?.whatsapp);
  late final _horaires = TextEditingController(text: widget.boutique?.horaires);

  late LatLng _position =
      widget.boutique?.position ?? AppConfig.positionParDefaut;
  late int? _categorieId = widget.boutique?.categorieId;
  List<Categorie> _categories = [];
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _repo.categories().then((c) {
      if (mounted) setState(() => _categories = c);
    });
    if (widget.boutique == null) {
      LocationService.positionActuelle().then((r) {
        if (mounted) setState(() => _position = r.position);
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_nom, _description, _adresse, _telephone, _whatsapp, _horaires]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _texte(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _enregistrer() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _enregistrement = true);
    try {
      final b = await _repo.enregistrerBoutique(Boutique(
        id: widget.boutique?.id,
        nom: _nom.text.trim(),
        description: _texte(_description),
        categorieId: _categorieId,
        adresse: _texte(_adresse),
        telephone: _telephone.text.trim(),
        whatsapp: _texte(_whatsapp),
        horaires: _texte(_horaires),
        ouvert: widget.boutique?.ouvert ?? true,
        lat: _position.latitude,
        lng: _position.longitude,
      ));
      if (mounted) Navigator.of(context).pop(b);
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

  @override
  Widget build(BuildContext context) {
    const espace = SizedBox(height: 12);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.boutique == null ? 'Ma boutique' : 'Modifier ma boutique'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nom,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nom de la boutique *',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Indiquez le nom de la boutique'
                  : null,
            ),
            espace,
            DropdownButtonFormField<int>(
              initialValue: _categorieId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Catégorie principale',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in _categories)
                  DropdownMenuItem(value: c.id, child: Text(c.nom)),
              ],
              onChanged: (v) => setState(() => _categorieId = v),
            ),
            espace,
            TextFormField(
              controller: _telephone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Téléphone *',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().length < 8)
                  ? 'Numéro de téléphone requis'
                  : null,
            ),
            espace,
            TextFormField(
              controller: _whatsapp,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Numéro WhatsApp (avec indicatif, ex. +228…)',
                border: OutlineInputBorder(),
              ),
            ),
            espace,
            TextFormField(
              controller: _adresse,
              decoration: const InputDecoration(
                labelText: 'Repère / adresse (ex. près du marché de Bè)',
                border: OutlineInputBorder(),
              ),
            ),
            espace,
            TextFormField(
              controller: _horaires,
              decoration: const InputDecoration(
                labelText: 'Horaires (ex. Lun–Sam 7h–19h)',
                border: OutlineInputBorder(),
              ),
            ),
            espace,
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Text('Emplacement de la boutique',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Touchez la carte pour placer l\'épingle sur votre boutique.'),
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
