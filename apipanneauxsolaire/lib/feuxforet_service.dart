import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:apipanneauxsolaire/models/feuxforet_data.dart';

Future<List<Feuxforet>> fetchFeuxforet(
  String ville,
  DateTime debut,
  DateTime fin,
  double lat,
  double long, {
  double rayonKm = 50,
  String source = 'VIIRS_SNPP_SP',
  http.Client? client,
}) async {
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

    final response = client != null ? await client.get(uri) : await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Erreur FIRMS : ${response.statusCode}');
    }

    resultat.addAll(lireCsv(response.body));
    jour = jour.add(Duration(days: nbJours));
  }

  return resultat;
}

