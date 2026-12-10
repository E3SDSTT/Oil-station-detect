import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:proximarket/config.dart';
import 'package:proximarket/models/models.dart';
import 'package:proximarket/utils.dart';

void main() {
  group('Carburant', () {
    test('codes alignés sur le schéma SQL', () {
      expect(Carburant.values.map((c) => c.code),
          ['super', 'gasoil', 'petrole', 'gaz']);
      expect(Carburant.depuisCode('gasoil'), Carburant.gasoil);
      expect(Carburant.depuisCode('kerosene'), isNull);
      expect(Carburant.depuisCode(null), isNull);
    });
  });

  group('ResultatStation.fromMap (ligne de stations_proches)', () {
    final ligne = {
      'id': 'abc',
      'nom': 'Station test',
      'compagnie': null,
      'adresse': 'Carrefour',
      'ville': 'Kara',
      'region': 'Kara',
      'telephone': '+22890000000',
      'whatsapp': null,
      'horaires': '24h/24',
      'ouvert': true,
      'verifie': false,
      'lat': 9.55,
      'lng': 1.19,
      'distance_m': 1234.5,
      'carburants': [
        {
          'carburant': 'gaz',
          'disponible': false,
          'prix': 5000,
          'maj_le': '2026-12-10T08:00:00.000+00:00',
          'signalements_rupture': 0,
          'signalements_dispo': 2,
        },
        {
          'carburant': 'super',
          'disponible': true,
          'prix': 700.5,
          'maj_le': '2026-12-10T09:30:00+00:00',
          'signalements_rupture': 3,
          'signalements_dispo': 1,
        },
        // Carburant ajouté en base mais inconnu de cette version : ignoré.
        {'carburant': 'hydrogene', 'disponible': true},
      ],
    };

    test('lit la station, la distance et trie les carburants', () {
      final r = ResultatStation.fromMap(ligne);
      expect(r.station.nom, 'Station test');
      expect(r.station.region, 'Kara');
      expect(r.station.position, const LatLng(9.55, 1.19));
      expect(r.distanceM, 1234.5);
      expect(r.carburants.map((e) => e.carburant),
          [Carburant.superSansPlomb, Carburant.gaz]);
      final sup = r.etat(Carburant.superSansPlomb)!;
      expect(sup.prix, 700.5);
      expect(sup.majLe, DateTime.utc(2026, 12, 10, 9, 30));
      expect(r.etat(Carburant.gasoil), isNull);
    });

    test('carburants absents ou vides', () {
      final sans = Map<String, dynamic>.from(ligne)..remove('carburants');
      expect(ResultatStation.fromMap(sans).carburants, isEmpty);
    });

    test('contradiction entre gérant et automobilistes', () {
      final r = ResultatStation.fromMap(ligne);
      // Super : gérant « dispo », 3 ruptures contre 1 confirmation.
      expect(r.etat(Carburant.superSansPlomb)!.contredit, isTrue);
      // Gaz : gérant « rupture », 2 automobilistes disent qu'il y en a.
      expect(r.etat(Carburant.gaz)!.contredit, isTrue);
      const calme = EtatCarburant(
          carburant: Carburant.gasoil,
          disponible: true,
          signalementsRupture: 1,
          signalementsDispo: 1);
      expect(calme.contredit, isFalse);
    });
  });

  test('Station.toMap ne transmet ni id ni verifie', () {
    const s = Station(
      id: 'x',
      nom: 'A',
      region: 'Savanes',
      telephone: '1',
      verifie: true,
      lat: 10.8,
      lng: 0.2,
    );
    final m = s.toMap();
    expect(m.containsKey('id'), isFalse);
    expect(m.containsKey('verifie'), isFalse);
    expect(m['region'], 'Savanes');
    expect(s.copyWith(ouvert: false).ouvert, isFalse);
    expect(s.copyWith(ouvert: false).verifie, isTrue);
  });

  test('bornes du Togo', () {
    expect(BornesTogo.contient(AppConfig.positionParDefaut), isTrue);
    expect(BornesTogo.contient(const LatLng(10.86, 0.21)), isTrue); // Dapaong
    expect(BornesTogo.contient(const LatLng(6.37, 2.39)), isFalse); // Cotonou
    expect(BornesTogo.contient(const LatLng(5.60, -0.19)), isFalse); // Accra
    expect(regionsTogo, hasLength(5));
  });

  group('utilitaires', () {
    test('distances et prix', () {
      expect(formaterDistance(350), '350 m');
      expect(formaterDistance(2450), '2,5 km');
      expect(formaterDistance(612345), '612,3 km');
      expect(formaterPrix(25000), '25 000 FCFA');
      expect(formaterPrix(null), '');
    });

    test('il y a…', () {
      final t = DateTime(2026, 12, 10, 12);
      expect(formaterIlYa(t, maintenant: t), "à l'instant");
      expect(formaterIlYa(t.subtract(const Duration(minutes: 5)), maintenant: t),
          'il y a 5 min');
      expect(formaterIlYa(t.subtract(const Duration(hours: 2)), maintenant: t),
          'il y a 2 h');
      expect(formaterIlYa(t.subtract(const Duration(days: 3)), maintenant: t),
          'il y a 3 j');
    });

    test('lecture des prix saisis', () {
      expect(lirePrix('1 250'), 1250);
      expect(lirePrix('700,5'), 700.5);
      expect(lirePrix(''), isNull);
      expect(lirePrix('abc'), isNull);
      expect(lirePrix('-5'), isNull);
    });

    test('liens de contact', () {
      expect(nettoyerTelephone('+228 90 12-34 56'), '+22890123456');
      expect(lienWhatsApp('+228 90 12 34 56').toString(),
          'https://wa.me/22890123456');
      expect(lienAppel('90 12 34 56').toString(), 'tel:90123456');
      expect(lienItineraire(const LatLng(6.1, 1.2)).queryParameters['destination'],
          '6.1,1.2');
    });
  });
}
