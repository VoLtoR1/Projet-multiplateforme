import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:apipanneauxsolaire/barre_recherche.dart';
import 'package:apipanneauxsolaire/navbar.dart';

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

