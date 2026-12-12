import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffementscreen.dart';
import 'package:apipanneauxsolaire/barre_recherche.dart';
import 'package:apipanneauxsolaire/navbar.dart';
import 'package:provider/provider.dart';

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
              builder: (_) => Column(
                children: [
                  const BarreVille(),
                  Expanded(child: child!),
                ],
              ) 
            )
          ],
        );
      }
    );
  }
}