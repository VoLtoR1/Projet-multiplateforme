class Rechauffement {
  final Map<String, double> anneestemp;
  final bool fromCache;

  const Rechauffement({required this.anneestemp, this.fromCache = false});

  Rechauffement copyWithCache(bool cached) =>
      Rechauffement(anneestemp: anneestemp, fromCache: cached);

  factory Rechauffement.fromJson(Map<String, dynamic> json) {
    final Map<String, List<double>> datas = {};
    final Map<String, double> res = {};
    final features = json['properties']['parameter']['T2M'] as Map<String, dynamic>;
    //mettre les temparature de la même années dans une map
    for (final entry in features.entries) {
      final year = entry.key;
      final value = entry.value as double;
      datas[year.substring(0, 4)] = [value];
    }
    //calculer la moyenne des température par années de la map
    for(final entry in datas.entries) {
      final year = entry.key;
      final value = entry.value;
      double moyenne = value.reduce((a, b) => a + b) / value.length;
      res[year] = moyenne;
    }
    return  Rechauffement(
      anneestemp: res,
    );
  }
}