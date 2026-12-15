import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffement_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:apipanneauxsolaire/models/rechauffement_data.dart';


class RechauffementScreen extends StatefulWidget {
  const RechauffementScreen({super.key});

  @override
  State<RechauffementScreen> createState() => _RechauffementScreenState();
}
class _RechauffementScreenState extends State<RechauffementScreen> {
  Future<Rechauffement>? _rechauffement;
  bool _graphique = false;
  String _derniereVille = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    //charge la ville lat long de la nouvelle recherche
    final ville = context.watch<DonneesRecherche>().villeActuel;
    final lat = context.watch<DonneesRecherche>().lat;
    final long = context.watch<DonneesRecherche>().long;
    if (ville.isNotEmpty && ville != _derniereVille) {
      _derniereVille = ville;
      final future = fetchRechauffement(ville, lat, long);
      future.then((data) {
        if (!mounted) return;
        //message de la cache
        if (data.fromCache) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Données de réchauffement chargées depuis le cache'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }).catchError((_) {});
      _rechauffement = future;
    }
  }
  //mode graphique
  Widget _construire_graphique(Map<String, double> anneestemp) {
    //mise à point des données 
    final points = anneestemp.entries.map((e) => FlSpot(double.parse(e.key), e.value)).toList();
    //calcule des moyenne
    final mx = points.map((p) => p.x).reduce((a, b) => a + b) / points.length;
    final my = points.map((p) => p.y).reduce((a, b) => a + b) / points.length;
    //cacule de la pente
    var num_ = 0.0;
    var den = 0.0;
    for (final p in points) {
      num_ += (p.x - mx) * (p.y - my);
      den += (p.x - mx) * (p.x - mx);
    }
    final pente = num_ / den;      // °C par an
    final b = my - pente * mx;
    final parDecennie = pente * 10; // °C par décennie

    final tendance = [
      FlSpot(points.first.x, pente * points.first.x + b),
      FlSpot(points.last.x, pente * points.last.x + b),
    ];

    return Padding(
    padding: const EdgeInsets.fromLTRB(8, 24, 24, 12),
    child:Column(
      children: [
        //légende du graphe
        Text.rich(
          TextSpan(
            children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(
                Icons.square,
                color: Colors.blue,
                size: 20,
              ),
            ),
            TextSpan(text: ' : Courbe des températures °C par annnée', style: TextStyle( fontSize: 18, color: Colors.blue)),
            ],
          ),
        ),
        Text.rich(
          TextSpan(
            children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(
                Icons.square,
                color: Colors.red,
                size: 20,
              ),
            ),
            TextSpan(text: ' : Pente de la droite de tendance : ${parDecennie.toStringAsFixed(2)}°C par décennie', style: TextStyle( fontSize: 18, color: Colors.red)),
            ],
          ),
        ),
      Expanded(
        child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          minX: double.parse(anneestemp.keys.first),
          maxX: double.parse(anneestemp.keys.last),
          minY: (anneestemp.values.reduce((a, b) => a < b ? a : b)-0.2).floorToDouble(),
          maxY: (anneestemp.values.reduce((a, b) => a > b ? a : b)+0.2).ceilToDouble(),
          lineBarsData: [
            //tacer de la courbe bleu
            LineChartBarData(
              spots: points,
              isCurved: true,
              barWidth: 2,
              color: Colors.blue,
              dotData: FlDotData(show: false),
            ),
            //tacer de la courbe rouge
            LineChartBarData(
              spots: tendance,
              isCurved: false,
              barWidth: 2,
              color: Colors.red,
              dotData: FlDotData(show: false),
            )
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) => spots
                  .map((s) =>s.barIndex == 0? LineTooltipItem(
                        '${s.y.toStringAsFixed(2)} °C',
                        const TextStyle(color: Colors.blue),
                      ):null
                    )
                  .toList(),
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  return Text('${value.toStringAsFixed(2)} °C', style: const TextStyle(fontSize: 10));
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  return Text('${value.toInt()}', style: const TextStyle(fontSize: 10));
                },
              ),
            ),
          ),
        ),
      )
      )
      
    ]
    ));
  }

  Widget _construire_cartes(Map<String, double> anneestemp) {
    //calcule des moyenne des 10 première et 10 dernière années
    final temp_10_premiere = anneestemp.values.take(10).fold<double>(0, (a, b) => a + b)/10;
    final temp_10_derniere = anneestemp.values.toList().reversed.take(10).fold<double>(0, (a, b) => a + b)/10;
    final ecart = temp_10_derniere - temp_10_premiere;
    final moyenne = temp_10_premiere + ecart/2;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            'Moyenne sur les dix premières années : ${temp_10_premiere.toStringAsFixed(2)} °C\n'
            'Moyenne sur les dix dernières années : ${temp_10_derniere.toStringAsFixed(2)} °C\n'
            'Écart : ${ecart.toStringAsFixed(2)} °C',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(4.0),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 90,
              mainAxisExtent: 60,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemCount: anneestemp.length,
            itemBuilder: (context, index) {
              final donnes_rechauffement = anneestemp.entries.elementAt(index);
              return Card(
                margin: EdgeInsets.zero,
                color: Colors.blue[100],
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          donnes_rechauffement.key,
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          '${donnes_rechauffement.value.toStringAsFixed(1)} °C',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Icon(Icons.thermostat, size: 16, color: donnes_rechauffement.value <= moyenne? Colors.blue : Colors.red ,)
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar : AppBar(title: const Text("Réchauffement climatique")),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<Rechauffement>(
              future: _rechauffement,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child : CircularProgressIndicator()) ;
                } 
                if (snapshot.hasError) {
                  return  Text('Erreur : ${snapshot.error}');
                }
                if (!snapshot.hasData) {
                  return const Text('Aucune donnée disponible choisissez un autre lieu');
                } 
                
                final rechauffement = snapshot.data!;
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 600),
                  child: KeyedSubtree(
                    key: ValueKey(_graphique),
                    child: _graphique
                        ? _construire_graphique(rechauffement.anneestemp)
                        : _construire_cartes(rechauffement.anneestemp),
                  ),
                );
              }
            )
          ),
          const Text(
              'Source : NASA POWER (réanalyse MERRA-2), power.larc.nasa.gov',
              style: TextStyle(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_graphique ? 'Mode graphique' : 'Mode cartes'),
              Switch(
                value: _graphique,
                onChanged: (value) {
                  setState(() {
                    _graphique = value;
                  });
                },
              ),
            ],
          )
        ]
      )
    );
  }

}