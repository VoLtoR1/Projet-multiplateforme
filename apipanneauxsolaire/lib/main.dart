import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:apipanneauxsolaire/donnees_favoris.dart';
import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/rechauffement_screen.dart';
import 'package:apipanneauxsolaire/barre_recherche.dart';
import 'package:apipanneauxsolaire/navbar.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:apipanneauxsolaire/side_menu.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  await dotenv.load();
  final favoris = DonneesFavoris();
  await favoris.charger();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DonneesRecherche()),
        ChangeNotifierProvider.value(value: favoris),
      ],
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
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const NavigationPrincipale(),
      builder: (context, child) {
        return Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (_) => Scaffold(
                resizeToAvoidBottomInset: false,   // l'écran du dessous gère déjà le clavier
                drawer: const SideMenu(),
                body: Column(
                  children: [
                    const BarreVille(),
                    Expanded(child: child!),
                  ],
                ),
              ),
            ),
          ],
        );
      }
    );
  }
}