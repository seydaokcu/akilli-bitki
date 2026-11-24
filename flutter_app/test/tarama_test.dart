import 'dart:io';

import 'package:akilli_bitki_app/ui/leafy/analiz_view.dart';
import 'package:akilli_bitki_app/ui/leafy/tanima_view.dart';
import 'package:akilli_bitki_app/ui/leafy/tarama_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Tarama ve analiz sonucu ekranlarını çizer: flutter test test/tarama_test.dart --update-goldens
void main() {
  setUpAll(() async {
    final f = FontLoader('PlusJakartaSans');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      f.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
    }
    await f.load();
  });

  Future<void> ciz(WidgetTester tester, Widget w, Size size, String ad) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, home: w));
    await tester.runAsync(() async {
      for (final e in tester.allElements.where((e) => e.widget is Image)) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byWidget(w), matchesGoldenFile('tarama_out/$ad.png'));
  }

  testWidgets('tarama', (tester) async {
    await ciz(tester, TaramaView(preview: Image.memory(File('test/tarama_zemin_test.jpg').readAsBytesSync(), fit: BoxFit.cover), mode: 1), const Size(390, 957), 'tarama');
  });
  testWidgets('analiz', (tester) async {
    await ciz(tester, const AnalizSonucView(
      baslik: 'Yaprak lekesi',
      tur: 'Fungal (Mantar)',
      mantar: true,
      olasilik: 92,
      asset: 'assets/ana/pothos.webp',
      aciklama: 'Yapraklarda görülen kahverengi veya sarı lekeler, genellikle mantar kaynaklı bir hastalıktır. Yetersiz hava sirkülasyonu ve fazla nem tetikleyebilir.',
      cozumler: ['Hastalıklı yaprakları temizleyin', 'Sulama sıklığını azaltın', 'Bitkiyi daha iyi havalandırılan bir alana alın', 'Gerekirse fungisit kullanın'],
    ), const Size(390, 1100), 'analiz');
  });
  testWidgets('tanima', (tester) async {
    await ciz(tester, const TanimaSonucView(
      ad: 'Deve Tabanı',
      latin: 'Monstera deliciosa',
      guven: 93,
      asset: 'assets/ana/monstera.webp',
      bilgiler: [('Işık', 'Aydınlık, dolaylı güneş ışığı'), ('Sulama', 'Toprak kurudukça haftada 1-2 kez'), ('Toprak', 'Geçirgen torf karışımı'), ('Boy', '1-3 metre')],
      hakkinda: 'Geniş ve delikli yapraklarıyla popüler bir salon bitkisidir.',
      olasiliklar: [('Philodendron', 'Philodendron bipinnatifidum', 3), ('Salon Sarmaşığı', 'Epipremnum aureum', 2), ('Kauçuk', 'Ficus elastica', 1)],
    ), const Size(390, 1240), 'tanima');
  });
  testWidgets('analiz_harita', (tester) async {
    await ciz(tester, AnalizSonucView(
      baslik: 'Yaprak lekesi',
      tur: 'Fungal (Mantar)',
      mantar: true,
      olasilik: 92,
      asset: 'assets/images/aloe_lekeli.png',
      isiHaritasi: File('test/isi_haritasi_test.jpg').readAsBytesSync(),
      aciklama: 'Yapraklarda görülen kahverengi lekeler genellikle mantar kaynaklıdır.',
      cozumler: const ['Hastalıklı yaprakları temizleyin', 'Sulama sıklığını azaltın'],
    ), const Size(390, 1500), 'analiz_harita');
  });
}
