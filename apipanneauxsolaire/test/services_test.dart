import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:apipanneauxsolaire/cre_service.dart';
import 'package:apipanneauxsolaire/solar_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:apipanneauxsolaire/rechauffement_service.dart';
import 'package:apipanneauxsolaire/feuxforet_service.dart';

void main() {
  group('CreService (MockClient)', () {
    test('parse le tarif actif 6 kVA et utilise le cache au 2e appel', () async {
      int appelsReseau = 0;
      final fakeJson = jsonEncode({
        'data': [
          {
            'P_SOUSCRITE': 6,
            'PART_VARIABLE_TTC': '0,1900',
            'DATE_DEBUT': '2025-01-01',
            'DATE_FIN': '2025-12-31',
          },
          {
            'P_SOUSCRITE': 6,
            'PART_VARIABLE_TTC': '0,2016',
            'DATE_DEBUT': '2026-02-01',
            'DATE_FIN': null, // Tarif en vigueur
          },
        ],
      });

      final client = MockClient((request) async {
        appelsReseau++;
        return http.Response(fakeJson, 200);
      });

      final service = CreService(client: client);
      final tarif1 = await service.fetchTarifOptionBase(puissanceKva: 6);
      final tarif2 = await service.fetchTarifOptionBase(puissanceKva: 6);

      expect(tarif1.prixKwhTtc, closeTo(0.2016, 0.0001));
      expect(tarif1.dateDebut, '2026-02-01');
      expect(tarif2.prixKwhTtc, tarif1.prixKwhTtc);
      expect(appelsReseau, 1); // Vérifie que le cache a bien fonctionné
    });

    test('lève une exception en cas derreur HTTP 500', () async {
      final client = MockClient((_) async => http.Response('Erreur', 500));
      final service = CreService(client: client);

      expect(
        () => service.fetchTarifOptionBase(),
        throwsException,
      );
    });
  });

  group('SolarService (MockClient)', () {
    test('parse NASA POWER et active le cache au 2e appel', () async {
      int appelsReseau = 0;
      final fakeNasaJson = jsonEncode({
        'properties': {
          'parameter': {
            'ALLSKY_SFC_SW_DWN': {
              'JAN': 1.5, 'FEB': 2.3, 'MAR': 3.5, 'APR': 4.8,
              'MAY': 5.6, 'JUN': 6.2, 'JUL': 6.1, 'AUG': 5.4,
              'SEP': 4.1, 'OCT': 2.6, 'NOV': 1.7, 'DEC': 1.2,
              'ANN': 3.75,
            },
          },
        },
      });

      final client = MockClient((request) async {
        appelsReseau++;
        return http.Response(fakeNasaJson, 200);
      });

      final service = SolarService(client: client);
      final data1 = await service.fetchIrradiance(47.9029, 1.9093);
      final data2 = await service.fetchIrradiance(47.9029, 1.9093);

      expect(data1.fromCache, isFalse);
      expect(data2.fromCache, isTrue);
      expect(data1.monthlyDailyIrradiance[7], closeTo(6.1, 0.01));
      expect(appelsReseau, 1);
    });

    test('lève une exception en cas derreur HTTP 404', () async {
      final client = MockClient((_) async => http.Response('Not found', 404));
      final service = SolarService(client: client);

      expect(
        () => service.fetchIrradiance(47.9, 1.9),
        throwsException,
      );
    });
  });

  group('fetchRechauffement (MockClient)', () {
    test('parse NASA POWER T2M et utilise le cache au 2e appel', () async {
      int appelsReseau = 0;
      final fakeJson = jsonEncode({
        'properties': {
          'parameter': {
            'T2M': {
              '198101': 3.2,
              '198102': 4.1,
              '198113': 11.5,
              '202501': 4.8,
              '202513': 13.1,
            },
          },
        },
      });

      final client = MockClient((_) async {
        appelsReseau++;
        return http.Response(fakeJson, 200);
      });

      final res1 = await fetchRechauffement('Orléans', 47.9, 1.9, client: client);
      final res2 = await fetchRechauffement('Orléans', 47.9, 1.9, client: client);

      expect(res1.fromCache, isFalse);
      expect(res2.fromCache, isTrue);
      expect(appelsReseau, 1);
    });

    test('lève une exception en cas derreur HTTP 500', () async {
      final client = MockClient((_) async => http.Response('Erreur', 500));

      // Coordonnées différentes pour éviter le cache du test précédent
      expect(
        () => fetchRechauffement('Paris', 48.85, 2.35, client: client),
        throwsException,
      );
    });
  });

  group('fetchFeuxforet (MockClient)', () {
    setUp(() {
      // Charge une clé fictive en mémoire sans lire le vrai fichier .env
      dotenv.loadFromString(envString: 'API_KEY_NASA_FIRMS=fake_key_test');
    });

    test('découpe une période > 5 jours, parse le CSV et utilise le cache au 2e appel', () async {
      int appelsReseau = 0;
      const fakeCsv =
          'latitude,longitude,bright_ti4,scan,track,acq_date,acq_time,satellite,instrument,confidence,version,bright_ti5,frp,daynight,type\n'
          '47.90,1.91,330.5,0.4,0.4,2024-08-01,1345,N,VIIRS,n,2.0NRT,295.0,12.5,D,0\n';

      final client = MockClient((_) async {
        appelsReseau++;
        return http.Response(fakeCsv, 200);
      });

      // 7 jours (1er au 7 août) -> 2 appels réseau (5 jours + 2 jours)
      final feux1 = await fetchFeuxforet(
        'Orléans',
        DateTime.utc(2024, 8, 1),
        DateTime.utc(2024, 8, 7),
        47.9,
        1.9,
        client: client,
      );
      // 2e appel identique -> 0 appel réseau supplémentaire
      final feux2 = await fetchFeuxforet(
        'Orléans',
        DateTime.utc(2024, 8, 1),
        DateTime.utc(2024, 8, 7),
        47.9,
        1.9,
        client: client,
      );

      expect(appelsReseau, 2);
      expect(feux1.length, 2);
      expect(feux1.first.prf, closeTo(12.5, 0.01));
      expect(feux1.first.fromCache, isFalse);
      expect(feux2.length, 2);
      expect(feux2.first.fromCache, isTrue);
    });

    test('lève une exception si la clé API est manquante', () async {
      dotenv.loadFromString(envString: '', isOptional: true);
      final client = MockClient((_) async => http.Response('', 200));

      expect(
        () => fetchFeuxforet(
          'Orléans',
          DateTime.utc(2024, 8, 1),
          DateTime.utc(2024, 8, 2),
          47.9,
          1.9,
          client: client,
        ),
        throwsException,
      );
    });
  });
}