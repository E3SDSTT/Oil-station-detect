import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config.dart';
import '../../main.dart';
import '../../services/demo_repository.dart';
import '../../services/repository.dart';
import '../../utils.dart';

/// Connexion du gérant de station par numéro de téléphone + code reçu par SMS.
class ConnexionScreen extends StatefulWidget {
  const ConnexionScreen({super.key});

  @override
  State<ConnexionScreen> createState() => _ConnexionScreenState();
}

class _ConnexionScreenState extends State<ConnexionScreen> {
  final _repo = Repository.instance;
  final _tel = TextEditingController();
  final _code = TextEditingController();

  String? _telEnvoye;
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _tel.dispose();
    _code.dispose();
    super.dispose();
  }

  String _numeroComplet() {
    final t = nettoyerTelephone(_tel.text);
    return t.startsWith('+') ? t : '${AppConfig.indicatifPays}$t';
  }

  Future<void> _executer(Future<void> Function() action) async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await action();
    } on AuthException catch (e) {
      if (mounted) setState(() => _erreur = e.message);
    } catch (e) {
      if (mounted) {
        setState(() => _erreur = _repo.estDemo
            ? e.toString().replaceFirst('Exception: ', '')
            : 'Une erreur est survenue. Réessayez.');
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _envoyer() async {
    final numero = _numeroComplet();
    if (numero.length < 10) {
      setState(() => _erreur = 'Numéro de téléphone invalide.');
      return;
    }
    await _executer(() async {
      await _repo.envoyerCodeSms(numero);
      if (mounted) setState(() => _telEnvoye = numero);
    });
  }

  Future<void> _verifier() async {
    final code = _code.text.trim();
    if (code.length < 4) return;
    // L'écran parent écoute la session et passe à la suite automatiquement.
    await _executer(() async {
      await _repo.verifierCodeSms(_telEnvoye!, code);
      await _repo.enregistrerProfil(role: roleGerant, telephone: _telEnvoye);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final etapeCode = _telEnvoye != null;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Espace gérant de station',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(etapeCode
            ? 'Entrez le code reçu par SMS au $_telEnvoye.'
            : 'Connectez-vous avec votre numéro de téléphone. '
                'Vous recevrez un code par SMS.'),
        if (_repo.estDemo) ...[
          const SizedBox(height: 8),
          Text(
            etapeCode
                ? 'Mode démo : le code est ${DemoRepository.codeDemo}.'
                : 'Mode démo : aucun SMS n\'est envoyé, tapez n\'importe quel numéro.',
            style: TextStyle(color: theme.colorScheme.primary),
          ),
        ],
        const SizedBox(height: 24),
        if (!etapeCode)
          TextField(
            controller: _tel,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            decoration: const InputDecoration(
              labelText: 'Numéro de téléphone',
              prefixText: '${AppConfig.indicatifPays} ',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _envoyer(),
          )
        else
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Code SMS',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _verifier(),
          ),
        if (_erreur != null) ...[
          const SizedBox(height: 8),
          Text(_erreur!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _chargement ? null : (etapeCode ? _verifier : _envoyer),
          child: _chargement
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(etapeCode ? 'Valider' : 'Recevoir le code'),
        ),
        if (etapeCode)
          TextButton(
            onPressed: _chargement
                ? null
                : () => setState(() {
                      _telEnvoye = null;
                      _code.clear();
                    }),
            child: const Text('Changer de numéro'),
          ),
      ],
    );
  }
}
