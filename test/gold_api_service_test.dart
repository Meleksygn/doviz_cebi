import 'dart:convert';

import 'package:doviz_cebi/services/gold_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('fetchOunceUsd fiyatı parse eder', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'api.gold-api.com');
      return http.Response(
        jsonEncode({'name': 'Gold', 'price': 3110.35}),
        200,
      );
    });
    final service = GoldApiService(client: client);

    expect(await service.fetchOunceUsd(), 3110.35);
  });

  test('hata kodunda exception fırlatır', () async {
    final client = MockClient((_) async => http.Response('oops', 500));
    final service = GoldApiService(client: client);

    expect(service.fetchOunceUsd, throwsException);
  });

  test('gramGoldTry ons fiyatını gram TL fiyatına çevirir', () {
    // 3110.35 USD/ons, 1 ons = 31.1035 gram → 100 USD/gram → 4000 TL/gram
    final result = GoldApiService.gramGoldTry(ounceUsd: 3110.35, usdTry: 40);
    expect(result, closeTo(4000, 0.01));
  });
}
