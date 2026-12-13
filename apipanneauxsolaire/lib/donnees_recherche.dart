import 'package:flutter/foundation.dart';

class DonneesRecherche extends ChangeNotifier {
  String _villeActuel = '';
  double _puissanceKwc = 3.0;
  double? _productionAnnuelleKwh;

  String get villeActuel => _villeActuel;
  double get puissanceKwc => _puissanceKwc;
  double? get productionAnnuelleKwh => _productionAnnuelleKwh;

  void rechercher(String texte) {
    final ville = texte.trim();
    if (ville.isEmpty) return;
    _villeActuel = ville;
    _productionAnnuelleKwh = null; // réinitialise en attendant le nouveau calcul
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