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
