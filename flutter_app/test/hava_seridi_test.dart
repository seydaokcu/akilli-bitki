import 'dart:convert';

import 'package:akilli_bitki_app/services/weather_service.dart';
import 'package:akilli_bitki_app/ui/leafy/hava_seridi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WMO hava kodu → ikon', () {
    // https://open-meteo.com/en/docs — WMO Weather interpretation codes
    final beklenen = <int, HavaTuru>{
      0: HavaTuru.gunesli,
      1: HavaTuru.parcali, 2: HavaTuru.parcali,
      3: HavaTuru.bulutlu,
      45: HavaTuru.sisli, 48: HavaTuru.sisli,
      51: HavaTuru.yagmurlu, 53: HavaTuru.yagmurlu, 55: HavaTuru.yagmurlu, 56: HavaTuru.yagmurlu, 57: HavaTuru.yagmurlu,
      61: HavaTuru.yagmurlu, 63: HavaTuru.yagmurlu, 65: HavaTuru.yagmurlu, 66: HavaTuru.yagmurlu, 67: HavaTuru.yagmurlu,
      71: HavaTuru.karli, 73: HavaTuru.karli, 75: HavaTuru.karli, 77: HavaTuru.karli,
      80: HavaTuru.yagmurlu, 81: HavaTuru.yagmurlu, 82: HavaTuru.yagmurlu,
      85: HavaTuru.karli, 86: HavaTuru.karli,
      95: HavaTuru.firtina, 96: HavaTuru.firtina, 99: HavaTuru.firtina,
    };
    for (final e in beklenen.entries) {
      test('kod ${e.key} → ${havaTuruAdi[e.value]}', () => expect(havaTuruKoddan(e.key), e.value));
    }
  });

  test('tahmin JSON olarak saklanıp aynen geri okunur', () {
    final f = WeatherForecast(
      city: 'Seyhan, Adana',
      current: 17.9,
      lat: 36.99,
      lon: 35.32,
      fetchedAt: DateTime(2026, 11, 19, 21, 30),
      days: [WeatherDay(date: DateTime(2026, 11, 19), min: 16.4, max: 20.9, rainMm: 5, rainProb: 88, code: 80)],
    );
    final g = WeatherForecast.fromJson(jsonDecode(jsonEncode(f.toJson())) as Map<String, dynamic>);
    expect(g.city, f.city);
    expect((g.lat, g.lon, g.current), (f.lat, f.lon, f.current));
    expect(g.days.single.toJson(), f.days.single.toJson());
  });

  test('ilçe etiketi: "İlçe, İl"; il adıyla aynıysa tekrar etmez', () {
    expect(const CityResult('Kadıköy', '', 0, 0, province: 'İstanbul').label, 'Kadıköy, İstanbul');
    expect(const CityResult('Bartın', '', 0, 0, province: 'Bartın').label, 'Bartın');
    expect(const CityResult('Paris', '', 0, 0).label, 'Paris');
  });

  testWidgets('şerit: Bugün + gün adları, yuvarlanmış sıcaklık, %30 altı yağış gizli', (tester) async {
    final n = DateTime.now();
    final bugun = DateTime(n.year, n.month, n.day);
    final f = WeatherForecast(
      city: 'Seyhan, Adana',
      current: 18,
      lat: 36.99,
      lon: 35.32,
      fetchedAt: DateTime.now(),
      days: [
        for (final (i, mx, mn, p, c) in [(0, 20.9, 16.4, 88, 80), (1, 22.6, 16.5, 10, 45), (2, 22.4, 17.6, 73, 95), (3, 22.3, 15.6, 68, 80), (4, 21.1, 13.2, 0, 3)])
          WeatherDay(date: bugun.add(Duration(days: i)), min: mn, max: mx, rainMm: 0, rainProb: p, code: c),
      ],
    );
    // Elle seçilmiş konum + taze önbellek: ağ ve konum servisine gidilmeden önbellekten çizilir.
    SharedPreferences.setMockInitialValues({
      'hava_mod': 'elle',
      'hava_sehir': 'Seyhan, Adana',
      'hava_lat': 36.99,
      'hava_lon': 35.32,
      'hava_tahmin': jsonEncode(f.toJson()),
    });
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox(width: 390, child: HavaSeridi()))));
    await tester.pumpAndSettle();

    expect(WeatherService.durum.value, HavaDurumu.hazir);
    expect(find.text('Seyhan, Adana'), findsOneWidget);
    expect(find.text('Bugün'), findsOneWidget);
    const adlar = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
    expect(find.text(adlar[bugun.add(const Duration(days: 1)).weekday - 1]), findsOneWidget);
    // 20.9 → 21°, 16.4 → 16° ; 22.6 → 23°
    expect(find.text('21°'), findsWidgets);
    expect(find.text('16°'), findsWidgets);
    expect(find.text('23°'), findsOneWidget);
    // %30 ve üstü gösterilir, altı gösterilmez
    expect(find.text('%88'), findsOneWidget);
    expect(find.text('%73'), findsOneWidget);
    expect(find.text('%10'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'^Bugün: Yağmurlu, en yüksek 21, en düşük 16 derece, yağış olasılığı yüzde 88$')), findsOneWidget);
  });
}
