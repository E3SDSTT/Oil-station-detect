import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/automobiliste/stations_screen.dart';
import 'screens/choix_profil_screen.dart';
import 'screens/gerant/espace_gerant_screen.dart';
import 'services/demo_repository.dart';
import 'services/repository.dart';

const cleRole = 'role';
const roleAutomobiliste = 'automobiliste';
const roleGerant = 'gerant';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.estConfigure) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseKey,
    );
    Repository.instance = SupabaseRepository();
  } else {
    // Sans clés Supabase (.env), l'appli tourne avec des données fictives.
    Repository.instance = DemoRepository();
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(StationsApp(roleInitial: prefs.getString(cleRole)));
}

class StationsApp extends StatelessWidget {
  final String? roleInitial;

  const StationsApp({super.key, this.roleInitial});

  @override
  Widget build(BuildContext context) {
    // Un rôle inconnu (ex. ancien « acheteur ») renvoie au choix du profil.
    final Widget accueil = switch (roleInitial) {
      roleAutomobiliste => const StationsScreen(),
      roleGerant => const EspaceGerantScreen(),
      _ => const ChoixProfilScreen(),
    };

    return MaterialApp(
      title: AppConfig.nomAppli,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B7A55)),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B7A55),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      builder: (context, child) => Repository.instance.estDemo
          ? Banner(
              message: 'DÉMO',
              // En bas à gauche : ne masque ni les menus ni le bouton +.
              location: BannerLocation.bottomStart,
              child: child!,
            )
          : child!,
      home: accueil,
    );
  }
}
