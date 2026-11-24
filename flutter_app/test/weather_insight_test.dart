import 'package:akilli_bitki_app/models/plant_models.dart';
import 'package:akilli_bitki_app/services/weather_service.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 10, 10, 10);

Plant _p(String loc) => Plant(id: 'p', name: 'Aloe Vera', location: loc, addedDate: DateTime(2026, 9, 1));

WeatherForecast _f(List<(double, double, double, int)> days) => WeatherForecast(
      city: 'İstanbul',
      current: 18,
      fetchedAt: _now,
      days: [
        for (var i = 0; i < days.length; i++)
          WeatherDay(date: DateTime(2026, 10, 10 + i), min: days[i].$1, max: days[i].$2, rainMm: days[i].$3, rainProb: days[i].$4),
      ],
    );

void main() {
  test('içerideki bitkiye hava uyarısı yok', () {
    expect(weatherInsights(_p('ev'), _f([(1, 35, 20, 90)]), now: _now), isEmpty);
  });

  test('balkonda yarın don riski', () {
    final i = weatherInsights(_p('balkon'), _f([(8, 15, 0, 0), (2, 9, 0, 0)]), now: _now);
    expect(i.single.kind, 'frost');
    expect(i.single.text, startsWith('Yarın gece 2°C'));
  });

  test('sıcak dalgası', () {
    final i = weatherInsights(_p('balkon'), _f([(22, 36, 0, 0)]), now: _now);
    expect(i.single.kind, 'heat');
  });

  test('yağmur yalnız bahçe bitkisinde sulamayı erteletir', () {
    final f = _f([(12, 18, 0, 10), (11, 16, 8.4, 90)]);
    expect(weatherInsights(_p('bahçe'), f, now: _now).single.text, 'Yarın 8,4 mm yağış; sulamayı erteleyebilirsin.');
    expect(weatherInsights(_p('balkon'), f, now: _now), isEmpty);
  });

  test('2 gün sonrası dikkate alınmaz', () {
    expect(weatherInsights(_p('bahçe'), _f([(12, 18, 0, 0), (12, 18, 0, 0), (0, 5, 30, 100)]), now: _now), isEmpty);
  });
}
