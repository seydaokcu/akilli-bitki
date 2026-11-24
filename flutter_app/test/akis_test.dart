import 'package:akilli_bitki_app/ui/leafy/akis_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Analiz akışı ekranlarını çizer: flutter test test/akis_test.dart --update-goldens
void main() {
  setUpAll(() async {
    final f = FontLoader('PlusJakartaSans');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      f.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
    }
    await f.load();
  });

  Future<void> ciz(WidgetTester tester, Widget w, String ad, {double h = 870}) async {
    tester.view.physicalSize = Size(390, h);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, home: w));
    await tester.runAsync(() async {
      for (final e in tester.allElements.where((e) => e.widget is Image)) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byWidget(w), matchesGoldenFile('akis_out/$ad.png'));
  }

  const foto = 'assets/images/aloe_lekeli.png';
  testWidgets('inceleme', (t) => ciz(t, IncelemeView(progress: .46, asset: foto, onCancel: () {}, steps: const [('done', 'Görsel alındı'), ('done', 'Bölge hazırlandı'), ('now', 'Sınıflandırılıyor · ResNet50 + EfficientNet'), ('todo', 'Bakım önerileri hazırlanıyor')]), 'inceleme'));
  testWidgets('kirpma', (t) => ciz(t, KirpmaView(selection: const Rect.fromLTWH(110, 190, 180, 170), asset: foto, onBack: () {}, onUseAll: () {}, onAnalyze: () {}), 'kirpma'));
  testWidgets('emin_degil', (t) => ciz(t, EminDegilView(confidence: 41, asset: foto, onRetake: () {}, onShowAnyway: () {}, onAsk: () {}, onPick: (_) {}, secenekler: const [('Yaprak Lekesi', 'Aloe', 41), ('Pas Hastalığı', 'Aloe', 33), ('Güneş Yanığı', 'Aloe', 14)]), 'emin_degil', h: 1240));
  testWidgets('baglanti', (t) => ciz(t, BaglantiView(server: '127.0.0.1:8765', error: 'Connection refused', asset: foto, onRetry: () {}, onSettings: () {}, onBack: () {}), 'baglanti'));
  testWidgets('kamera_izni', (t) => ciz(t, KameraIzniView(onBack: () {}, onSettings: () {}, onGallery: () {}), 'kamera_izni'));
  testWidgets('tedavi', (t) => ciz(t, TedaviView(
        plant: 'Aloe Vera',
        disease: 'Yaprak Lekesi',
        day: 4,
        days: 7,
        checkedDays: const {1, 3},
        before: const TedaviFoto(etiket: 'Başlangıç · 14 Eki', skor: 81, asset: foto),
        after: const TedaviFoto(etiket: 'Son · 16 Eki', skor: 34, asset: 'assets/images/aloe.png'),
        verdict: 2,
        verdictText: 'Modele göre lekenin olasılığı %81\'den %34\'e düştü. Tedavi işe yarıyor.',
        care: 'Lekeli yaprakları temiz makasla kes, sulamayı azalt ve yaprakları ıslatma.',
        active: true,
        onCheck: () {},
        onAsk: () {},
        onFinish: () {},
        onBack: () {},
      ), 'tedavi', h: 1500));
}
