import 'package:flutter/material.dart';

import '../models/models.dart';

/// Pastille « Super ✓ » / « Gasoil ✗ », avec ⚠ si des automobilistes
/// contredisent le gérant.
class BadgeCarburant extends StatelessWidget {
  final EtatCarburant etat;

  const BadgeCarburant(this.etat, {super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fond = etat.disponible
        ? scheme.primaryContainer
        : scheme.errorContainer;
    final texte = etat.disponible
        ? scheme.onPrimaryContainer
        : scheme.onErrorContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${etat.carburant.libelle} ${etat.disponible ? '✓' : '✗'}',
            style: TextStyle(color: texte, fontSize: 12),
          ),
          if (etat.contredit) ...[
            const SizedBox(width: 2),
            Icon(Icons.warning_amber, size: 14, color: texte),
          ],
        ],
      ),
    );
  }
}
