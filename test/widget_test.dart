import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:proximarket/config.dart';
import 'package:proximarket/main.dart';
import 'package:proximarket/models/models.dart';
import 'package:proximarket/screens/automobiliste/fiche_station_screen.dart';
import 'package:proximarket/services/demo_repository.dart';
import 'package:proximarket/services/location_service.dart';
import 'package:proximarket/services/repository.dart';

void main() {
  late DemoRepository repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = DemoRepository();
    Repository.instance = repo;
    // Pas de GPS en test : position fixe (Lomé).
    LocationService.source =
        () async => const ResultatPosition(AppConfig.positionParDefaut);
  });

  testWidgets('premier lancement : choix du profil', (tester) async {
    await tester.pumpWidget(const StationsApp());
    expect(find.text('Je cherche du carburant'), findsOneWidget);
    expect(find.text('Je gère une station'), findsOneWidget);
  });

  testWidgets('un ancien rôle inconnu renvoie au choix du profil',
      (tester) async {
    await tester.pumpWidget(const StationsApp(roleInitial: 'acheteur'));
    expect(find.text('Je cherche du carburant'), findsOneWidget);
  });

  testWidgets('automobiliste : liste triée puis filtre carburant',
      (tester) async {
    await tester.pumpWidget(const StationsApp(roleInitial: roleAutomobiliste));
    await tester.pumpAndSettle();

    expect(find.text('Stations proches'), findsOneWidget);
    final titres = tester
        .widgetList<ListTile>(find.byType(ListTile))
        .map((t) => ((t.title as Row).children.first as Flexible).child)
        .cast<Text>()
        .map((t) => t.data)
        .toList();
    expect(titres.first, 'Station Démo Bè');
    expect(find.text('Station Démo Tokoin'), findsOneWidget);

    // Super : Tokoin (en rupture) disparaît, le prix s'affiche.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Super'));
    await tester.pumpAndSettle();
    expect(find.text('Station Démo Tokoin'), findsNothing);
    expect(find.text('Lomé · 700 FCFA/L'), findsOneWidget);

    // Pétrole + région Savanes : aucune station.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Pétrole'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Savanes').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Aucune station n\'indique de pétrole'),
        findsOneWidget);
  });

  testWidgets('fiche station : signalement d\'une rupture', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: FicheStationScreen(stationId: 's1', distanceM: 900),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Station Démo Bè'), findsWidgets);

    // Premier carburant de la liste : Super.
    final rupture = find.widgetWithText(OutlinedButton, 'Rupture');
    await tester.scrollUntilVisible(rupture.first, 200,
        scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(rupture.first);
    await tester.pumpAndSettle();
    await tester.tap(rupture.first);
    await tester.pumpAndSettle();

    expect(find.text('Signalement envoyé, merci.'), findsOneWidget);
    expect(find.textContaining('1 signalement(s) de rupture'), findsOneWidget);
    final etats = await repo.carburants('s1');
    expect(
        etats
            .firstWhere((e) => e.carburant == Carburant.superSansPlomb)
            .signalementsRupture,
        1);
  });

  testWidgets('gérant : connexion puis invitation à inscrire sa station',
      (tester) async {
    await tester.pumpWidget(const StationsApp(roleInitial: roleGerant));
    expect(find.text('Espace gérant de station'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '90000000');
    await tester.tap(find.text('Recevoir le code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), DemoRepository.codeDemo);
    await tester.tap(find.text('Valider'));
    await tester.pumpAndSettle();

    expect(repo.telephoneConnecte, '+22890000000');
    expect(find.text('Inscrire ma station'), findsOneWidget);
  });
}
