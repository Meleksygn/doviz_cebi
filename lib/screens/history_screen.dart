import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/currencies.dart';
import '../models/historical_rate.dart';
import '../services/exchange_api_service.dart';
import '../widgets/error_retry.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.initialCode = 'USD'});

  final String initialCode;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _api = ExchangeApiService();
  late String _code;
  late Future<List<HistoricalRate>> _future;

  @override
  void initState() {
    super.initState();
    _code = widget.initialCode;
    _future = _api.fetchHistory(_code);
  }

  void _load() {
    setState(() {
      _future = _api.fetchHistory(_code);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Son 30 Gün')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _code,
              decoration: const InputDecoration(
                labelText: 'Para birimi',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final code in currencyNames.keys)
                  DropdownMenuItem(
                    value: code,
                    child: Text(
                      '${currencyFlags[code]} $code — ${currencyNames[code]}',
                    ),
                  ),
              ],
              onChanged: (v) {
                _code = v!;
                _load();
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<HistoricalRate>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError || (snapshot.data?.isEmpty ?? true)) {
                    return ErrorRetry(onRetry: _load);
                  }
                  return _HistoryChart(history: snapshot.data!);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryChart extends StatelessWidget {
  const _HistoryChart({required this.history});

  final List<HistoricalRate> history;

  @override
  Widget build(BuildContext context) {
    final values = history.map((h) => h.value).toList();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final change = (values.last - values.first) / values.first * 100;
    final formatter = NumberFormat('#,##0.00', 'tr_TR');
    final dateFmt = DateFormat('d MMM', 'tr_TR');

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Stat(label: 'En Düşük', value: '₺${formatter.format(min)}'),
            _Stat(label: 'En Yüksek', value: '₺${formatter.format(max)}'),
            _Stat(
              label: 'Değişim',
              value: '%${formatter.format(change)}',
              color: change >= 0 ? Colors.green : Colors.red,
            ),
          ],
        ),
        const SizedBox(height: 24),
        Expanded(
          child: LineChart(
            LineChartData(
              minY: min * 0.995,
              maxY: max * 1.005,
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: (history.length / 4).ceilToDouble(),
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= history.length) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        dateFmt.format(history[i].date),
                        style: const TextStyle(fontSize: 10),
                      );
                    },
                  ),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < history.length; i++)
                      FlSpot(i.toDouble(), history[i].value),
                  ],
                  isCurved: true,
                  dotData: const FlDotData(show: false),
                  color: Theme.of(context).colorScheme.primary,
                  belowBarData: BarAreaData(
                    show: true,
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.15),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        Text(
          value,
          style:
              Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
        ),
      ],
    );
  }
}
