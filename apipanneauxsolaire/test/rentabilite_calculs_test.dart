import 'package:flutter_test/flutter_test.dart';
import 'package:apipanneauxsolaire/rentabilite_calculs.dart';

void main() {
  group('estimerCoutInstallation', () {
    test('retourne 0 pour une puissance <= 0', () {
      expect(estimerCoutInstallation(0), 0.0);
      expect(estimerCoutInstallation(-2), 0.0);
    });

    test('retourne les valeurs exactes des paliers 2026', () {
      expect(estimerCoutInstallation(3.0), 7500.0);
      expect(estimerCoutInstallation(6.0), 13200.0);
    });

    test('interpole linéairement entre deux paliers', () {
      // Milieu entre 3 kWc (7500 €) et 6 kWc (13200 €) -> 10350 €
      expect(estimerCoutInstallation(4.5), closeTo(10350.0, 0.01));
    });
  });

  group('calculerRentabilite', () {
    test('calcule les gains année 1 et le temps damortissement', () {
      final res = calculerRentabilite(
        productionAnnuelleKwh: 3500.0,
        coutInstallation: 7500.0,
        prixKwhAchat: 0.25,
        tauxAutoconsommation: 0.60,
        inflationElectricite: 0.0,
        degradationPanneaux: 0.0,
      );

      // Autoconso : 3500 * 0.6 * 0.25 = 525 €
      // Surplus : 3500 * 0.4 * 0.011 = 15.4 €
      expect(res.economieAutoconsoAn1, closeTo(525.0, 0.01));
      expect(res.revenuReventeAn1, closeTo(15.4, 0.01));
      expect(res.gainAnnee1, closeTo(540.4, 0.01));

      // Amortissement exact : 7500 / 540.4 ≈ 13.878 ans
      expect(res.anneesAmortissement, closeTo(13.88, 0.02));
      expect(res.gainsCumulesParAnnee.first, 0.0);
      expect(
        res.gainsCumulesParAnnee.length,
        RentabiliteConstants.dureeProjectionAns + 1,
      );
    });

    test('retourne anneesAmortissement null si non amorti sur l\'horizon', () {
      final res = calculerRentabilite(
        productionAnnuelleKwh: 100.0,
        coutInstallation: 50000.0,
        prixKwhAchat: 0.20,
        tauxAutoconsommation: 0.5,
      );
      expect(res.anneesAmortissement, isNull);
    });
  });
}