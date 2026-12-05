import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class Rechauffement {
  final Map<String, double> anneestemp;

  Rechauffement({
    required this.anneestemp,
  });

  factory Rechauffement.fromJson(Map<String, dynamic> json) {
    final Map<String, List<double>> datas = {};
    final Map<String, double> res = {};
    final features = json['properties']['parameter']['T2M'] as Map<String, dynamic>;
    for (final entry in features.entries) {
      final year = entry.key;
      final value = entry.value as double;
      datas[year.substring(0, 4)] = [value];
    }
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
Future<(double,double)> getCoordonnees(String ville) async {
  final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
    'q': ville,
    'format': 'jsonv2',
    'limit': '1',
    'accept-language': 'fr',
  });
  final reponse = await http.get(
    uri,
    headers: kIsWeb
        ? null
        : {'User-Agent': 'net.bat_can.projet_panneaux_solaire.map_adresse/1.0'},
  );
  if (reponse.statusCode != 200) {
    throw Exception('Erreur du service nominatim : ${reponse.statusCode}');
  }
  final liste = jsonDecode(reponse.body) as List<dynamic>;
  if (liste.isEmpty) {
    throw Exception('Aucun résultat pour la ville $ville');
  }
  final result = liste.first as Map<String, dynamic>;
  final lat = double.parse(result['lat'] as String);
  final lon = double.parse(result['lon'] as String);
  return (lat, lon);
}

Future<Rechauffement> fetchRechauffement(String ville) async {  
  final (lat, lon) = await getCoordonnees(ville);
  final uri = Uri.https('power.larc.nasa.gov', '/api/temporal/monthly/point', {
    'parameters': 'T2M',
    'community': 'RE',
    'latitude': '$lat',
    'longitude': '$lon',
    'start': '1981',
    'end': '2025',
    'format': 'JSON',
  });
  final response = await http.get(uri);
  if (response.statusCode == 200) {
    return Rechauffement.fromJson(jsonDecode(response.body));
  } else {
    throw Exception('Erreur lors du chargement des données de réchauffement : ${response.statusCode}');
  }
}