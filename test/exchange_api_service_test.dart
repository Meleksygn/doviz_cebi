import 'dart:convert';

import 'package:doviz_cebi/services/exchange_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('fetchLatestTryRates', () {
    test('TRY bazlı kurları 1 birim = X TL olarak çevirir', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'api.frankfurter.dev');
        expect(request.url.queryParameters['base'], 'TRY');
        return http.Response(
          jsonEncode({
            'base': 'TRY',
            'rates': {'USD': 0.025, 'EUR': 0.020},
          }),
          200,
        );
      });
      final service = ExchangeApiService(client: client);

      final rates = await service.fetchLatestTryRates();

      expect(rates['USD'], closeTo(40.0, 0.001)); // 1 / 0.025
      expect(rates['EUR'], closeTo(50.0, 0.001)); // 1 / 0.020
    });

    test('hata kodunda exception fırlatır', () async {
      final client = MockClient((_) async => http.Response('oops', 500));
      final service = ExchangeApiService(client: client);

      expect(service.fetchLatestTryRates, throwsException);
    });
  });

  group('fetchHistory', () {
    test('tarihli kurları HistoricalRate listesine çevirir', () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['base'], 'USD');
        expect(request.url.queryParameters['symbols'], 'TRY');
        return http.Response(
          jsonEncode({
            'rates': {
              '2026-06-10': {'TRY': 39.5},
              '2026-06-09': {'TRY': 39.2},
            },
          }),
          200,
        );
      });
      final service = ExchangeApiService(client: client);

      final history = await service.fetchHistory('USD');

      expect(history, hasLength(2));
      // Tarihe göre artan sıralı olmalı
      expect(history.first.date.isBefore(history.last.date), isTrue);
      expect(history.first.value, 39.2);
      expect(history.last.value, 39.5);
    });
  });
}
