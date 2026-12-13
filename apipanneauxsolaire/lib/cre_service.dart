import 'dart:convert';
import 'package:http/http.dart' as http;

// Modèle tarif CRE
class TarifCre {
  final double prixKwhTtc; // €/kWh TTC
  final String dateDebut;
  final int puissanceKva;

  const TarifCre({
    required this.prixKwhTtc,
    required this.dateDebut,
    required this.puissanceKva,
  });
}

// Service API CRE (via data.gouv.fr)
class CreService {
  // ID ressource Option Base
  static const String _resourceId = 'c13d05e5-9e55-4d03-bf7e-042a2ade7e49';
  final http.Client _client; // Injectable (tests MockClient)
  TarifCre? _cache;

  CreService({http.Client? client}) : _client = client ?? http.Client();

  // Récupération tarif en vigueur (défaut : 6 kVA)
  Future<TarifCre> fetchTarifOptionBase({int puissanceKva = 6}) async {
    // Retour cache
    if (_cache != null && _cache!.puissanceKva == puissanceKva) {
      return _cache!;
    }

    // Construction URL API tabulaire
    final uri = Uri.https(
      'tabular-api.data.gouv.fr',
      '/api/resources/$_resourceId/data/',
      {'page_size': '200'},
    );

    // Requête HTTP
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Erreur API CRE (${response.statusCode})');
    }

    // Décodage JSON
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final rows = json['data'] as List<dynamic>;

    // Recherche ligne active (DATE_FIN vide)
    Map<String, dynamic>? activeRow;
    for (final item in rows) {
      final row = item as Map<String, dynamic>;
      final p = int.tryParse('${row['P_SOUSCRITE']}');
      if (p != puissanceKva) continue;

      final dateFin = row['DATE_FIN'];
      if (dateFin == null || '$dateFin'.trim().isEmpty) {
        activeRow = row;
        break;
      }
      // Fallback : dernière ligne trouvée
      activeRow = row;
    }

    if (activeRow == null) {
      throw Exception('Tarif CRE introuvable pour $puissanceKva kVA');
    }

    // Parsing prix (virgule -> point)
    final rawPrix = '${activeRow['PART_VARIABLE_TTC']}'.replaceAll(',', '.');
    final prix = double.parse(rawPrix);

    // Mise en cache + retour
    _cache = TarifCre(
      prixKwhTtc: prix,
      dateDebut: '${activeRow['DATE_DEBUT'] ?? ''}',
      puissanceKva: puissanceKva,
    );
    return _cache!;
  }
}