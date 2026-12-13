import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:apipanneauxsolaire/models/solar_data.dart';

class SolarService {
  final http.Client _client;
  final Map<String, IrradianceSolaire> _cache = {};

  SolarService({http.Client? client}) : _client = client ?? http.Client();

  String _cacheKey(double lat, double lon) =>
      '${lat.toStringAsFixed(3)}_${lon.toStringAsFixed(3)}';

  Future<IrradianceSolaire> fetchIrradiance(double lat, double lon) async {
    final key = _cacheKey(lat, lon);
    if (_cache.containsKey(key)) {
      return _cache[key]!.copyWithCache(true);
    }

    final uri = Uri.https(
      'power.larc.nasa.gov',
      '/api/temporal/climatology/point',
      {
        'parameters': 'ALLSKY_SFC_SW_DWN',
        'community': 'RE',
        'latitude': lat.toStringAsFixed(4),
        'longitude': lon.toStringAsFixed(4),
        'format': 'JSON',
      },
    );

    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Erreur NASA POWER (${response.statusCode})');
    }

    final data = IrradianceSolaire.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
    _cache[key] = data;
    return data;
  }
}