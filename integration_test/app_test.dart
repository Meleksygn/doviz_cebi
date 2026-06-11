import 'package:fl_chart/fl_chart.dart';
import 'package:doviz_cebi/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 500));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Widget bulunamadı: $finder');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('üç sayfa gerçek API verisiyle çalışır', (tester) async {
    await app.main();
    await tester.pump();

    // Sayfa 1: Kurlar — gerçek veriler gelene kadar bekle
    await waitFor(tester, find.text('USD'));
    expect(find.text('Amerikan Doları'), findsOneWidget);
    expect(find.text('Gram Altın'), findsOneWidget);
    expect(find.textContaining('Son güncelleme'), findsOneWidget);
    await binding.takeScreenshot('1_kurlar');

    // Sayfa 2: Çevirici — 100 TRY → USD sonucu görünmeli
    await tester.tap(find.text('Çevirici'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('TRY ='), findsOneWidget);
    expect(find.textContaining(' USD'), findsWidgets);
    await binding.takeScreenshot('2_cevirici');

    // Sayfa 3: Grafik — çizgi grafik ve istatistikler gelmeli
    await tester.tap(find.text('Grafik'));
    await waitFor(tester, find.byType(LineChart));
    expect(find.text('En Düşük'), findsOneWidget);
    expect(find.text('En Yüksek'), findsOneWidget);
    expect(find.text('Değişim'), findsOneWidget);
    await binding.takeScreenshot('3_grafik');
  });
}
