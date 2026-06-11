import 'dart:convert';

import 'package:http/http.dart' as http;

class GoldApiService {
  GoldApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _gramsPerOunce = 31.1035;

  /// Ons altının USD fiyatı (XAU/USD).
  Future<double> fetchOunceUsd() async {
    final uri = Uri.https('api.gold-api.com', '/price/XAU');
    // API, Dart'ın varsayılan User-Agent'ına 429 dönüyor
    final res = await _client.get(uri, headers: {'User-Agent': 'DovizCebi/1.0'});
    if (res.statusCode != 200) {
      throw Exception('Altın servisi hatası: ${res.statusCode}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['price'] as num).toDouble();
  }

  static double gramGoldTry({
    required double ounceUsd,
    required double usdTry,
  }) =>
      ounceUsd / _gramsPerOunce * usdTry;
}
