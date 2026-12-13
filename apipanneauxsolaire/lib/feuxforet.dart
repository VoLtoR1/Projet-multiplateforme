import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class Feuxforet {
  final double longitude;
  final double latitude;
  final String date;
  final String heur; // HHMM, UTC
  final double prf; // puissance du feu en MW (colonne frp)
  final String confidence;
  final String type;

  Feuxforet({
    required this.longitude,
    required this.latitude,
    required this.date,
    required this.heur,
    required this.prf,
    required this.confidence,
    required this.type,
  });

  factory Feuxforet.fromCsv(List<String> colonnes, String ligne) {
    final v = ligne.split(',');
    String champ(String nom) => v[colonnes.indexOf(nom)];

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

Future<List<Feuxforet>> fetchFeuxforet(String ville, DateTime debut, DateTime fin, double lat, double long, { double rayonKm = 50,String source = 'VIIRS_SNPP_SP',}) async {
  final cle = dotenv.env["API_KEY_NASA_FIRMS"] ?? '';
  if (cle.isEmpty) {
    throw Exception('MAP_KEY manquante dans le fichier .env');
  }

  final zone = zoneRecherche(lat, long, rayonKm);
  final resultat = <Feuxforet>[];
  var jour = debut;

  while (!jour.isAfter(fin)) {
    final reste = fin.difference(jour).inDays + 1;
    final nbJours = min(5, reste);
    final date = jour.toIso8601String().substring(0, 10);

    final uri = Uri.parse(
      'https://firms.modaps.eosdis.nasa.gov/api/area/csv/'
      '$cle/$source/$zone/$nbJours/$date',
    );

    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Erreur FIRMS : ${response.statusCode}');
    }

    resultat.addAll(lireCsv(response.body));
    jour = jour.add(Duration(days: nbJours));
  }

  return resultat;
}

