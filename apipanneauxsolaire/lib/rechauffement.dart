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
Future<Rechauffement> fetchRechauffement(String ville, double lat, double long) async {  
  final uri = Uri.https('power.larc.nasa.gov', '/api/temporal/monthly/point', {
    'parameters': 'T2M',
    'community': 'RE',
    'latitude': '$lat',
    'longitude': '$long',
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