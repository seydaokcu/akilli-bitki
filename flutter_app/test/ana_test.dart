import 'package:akilli_bitki_app/ui/leafy/ana_sayfa_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Ana sayfayı (canlı saksı) çizer: flutter test test/ana_test.dart --update-goldens
void main() {
  setUpAll(() async {
    final f = FontLoader('PlusJakartaSans');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      f.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
    }
    await f.load();
  });
  testWidgets('ana sayfa', (tester) async {
    tester.view.physicalSize = const Size(390, 1010);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, home: AnaSayfaView(
      ad: 'Erdem',
      bildirim: 4,
      kartAlt: '2 bitkin sulama bekliyor.',
      canli: 'Canlı · 2 dk önce',
      bitkiler: const [
        AnaBitki(ad: 'Monstera Deliciosa', durum: 'Sulama zamanı', susadi: true, nem: 18, foto: AssetImage('assets/ana/monstera.webp')),
        AnaBitki(ad: 'Pothos', durum: '3 gün sonra', durumIkon: true, nem: 46, foto: AssetImage('assets/ana/pothos.webp')),
        AnaBitki(ad: 'Kaktüs', durum: '7 gün sonra', nem: 12, ideal: (10, 30), foto: AssetImage('assets/ana/kaktus.webp')),
      ],
      gorevler: const [
        AnaGorev(baslik: 'Monstera’yı sula', alt: 'Salon'),
        AnaGorev(baslik: 'Pothos’un kuru yapraklarını temizle', alt: 'Çalışma Odası', su: false),
      ],
      onNav: (_) {},
      onTumBitkiler: () {},
      onTumGorevler: () {},
      hafta: const [
        AnaHaftaGunu(kisa: 'Pzt', gun: 12, yuz: 'assets/takvim/uykulu.webp'),
        AnaHaftaGunu(kisa: 'Sal', gun: 13, yuz: 'assets/takvim/gunes.webp'),
        AnaHaftaGunu(kisa: 'Çar', gun: 14, yuz: 'assets/takvim/pembe.webp'),
        AnaHaftaGunu(kisa: 'Per', gun: 15, yuz: 'assets/takvim/mavi.webp'),
        AnaHaftaGunu(kisa: 'Cum', gun: 16, yuz: 'assets/takvim/kizgin.webp'),
        AnaHaftaGunu(kisa: 'Cmt', gun: 17, yuz: 'assets/takvim/gulen.webp', bugun: true),
        AnaHaftaGunu(kisa: 'Paz', gun: 18),
      ],
    )));
    await tester.runAsync(() async {
      for (final e in tester.allElements.where((e) => e.widget is Image)) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await expectLater(find.byType(AnaSayfaView), matchesGoldenFile('ana_out/ana_sayfa.png'));
  });
}