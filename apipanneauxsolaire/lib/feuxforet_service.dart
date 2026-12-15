import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:apipanneauxsolaire/models/feuxforet_data.dart';
//mémoire de la cache
final Map<String, List<Feuxforet>> _cache = {};

//trouver la clé de la mémoir cache
String _cacheKey(double lat, double long, double rayonKm, String source,
        DateTime debut, DateTime fin) =>
    '${lat.toStringAsFixed(3)}_${long.toStringAsFixed(3)}_${rayonKm.round()}'
    '_$source'
    '_${debut.toIso8601String().substring(0, 10)}'
    '_${fin.toIso8601String().substring(0, 10)}';

//récuperation de la requête pour les feux de forets
Future<List<Feuxforet>> fetchFeuxforet(String ville, DateTime debut, DateTime fin, double lat, double long, { double rayonKm = 50, String source = 'VIIRS_SNPP_SP', http.Client? client,}) async {
  final key = _cacheKey(lat, long, rayonKm, source, debut, fin);
  final enCache = _cache[key];
  if (enCache != null) {
    return enCache.map((f) => f.copyWithCache(true)).toList();
  }
  
  final cle = dotenv.env["API_KEY_NASA_FIRMS"] ?? '';
  if (cle.isEmpty) {
    throw Exception('MAP_KEY manquante dans le fichier .env');
  }

  final zone = zoneRecherche(lat, long, rayonKm);
  final resultat = <Feuxforet>[];
  var jour = debut;
  //lance n requête celon le nombre de jours voulu car l'api de prend que 5 jours
  while (!jour.isAfter(fin)) {
    final reste = fin.difference(jour).inDays + 1;
    final nbJours = min(5, reste);
    final date = jour.toIso8601String().substring(0, 10);

    final uri = Uri.parse(
      'https://firms.modaps.eosdis.nasa.gov/api/area/csv/'
      '$cle/$source/$zone/$nbJours/$date',
    );

    final response = client != null ? await client.get(uri) : await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Erreur FIRMS : ${response.statusCode}');
    }

    resultat.addAll(lireCsv(response.body));
    jour = jour.add(Duration(days: nbJours));
  }
  _cache[key] = resultat;
  return resultat;
}

