class RentabiliteConstants {
  // Rachat surplus EDF OA (juin 2026)
  static const double tarifRachatSurplus = 0.011; // €/kWh
  static const String dateTarifRachat = 'juin 2026';

  // Perte rendement panneaux : -0,5 % / an
  static const double degradationAnnuelle = 0.005;

  // Horizon graphique (ans)
  static const int dureeProjectionAns = 50;

  // Référence 2026 : kWc -> € TTC
  static Map<double, double> grillePrixReference2026 = {
    1.0: 3000.0,
    3.0: 7500.0,
    6.0: 13200.0,
    9.0: 18000.0,
  };
}

// Estimation coût : interpolation linéaire
double estimerCoutInstallation(double kwc) {
  if (kwc <= 0) return 0;

  // Tri croissant par kWc
  final points = RentabiliteConstants.grillePrixReference2026.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));

  // Hors bornes : règle de trois (min / max)
  if (kwc <= points.first.key) {
    return (points.first.value / points.first.key) * kwc;
  }
  if (kwc >= points.last.key) {
    return (points.last.value / points.last.key) * kwc;
  }

  // Entre deux paliers : interpolation
  for (int i = 0; i < points.length - 1; i++) {
    final p1 = points[i];
    final p2 = points[i + 1];
    if (kwc >= p1.key && kwc <= p2.key) {
      final ratio = (kwc - p1.key) / (p2.key - p1.key);
      return p1.value + ratio * (p2.value - p1.value);
    }
  }
  return kwc * 2500.0; // Fallback
}

class RentabiliteResult {
  final double gainAnnee1;
  final double economieAutoconsoAn1;
  final double revenuReventeAn1;
  final double? anneesAmortissement; // null = non amorti
  final List<double> gainsCumulesParAnnee; // [0] = année 0

  const RentabiliteResult({
    required this.gainAnnee1,
    required this.economieAutoconsoAn1,
    required this.revenuReventeAn1,
    required this.anneesAmortissement,
    required this.gainsCumulesParAnnee,
  });
}

// Calcul ROI + courbe gains cumulés
RentabiliteResult calculerRentabilite({
  required double productionAnnuelleKwh,
  required double coutInstallation,
  required double prixKwhAchat,
  required double tauxAutoconsommation, // 0.0 à 1.0
  double prixKwhRevente = RentabiliteConstants.tarifRachatSurplus,
  double inflationElectricite = 0.02, // +2 % / an
  double degradationPanneaux = RentabiliteConstants.degradationAnnuelle,
  int horizonAns = RentabiliteConstants.dureeProjectionAns,
}) {
  final List<double> cumules = [0.0];
  double cumul = 0.0;
  double? amortissement;
  double gainAn1 = 0.0;
  double ecoAn1 = 0.0;
  double revAn1 = 0.0;

  // Simulation année par année
  for (int annee = 1; annee <= horizonAns; annee++) {
    // Coefficients dégradation + inflation
    final facteurProd = _puissance(1.0 - degradationPanneaux, annee - 1);
    final facteurPrix = _puissance(1.0 + inflationElectricite, annee - 1);

    // Production, économies autoconso, revente surplus
    final prodAn = productionAnnuelleKwh * facteurProd;
    final eco = prodAn * tauxAutoconsommation * (prixKwhAchat * facteurPrix);
    final rev = prodAn * (1.0 - tauxAutoconsommation) * prixKwhRevente;
    final gainAn = eco + rev;

    // Sauvegarde année 1
    if (annee == 1) {
      gainAn1 = gainAn;
      ecoAn1 = eco;
      revAn1 = rev;
    }

    // Mise à jour cumul
    final cumulPrecedent = cumul;
    cumul += gainAn;
    cumules.add(cumul);

    // Détection seuil amortissement (année fractionnaire)
    if (amortissement == null && cumul >= coutInstallation && gainAn > 0) {
      final reste = coutInstallation - cumulPrecedent;
      amortissement = (annee - 1) + (reste / gainAn);
    }
  }

  return RentabiliteResult(
    gainAnnee1: gainAn1,
    economieAutoconsoAn1: ecoAn1,
    revenuReventeAn1: revAn1,
    anneesAmortissement: amortissement,
    gainsCumulesParAnnee: cumules,
  );
}

// Calcul base^exp (sans dart:math)
double _puissance(double base, int exp) {
  double res = 1.0;
  for (int i = 0; i < exp; i++) {
    res *= base;
  }
  return res;
}