import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/feuxforet_service.dart';
import 'package:apipanneauxsolaire/models/feuxforet_data.dart';
import 'package:provider/provider.dart';
import 'dart:math'; 



class FeuxForetScreen extends StatefulWidget {
  const FeuxForetScreen({super.key});

  @override
  State<FeuxForetScreen> createState() => _FeuxForetScreenState();
}
class _FeuxForetScreenState extends State<FeuxForetScreen> {
  Future<List<Feuxforet>>? _tabfeuxforet;
  DateTimeRange? _periode;
  Feuxforet? _feuSelectionne;
  String _derniereVille = '';
  double _long = 0.0;
  double _lat = 0.0;
  double _rayon = 0.0;
  bool _zommed = false;
  final MapController _controllerMap = MapController();
  
  Future<List<Feuxforet>>? _lancerRequete(DonneesRecherche d) {
    final p = _periode;
    if (p == null || d.villeActuel.isEmpty) return null;
    final future = fetchFeuxforet(
      d.villeActuel,
      DateTime.utc(p.start.year, p.start.month, p.start.day),
      DateTime.utc(p.end.year, p.end.month, p.end.day),
      d.lat,
      d.long,
      rayonKm: _rayon,
    );
    future.then((feux) {
      if (!mounted) return;
      if (feux.isNotEmpty && feux.first.fromCache) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Données feux de forêt chargées depuis le cache'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }).catchError((_) {});
    return future;
  }


  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    //chargement des nouvelle données de recherche
    final d = context.watch<DonneesRecherche>();

    if (d.villeActuel.isNotEmpty &&
        (d.lat != 0.0 || d.long != 0.0) &&
        (d.villeActuel != _derniereVille)) {
      _derniereVille = d.villeActuel;
      _lat = d.lat;
      _long = d.long;
      _rayon = d.rayon;
      _feuSelectionne = null;
      _zommed = false;
      _tabfeuxforet = _lancerRequete(d);
    }
  }

  //recupaire la date du widget date et lance la requête
  Future<void> _periodeInput() async {
    final p = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2012),
      lastDate: DateTime.now(),
      initialEntryMode: DatePickerEntryMode.input,
    );
    if (p == null) return;
    final d = context.read<DonneesRecherche>();
    setState(() {
      _periode = p;
      _tabfeuxforet = _lancerRequete(d);
    });
  } 
  //applique le zoom pour afficher un feu
  void _zoomeRecherche() {
    _controllerMap.fitCamera(CameraFit.bounds(bounds: limitesZone(_lat, _long, _rayon),padding: const EdgeInsets.all(16)));
    setState(() {
      _zommed = false;
    });
  } 

  //cacule de le rectangle pour la recherche
  LatLngBounds limitesZone(double lat, double lon, double rayonKm) {
    final dLat = rayonKm / 111.0;
    final dLon = rayonKm / (111.0 * cos(lat * pi / 180));

    return LatLngBounds(LatLng(lat - dLat, lon - dLon), LatLng(lat + dLat, lon + dLon),
    );
  }
  @override
  Widget build(BuildContext context) {
    final ville = context.watch<DonneesRecherche>().villeActuel;

    return Scaffold(
      appBar: AppBar(title: const Text('Feux de forêts')),
      body: _periode == null
          ? Center(
              child:
              Column(
                children: [
                  const SizedBox(height: 16),
                  Text(
                    'Choisissez une période et le lieu rechercher pour obtenir la carte des feux de forets de la zone'
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _periodeInput,
                    child: const Text('Choisir les dates'),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Image.asset(
                      'images/feuxForet.png',
                      fit: BoxFit.contain,          // l'image entière, sans déformation
                      width: double.infinity,
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ville.isEmpty
                      ? const Center(child: Text('Saisis une ville dans la barre'))
                      //construction des données de la requête
                      : FutureBuilder<List<Feuxforet>>(
                          future: _tabfeuxforet,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (snapshot.hasError) {
                              return Center(child: Text('Erreur : ${snapshot.error}'));
                            }

                            final feux = snapshot.data ?? [];
                            if (feux.isEmpty) {
                              return Center(
                                child:
                                Column(
                                  children: [
                                    const SizedBox(height: 16),
                                    Text(
                                      'Acune déctection durant cette période dans cette zone'
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      onPressed: _periodeInput,
                                      child: const Text('Modifier les dates'),
                                    ),
                                    const SizedBox(height: 16),
                                    Expanded(
                                      child: Image.asset(
                                        'images/feuxForet.png',
                                        fit: BoxFit.contain,          // l'image entière, sans déformation
                                        width: double.infinity,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                            //calcule du nombre de feu par jour
                            final parJour = <String, int>{};
                            for (final f in feux) {
                              parJour[f.date] = (parJour[f.date] ?? 0) + 1;
                            }
                            //calcule du jour avec le plus de feu
                            final jourActif = parJour.entries.reduce((a, b) => a.value >= b.value ? a : b);
                            //cacule du prf le plus fort
                            final plusFort = feux.reduce((a, b) => a.prf > b.prf ? a : b);

                            return Column(
                              children: [
                                ElevatedButton(
                                  onPressed: _periodeInput,
                                  child: const Text('Modifier les dates'),
                                ),
                                Row(
                                  children: [
                                    //phrase d'information des données de la requête
                                    Expanded( 
                                      child : Card(
                                        elevation: 4,
                                        color: const Color.fromARGB(255, 189, 61, 52),
                                        margin: const EdgeInsets.all(8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                          side: const BorderSide(color: Colors.black, width: 2),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxHeight: MediaQuery.of(context).size.height * 0.25,
                                            ),
                                            child: SingleChildScrollView(
                                              child: Text(
                                                '${feux.length} détections de feux de forêts ont été relevées à $_derniereVille '
                                                'dans un périmètre de ${_rayon.round()} km, dans la péridode du ${_periode!.start.toString().split(' ').first}'
                                                ' à ${_periode!.end.toString().split(' ').first}. La plus intense, de ${plusFort.prf.toStringAsFixed(1)} MW, '
                                                'date du ${plusFort.date} à '
                                                '${plusFort.heur.substring(0, 2)} h ${plusFort.heur.substring(2)} UTC. '
                                                'Le jour le plus actif est le ${jourActif.key}, '
                                                'avec ${jourActif.value} détections.',
                                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            
                                Expanded(
                                  child: Stack(
                                    children: [
                                      //map des feux de forets
                                      FlutterMap(
                                        mapController: _controllerMap,
                                        options: MapOptions(
                                          initialCenter: LatLng(_lat, _long),
                                          initialZoom: 10,
                                          onMapReady: () {
                                            _controllerMap.fitCamera(
                                              //calcule le zoom selon le rectangle donner
                                              CameraFit.bounds(
                                                bounds: limitesZone(_lat, _long, _rayon),
                                                padding: const EdgeInsets.all(16),
                                              ),
                                            );
                                          },
                                        ),
                                        children: [
                                          TileLayer(
                                            urlTemplate:
                                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                            userAgentPackageName:
                                                'net.baptkyll.projet_panneaux_solaires.map_adresse',
                                          ),
                                          if (feux != null)
                                          
                                            MarkerLayer(
                                              markers: feux
                                                .map(
                                                  (f) => Marker(
                                                    point: LatLng(f.latitude, f.longitude),
                                                    width: _zommed? 40 : 20,
                                                    height: _zommed? 40 : 20,
                                                    child:Tooltip(
                                                        message: '${f.prf.toStringAsFixed(1)} MW\n''${f.date} ${f.heur.substring(0, 2)}:${f.heur.substring(2)} UTC',
                                                        waitDuration: const Duration(milliseconds: 200),
                                                      child :GestureDetector(
                                                        onTap: () {
                                                          _controllerMap.move(LatLng(f.latitude, f.longitude), 14,);
                                                          setState(() {
                                                            _zommed = true;
                                                            _feuSelectionne = f;
                                                          });
                                                        },
                                                        child : Icon(
                                                          Icons.local_fire_department,
                                                          color: couleur(f.prf),
                                                          size: _zommed? 40 : 20,
                                                        )
                                                      )
                                                    ),
                                                  ),
                                                )
                                              .toList(),
                                            ),
                                          const RichAttributionWidget(
                                            attributions: [
                                              TextSourceAttribution('© OpenStreetMap contributors'),
                                            ],
                                          ),
                                        ],
                                      ),
                                      //légende de la carte
                                      Positioned(
                                        left: 8,
                                        bottom: 8,
                                        child: Card(
                                          color: const Color.fromARGB(255, 189, 61, 52),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                            side: const BorderSide(color: Colors.black, width: 2),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(8),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text('WH : puissance énergétique en watt par heur',
                                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9)),
                                                const Text('UTC : sytème horaire internationnale',
                                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9)),
                                                Text.rich(
                                                  TextSpan(
                                                    children: [
                                                      WidgetSpan(
                                                        alignment: PlaceholderAlignment.middle,
                                                        child: Icon(
                                                          Icons.local_fire_department,
                                                          color: couleur(2.0),
                                                          size: 10,
                                                        ),
                                                      ),
                                                      const TextSpan(text: ' : > 4.0 WH', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9)),
                                                    ],
                                                  ),
                                                ),
                                                Text.rich(
                                                  TextSpan(
                                                    children: [
                                                      WidgetSpan(
                                                        alignment: PlaceholderAlignment.middle,
                                                        child: Icon(
                                                          Icons.local_fire_department,
                                                          color: couleur(5.0),
                                                          size: 10,
                                                        ),
                                                      ),
                                                      const TextSpan(text: ' : 4.0-7.99 WH', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9)),
                                                    ],
                                                  ),
                                                ),
                                                Text.rich(
                                                  TextSpan(
                                                    children: [
                                                      WidgetSpan(
                                                        alignment: PlaceholderAlignment.middle,
                                                        child: Icon(
                                                          Icons.local_fire_department,
                                                          color: couleur(9.0),
                                                          size: 10,
                                                        ),
                                                      ),
                                                      const TextSpan(text: ' : 8.0-19.99 WH', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9)),
                                                    ],
                                                  ),
                                                ),
                                                Text.rich(
                                                  TextSpan(
                                                    children: [
                                                      WidgetSpan(
                                                        alignment: PlaceholderAlignment.middle,
                                                        child: Icon(
                                                          Icons.local_fire_department,
                                                          color: couleur(30.0),
                                                          size: 10,
                                                        ),
                                                      ),
                                                      const TextSpan(text: ' : < 20 WH', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ) 
                                  
                                ),
                                if (_feuSelectionne != null)
                                  Card(
                                    margin: const EdgeInsets.all(8),
                                    color : Colors.grey,
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.local_fire_department,
                                            color: couleur(_feuSelectionne!.prf),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              'Détection du ${(_feuSelectionne!.date)} à '
                                              '${_feuSelectionne!.heur.substring(0, 2)} h '
                                              '${_feuSelectionne!.heur.substring(2)} UTC\n'
                                              'Puissance : ${_feuSelectionne!.prf.toStringAsFixed(1)} MW\n'
                                              'Position : ${_feuSelectionne!.latitude.toStringAsFixed(4)}, '
                                              '${_feuSelectionne!.longitude.toStringAsFixed(4)}',
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.close),
                                            tooltip: 'Fermer',
                                            onPressed: () => setState((){
                                              _zoomeRecherche();
                                              _feuSelectionne = null;
                                            }),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const Text(
                                      'Source : NASA FIRMS (satellite VIIRS), firms.modaps.eosdis.nasa.gov',
                                      style: TextStyle(fontSize: 11, color: Colors.grey),
                                      textAlign: TextAlign.center,
                                  ),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

Color couleur(double prf) {
  if (prf >= 20) return const Color.fromARGB(255, 142, 11, 2);
  if (prf >= 8) return Colors.red;
  if (prf >= 4) return Colors.orange;
  return Colors.yellow;
}
