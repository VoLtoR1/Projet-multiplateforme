import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DonneesFavoris extends ChangeNotifier{
  List<String> _villes = [];

  List<String> get villes => List.unmodifiable(_villes);

  bool estFavori(String ville) => _villes.any((v) => v.toLowerCase() == ville.toLowerCase());

  Future<void> charger() async {
    final prefs = await SharedPreferences.getInstance();
    _villes = prefs.getStringList("favoris") ?? [];
    notifyListeners();
  }

  Future<void> mettreAjour(String ville) async {
    final nom = ville.trim();
    if( nom.isEmpty) return;
    if (estFavori(nom)){
      _villes.remove(nom);
    }
    else{
      _villes.add(nom);
    }
    await _sauvegarder();
  }

  Future<void> retirer(String ville) async {
    _villes.removeWhere((v) => v.toLowerCase() == ville.toLowerCase());
    await _sauvegarder();
  }

  Future<void> _sauvegarder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList("favoris", _villes);
    notifyListeners();
  }
}