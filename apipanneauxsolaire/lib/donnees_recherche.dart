import 'package:flutter/foundation.dart';

class DonneesRecherche extends ChangeNotifier{
  String _villeActuel = '';

  String get villeActuel => _villeActuel;

  void rechercher(String texte) {
    final ville = texte.trim();
    if (ville.isEmpty) return;
    _villeActuel = ville;

    notifyListeners();
  }
}
