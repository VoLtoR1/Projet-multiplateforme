import 'dart:math';

class Feuxforet {
  final double longitude;
  final double latitude;
  final String date;
  final String heur; //en UTC
  final double prf; //en MW
  final String confidence;
  final String type;
  final bool fromCache;
 
  Feuxforet({
    required this.longitude,
    required this.latitude,
    required this.date,
    required this.heur,
    required this.prf,
    required this.confidence,
    required this.type,
    this.fromCache = false,
  });

  Feuxforet copyWithCache(bool cached) => Feuxforet(
        longitude: longitude,
        latitude: latitude,
        date: date,
        heur: heur,
        prf: prf,
        confidence: confidence,
        type: type,
        fromCache: cached,
      );

  factory Feuxforet.fromCsv(List<String> colonnes, String ligne) {
    final v = ligne.split(',');
    String champ(String nom) => v[colonnes.indexOf(nom)];
    //récupere les données du Csv qui sont nécessaires
    return Feuxforet(
      longitude: double.parse(champ('longitude')),
      latitude: double.parse(champ('latitude')),
      date: champ('acq_date'),
      heur: champ('acq_time').padLeft(4, '0'),
      prf: double.parse(champ('frp')),
      confidence: champ('confidence'),
      type: champ('type'),
    );
  }
}

List<Feuxforet> lireCsv(String csv) {
  final lignes = csv.trim().split('\n');
  if (lignes.length <= 1) return []; 
  final colonnes = lignes.first.split(',');
  return lignes
      .skip(1)
      .map((ligne) => Feuxforet.fromCsv(colonnes, ligne))
      .where((d) => d.type == '0' && d.confidence != 'l')
      .toList();
}

String zoneRecherche(double lat, double lon, double km) {
  final dLat = km / 111.0;
  final dLon = km / (111.0 * cos(lat * pi / 180));
  return '${(lon - dLon).toStringAsFixed(4)},${(lat - dLat).toStringAsFixed(4)},'
      '${(lon + dLon).toStringAsFixed(4)},${(lat + dLat).toStringAsFixed(4)}';
}