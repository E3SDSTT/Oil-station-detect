import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'screens/acheteur/recherche_screen.dart';
import 'screens/choix_profil_screen.dart';
import 'screens/commercant/espace_commercant_screen.dart';
import 'services/demo_repository.dart';
import 'services/repository.dart';

const cleRole = 'role';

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
  runApp(ProxiMarketApp(roleInitial: prefs.getString(cleRole)));
}

class ProxiMarketApp extends StatelessWidget {
  final String? roleInitial;

  const ProxiMarketApp({super.key, this.roleInitial});

  @override
  Widget build(BuildContext context) {
    final Widget accueil;
    if (roleInitial == 'acheteur') {
      accueil = const RechercheScreen();
    } else if (roleInitial == 'commercant') {
      accueil = const EspaceCommercantScreen();
    } else {
      accueil = const ChoixProfilScreen();
    }

    return MaterialApp(
      title: 'ProxiMarket',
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
