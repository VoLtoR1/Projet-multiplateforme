import 'package:flutter_test/flutter_test.dart';
import 'package:apipanneauxsolaire/solar_calculs.dart';

void main() {
  group('Conversions kWc / m²', () {
    test('surfaceToKwc convertit correctement 15 m² en 3 kWc', () {
      expect(surfaceToKwc(15.0), closeTo(3.0, 0.001));
    });

    test('kwcToSurface convertit correctement 3 kWc en 15 m²', () {
      expect(kwcToSurface(3.0), closeTo(15.0, 0.001));
    });
  });

  group('calculsProductionSolaire', () {
    test('calcule la production mensuelle et annuelle', () {
      // Irradiance constante de 4.0 kWh/m²/jour chaque mois
      final irradiance = {for (int m = 1; m <= 12; m++) m: 4.0};

      final res = calculsProductionSolaire(
        monthlyDailyIrradiance: irradiance,
        peakPowerKwc: 3.0,
      );

      // Janvier (31j) : 4.0 * 31 * 3.0 * 0.78 = 290.16 kWh
      expect(res.monthlyKwh[1], closeTo(290.16, 0.01));
      // Annuel (365.25j) : 4.0 * 365.25 * 3.0 * 0.78 = 3418.74 kWh
      expect(res.annualKwh, closeTo(3418.74, 0.01));
      expect(res.surfaceM2, closeTo(15.0, 0.01));
    });

    test('retourne 0 kWh si la puissance est nulle', () {
      final irradiance = {for (int m = 1; m <= 12; m++) m: 5.0};
      final res = calculsProductionSolaire(
        monthlyDailyIrradiance: irradiance,
        peakPowerKwc: 0.0,
      );
      expect(res.annualKwh, 0.0);
    });
  });
}