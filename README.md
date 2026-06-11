# Döviz & Altın Cebi

Okul ödevi için geliştirilmiş Flutter uygulaması. Güncel döviz kurlarını ve
gram altın fiyatını gösterir, para birimi çevirisi yapar ve son 30 günün kur
grafiğini çizer.

## Sayfalar

1. **Kurlar** — USD, EUR, GBP, CHF, JPY ve gram altının TL karşılığı.
   Aşağı çekerek yenilenebilir; karta dokununca grafiğe gider.
2. **Çevirici** — İki para birimi arasında anlık çeviri, swap butonu ile yön
   değiştirme.
3. **Grafik** — Seçilen kurun son 30 günlük TL grafiği; en düşük, en yüksek
   ve değişim yüzdesi.

## Kullanılan API'ler

- [Frankfurter](https://frankfurter.dev) — döviz kurları (anlık + geçmiş),
  ücretsiz, API key gerektirmez.
- [gold-api.com](https://gold-api.com) — ons altın fiyatı (XAU/USD),
  ücretsiz, API key gerektirmez. Gram altın TL fiyatı uygulama içinde
  hesaplanır: `ons USD / 31.1035 × USD/TRY`.

## Çalıştırma

```bash
flutter pub get
flutter run
```

## Testler

```bash
flutter test                 # birim + widget testleri
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/app_test.dart    # gerçek API ile uçtan uca test
```

## Ekran Görüntüleri

| Kurlar | Çevirici | Grafik |
|--------|----------|--------|
| ![Kurlar](screenshots/1_kurlar.png) | ![Çevirici](screenshots/2_cevirici.png) | ![Grafik](screenshots/3_grafik.png) |
