import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class DonneesRecherche extends ChangeNotifier{
  String _villeActuel = '';
  double _long = 0.0 ;
  double _lat = 0.0;
  double _rayon = 0.0;
  double _puissanceKwc = 3.0;
  double? _productionAnnuelleKwh;

  String get villeActuel => _villeActuel;
  double get long => _long;
  double get lat => _lat;
  double get rayon => _rayon;
  double get puissanceKwc => _puissanceKwc;
  double? get productionAnnuelleKwh => _productionAnnuelleKwh;

  void rechercher(String texte) async {
    final ville = texte.trim();
    if (ville.isEmpty) return;
    final (lat, long, rayon) = await getCoordonnees(ville);
    _villeActuel = ville;
    _productionAnnuelleKwh = null;
    _lat = lat;
    _long = long;
    _rayon = rayon;

    notifyListeners();
  }

  void majProductionSolaire({
    required double puissanceKwc,
    required double? productionAnnuelleKwh,
  }) {
    _puissanceKwc = puissanceKwc;
    _productionAnnuelleKwh = productionAnnuelleKwh;
    notifyListeners();
  }
}
//récuperer les coordonnées de la recherche + le rayon
Future<(double,double,double)> getCoordonnees(String ville) async {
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
  final type = (result['addresstype'] ?? result['type'] ?? '') as String;
  final rayon = _rayonDepuisBoite(result['boundingbox'] as List<dynamic>?, type);
  return (lat, lon, rayon);
}
//calcule du rayon en fonction boundingbox de la recherche
double _rayonDepuisBoite(List<dynamic>? bb, String type) {
  const double facteurZone = 0.6;
  // [minimum, maximum] en km selon la taille du lieu
  final (mini, maxi) = switch (type) {
    'village' || 'hamlet' || 'suburb' => (10.0, 20.0),
    'town' => (20.0, 60.0),
    'city' => (30.0, 80.0),
    'county' || 'state_district' => (50.0, 120.0),
    'state' || 'region' => (80.0, 150.0),
    _ => (10.0, 20.0), // adresse, rue, autre
  };

  if (bb == null || bb.length < 4) return mini;

  final v = bb.map((e) => double.parse(e as String)).toList();
  final latCentre = (v[0] + v[1]) / 2;
  final hauteurKm = (v[1] - v[0]) * 111.0;
  final largeurKm = (v[3] - v[2]) * 111.0 * cos(latCentre * pi / 180);

  // la boîte du lieu, agrandie de 50 %
  final rayon = (max(hauteurKm, largeurKm) / 2) * 1.5;

  return (rayon.clamp(mini, maxi) * facteurZone.toDouble());
}