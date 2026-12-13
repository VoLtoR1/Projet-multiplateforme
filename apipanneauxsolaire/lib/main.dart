import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffementscreen.dart';
import 'package:apipanneauxsolaire/barre_recherche.dart';
import 'package:apipanneauxsolaire/navbar.dart';
import 'package:provider/provider.dart';
import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:apipanneauxsolaire/barre_recherche.dart';
import 'package:apipanneauxsolaire/rechauffementscreen.dart';
import 'package:apipanneauxsolaire/solar_screen.dart'; // ajuste le chemin si besoin

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => DonneesRecherche(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const NavigationPrincipale(),
      builder: (context, child){
        return Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (_) => SafeArea(
                child: Column(
                  children: [
                    const BarreVille(),
                    Expanded(child: child!),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class HomeNavigation extends StatefulWidget {
  const HomeNavigation({super.key});

  @override
  State<HomeNavigation> createState() => _HomeNavigationState();
}

class _HomeNavigationState extends State<HomeNavigation> {
  int _index = 0;

  final _screens = const [
    RechauffementScreen(),
    SolarScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.thermostat),
            label: 'Climat',
          ),
          NavigationDestination(
            icon: Icon(Icons.solar_power),
            label: 'Solaire',
          ),
        ],
      ),
    );
  }
}