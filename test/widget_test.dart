import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:proximarket/config.dart';
import 'package:proximarket/main.dart';
import 'package:proximarket/services/demo_repository.dart';
import 'package:proximarket/services/repository.dart';
import 'package:proximarket/utils.dart';

void main() {
  setUp(() => Repository.instance = DemoRepository());

  testWidgets('premier lancement : choix du profil', (tester) async {
    await tester.pumpWidget(const ProxiMarketApp());
    expect(find.text('Je cherche un produit'), findsOneWidget);
    expect(find.text('Je vends des produits'), findsOneWidget);
  });

  test('démo : recherche triée par distance, tolère pluriel et accents',
      () async {
    final repo = Repository.instance;
    final riz = await repo.rechercher('riz', AppConfig.positionParDefaut);
    expect(riz, isNotEmpty);
    for (var i = 1; i < riz.length; i++) {
      expect(riz[i].distanceM, greaterThanOrEqualTo(riz[i - 1].distanceM));
    }
    // Agoè est à ~10 km de Lomé centre : hors du rayon de 5 km.
    expect(riz.any((r) => r.boutiqueNom == 'Supérette Agoè'), isFalse);

    final pagnes = await repo.rechercher('PAGNES', AppConfig.positionParDefaut);
    expect(pagnes.single.boutiqueNom, 'Pagnes Vlisco Mama Kossiwa');

    final ecouteurs =
        await repo.rechercher('ecouteurs', const LatLng(6.1495, 1.2160));
    expect(ecouteurs.single.boutiqueNom, 'Tokoin Phone Center');
  });

  test('démo : connexion avec le code de démonstration', () async {
    final repo = Repository.instance;
    await expectLater(
        repo.verifierCodeSms('+22890000000', '000000'), throwsException);
    await repo.verifierCodeSms('+22890000000', DemoRepository.codeDemo);
    expect(repo.connecte, isTrue);
    expect(await repo.maBoutique(), isNull);
  });

  test('formatage des distances et des prix', () {
    expect(formaterDistance(350), '350 m');
    expect(formaterDistance(2450), '2,5 km');
    expect(formaterPrix(25000), '25 000 FCFA');
    expect(formaterPrix(null), '');
  });

  test('liens de contact', () {
    expect(nettoyerTelephone('+228 90 12-34 56'), '+22890123456');
    expect(lienWhatsApp('+228 90 12 34 56').toString(),
        'https://wa.me/22890123456');
    expect(lienAppel('90 12 34 56').toString(), 'tel:90123456');
  });
}
