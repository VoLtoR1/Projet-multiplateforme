import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:apipanneauxsolaire/geolocalisation.dart';
import 'package:apipanneauxsolaire/donnees_favoris.dart';
import 'package:geolocator/geolocator.dart';
// Ville recherchée, partagée par tous les écrans
class BarreVille extends StatefulWidget {
  const BarreVille({super.key});

  @override
  State<BarreVille> createState() => _BarreVilleState();
}

class _BarreVilleState extends State<BarreVille> with SingleTickerProviderStateMixin {
  final _controller = TextEditingController();
  final MapController _controllerMap = MapController();
  Lieu? _lieu;
  bool _reduite = false;
  late final AnimationController _rotation = AnimationController(vsync: this,duration: const Duration(milliseconds: 600),);
  late final DonneesRecherche _donnees;
  
  @override
  void initState() {
    super.initState();  
    //load la nouvelle recherche
    _donnees = context.read<DonneesRecherche>();
    //charger le favoris
    _donnees.addListener(_synchroniser);  
    final villes = context.read<DonneesFavoris>().villes;
    if (villes.isNotEmpty) {
      final derniere = villes.last;
      _controller.text = derniere;
      _valider(derniere);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _rotation.dispose();
    _donnees.removeListener(_synchroniser);
    super.dispose();
  }

  //faire la recherche du favoris
  Future<void> _synchroniser() async {
    final ville = _donnees.villeActuel;
    if (ville.isEmpty ||ville.toLowerCase() == _controller.text.trim().toLowerCase()) {
      return;
    }
    setState(() => _controller.text = ville);
    try {
      final lieux = await rechercherAdresse(ville);
      if (!mounted || lieux.isEmpty) return;
      setState(() => _lieu = lieux.first);
      _controllerMap.move(lieux.first.position, 12);
    } catch (e) {
      debugPrint('Erreur : $e');
    }
  }

  //messsage de permission de la géolocalisation
  void _message(String texte) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  //demande la permition plus recherche si posible de la géolocalisation
  Future<void> _maPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _message('Activer le service de localisation');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _message('Permission de localisation refusée');
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _message('Permission bloquée : autorise-la dans les réglages');
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      final point = LatLng(position.latitude, position.longitude);

      final lieu = await rechercherCoordonnees(point);   // nom de la ville
      if (!mounted || lieu == null) return;
      final nomVille = lieu.ville ?? lieu.libelle;

      setState(() {
        _lieu = lieu;
        _controller.text = nomVille;
      });
      context.read<DonneesRecherche>().rechercher(nomVille);

      try {
        _controllerMap.move(point, 12);
      } catch (_) {}
    } catch (e) {
      _message('Erreur lors de l\'obtention de la localisation');
    }
  }

  //zoom pour la carte
  void _zoomer(double delta) {
    final camera = _controllerMap.camera;
    _controllerMap.move(camera.center, (camera.zoom + delta).clamp(2.0, 19.0));
  }

  //recherche du lieu via le nom de la ville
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
  //barre de recherche réduite
  Widget _versionReduite(){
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
  //barre de recherche ouverte
  Widget _versionComplete(){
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
                    icon: RotationTransition(
                      turns: CurvedAnimation(parent: _rotation, curve: Curves.easeInOut),
                      child: Icon(
                        context.watch<DonneesFavoris>().estFavori(_controller.text.trim())
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: context.watch<DonneesFavoris>().estFavori(_controller.text.trim())
                            ? Colors.red
                            : null,
                      ),
                    ),
                    //mise à jour favoris
                    onPressed: _controller.text.trim()==""
                      ? null
                      :(){ 
                        _rotation.forward(from: 0);
                        context.read<DonneesFavoris>().mettreAjour(_controller.text.trim());
                        },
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
                        //recherche en via la carte
                        onLongPress: (tapPosition, point) async {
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
                              'net.baptkyll.projet_panneaux_solaires.map_adresse',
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
                    FloatingActionButton.small(
                      heroTag: null,
                      onPressed: _maPosition,
                      child: const Icon(Icons.my_location),
                    ),
                    const SizedBox(height: 8),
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _reduite
                ? KeyedSubtree(key: const ValueKey('reduite'), child: _versionReduite())
                : KeyedSubtree(key: const ValueKey('complete'), child: _versionComplete()),
          ),
        ),
      ),
    );
  }
}