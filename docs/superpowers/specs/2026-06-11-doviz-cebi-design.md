# Döviz & Altın Cebi — Tasarım Dokümanı

**Tarih:** 2026-06-11
**Proje:** Okul ödevi — en az 3 sayfa + API kullanan Flutter uygulaması
**Proje adı:** `doviz_cebi`

## Amaç

Güncel döviz kurlarını ve altın fiyatını gösteren, çeviri yapan ve geçmiş
grafiği sunan basit, işlevsel bir mobil uygulama. Ödev şartlarını (3+ sayfa,
API kullanımı) sade ve sağlam bir mimariyle karşılar.

## Kullanılan API'ler

| API | Amaç | Key | Endpoint |
|-----|------|-----|----------|
| Frankfurter | Döviz kurları (anlık + geçmiş) | Yok | `https://api.frankfurter.dev/v1/latest?base=TRY` ve `/v1/2026-05-12..2026-06-11?base=USD&symbols=TRY` |
| gold-api.com | Ons altın fiyatı (XAU/USD) | Yok | `https://api.gold-api.com/price/XAU` |

Gram altın TL fiyatı uygulama içinde hesaplanır:
`(ons USD fiyatı / 31.1035) × USD/TRY kuru`

## Sayfalar

### 1. Kurlar (Ana sayfa)
- USD, EUR, GBP, CHF, JPY ve gram altının TL karşılığı kart listesi
- Üstte son güncelleme saati
- Pull-to-refresh ile yenileme
- Karta tıklayınca o kurun grafik sayfası açılır (altın hariç — altında
  geçmiş veri yok, altın kartı tıklanamaz)

### 2. Çevirici
- Miktar girişi (sayısal klavye)
- Kaynak ve hedef para birimi seçimi (TRY, USD, EUR, GBP, CHF, JPY)
- Swap butonu ile yön değiştirme
- Sonuç anlık hesaplanır (ana sayfada çekilen kurlar kullanılır,
  ekstra API çağrısı yapılmaz)

### 3. Geçmiş Grafik
- Seçilen kurun son 30 günlük TL grafiği (`fl_chart` çizgi grafik)
- En yüksek / en düşük / değişim yüzdesi özeti
- Para birimi seçici (grafik sayfası bağımsız da açılabilir)

Navigasyon: `BottomNavigationBar` ile 3 sekme.

## Mimari

- **State yönetimi:** `setState` + basit bir `ExchangeRepository` sınıfı.
  Karmaşık state çözümü kullanılmaz (YAGNI).
- **Katmanlar:**
  - `lib/models/` — `Rate`, `HistoricalRate` veri sınıfları
  - `lib/services/` — `ExchangeApiService` (Frankfurter), `GoldApiService`
  - `lib/screens/` — `RatesScreen`, `ConverterScreen`, `HistoryScreen`
  - `lib/widgets/` — `RateCard`, ortak hata/yükleme widget'ları
- **Paketler:** `http`, `fl_chart`, `intl`
- Veritabanı yok, kullanıcı kaydı yok, API key yok.

## Hata Yönetimi

- İnternet yok / API hatası → ikon + açıklayıcı Türkçe mesaj + "Tekrar Dene"
  butonu
- Altın API'si başarısız olursa kur listesi yine gösterilir, altın kartı
  "yüklenemedi" durumuna düşer (tek hata tüm sayfayı bozmaz)
- Yükleme sırasında `CircularProgressIndicator`

## Test ve Doğrulama

- `flutter analyze` temiz
- Model parse'ları için birim testler (API JSON → model)
- iPhone 17 simulator'da 3 sayfanın da gerçek API verisiyle çalıştığının
  görsel doğrulaması (screenshot)

## Kapsam Dışı (YAGNI)

- Favoriler, bildirimler, widget'lar, dark mode özelleştirmesi
- Kur alarmı, offline cache
- Store yayını (sadece ödev teslimi)
