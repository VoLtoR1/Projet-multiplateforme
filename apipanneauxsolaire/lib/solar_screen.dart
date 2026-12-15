import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:apipanneauxsolaire/donnees_recherche.dart';
import 'package:apipanneauxsolaire/models/solar_data.dart';
import 'package:apipanneauxsolaire/solar_service.dart';
import 'package:apipanneauxsolaire/solar_calculs.dart';

class SolarScreen extends StatefulWidget {
  const SolarScreen({super.key});

  @override
  State<SolarScreen> createState() => _SolarScreenState();
}

class _SolarScreenState extends State<SolarScreen> {
  final _solarService = SolarService();
  final _sizeController = TextEditingController(text: '3.0');

  bool _inputIsKwc = true; // true = kWc, false = m²
  bool _loading = false;
  String? _error;
  IrradianceSolaire? _irradiance;
  String _derniereVille = '';

  static const _moisLabels = [
    'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final donnees = context.watch<DonneesRecherche>();
    final ville = donnees.villeActuel;
    if (ville.isNotEmpty &&
        (donnees.lat != 0.0 || donnees.long != 0.0) &&
        ville != _derniereVille) {
      _derniereVille = ville;
      _rechercher(donnees.lat, donnees.long);
    }
  }

  @override
  void dispose() {
    _sizeController.dispose();
    super.dispose();
  }

  Future<void> _rechercher(double lat, double lon) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await _solarService.fetchIrradiance(lat, lon);
      if (!mounted) return;
      setState(() {
        _irradiance = data;
        _loading = false;
      });
      if (data.fromCache) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Données solaires chargées depuis le cache'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
    _synchroniserProvider();
  }

  double get _currentKwc {
    final val = double.tryParse(_sizeController.text.replaceAll(',', '.')) ?? 0;
    if (val <= 0) return 0;
    return _inputIsKwc ? val : surfaceToKwc(val);
  }

  void _synchroniserProvider() {
    final kwc = _currentKwc;
    final prod = (_irradiance != null && kwc > 0)
        ? calculsProductionSolaire(
            monthlyDailyIrradiance: _irradiance!.monthlyDailyIrradiance,
            peakPowerKwc: kwc,
          ).annualKwh
        : null;

    context.read<DonneesRecherche>().majProductionSolaire(
          puissanceKwc: kwc,
          productionAnnuelleKwh: prod,
        );
  }

  @override
  Widget build(BuildContext context) {
    final result = (_irradiance != null && _currentKwc > 0)
        ? calculsProductionSolaire(
            monthlyDailyIrradiance: _irradiance!.monthlyDailyIrradiance,
            peakPowerKwc: _currentKwc,
          )
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Production Solaire')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sizeController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: _inputIsKwc
                          ? 'Puissance crête (kWc)'
                          : 'Surface de panneaux (m²)',
                    ),
                    onChanged: (_) { setState(() {}); _synchroniserProvider(); },
                  ),
                ),
                const SizedBox(width: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('kWc')),
                    ButtonSegment(value: false, label: Text('m²')),
                  ],
                  selected: {_inputIsKwc},
                  onSelectionChanged: (sel) {
                    setState(() {
                      final oldVal = double.tryParse(
                              _sizeController.text.replaceAll(',', '.')) ??
                          0;
                      _inputIsKwc = sel.first;
                      if (oldVal > 0) {
                        final converted = _inputIsKwc
                            ? surfaceToKwc(oldVal)
                            : kwcToSurface(oldVal);
                        _sizeController.text = converted.toStringAsFixed(1);
                      }
                    });
                    _synchroniserProvider();
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildBody(result),
            const SizedBox(height: 12),
            const Text(
              'Source : NASA POWER (ALLSKY_SFC_SW_DWN, climatologie) • PR = 78 %, rendement = 20 %',
              style: TextStyle(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(SolarProductionResult? result) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Erreur : $_error', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                final donnees = context.read<DonneesRecherche>();
                if (donnees.lat != 0.0 || donnees.long != 0.0) {
                  _rechercher(donnees.lat, donnees.long);
                }
              },
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }
    if (result == null) {
      return const Center(
        child: Text('Choisissez un lieu dans la barre ci-dessus.'),
      );
    }

    final maxMonth = result.monthlyKwh.values.reduce((a, b) => a > b ? a : b);

    return Column(
      children: [
        Card(
          color: Colors.amber[50],
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(
                  '${result.annualKwh.toStringAsFixed(0)} kWh / an',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
                Text(
                  'Installation : ${result.peakPowerKwc.toStringAsFixed(2)} kWc (~${result.surfaceM2.toStringAsFixed(1)} m²)',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 240,
          child: BarChart(
            BarChartData(
              maxY: (maxMonth * 1.15).ceilToDouble(),
              gridData: const FlGridData(show: true, drawVerticalLine: false),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, _) =>
                        Text(_moisLabels[val.toInt() - 1]),
                  ),
                ),
              ),
              barGroups: result.monthlyKwh.entries.map((e) {
                return BarChartGroupData(
                  x: e.key,
                  barRods: [
                    BarChartRodData(
                      toY: e.value,
                      color: Colors.orange,
                      width: 14,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}