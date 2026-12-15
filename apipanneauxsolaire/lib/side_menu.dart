import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/donnees_favoris.dart';
import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:provider/provider.dart';

class SideMenu extends StatefulWidget {
  const SideMenu({super.key});

  @override
  State<SideMenu> createState() => _SideMenuState();
}
class _SideMenuState extends State<SideMenu> {
  final _filtre = TextEditingController();
  String _texte = '';

  @override
  void dispose() {
    _filtre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final favoris = context.watch<DonneesFavoris>().villes;
    final filtres = favoris.where((v) => v.toLowerCase().contains(_texte.toLowerCase())).toList();

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            height: 60,                                   // la hauteur voulue
            width: double.infinity,
            color: Colors.amber,
            padding: const EdgeInsets.all(16),
            alignment: Alignment.bottomLeft,
            child: const Text(
              'Menu',
              style: TextStyle(fontSize: 24, color: Colors.white),
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text('Favoris', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          //si aucun favoris
          if (favoris.isEmpty)
            const ListTile(
              dense: true,
              title: Text('Aucun favori pour le moment'),
            )
          else
            if(favoris.length > 6)
            //barre de recherche si on a plus de 6 favoris
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: TextField(
                  controller: _filtre,
                  onChanged: (v) => setState(() => _texte = v.trim()),
                  decoration: const InputDecoration(
                    labelText: 'Rechercher ville',
                    border: OutlineInputBorder(),
                  )
                ),
              ),
            //affichage des 6 premiers favoris
            for (final ville in filtres.isEmpty? favoris.take(6) : filtres.take(6) )
              ListTile(
                title: Text(ville),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Retirer',
                  onPressed: () => context.read<DonneesFavoris>().mettreAjour(ville),
                ),
                //activer la recherche du favoris
                onTap: () {
                  Scaffold.of(context).closeDrawer();
                  context.read<DonneesRecherche>().rechercher(ville);
                },
              ),
              //affichage du nombre de favoris restants
              if(favoris.length > 6)
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text('... il y a encore ${favoris.length - 6} favoris ', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              
              
          ListTile(
            leading: const Icon(Icons.close),
            title: const Text('fermer'),
            onTap: () => Scaffold.of(context).closeDrawer(),  
          ),
        ],
      ),
    );
  }
}