import 'dart:convert';

import 'package:doviz_cebi/services/exchange_api_service.dart';
import 'package:doviz_cebi/services/exchange_repository.dart';
import 'package:doviz_cebi/services/gold_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ExchangeRepository _repoWith({required bool goldFails}) {
  final exchangeClient = MockClient((_) async => http.Response(
        jsonEncode({
          'rates': {'USD': 0.025, 'EUR': 0.020},
        }),
        200,
      ));
  final goldClient = MockClient((_) async => goldFails
      ? http.Response('oops', 500)
      : http.Response(jsonEncode({'price': 3110.35}), 200));
  return ExchangeRepository(
    exchangeApi: ExchangeApiService(client: exchangeClient),
    goldApi: GoldApiService(client: goldClient),
  );
}

void main() {
  test('refresh kurları ve gram altını doldurur', () async {
    final repo = _repoWith(goldFails: false);

    await repo.refresh();

    expect(repo.rates['USD'], closeTo(40.0, 0.001));
    expect(repo.gramGoldTry, closeTo(4000, 0.01));
    expect(repo.lastUpdated, isNotNull);
  });

  test('altın hatası kurları engellemez', () async {
    final repo = _repoWith(goldFails: true);

    await repo.refresh();

    expect(repo.rates['USD'], closeTo(40.0, 0.001));
    expect(repo.gramGoldTry, isNull);
  });

  test('convert iki para birimi arasında çevirir', () async {
    final repo = _repoWith(goldFails: false);
    await repo.refresh();

    expect(
        repo.convert(amount: 100, from: 'TRY', to: 'USD'), closeTo(2.5, 0.001));
    expect(repo.convert(amount: 1, from: 'USD', to: 'TRY'), closeTo(40, 0.001));
    expect(repo.convert(amount: 10, from: 'USD', to: 'EUR'),
        closeTo(8, 0.001)); // 10*40/50
  });
}
