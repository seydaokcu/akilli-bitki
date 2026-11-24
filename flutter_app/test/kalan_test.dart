import 'package:akilli_bitki_app/ui/ak/detail_screen.dart' show DetailAnalysis, DetailBar, DetailEvent;
import 'package:akilli_bitki_app/ui/ak/profile_screen.dart' show PlantListItem, ProfileRow;
import 'package:akilli_bitki_app/ui/ak/report_screen.dart' show ReportPlant, ReportStat;
import 'package:akilli_bitki_app/ui/ak/watering_screens.dart' show WInsight, WSensor;
import 'package:akilli_bitki_app/ui/leafy/bitki_view.dart';
import 'package:akilli_bitki_app/ui/leafy/diger_view.dart';
import 'package:akilli_bitki_app/ui/leafy/sulama_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// Kalan ekranları (bitkiler, sulama, diğer) çizer: flutter test test/kalan_test.dart --update-goldens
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
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byWidget(w), matchesGoldenFile('kalan_out/$ad.png'));
  }

  void n() {}

  testWidgets('01_detay', (t) => ciz(t, BitkiDetayView(
        name: 'Monstera', subtitle: 'Monstera deliciosa · Salon · Sensör 1', state: 2, status: 'Sulanmalı', moisture: '%18', thresholdTarget: '%30/60', lastWater: '8 gün önce',
        bars: const [DetailBar('Cum', 44), DetailBar('Cmt', 38), DetailBar('Paz', 33), DetailBar('Pzt', 29), DetailBar('Sal', 25), DetailBar('Çar', 21), DetailBar('Bugün', 18, today: true)],
        threshold: 30, planTitle: 'Sulama planı', planSub: '7 günde bir · 09:00 · bildirim açık', notify: true, fertTitle: 'Son gübre · 21 Eylül', fertSub: 'Sıvı gübre',
        history: const [DetailEvent(Color(0xFF3DB2E0), 'Sulandı', '8 gün önce · 9 Ekim'), DetailEvent(Color(0xFF4FAE4A), 'Gübrelendi', '21 Eylül')],
        waterLabel: 'Sula · %60 hedef', photo: 'monstera', health: (72, 1),
        insights: const [WInsight(plant: 'Monstera', title: 'Yarın kuruyacak', text: 'Nem hızla düşüyor; yarın öğlen eşiğin altına iner.', severity: 1)],
        analysis: const DetailAnalysis(date: '3 Eylül', title: 'Sağlıklı · %94', photo: 'monstera'),
        onWater: n, onFertilize: n, onAsk: n, onSulama: n, onToggleNotify: n, onBack: n, onMenu: n,
      ), '01_detay', h: 1900));
  testWidgets('02_liste', (t) => ciz(t, BitkiListeView(query: TextEditingController(), onBack: n, onAdd: n, items: const [
        PlantListItem(name: 'Monstera', sub: 'Salon · sağlık 72 · nem %18', status: 'Sulanmalı', state: 2, photo: 'monstera', nem: 18, esik: 30),
        PlantListItem(name: 'Pothos', sub: 'Çalışma odası · sağlık 91', status: 'İyi', state: 0, photo: 'pothos', nem: 46, esik: 35),
        PlantListItem(name: 'Aloe Vera', sub: 'Balkon · sağlık 64', status: 'Bugün', state: 1, photo: 'aloe'),
        PlantListItem(name: 'Eğrelti', sub: 'Banyo · sağlık 88', status: 'İyi', state: 0, photo: 'fern'),
      ]), '02_liste'));
  testWidgets('03_ekle', (t) => ciz(t, BitkiEkleView(name: TextEditingController(text: 'Deve Tabanı'), latin: TextEditingController(text: 'Monstera deliciosa'), location: 'Ev', iotEnabled: true, interval: 7, time: '09:00', loading: false, photo: 'monstera', fromRecognition: true, sensor1Busy: 'Pothos', selectedSensor: 2, onSubmit: n), '03_ekle', h: 1100));
  testWidgets('04_eklendi', (t) => ciz(t, BitkiEklendiView(title: 'Deve Tabanı eklendi', body: 'Bitkilerinin arasına katıldı. İlk sulama 24 Ekim 09:00; sana haber vereceğim.', photo: 'monstera', onOpen: n, onAddAnother: n), '04_eklendi'));
  testWidgets('05_bos', (t) => ciz(t, BosRafView(dateLabel: '17 Ekim 2026', greeting: 'Merhaba Erdem', onRecognize: n, onAdd: n, onNav: (_) {}), '05_bos'));
  testWidgets('06_panel', (t) => ciz(t, SulamaPaneliView(host: '192.168.1.100', decisionTitle: 'Sistem kararı: Monstera sulanacak', decisionText: 'Sensör 1 nemi eşiğin 12 puan altında', onBack: n, onAuto: n, vacation: false, onVacation: n, water: ('Bu ay ~3,2 L', '18 sulama · 12 otomatik'), sensors: const [
        WSensor(index: 1, plant: 'Monstera', moisture: 18, threshold: 30, warn: true, valve: 'Vana 1: kapalı · son sulama 9 Ekim', photo: 'monstera'),
        WSensor(index: 2, plant: 'Pothos', moisture: 46, threshold: 35, warn: false, valve: 'Vana 2: kapalı · son sulama 15 Ekim', photo: 'pothos'),
      ]), '06_panel', h: 1300));
  testWidgets('07_canli', (t) => ciz(t, CanliSulamaView(plant: 'Aloe Vera', sensorId: 2, start: 38, current: 51, target: 60, elapsed: '00:24', started: true, photo: 'aloe', onStop: n, onBack: n), '07_canli'));
  testWidgets('08_esik', (t) => ciz(t, EsikView(sensor: 2, plant: 'Aloe Vera', value: 30, onChanged: (_) {}, onSave: n, onCancel: n), '08_esik', h: 900));
  testWidgets('09_cihaz', (t) => ciz(t, CihazYokView(ip: TextEditingController(text: '192.168.1.100'), reconnecting: false, onBack: n, onReconnect: n, demo: const [('Sensör 1 · Monstera', '%18'), ('Sensör 2 · Pothos', '%46')]), '09_cihaz'));
  testWidgets('10_profil', (t) => ciz(t, ProfilView(name: 'Erdem Kılıç', email: 'erdem@ornek.com', onSignOut: n, onNav: (_) {}, stats: const [('4', 'bitki'), ('12', 'sulama · Ekim'), ('3', 'analiz')], rows: [
        ProfileRow('Bildirimler', sub: 'Sulama hatırlatmaları', toggle: true, onTap: n),
        ProfileRow('Haftalık rapor', sub: 'Son 7 günün bakımı', onTap: n),
        ProfileRow('Yapay zekâ sunucusu', sub: '192.168.1.20:8765', onTap: n),
        ProfileRow('Sulama cihazı (ESP32)', sub: '192.168.1.100 · bağlı', onTap: n),
        const ProfileRow('Gizlilik ve KVKK'),
      ]), '10_profil', h: 1000));
  // 11_gunluk: GunlukView Image.file kullanıyor; test ortamında dosya çözümü takıldığı için telefonda denenir.
  testWidgets('12_rapor', (t) => ciz(t, RaporView(range: '11 Ekim – 17 Ekim', onBack: n, onAsk: n, highlights: const ['Monstera iki gün sulanmadı; hatırlatmaları açık tut.', 'Aloe Vera iyileşiyor: leke %81 → %34.'], stats: const [ReportStat('Sulama', '6 (4 oto)', Colors.white, Colors.black), ReportStat('Kullanılan su', '1,4 L', Colors.white, Colors.black), ReportStat('Gübre · analiz', '1 · 2', Colors.white, Colors.black)], plants: const [ReportPlant(name: 'Monstera', score: 64, level: 1, sub: '1 sulama · 2 gün gecikti'), ReportPlant(name: 'Pothos', score: 100, level: 0, sub: '3 sulama')]), '12_rapor', h: 1100));
}
