import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffement.dart';
import 'package:fl_chart/fl_chart.dart';

class RechauffementScreen extends StatefulWidget {
  const RechauffementScreen({super.key});

  @override
  State<RechauffementScreen> createState() => _RechauffementScreenState();
}
class _RechauffementScreenState extends State<RechauffementScreen> {
  final _villeController = TextEditingController();
  Future<Rechauffement>? _rechauffement;
  bool _graphique = false;
  
  @override
  void dispose() {
    _villeController.dispose();
    super.dispose();
  }

  Widget _construire_graphique(Map<String, double> anneestemp) {
    final spots = anneestemp.entries.map((e) => FlSpot(double.parse(e.key), e.value)).toList();
    return Padding(
    padding: const EdgeInsets.fromLTRB(8, 24, 24, 12),
    child: 
      LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          minX: double.parse(anneestemp.keys.first),
          maxX: double.parse(anneestemp.keys.last),
          minY: (anneestemp.values.reduce((a, b) => a < b ? a : b)-0.2).floorToDouble(),
          maxY: (anneestemp.values.reduce((a, b) => a > b ? a : b)+0.2).ceilToDouble(),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              barWidth: 2,
              color: Colors.blue,
              dotData: FlDotData(show: false),
            )
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  return Text('${value.toStringAsFixed(1)} °C', style: const TextStyle(fontSize: 10));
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
    );
  }

  Widget _construire_cartes(Map<String, double> anneestemp) {
    return GridView.builder(
      padding: const EdgeInsets.all(4.0),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 90, // largeur max d'une carte
        mainAxisExtent: 60,     // hauteur d'une carte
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
                    '${donnes_rechauffement.key}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  Text(
                    '${donnes_rechauffement.value.toStringAsFixed(1)} °C',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ]
              )
            )
          )
        );
      }
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar : AppBar(title: const Text("Réchauffement climatique")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _villeController,
              decoration: const InputDecoration(
                labelText: 'Entrez une ville',
              ),
              onSubmitted: (value) {
                setState(() {
                  _rechauffement = fetchRechauffement(value);
                });
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<Rechauffement>(
              future: _rechauffement,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const CircularProgressIndicator();
                } 
                if (snapshot.hasError) {
                  return  Text('Erreur : ${snapshot.error}');
                }
                if (!snapshot.hasData) {
                  return const Text('Aucune donnée disponible');
                } 
                
                final rechauffement = snapshot.data!;
                return _graphique 
                  ? _construire_graphique(rechauffement.anneestemp)
                  : _construire_cartes(rechauffement.anneestemp);
              }
            )
          ),
          SwitchListTile(
            title: Text(_graphique ? 'Mode graphique' : 'Mode cartes'),
            value: _graphique,
            onChanged: (value) {
              setState(() {
                _graphique = value;
              }); 
            },
          )
        ]
      )
    );
  }

}