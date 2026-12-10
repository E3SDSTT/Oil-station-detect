import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../config.dart';
import 'automobiliste/stations_screen.dart';
import 'gerant/espace_gerant_screen.dart';

class ChoixProfilScreen extends StatelessWidget {
  const ChoixProfilScreen({super.key});

  Future<void> _choisir(BuildContext context, String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(cleRole, role);
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => role == roleAutomobiliste
            ? const StationsScreen()
            : const EspaceGerantScreen(),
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
              Icon(Icons.local_gas_station, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                AppConfig.nomAppli,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Trouvez la station la plus proche qui a votre carburant, partout au Togo.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const Spacer(),
              _CarteProfil(
                icone: Icons.directions_car_outlined,
                titre: 'Je cherche du carburant',
                sousTitre: 'Automobiliste : stations proches et disponibilités',
                onTap: () => _choisir(context, roleAutomobiliste),
              ),
              const SizedBox(height: 12),
              _CarteProfil(
                icone: Icons.local_gas_station_outlined,
                titre: 'Je gère une station',
                sousTitre: 'Gérant : stocks et prix de ma station',
                onTap: () => _choisir(context, roleGerant),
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
