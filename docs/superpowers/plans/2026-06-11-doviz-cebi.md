# Döviz & Altın Cebi Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Güncel döviz kurları + gram altın gösteren, çevirici ve 30 günlük grafik içeren 3 sayfalı Flutter ödev uygulaması.

**Architecture:** `setState` tabanlı basit state; `ExchangeRepository` tek veri kaynağı (Frankfurter + gold-api.com). Katmanlar: `models/` → `services/` → `screens/` + `widgets/`. Veritabanı ve API key yok.

**Tech Stack:** Flutter (Dart), `http`, `fl_chart`, `intl`. Test: `flutter_test` + `http/testing` MockClient.

**Spec:** `docs/superpowers/specs/2026-06-11-doviz-cebi-design.md`

---

### Task 1: Proje iskeleti

**Files:**
- Create: Flutter projesi (`/Users/suleymanbudun/Desktop/melekuygulama` içine, proje adı `doviz_cebi`)
- Modify: `pubspec.yaml`

- [ ] **Step 1: Git init + mevcut dokümanları commit'le**

```bash
cd /Users/suleymanbudun/Desktop/melekuygulama
git init
git add docs/
git commit -m "docs: add design spec and implementation plan"
```

- [ ] **Step 2: Flutter projesini mevcut klasöre oluştur**

```bash
flutter create --org com.suleymanbudun --project-name doviz_cebi --platforms ios,android .
```

Expected: "All done!" çıktısı, `lib/main.dart` oluşur.

- [ ] **Step 3: Paketleri ekle**

```bash
flutter pub add http fl_chart intl
```

Expected: `pubspec.yaml` dependencies altına üç paket eklenir.

- [ ] **Step 4: Analiz temiz mi kontrol et**

```bash
flutter analyze
```

Expected: "No issues found!"

- [ ] **Step 5: Commit**

```bash
git add -A
git commit -m "chore: scaffold Flutter project with http, fl_chart, intl"
```

---

### Task 2: Modeller — `HistoricalRate` ve para birimi sabitleri

**Files:**
- Create: `lib/models/historical_rate.dart`
- Create: `lib/models/currencies.dart`

- [ ] **Step 1: Modelleri yaz**

`lib/models/historical_rate.dart`:

```dart
class HistoricalRate {
  final DateTime date;
  final double value;

  const HistoricalRate({required this.date, required this.value});
}
```

`lib/models/currencies.dart`:

```dart
/// Uygulamada desteklenen para birimleri ve Türkçe adları.
const Map<String, String> currencyNames = {
  'USD': 'Amerikan Doları',
  'EUR': 'Euro',
  'GBP': 'İngiliz Sterlini',
  'CHF': 'İsviçre Frangı',
  'JPY': 'Japon Yeni',
};

const Map<String, String> currencyFlags = {
  'USD': '🇺🇸',
  'EUR': '🇪🇺',
  'GBP': '🇬🇧',
  'CHF': '🇨🇭',
  'JPY': '🇯🇵',
  'TRY': '🇹🇷',
};
```

- [ ] **Step 2: Analiz + commit**

```bash
flutter analyze
git add lib/models/
git commit -m "feat: add currency constants and historical rate model"
```

---

### Task 3: `ExchangeApiService` (Frankfurter)

**Files:**
- Create: `lib/services/exchange_api_service.dart`
- Test: `test/exchange_api_service_test.dart`

- [ ] **Step 1: Başarısız testi yaz**

`test/exchange_api_service_test.dart`:

```dart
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
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

```bash
flutter test test/exchange_api_service_test.dart
```

Expected: FAIL — `exchange_api_service.dart` bulunamadı.

- [ ] **Step 3: Servisi yaz**

`lib/services/exchange_api_service.dart`:

```dart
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
              value: ((e.value as Map<String, dynamic>)['TRY'] as num)
                  .toDouble(),
            ))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return history;
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
```

- [ ] **Step 4: Testlerin geçtiğini doğrula**

```bash
flutter test test/exchange_api_service_test.dart
```

Expected: All tests passed.

- [ ] **Step 5: Commit**

```bash
git add lib/services/exchange_api_service.dart test/exchange_api_service_test.dart
git commit -m "feat: add Frankfurter exchange API service"
```

---

### Task 4: `GoldApiService` + gram altın hesabı

**Files:**
- Create: `lib/services/gold_api_service.dart`
- Test: `test/gold_api_service_test.dart`

- [ ] **Step 1: Başarısız testi yaz**

`test/gold_api_service_test.dart`:

```dart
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
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

```bash
flutter test test/gold_api_service_test.dart
```

Expected: FAIL — `gold_api_service.dart` bulunamadı.

- [ ] **Step 3: Servisi yaz**

`lib/services/gold_api_service.dart`:

```dart
import 'dart:convert';

import 'package:http/http.dart' as http;

class GoldApiService {
  GoldApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _gramsPerOunce = 31.1035;

  /// Ons altının USD fiyatı (XAU/USD).
  Future<double> fetchOunceUsd() async {
    final uri = Uri.https('api.gold-api.com', '/price/XAU');
    final res = await _client.get(uri);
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
```

- [ ] **Step 4: Testlerin geçtiğini doğrula**

```bash
flutter test test/gold_api_service_test.dart
```

Expected: All tests passed.

- [ ] **Step 5: Commit**

```bash
git add lib/services/gold_api_service.dart test/gold_api_service_test.dart
git commit -m "feat: add gold price service with gram/TRY conversion"
```

---

### Task 5: `ExchangeRepository`

**Files:**
- Create: `lib/services/exchange_repository.dart`
- Test: `test/exchange_repository_test.dart`

- [ ] **Step 1: Başarısız testi yaz**

`test/exchange_repository_test.dart`:

```dart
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

    expect(repo.convert(amount: 100, from: 'TRY', to: 'USD'),
        closeTo(2.5, 0.001));
    expect(repo.convert(amount: 1, from: 'USD', to: 'TRY'),
        closeTo(40, 0.001));
    expect(repo.convert(amount: 10, from: 'USD', to: 'EUR'),
        closeTo(8, 0.001)); // 10*40/50
  });
}
```

- [ ] **Step 2: Testin başarısız olduğunu doğrula**

```bash
flutter test test/exchange_repository_test.dart
```

Expected: FAIL — `exchange_repository.dart` bulunamadı.

- [ ] **Step 3: Repository'yi yaz**

`lib/services/exchange_repository.dart`:

```dart
import 'exchange_api_service.dart';
import 'gold_api_service.dart';

/// Uygulamanın tek veri kaynağı: kurlar + gram altın.
class ExchangeRepository {
  ExchangeRepository({
    ExchangeApiService? exchangeApi,
    GoldApiService? goldApi,
  })  : _exchangeApi = exchangeApi ?? ExchangeApiService(),
        _goldApi = goldApi ?? GoldApiService();

  final ExchangeApiService _exchangeApi;
  final GoldApiService _goldApi;

  /// 1 birim dövizin TL karşılığı (örn. {'USD': 39.5}).
  Map<String, double> rates = {};

  /// Gram altının TL fiyatı; altın servisi hata verirse null kalır.
  double? gramGoldTry;

  DateTime? lastUpdated;

  Future<void> refresh() async {
    rates = await _exchangeApi.fetchLatestTryRates();
    lastUpdated = DateTime.now();
    try {
      final ounceUsd = await _goldApi.fetchOunceUsd();
      gramGoldTry = GoldApiService.gramGoldTry(
        ounceUsd: ounceUsd,
        usdTry: rates['USD']!,
      );
    } catch (_) {
      gramGoldTry = null; // altın yüklenemese de kurlar gösterilir
    }
  }

  double convert({
    required double amount,
    required String from,
    required String to,
  }) {
    double toTry(String code) => code == 'TRY' ? 1 : rates[code]!;
    return amount * toTry(from) / toTry(to);
  }
}
```

- [ ] **Step 4: Testlerin geçtiğini doğrula**

```bash
flutter test test/exchange_repository_test.dart
```

Expected: All tests passed.

- [ ] **Step 5: Commit**

```bash
git add lib/services/exchange_repository.dart test/exchange_repository_test.dart
git commit -m "feat: add exchange repository with convert and gold fallback"
```

---

### Task 6: Ortak widget'lar

**Files:**
- Create: `lib/widgets/rate_card.dart`
- Create: `lib/widgets/error_retry.dart`

- [ ] **Step 1: Widget'ları yaz**

`lib/widgets/rate_card.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RateCard extends StatelessWidget {
  const RateCard({
    super.key,
    required this.flag,
    required this.title,
    required this.subtitle,
    required this.tryValue,
    this.onTap,
  });

  final String flag;
  final String title;
  final String subtitle;
  final double? tryValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat.currency(locale: 'tr_TR', symbol: '₺');
    return Card(
      child: ListTile(
        leading: Text(flag, style: const TextStyle(fontSize: 28)),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Text(
          tryValue == null ? 'Yüklenemedi' : formatter.format(tryValue),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        onTap: onTap,
      ),
    );
  }
}
```

`lib/widgets/error_retry.dart`:

```dart
import 'package:flutter/material.dart';

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          const Text('Veriler yüklenemedi.\nİnternet bağlantını kontrol et.',
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Analiz + commit**

```bash
flutter analyze
git add lib/widgets/
git commit -m "feat: add rate card and error retry widgets"
```

---

### Task 7: Sayfa 1 — `RatesScreen`

**Files:**
- Create: `lib/screens/rates_screen.dart`

- [ ] **Step 1: Ekranı yaz**

`lib/screens/rates_screen.dart`:

```dart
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
                  child: Text(updated,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
                RateCard(
                  flag: '🥇',
                  title: 'Gram Altın',
                  subtitle: 'XAU / 31.1035 × USD',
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
```

- [ ] **Step 2: Analiz + commit**

Not: `HistoryScreen` Task 9'da yazılacağı için analiz bu aşamada import
hatası verir — Task 9 bitince `flutter analyze` temiz olmalı. Commit'i
Task 9 sonunda yap (ya da geçici olarak `history_screen.dart` boş bir
sınıfla oluştur). Tercih: Task 7-8-9'u yazıp birlikte commit'le.

---

### Task 8: Sayfa 2 — `ConverterScreen`

**Files:**
- Create: `lib/screens/converter_screen.dart`

- [ ] **Step 1: Ekranı yaz**

`lib/screens/converter_screen.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/currencies.dart';
import '../services/exchange_repository.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key, required this.repository});

  final ExchangeRepository repository;

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  final _controller = TextEditingController(text: '100');
  String _from = 'TRY';
  String _to = 'USD';

  static final _codes = ['TRY', ...currencyNames.keys];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _swap() {
    setState(() {
      final tmp = _from;
      _from = _to;
      _to = tmp;
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = widget.repository;
    final amount =
        double.tryParse(_controller.text.replaceAll(',', '.')) ?? 0;
    final hasRates = repo.rates.isNotEmpty;
    final result = hasRates
        ? repo.convert(amount: amount, from: _from, to: _to)
        : null;
    final formatter = NumberFormat('#,##0.00', 'tr_TR');

    return Scaffold(
      appBar: AppBar(title: const Text('Çevirici')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Miktar',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _currencyDropdown(_from, (v) {
                  setState(() => _from = v!);
                })),
                IconButton(
                  onPressed: _swap,
                  icon: const Icon(Icons.swap_horiz),
                  tooltip: 'Yön değiştir',
                ),
                Expanded(child: _currencyDropdown(_to, (v) {
                  setState(() => _to = v!);
                })),
              ],
            ),
            const SizedBox(height: 32),
            if (!hasRates)
              const Text('Kurlar henüz yüklenmedi.\n'
                  'Önce Kurlar sayfasını aç.')
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        '${formatter.format(amount)} $_from =',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${formatter.format(result)} $_to',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _currencyDropdown(String value, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: const InputDecoration(border: OutlineInputBorder()),
      items: [
        for (final code in _codes)
          DropdownMenuItem(
            value: code,
            child: Text('${currencyFlags[code]} $code'),
          ),
      ],
      onChanged: onChanged,
    );
  }
}
```

- [ ] **Step 2: Commit Task 9 ile birlikte yapılacak (bkz. Task 7 notu)**

---

### Task 9: Sayfa 3 — `HistoryScreen` (grafik)

**Files:**
- Create: `lib/screens/history_screen.dart`

- [ ] **Step 1: Ekranı yaz**

`lib/screens/history_screen.dart`:

```dart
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
                        '${currencyFlags[code]} $code — ${currencyNames[code]}'),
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
                  if (snapshot.hasError ||
                      (snapshot.data?.isEmpty ?? true)) {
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
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: (history.length / 4).ceilToDouble(),
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= history.length) {
                        return const SizedBox.shrink();
                      }
                      return Text(dateFmt.format(history[i].date),
                          style: const TextStyle(fontSize: 10));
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
        Text(value,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: color)),
      ],
    );
  }
}
```

- [ ] **Step 2: Analiz + üç ekranı birlikte commit'le**

```bash
flutter analyze
git add lib/screens/
git commit -m "feat: add rates, converter and history screens"
```

Expected: "No issues found!" — hata varsa düzelt, sonra commit.

---

### Task 10: `main.dart` + navigasyon

**Files:**
- Modify: `lib/main.dart` (tamamen değiştir)

- [ ] **Step 1: main.dart'ı yaz**

`lib/main.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'screens/converter_screen.dart';
import 'screens/history_screen.dart';
import 'screens/rates_screen.dart';
import 'services/exchange_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  runApp(const DovizCebiApp());
}

class DovizCebiApp extends StatelessWidget {
  const DovizCebiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Döviz & Altın Cebi',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1B5E20),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _repository = ExchangeRepository();
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      RatesScreen(repository: _repository),
      ConverterScreen(repository: _repository),
      const HistoryScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.currency_lira), label: 'Kurlar'),
          NavigationDestination(
              icon: Icon(Icons.swap_horiz), label: 'Çevirici'),
          NavigationDestination(
              icon: Icon(Icons.show_chart), label: 'Grafik'),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Eski widget testini değiştir**

`test/widget_test.dart` dosyasını sil (sayaç örneği API'siz çalışmaz) ve
yerine smoke test koy:

```dart
import 'package:doviz_cebi/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uygulama açılır ve 3 sekme görünür', (tester) async {
    await tester.pumpWidget(const DovizCebiApp());
    await tester.pump();

    expect(find.text('Kurlar'), findsOneWidget);
    expect(find.text('Çevirici'), findsOneWidget);
    expect(find.text('Grafik'), findsOneWidget);
  });
}
```

Not: Bu test gerçek API'ye istek atmaya çalışır; `flutter_test` ortamında
HTTP istekleri otomatik 400 döner, ekran hata durumuna düşer ama sekmeler
yine görünür — test bu yüzden güvenlidir.

- [ ] **Step 3: Tüm testler + analiz**

```bash
flutter analyze && flutter test
```

Expected: "No issues found!" + All tests passed.

- [ ] **Step 4: Commit**

```bash
git add -A
git commit -m "feat: wire app shell with bottom navigation"
```

---

### Task 11: Simulator doğrulaması (verification-before-completion)

- [ ] **Step 1: Tek simulator kuralını uygula ve uygulamayı başlat**

```bash
xcrun simctl shutdown all 2>/dev/null; xcrun simctl boot 604FE6D9-7F17-469D-8E1E-E2347BB67EC4
flutter run -d 604FE6D9-7F17-469D-8E1E-E2347BB67EC4
```

- [ ] **Step 2: Üç sayfayı gerçek veriyle doğrula (screenshot)**

Her sayfa için `xcrun simctl io 604FE6D9-7F17-469D-8E1E-E2347BB67EC4 screenshot <dosya>.png` al ve kontrol et:
1. Kurlar: USD/EUR/GBP/CHF/JPY + gram altın TL değerleri gerçek rakamlarla dolu mu, son güncelleme saati görünüyor mu?
2. Çevirici: 100 TRY → USD makul bir sonuç veriyor mu, swap çalışıyor mu?
3. Grafik: USD grafiği çiziliyor mu, en düşük/en yüksek/değişim dolu mu, para birimi değişince grafik güncelleniyor mu?

- [ ] **Step 3: Edge case kontrolü**

Uçak modu benzeri durum için: simulator'da uygulamayı kapatıp Mac'in
Wi-Fi'ını kapatmadan test etmek zor — bunun yerine kod incelemesiyle
`ErrorRetry` akışının her FutureBuilder'da bağlı olduğunu doğrula.

- [ ] **Step 4: Son commit**

```bash
git add -A
git commit -m "chore: final polish after simulator verification"
```

(Değişiklik yoksa bu adımı atla.)
