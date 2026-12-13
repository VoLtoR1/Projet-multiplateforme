import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:apipanneauxsolaire/geolocalisation.dart';
import 'package:apipanneauxsolaire/side_menu.dart';
import 'package:apipanneauxsolaire/donnees_favoris.dart';
// Ville recherchée, partagée par tous les écrans
class BarreVille extends StatefulWidget {
  const BarreVille({super.key});

  @override
  State<BarreVille> createState() => _BarreVilleState();
}

class _BarreVilleState extends State<BarreVille> {
  final _controller = TextEditingController();
  final MapController _controllerMap = MapController();
  Lieu? _lieu;
  bool _reduite = false;
  

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _zoomer(double delta) {
    final camera = _controllerMap.camera;
    _controllerMap.move(camera.center, (camera.zoom + delta).clamp(2.0, 19.0));
  }

  Future<void> _valider(String texte) async {
    final ville = texte.trim();
    if (ville.isEmpty) return;

    context.read<DonneesRecherche>().rechercher(ville);

    try {
      final lieux = await rechercherAdresse(ville);
      if (!mounted || lieux.isEmpty) return;

      final lieu = lieux.first;
      setState(() => _lieu = lieu);
      _controllerMap.move(lieu.position, 12);
    } catch (e) {
      debugPrint('Erreur : $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_reduite) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Agrandir',
            onPressed: () => setState(() => _reduite = false),
          ),
        ],
      );
    }
    return Material(
      color: Theme.of(context).colorScheme.primaryContainer,
      elevation: 2,
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.menu),
                    tooltip: 'Menu',
                    onPressed: () => Scaffold.of(context).openDrawer(),
                  ),
                  IconButton(
                    icon: context.watch<DonneesFavoris>().estFavori(_controller.text.trim())
                      ? const Icon(Icons.favorite, color: Colors.red)
                      : const Icon(Icons.favorite_border),
                    onPressed: _controller.text.trim()==""
                      ? null
                      : () => context.read<DonneesFavoris>().mettreAjour(_controller.text.trim()),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.search,
                      decoration: const InputDecoration(
                        labelText: 'Entrez une ville',
                        prefixIcon: Icon(Icons.search),
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _valider,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Réduire',
                    icon: const Icon(Icons.expand_less),
                    onPressed: () => setState(() => _reduite = true),
                  ),
                ],
              ),
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    children: [
                      FlutterMap(
                      mapController: _controllerMap,
                      options: MapOptions(
                        initialCenter: LatLng(47.845665, 1.939773),
                        initialZoom: 15,
                        onTap: (tapPosition, point) async {
                          try {
                            final lieu = await rechercherCoordonnees(point);
                            if (!mounted || lieu == null) return;

                            final nomVille = lieu.ville ?? lieu.libelle;

                            setState(() {
                              _lieu = lieu;
                              _controller.text = nomVille;
                            });

                            context.read<DonneesRecherche>().rechercher(nomVille);
                          } catch (e) {
                            debugPrint('Erreur : $e');
                          }
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName:
                              'net.eddbali.cours_osm.map_adresse',
                        ),
                        if (_lieu != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _lieu!.position,
                                width: 40,
                                height: 40,
                                child: const Icon(
                                  Icons.location_pin,
                                  color: Colors.red,
                                  size: 40,
                                ),
                              ),
                            ],
                          ),
                        const RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution('© OpenStreetMap contributors'),
                          ],
                        ),
                      ],
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FloatingActionButton.small(
                            heroTag: null,
                            onPressed: () => _zoomer(1),
                            child: const Icon(Icons.add),
                          ),
                          const SizedBox(height: 8),
                          FloatingActionButton.small(
                            heroTag: null,
                            onPressed: () => _zoomer(-1),
                            child: const Icon(Icons.remove),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                ),
              )
            ],
          ),
        ),
      
      );
    
  }
}