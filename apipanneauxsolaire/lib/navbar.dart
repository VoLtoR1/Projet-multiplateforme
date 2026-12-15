import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffement_screen.dart';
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
  //indice de l'écran actuel
  int _index = 0;
  //liste des écrans
  final _ecrans = const [
    RechauffementScreen(),
    SolarScreen(),
    RentabiliteScreen(),
    FeuxForetScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          for (var i = 0; i < _ecrans.length; i++)
          //animation de tansition
            AnimatedSlide(
              offset: _index == i ? Offset.zero : const Offset(0, 0.02),
              duration: const Duration(milliseconds: 450),
              child:AnimatedOpacity(
                opacity: _index == i ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: _index != i,
                  child: _ecrans[i],
                ),
              ),
            )
        ],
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
            label: 'Feux',
          ),
        ],
      ),
    );
  }
}