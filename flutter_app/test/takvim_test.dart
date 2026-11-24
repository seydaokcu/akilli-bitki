import 'package:akilli_bitki_app/ui/leafy/takvim_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Takvim ekranını ve gün sayfasını çizer: flutter test test/takvim_test.dart --update-goldens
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
    await expectLater(find.byWidget(w), matchesGoldenFile('takvim_out/$ad.png'));
  }

  const y = GunYuzu.values;
  final ornek = <int, GunYuzu>{
    1: GunYuzu.gulen, 2: GunYuzu.papatya, 3: GunYuzu.yaprak, 4: GunYuzu.bulut, 5: GunYuzu.elma, 6: GunYuzu.gunes, 7: GunYuzu.mavi,
    8: GunYuzu.papatya, 9: GunYuzu.uykulu, 10: GunYuzu.bulut, 11: GunYuzu.pembe, 12: GunYuzu.mavi, 13: GunYuzu.sakin, 14: GunYuzu.gunes,
    15: GunYuzu.gunes, 16: GunYuzu.kizgin, 17: GunYuzu.gulen,
  };

  testWidgets('takvim', (tester) async {
    expect(y.length, 12);
    await ciz(tester, TakvimView(ayEtiketi: '2026.02', ilkGun: 1, gunSayisi: 28, yuzler: ornek, bugun: 17, balon: 'Harika gidiyorsun!\nBu ay 18 gün bakım yaptın!'), const Size(390, 944), 'takvim');
  });
  testWidgets('takvim_sekme_kizgin', (tester) async {
    await ciz(tester, TakvimView(ayEtiketi: '2026.10', ilkGun: 4, gunSayisi: 31, yuzler: ornek, bugun: 17, leafyKizgin: true, onNav: (_) {}, balon: 'Kaktüsü dün sulamadın!\nHemen sulayalım mı?'), const Size(390, 1150), 'takvim_sekme_kizgin');
  });
  testWidgets('gun', (tester) async {
    await ciz(tester, Scaffold(backgroundColor: kTakvimSayfaRenk, body: TakvimGunSayfasi(
      baslik: 'Bugün · 17 Şubat',
      yuz: GunYuzu.gulen,
      isler: [
        const TakvimIs(baslik: 'Pothos · Sulandı', alt: 'Yapıldı', durum: IsDurumu.yapildi),
        TakvimIs(baslik: "Monstera'yı sula", alt: 'Dünden taşındı', durum: IsDurumu.bekliyor, onTik: () {}),
        TakvimIs(baslik: 'Kaktüsü gübrele', alt: 'Bugün', durum: IsDurumu.bekliyor, tur: 'fertilize', onTik: () {}),
        TakvimIs(baslik: "Aloe'yu sula", alt: 'Sulanmadı · ertesi güne taşındı', durum: IsDurumu.kacirildi, onTik: () {}),
      ],
      ipucu: 'Yapılmayan görevler ertesi güne taşınır, akşam saat 20.00 olunca hatırlatırım.',
    )), const Size(390, 520), 'gun');
  });

  testWidgets('takvim_sigdir', (tester) async {
    await ciz(tester, TakvimView(ayEtiketi: '2026.10', ilkGun: 4, gunSayisi: 31, yuzler: ornek, bugun: 17, leafyKizgin: true, noktalar: const {19, 26}, onNav: (_) {}, balon: "Kaktüsü dün sulamadın!\nHemen sulayalım mı?"), const Size(390, 869), 'takvim_sigdir');
  });
  testWidgets('gorev_formu', (tester) async {
    await ciz(tester, Scaffold(backgroundColor: kTakvimSayfaRenk, body: TakvimGorevFormu(
      gunEtiketi: 'Bugün · 17 Ekim',
      bitkiler: const [('m', 'Monstera'), ('p', 'Pothos'), ('k', 'Kaktüs')],
      adlandir: (id, tur, metin) => "Monstera'yı sula",
      onEkle: (a, b, c, d) {},
    )), const Size(390, 560), 'gorev_formu');
  });
}
