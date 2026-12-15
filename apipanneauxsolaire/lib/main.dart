import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:apipanneauxsolaire/donnees_favoris.dart';
import 'package:flutter/material.dart';
import 'package:apipanneauxsolaire/barre_recherche.dart';
import 'package:apipanneauxsolaire/navbar.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:apipanneauxsolaire/side_menu.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

Future<void> main() async {
  await dotenv.load();
  final favoris = DonneesFavoris();
  //charge les favoris
  await favoris.charger();
  runApp(
    //lancement des providers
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
      //langue française
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      //homme pour la barre de navigation
      home: const NavigationPrincipale(),
      builder: (context, child) {
        return Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (_) => Scaffold(
                resizeToAvoidBottomInset: false, 
                //création du menu 
                drawer: const SideMenu(),
                body: Column(
                  children: [
                    //création de la barre de navigation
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