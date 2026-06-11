import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/currencies.dart';
import '../models/historical_rate.dart';

class ExchangeApiService {
  ExchangeApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _host = 'api.frankfurter.dev';

  /// 1 birim dövizin TL karşılığı (örn. {'USD': 39.5}).
  Future<Map<String, double>> fetchLatestTryRates() async {
    final uri = Uri.https(_host, '/v1/latest', {
      'base': 'TRY',
      'symbols': currencyNames.keys.join(','),
    });
    final res = await _client.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Kur servisi hatası: ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final rates = data['rates'] as Map<String, dynamic>;
    return rates.map(
      (code, perTry) => MapEntry(code, 1 / (perTry as num).toDouble()),
    );
  }

  /// Son 30 günün TL kuru, tarihe göre artan sıralı.
  Future<List<HistoricalRate>> fetchHistory(String code) async {
    final end = DateTime.now();
    final start = end.subtract(const Duration(days: 30));
    final uri = Uri.https(_host, '/v1/${_fmt(start)}..${_fmt(end)}', {
      'base': code,
      'symbols': 'TRY',
    });
    final res = await _client.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Geçmiş kur servisi hatası: ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final rates = data['rates'] as Map<String, dynamic>;
    final history = rates.entries
        .map((e) => HistoricalRate(
              date: DateTime.parse(e.key),
              value:
                  ((e.value as Map<String, dynamic>)['TRY'] as num).toDouble(),
            ))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return history;
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
