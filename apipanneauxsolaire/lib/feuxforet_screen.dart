import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffement.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';

class FeuxForetScreen extends StatefulWidget {
  const FeuxForetScreen({super.key});

  @override
  State<FeuxForetScreen> createState() => _FeuxForetScreenState();
}
class _FeuxForetScreenState extends State<FeuxForetScreen> {

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar : AppBar(title: const Text("Feux de forêts")),
      body: Column(
        children: [
          Text("bonjour"),
        ]
      )
    );
  }

}