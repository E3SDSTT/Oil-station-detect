import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import 'choix_profil_screen.dart';

/// Oublie le profil choisi et revient à l'écran de choix.
Future<void> changerProfil(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(cleRole);
  if (!context.mounted) return;
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const ChoixProfilScreen()),
    (_) => false,
  );
}
