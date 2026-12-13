class IrradianceSolaire {
  /// Irradiance moyenne journalière par mois (1 = Janvier .. 12 = Décembre) en kWh/m²/jour
  final Map<int, double> monthlyDailyIrradiance;
  final double annualDailyAverage;
  final bool fromCache;

  const IrradianceSolaire({
    required this.monthlyDailyIrradiance,
    required this.annualDailyAverage,
    this.fromCache = false,
  });

  IrradianceSolaire copyWithCache(bool cached) => IrradianceSolaire(
        monthlyDailyIrradiance: monthlyDailyIrradiance,
        annualDailyAverage: annualDailyAverage,
        fromCache: cached,
      );

  factory IrradianceSolaire.fromJson(Map<String, dynamic> json) {
    const monthsOrder = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
    ];

    final raw = json['properties']['parameter']['ALLSKY_SFC_SW_DWN']
        as Map<String, dynamic>;

    final Map<int, double> monthly = {};
    for (int i = 0; i < monthsOrder.length; i++) {
      final val = (raw[monthsOrder[i]] as num).toDouble();
      // NASA POWER utilise -999 pour les données manquantes
      if (val < 0) {
        throw Exception('Données solaires indisponibles pour ce lieu.');
      }
      monthly[i + 1] = val;
    }

    final ann = (raw['ANN'] as num).toDouble();
    return IrradianceSolaire(
      monthlyDailyIrradiance: monthly,
      annualDailyAverage: ann,
    );
  }
}