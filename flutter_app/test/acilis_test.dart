import 'package:akilli_bitki_app/ui/leafy/acilis_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Açılış animasyonundan kareler çizer: flutter test test/acilis_test.dart --update-goldens
void main() {
  testWidgets('açılış kareleri', (tester) async {
    tester.view.physicalSize = const Size(390, 895);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(debugShowCheckedModeBanner: false, home: AcilisView()));
    await tester.runAsync(() async {
      for (final e in tester.allElements.where((e) => e.widget is Image)) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    var t = 50;
    for (final ms in [300, 1000, 1700, 2400, 3200]) {
      await tester.pump(Duration(milliseconds: ms - t));
      t = ms;
      await expectLater(find.byType(AcilisView), matchesGoldenFile('acilis_out/kare_$ms.png'));
    }
  });
}
