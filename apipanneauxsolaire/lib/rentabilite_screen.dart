import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:apipanneauxsolaire/cre_service.dart';
import 'package:apipanneauxsolaire/rentabilite_calculs.dart';

class RentabiliteScreen extends StatefulWidget {
  const RentabiliteScreen({super.key});

  @override
  State<RentabiliteScreen> createState() => _RentabiliteScreenState();
}

class _RentabiliteScreenState extends State<RentabiliteScreen> {
  // Services & contrôleurs
  final _creService = CreService();
  final _coutController = TextEditingController(text: '7500');

  // Paramètres utilisateur
  double _tauxAutoconso = 0.60; // 60 %
  double _inflationElec = 0.02; // 2 % / an
  double _dernierePuissance = 3.0;

  // État API CRE
  bool _loadingCre = true;
  String? _errorCre;
  TarifCre? _tarifCre;

  @override
  void initState() {
    super.initState();
    _chargerTarifCre(); // Appel API au démarrage
  }

  @override
  void dispose() {
    _coutController.dispose();
    super.dispose();
  }

  // Récupération tarif bleu CRE
  Future<void> _chargerTarifCre() async {
    setState(() {
      _loadingCre = true;
      _errorCre = null;
    });
    try {
      final tarif = await _creService.fetchTarifOptionBase();
      if (!mounted) return;
      setState(() {
        _tarifCre = tarif;
        _loadingCre = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorCre = e.toString();
        _loadingCre = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Données partagées (Provider / Fonctionnalité 2)
    final donnees = context.watch<DonneesRecherche>();
    final kwc = donnees.puissanceKwc;
    final prodAnnuelle = donnees.productionAnnuelleKwh;

    // Sync devis auto si changement puissance Fonctionnalité 2
    if (kwc != _dernierePuissance && kwc > 0) {
      _dernierePuissance = kwc;
      _coutController.text = estimerCoutInstallation(kwc).toStringAsFixed(0);
    }

    // Parsing devis
    final cout =
        double.tryParse(_coutController.text.replaceAll(',', '.')) ?? 0.0;

    // Calcul rentabilité
    final RentabiliteResult? renta =
        (prodAnnuelle != null && _tarifCre != null && cout > 0)
            ? calculerRentabilite(
                productionAnnuelleKwh: prodAnnuelle,
                coutInstallation: cout,
                prixKwhAchat: _tarifCre!.prixKwhTtc,
                tauxAutoconsommation: _tauxAutoconso,
                inflationElectricite: _inflationElec,
              )
            : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Rentabilité (ROI)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Rappel installation (Fonctionnalité 2)
          Card(
            color: Colors.amber[50],
            child: ListTile(
              leading: const Icon(Icons.solar_power, color: Colors.orange),
              title: Text('Installation : ${kwc.toStringAsFixed(2)} kWc'),
              subtitle: Text(
                prodAnnuelle != null
                    ? 'Production estimée : ${prodAnnuelle.toStringAsFixed(0)} kWh / an'
                    : 'Choisissez un lieu dans la barre ci-dessus',
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Saisie devis
          TextField(
            controller: _coutController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Coût de l\'installation / devis (€ TTC)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          // Slider autoconsommation
          Text(
            'Taux d\'autoconsommation : ${(_tauxAutoconso * 100).round()} %',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Slider(
            value: _tauxAutoconso,
            min: 0.1,
            max: 1.0,
            divisions: 18,
            onChanged: (v) => setState(() => _tauxAutoconso = v),
          ),

          // Slider inflation électricité
          Text(
            'Évolution prix électricité : +${(_inflationElec * 100).toStringAsFixed(1)} % / an',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Slider(
            value: _inflationElec,
            min: 0.0,
            max: 0.08,
            divisions: 16,
            onChanged: (v) => setState(() => _inflationElec = v),
          ),
          const SizedBox(height: 8),

          // Zone résultats + graphique
          _afficherContenu(renta, cout),
          const SizedBox(height: 12),

          // Sources
          const Text(
            'Sources : Production (F2 / NASA POWER) • CRE Option Base via data.gouv.fr • \n*Rachat surplus 0,011 €/kWh (juin 2026)',
            style: TextStyle(fontSize: 11, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Affichage conditionnel : chargement / erreur / résultats
  Widget _afficherContenu(RentabiliteResult? renta, double cout) {
    if (_loadingCre) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_errorCre != null) {
      return Center(
        child: Column(
          children: [
            Text('Erreur API CRE : $_errorCre', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _chargerTarifCre,
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (renta == null || _tarifCre == null) {
      final ville = context.read<DonneesRecherche>().villeActuel;
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Text(
            ville.isEmpty
                ? 'Sélectionnez un lieu et configurez votre toit dans l\'onglet Solaire.'
                : 'Calcul de la production solaire en cours pour $ville...',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    // Formatage texte amortissement
    final texteAmortissement = renta.anneesAmortissement != null
        ? '${renta.anneesAmortissement!.toStringAsFixed(1)} ans'
        : '> ${RentabiliteConstants.dureeProjectionAns} ans';

    // Borne max axe Y
    final maxY = [
      cout * 1.15,
      renta.gainsCumulesParAnnee.last * 1.1,
    ].reduce((a, b) => a > b ? a : b);

    // Points graphique : gains (vert) vs coût (rouge)
    final spotsGains = List.generate(
      renta.gainsCumulesParAnnee.length,
      (i) => FlSpot(i.toDouble(), renta.gainsCumulesParAnnee[i]),
    );
    final spotsCout = [
      FlSpot(0, cout),
      FlSpot(RentabiliteConstants.dureeProjectionAns.toDouble(), cout),
    ];

    return Column(
      children: [
        // Carte résumé ROI
        Card(
          color: Colors.green[50],
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(
                  'Amortissement : $texteAmortissement',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Gain année 1 : ${renta.gainAnnee1.toStringAsFixed(0)} € '
                  '(autoconso : ${renta.economieAutoconsoAn1.toStringAsFixed(0)} €, '
                  'surplus* : ${renta.revenuReventeAn1.toStringAsFixed(0)} €)',
                  textAlign: TextAlign.center,
                ),
                Text(
                  'Tarif CRE en vigueur (6 kVA Base) : ${_tarifCre!.prixKwhTtc.toStringAsFixed(4)} €/kWh',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Graphique gains cumulés vs coût
        SizedBox(
          height: 240,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: RentabiliteConstants.dureeProjectionAns.toDouble(),
              minY: 0,
              maxY: maxY,
              gridData: const FlGridData(show: true),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                // Axe Y : k€
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    getTitlesWidget: (v, _) => Text(
                      '${(v / 1000).toStringAsFixed(1)}k€',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
                // Axe X : années
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 5,
                    getTitlesWidget: (v, _) => Text(
                      '${v.toInt()}a',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
              lineBarsData: [
                // Courbe gains cumulés
                LineChartBarData(
                  spots: spotsGains,
                  isCurved: true,
                  color: Colors.green,
                  barWidth: 3,
                  dotData: const FlDotData(show: false),
                ),
                // Seuil coût installation
                LineChartBarData(
                  spots: spotsCout,
                  isCurved: false,
                  color: Colors.red,
                  barWidth: 2,
                  dashArray: [6, 4],
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}