import 'package:akilli_bitki_app/models/plant_models.dart';
import 'package:akilli_bitki_app/services/insight_service.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 10, 10, 10);

Plant _plant(List<double> hourly, {String name = 'Pothos', bool iot = true}) => Plant(
      id: 'p',
      name: name,
      location: 'ev',
      addedDate: DateTime(2026, 9, 1),
      iotEnabled: iot,
      sensorIndex: 0,
      moistureHistory: [
        for (var i = 0; i < hourly.length; i++) MoistureReading(time: _now.subtract(Duration(hours: hourly.length - 1 - i)), moisture: hourly[i]),
      ],
    );

void main() {
  test('düşüş hızından sulama zamanını tahmin eder', () {
    // 70'ten saatte 1 puan düşüyor; şu an 60 → eşik 40'a 20 saat sonra.
    final p = _plant([for (var i = 0; i <= 10; i++) 70.0 - i]);
    final f = insightsFor(p, now: _now).firstWhere((i) => i.kind == 'forecast');
    expect(f.when!.difference(_now).inHours, 20);
    expect(f.text, startsWith('yarın 06:00'));
  });

  test('sulamadan sonraki bölümü kullanır', () {
    // Önce düştü, sonra sulandı (35 → 75), sonra saatte 0.5 düşüyor.
    final p = _plant([50, 45, 40, 35, 75, 74.5, 74, 73.5, 73]);
    final f = insightsFor(p, now: _now).firstWhere((i) => i.kind == 'forecast');
    expect(f.when!.difference(_now).inHours, inInclusiveRange(65, 67));
  });

  test('eşiğin altındaysa şimdi sulanmalı', () {
    final i = insightsFor(_plant([45, 42, 38]), now: _now);
    expect(i.first.kind, 'water_now');
  });

  test('24 saat kuru kalınca uyarır', () {
    final i = insightsFor(_plant([for (var k = 0; k < 30; k++) 30.0]), now: _now);
    expect(i.first.kind, 'dry');
    expect(i.first.severity, 2);
  });

  test('sukulentte sürekli yüksek nem kök çürümesi riski', () {
    final i = insightsFor(_plant([for (var k = 0; k < 48; k++) 68.0], name: 'Aloe Vera'), now: _now);
    expect(i.any((x) => x.kind == 'overwater'), isTrue);
    // Pothos için %68 normal.
    expect(insightsFor(_plant([for (var k = 0; k < 48; k++) 68.0]), now: _now).any((x) => x.kind == 'overwater'), isFalse);
  });

  test('sensörsüz bitkide uyarı yok', () {
    expect(insightsFor(_plant([60, 50, 40], iot: false), now: _now), isEmpty);
  });

  test('mevsimsel öneriler', () {
    final outdoor = Plant(id: 'b', name: 'Aloe Vera', location: 'balkon', addedDate: DateTime(2025, 1, 1));
    expect(seasonalInsights(outdoor, now: DateTime(2026, 10, 10)).single.title, 'Sonbahar hazırlığı');
    final spring = seasonalInsights(outdoor, now: DateTime(2026, 4, 1));
    expect(spring.map((i) => i.kind), containsAll(['season', 'repot']));
    final indoor = Plant(id: 'c', name: 'Pothos', location: 'ev', addedDate: DateTime(2026, 9, 1));
    expect(seasonalInsights(indoor, now: DateTime(2026, 7, 1)), isEmpty);
    expect(seasonalInsights(indoor, now: DateTime(2027, 1, 5)).single.title, 'Kış: dinlenme dönemi');
  });
}
