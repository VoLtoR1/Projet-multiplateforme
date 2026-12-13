
class SolarConstants {
  /// Rendement moyen d'un panneau monocristallin moderne (20 %)
  static const double defautModuleEfficacite = 0.20;

  /// Performance Ratio (PR) : intègre pertes onduleur, câbles, température, salissure (78 %)
  static const double defautPerformanceRatio = 0.78;

  static const List<double> joursParMois = [
    31, 28.25, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31
  ];
}

class SolarProductionResult {
  final double peakPowerKwc;
  final double surfaceM2;
  final Map<int, double> monthlyKwh;
  final double annualKwh;

  const SolarProductionResult({
    required this.peakPowerKwc,
    required this.surfaceM2,
    required this.monthlyKwh,
    required this.annualKwh,
  });
}

/// Convertit une surface (m²) en puissance crête (kWc)
/// Sous conditions STC (1 kW/m²), P_crête = Surface * rendement
double surfaceToKwc(
  double surfaceM2, {
  double efficacite = SolarConstants.defautModuleEfficacite,
}) {
  return surfaceM2 * efficacite;
}

/// Convertit une puissance crête (kWc) en surface estimée (m²)
double kwcToSurface(
  double kwc, {
  double efficacite = SolarConstants.defautModuleEfficacite,
}) {
  return kwc / efficacite;
}

/// Calcule la production mensuelle et annuelle en kWh
SolarProductionResult calculsProductionSolaire({
  required Map<int, double> monthlyDailyIrradiance,
  required double peakPowerKwc,
  double performanceRatio = SolarConstants.defautPerformanceRatio,
  double moduleefficacite = SolarConstants.defautModuleEfficacite,
}) {
  final Map<int, double> monthlyKwh = {};
  double total = 0.0;

  for (int mois = 1; mois <= 12; mois++) {
    final dailyIrr = monthlyDailyIrradiance[mois] ?? 0.0;
    final jours = SolarConstants.joursParMois[mois - 1];
    // Production (kWh) = Irradiation mensuelle (kWh/m²) * P_crête (kWc) * PR
    final prod = dailyIrr * jours * peakPowerKwc * performanceRatio;
    monthlyKwh[mois] = prod;
    total += prod;
  }

  return SolarProductionResult(
    peakPowerKwc: peakPowerKwc,
    surfaceM2: kwcToSurface(peakPowerKwc, efficacite: moduleefficacite),
    monthlyKwh: monthlyKwh,
    annualKwh: total,
  );
}