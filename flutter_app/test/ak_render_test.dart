// Seçenek 1 ekranlarını 390×H boyutunda PNG'ye çizer (Figma ile karşılaştırma için).
// Çalıştırma: flutter test test/ak_render_test.dart --update-goldens
import 'package:akilli_bitki_app/ui/ak/ak_catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _fonts() async {
  final l = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Italic', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    l.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
  }
  await l.load();
  final g = FontLoader('GlyphFallback')..addFont(rootBundle.load('assets/fonts/NotoSansSymbols-Regular.ttf'));
  await g.load();
}

void main() {
  setUpAll(_fonts);
  for (final e in akCatalog.entries) {
    testWidgets('ak: ${e.key}', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(390, e.value.$1);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, home: e.value.$2()));
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 400));
        final ctx = tester.element(find.byType(Scaffold).first);
        for (final i in ['aloe', 'aloe_susuz', 'pothos', 'fern', 'monstera']) {
          await precacheImage(AssetImage('assets/images/$i.png'), ctx);
        }
      });
      await tester.pump(const Duration(milliseconds: 500));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('ak_out/${e.key}.png'));
    });
  }
}
