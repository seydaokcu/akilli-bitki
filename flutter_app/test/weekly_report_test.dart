import 'package:akilli_bitki_app/models/plant_models.dart';
import 'package:akilli_bitki_app/services/health_score.dart';
import 'package:akilli_bitki_app/services/weekly_report.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 10, 10, 10);

void main() {
  test('son 7 günün bakımını toplar, eskileri saymaz', () {
    final aloe = Plant(id: 'a', name: 'Aloe Vera', location: 'balkon', addedDate: DateTime(2026, 9, 1), careLog: [
      CareEvent(type: 'water', date: DateTime(2026, 10, 9), seconds: 10, ml: 250, source: 'auto'),
      CareEvent(type: 'water', date: DateTime(2026, 10, 5), source: 'hand'),
      CareEvent(type: 'water', date: DateTime(2026, 10, 1), seconds: 20, ml: 500, source: 'auto'), // 9 gün önce
      CareEvent(type: 'fertilize', date: DateTime(2026, 10, 8), note: 'NPK'),
    ]);
    final pothos = Plant(id: 'p', name: 'Pothos', location: 'ev', addedDate: DateTime(2026, 9, 1));
    final r = weeklyReport([aloe, pothos], {'a': const HealthScore(55, [HealthFactor('Sulama 2 gün gecikti', 20)]), 'p': const HealthScore(100, [])}, now: _now);
    expect(r.waterings, 2);
    expect(r.autoWaterings, 1);
    expect(r.waterMl, 250);
    expect(r.fertilizings, 1);
    expect(r.plants.first.name, 'Aloe Vera'); // en düşük puan başta
    expect(r.highlights.first, 'Aloe Vera ilgi bekliyor: sulama 2 gün gecikti');
    expect(r.summary, contains('2 sulama (1 otomatik)'));
  });

  test('kayıt yoksa uyarır', () {
    final p = Plant(id: 'p', name: 'Pothos', location: 'ev', addedDate: DateTime(2026, 9, 1));
    final r = weeklyReport([p], {'p': const HealthScore(100, [])}, now: _now);
    expect(r.highlights, contains('Bu hafta hiç sulama kaydı yok'));
    expect(r.highlights, contains('Bütün bitkilerin sağlıklı görünüyor'));
  });
}
