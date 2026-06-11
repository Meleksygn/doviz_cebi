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
