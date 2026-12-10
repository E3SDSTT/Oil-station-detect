import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:proximarket/config.dart';
import 'package:proximarket/models/models.dart';
import 'package:proximarket/services/demo_repository.dart';

void main() {
  late DateTime horloge;
  late DemoRepository repo;
  const lome = AppConfig.positionParDefaut;
  const dapaong = LatLng(10.8623, 0.2076);

  setUp(() {
    horloge = DateTime(2026, 12, 10, 12);
    repo = DemoRepository(horloge: () => horloge);
  });

  Future<void> connecterGerant() =>
      repo.verifierCodeSms('+22890000000', DemoRepository.codeDemo);

  Station nouvelleStation({double lat = 9.0, double lng = 1.1}) => Station(
        nom: 'Ma station',
        region: 'Centrale',
        telephone: '+22890000000',
        lat: lat,
        lng: lng,
      );

  group('recherche des stations proches', () {
    test('triées par distance, sans limite de rayon (tout le Togo)', () async {
      final r = await repo.stationsProches(lome);
      expect(r, hasLength(9));
      for (var i = 1; i < r.length; i++) {
        expect(r[i].distanceM, greaterThanOrEqualTo(r[i - 1].distanceM));
      }
      expect(r.first.station.ville, 'Lomé');
      // Dapaong (Savanes) est à plus de 500 km de Lomé, et pourtant trouvée.
      expect(r.last.station.ville, 'Dapaong');
      expect(r.last.distanceM, greaterThan(500000));
    });

    test('depuis le nord, la plus proche est au nord', () async {
      final r = await repo.stationsProches(dapaong);
      expect(r.first.station.ville, 'Dapaong');
      expect(r.first.distanceM, lessThan(100));
    });

    test('nombre maximum de résultats', () async {
      expect(await repo.stationsProches(lome, max: 3), hasLength(3));
      expect(await repo.stationsProches(lome, max: 0), hasLength(1));
    });

    test('filtre carburant : seulement si le gérant l\'indique disponible',
        () async {
      final r =
          await repo.stationsProches(lome, carburant: Carburant.superSansPlomb);
      expect(r, isNotEmpty);
      for (final x in r) {
        expect(x.etat(Carburant.superSansPlomb)!.disponible, isTrue);
      }
      // Tokoin : super en rupture → exclue.
      expect(r.any((x) => x.station.id == 's2'), isFalse);

      final petrole =
          await repo.stationsProches(lome, carburant: Carburant.petrole);
      expect(petrole.map((x) => x.station.id), ['s2', 's7']);

      // Kara : gaz en rupture, seule station à en proposer hors Lomé.
      final gaz = await repo.stationsProches(dapaong, carburant: Carburant.gaz);
      expect(gaz.map((x) => x.station.id), ['s1']);
    });

    test('filtre région', () async {
      final r = await repo.stationsProches(lome, region: 'Plateaux');
      expect(r.map((x) => x.station.ville), ['Kpalimé', 'Atakpamé']);
      expect(await repo.stationsProches(lome, region: 'Savanes'), hasLength(1));
      final combine = await repo.stationsProches(lome,
          region: 'Maritime', carburant: Carburant.gasoil);
      expect(combine.map((x) => x.station.id), ['s1', 's2']);
    });
  });

  group('signalements des automobilistes', () {
    test('comptés, puis expirés après la durée de validité', () async {
      await repo.signaler('s1', Carburant.superSansPlomb, disponible: false);
      await repo.signaler('s1', Carburant.superSansPlomb, disponible: false);
      await repo.signaler('s1', Carburant.superSansPlomb, disponible: true);

      var e = (await repo.carburants('s1'))
          .firstWhere((e) => e.carburant == Carburant.superSansPlomb);
      expect(e.signalementsRupture, 2);
      expect(e.signalementsDispo, 1);
      expect(e.contredit, isTrue);

      horloge = horloge.add(AppConfig.dureeSignalement + const Duration(minutes: 1));
      e = (await repo.carburants('s1'))
          .firstWhere((e) => e.carburant == Carburant.superSansPlomb);
      expect(e.signalementsRupture, 0);
      expect(e.contredit, isFalse);
    });

    test('visibles aussi dans les résultats de recherche', () async {
      await repo.signaler('s1', Carburant.gasoil, disponible: false);
      final r = await repo.stationsProches(lome);
      final s1 = r.firstWhere((x) => x.station.id == 's1');
      expect(s1.etat(Carburant.gasoil)!.signalementsRupture, 1);
    });

    test('station inconnue refusée', () async {
      await expectLater(
          repo.signaler('nope', Carburant.gasoil, disponible: true),
          throwsException);
    });
  });

  group('gérant', () {
    test('connexion avec le code de démonstration', () async {
      await expectLater(
          repo.verifierCodeSms('+22890000000', '000000'), throwsException);
      expect(repo.connecte, isFalse);
      await connecterGerant();
      expect(repo.connecte, isTrue);
      expect(await repo.maStation(), isNull);
      await repo.deconnexion();
      expect(repo.connecte, isFalse);
    });

    test('inscrit sa station, qui apparaît dans les recherches', () async {
      await connecterGerant();
      final s = await repo.enregistrerStation(nouvelleStation());
      expect(s.id, isNotNull);
      expect((await repo.maStation())!.nom, 'Ma station');

      await repo.majCarburant(s.id!, Carburant.gaz, disponible: true, prix: 5200);
      final gaz = await repo.stationsProches(const LatLng(9.0, 1.1),
          carburant: Carburant.gaz);
      expect(gaz.first.station.id, s.id);
      expect(gaz.first.etat(Carburant.gaz)!.prix, 5200);
    });

    test('ne peut pas se déclarer vérifié', () async {
      await connecterGerant();
      final s = await repo.enregistrerStation(
          nouvelleStation().copyWith(verifie: true));
      expect(s.verifie, isFalse);
    });

    test('station hors du Togo refusée', () async {
      await connecterGerant();
      await expectLater(
          repo.enregistrerStation(nouvelleStation(lat: 6.37, lng: 2.39)),
          throwsException);
    });

    test('sa mise à jour remet les signalements à zéro', () async {
      await connecterGerant();
      final s = await repo.enregistrerStation(nouvelleStation());
      await repo.majCarburant(s.id!, Carburant.gasoil, disponible: true);
      horloge = horloge.add(const Duration(minutes: 5));
      await repo.signaler(s.id!, Carburant.gasoil, disponible: false);
      expect((await repo.carburants(s.id!)).single.signalementsRupture, 1);

      horloge = horloge.add(const Duration(minutes: 5));
      await repo.majCarburant(s.id!, Carburant.gasoil, disponible: false);
      final e = (await repo.carburants(s.id!)).single;
      expect(e.disponible, isFalse);
      expect(e.signalementsRupture, 0);
      expect(e.majLe, horloge);
    });

    test('retire un carburant', () async {
      await connecterGerant();
      final s = await repo.enregistrerStation(nouvelleStation());
      await repo.majCarburant(s.id!, Carburant.petrole, disponible: true);
      await repo.retirerCarburant(s.id!, Carburant.petrole);
      expect(await repo.carburants(s.id!), isEmpty);
    });

    test('ne peut pas modifier la station d\'un autre', () async {
      await connecterGerant();
      await expectLater(
          repo.majCarburant('s1', Carburant.gasoil, disponible: false),
          throwsException);
      await expectLater(
          repo.retirerCarburant('s1', Carburant.gasoil), throwsException);
    });
  });
}
