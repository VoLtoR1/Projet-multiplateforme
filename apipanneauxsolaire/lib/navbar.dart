import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffementscreen.dart';
import 'package:apipanneauxsolaire/solar_screen.dart';
import 'package:apipanneauxsolaire/rentabilite_screen.dart';
import 'package:apipanneauxsolaire/feuxforet_screen.dart';
// importe tes autres écrans ici

class NavigationPrincipale extends StatefulWidget {
  const NavigationPrincipale({super.key});

  @override
  State<NavigationPrincipale> createState() => _NavigationPrincipaleState();
}

class _NavigationPrincipaleState extends State<NavigationPrincipale> {
  int _index = 0;

  final _ecrans = const [
    RechauffementScreen(),
    SolarScreen(),
    RentabiliteScreen(),
    FeuxForetScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _ecrans,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.thermostat_outlined),
            selectedIcon: Icon(Icons.thermostat),
            label: 'Climat',
          ),
          NavigationDestination(
            icon: Icon(Icons.solar_power_outlined),
            selectedIcon: Icon(Icons.solar_power),
            label: 'Solaire',
          ),
          NavigationDestination(
            icon: Icon(Icons.euro_outlined),
            selectedIcon: Icon(Icons.euro),
            label: 'Rentabilité',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(Icons.local_fire_department_rounded),
            label: 'feu',
          ),
        ],
      ),
    );
  }
}