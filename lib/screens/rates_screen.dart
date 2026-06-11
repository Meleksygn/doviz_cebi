import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/currencies.dart';
import '../services/exchange_repository.dart';
import '../widgets/error_retry.dart';
import '../widgets/rate_card.dart';
import 'history_screen.dart';

class RatesScreen extends StatefulWidget {
  const RatesScreen({super.key, required this.repository});

  final ExchangeRepository repository;

  @override
  State<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends State<RatesScreen> {
  late Future<void> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = widget.repository.refresh();
  }

  Future<void> _reload() async {
    setState(() {
      _loadFuture = widget.repository.refresh();
    });
    await _loadFuture;
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;
    return Scaffold(
      appBar: AppBar(title: const Text('Döviz & Altın Cebi')),
      body: FutureBuilder<void>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorRetry(onRetry: _reload);
          }
          final updated = repo.lastUpdated == null
              ? ''
              : 'Son güncelleme: '
                  '${DateFormat('d MMMM y HH:mm', 'tr_TR').format(repo.lastUpdated!)}';
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(8),
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    updated,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                RateCard(
                  flag: '🥇',
                  title: 'Gram Altın',
                  subtitle: 'Ons fiyatından hesaplanır',
                  tryValue: repo.gramGoldTry,
                ),
                for (final code in currencyNames.keys)
                  RateCard(
                    flag: currencyFlags[code]!,
                    title: code,
                    subtitle: currencyNames[code]!,
                    tryValue: repo.rates[code],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HistoryScreen(initialCode: code),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
