import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import 'acheteur/recherche_screen.dart';
import 'commercant/espace_commercant_screen.dart';

class ChoixProfilScreen extends StatelessWidget {
  const ChoixProfilScreen({super.key});

  Future<void> _choisir(BuildContext context, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cleRole, role);
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => role == 'acheteur'
            ? const RechercheScreen()
            : const EspaceCommercantScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(Icons.storefront, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                'ProxiMarket',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Trouvez qui vend ce que vous cherchez, près de chez vous.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const Spacer(),
              _CarteProfil(
                icone: Icons.search,
                titre: 'Je cherche un produit',
                sousTitre: 'Acheteur : trouver les commerçants proches',
                onTap: () => _choisir(context, 'acheteur'),
              ),
              const SizedBox(height: 12),
              _CarteProfil(
                icone: Icons.store_mall_directory_outlined,
                titre: 'Je vends des produits',
                sousTitre: 'Commerçant : inscrire ma boutique',
                onTap: () => _choisir(context, 'commercant'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _CarteProfil extends StatelessWidget {
  final IconData icone;
  final String titre;
  final String sousTitre;
  final VoidCallback onTap;

  const _CarteProfil({
    required this.icone,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Icon(icone, size: 32),
        title: Text(titre, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(sousTitre),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
