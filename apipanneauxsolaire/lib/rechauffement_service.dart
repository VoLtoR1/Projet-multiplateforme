import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:apipanneauxsolaire/models/rechauffement_data.dart';

Future<Rechauffement> fetchRechauffement(
  String ville,
  double lat,
  double long, {
  http.Client? client,
}) async {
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
    return Rechauffement.fromJson(jsonDecode(response.body));
  } else {
    throw Exception('Erreur lors du chargement des données de réchauffement : ${response.statusCode}');
  }
}