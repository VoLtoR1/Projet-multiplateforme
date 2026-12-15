import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:apipanneauxsolaire/models/rechauffement_data.dart';
//mémoire de la cache
final Map<String, Rechauffement> _cache = {};

//trouver la clée qui correspond à la cache
String _cacheKey(double lat, double long) =>
    '${lat.toStringAsFixed(2)}_${long.toStringAsFixed(2)}';

//recepetion de la requête des températures
Future<Rechauffement> fetchRechauffement(String ville, double lat, double long, { http.Client? client,}) async {
  final key = _cacheKey(lat, long);
  final enCache = _cache[key];
  if (enCache != null) {
    return enCache.copyWithCache(true);
  }
  final uri = Uri.https('power.larc.nasa.gov', '/api/temporal/monthly/point', {
    'parameters': 'T2M',
    'community': 'RE',
    'latitude': '$lat',
    'longitude': '$long',
    'start': '1981',
    'end': '2025',
    'format': 'JSON',
  });
  final response = client != null ? await client.get(uri) : await http.get(uri);
  if (response.statusCode == 200) {
    final data = Rechauffement.fromJson(jsonDecode(response.body));
    _cache[key] = data;
    return data;
  } else {
    throw Exception('Erreur lors du chargement des données de réchauffement : ${response.statusCode}');
  }
}