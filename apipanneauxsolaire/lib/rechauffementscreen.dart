import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffement.dart';

class RechauffementScreen extends StatefulWidget {
  const RechauffementScreen({super.key});

  @override
  State<RechauffementScreen> createState() => _RechauffementScreenState();
}
class _RechauffementScreenState extends State<RechauffementScreen> {
  final _villeController = TextEditingController();
  Future<Rechauffement>? _rechauffement;
  
  @override
  void dispose() {
    _villeController.dispose();
    super.dispose();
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
                return ListView(
                  children: rechauffement.anneestemp.entries.map((entry) {
                    return ListTile(
                      title: Text('Année : ${entry.key}'),
                      subtitle: Text('Température moyenne : ${entry.value.toStringAsFixed(2)} °C'),
                    );
                  }).toList(),
                );
              },
            ),
          )
        ],
      ),
    );
  }
  
}