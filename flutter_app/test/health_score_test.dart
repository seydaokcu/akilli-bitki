import 'package:akilli_bitki_app/models/plant_models.dart';
import 'package:akilli_bitki_app/services/health_score.dart';
import 'package:akilli_bitki_app/services/insight_service.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 10, 10, 10);

Plant _p({DateTime? watered, DateTime? fert, DateTime? added, List<DiseaseRecord>? diseases, TreatmentTrack? t}) => Plant(
      id: 'p',
      name: 'Aloe Vera',
      location: 'ev',
      addedDate: added ?? DateTime(2026, 10, 1),
      lastWatered: watered,
      lastFertilized: fert,
      diseaseHistory: diseases,
      treatment: t,
    );

DiseaseRecord _d(String id, int daysAgo, {double conf = 80, String raw = 'Aloe_LeafSpot', double? tracked}) => DiseaseRecord(
      id: id,
      date: _now.subtract(Duration(days: daysAgo)),
      diseaseName: 'Aloe - Yaprak Lekesi',
      description: '',
      treatment: '',
      confidence: conf,
      rawClass: raw,
      trackedScore: tracked,
    );

void main() {
  test('bakımı tam bitki 100 puan', () {
    final s = healthScore(_p(watered: _now), needsWater: false, now: _now);
    expect(s.score, 100);
    expect(s.label, 'Sağlıklı');
    expect(s.factors, isEmpty);
  });

  test('sulama gecikmesi gün başına düşürür', () {
    // 3 günlük plan, 6 gün önce sulandı → 3 gün gecikme → 25 puan.
    final s = healthScore(_p(watered: _now.subtract(const Duration(days: 6))), needsWater: true, now: _now);
    expect(s.score, 75);
    expect(s.factors.first.label, 'Sulama 3 gün gecikti');
  });

  test('sensör uyarısı varken plan gecikmesi ikinci kez sayılmaz', () {
    const dry = PlantInsight(kind: 'dry', title: '', text: '', severity: 2);
    final s = healthScore(_p(watered: _now.subtract(const Duration(days: 6))), needsWater: true, insights: const [dry], now: _now);
    expect(s.score, 75);
    expect(s.factors.length, 1);
  });

  test('tedavi gidişatı puanı belirler', () {
    final t = TreatmentTrack(diseaseName: 'Aloe - Yaprak Lekesi', rawClass: 'Aloe_LeafSpot', start: _now.subtract(const Duration(days: 3)), startRecordId: 'a');
    final worse = healthScore(_p(watered: _now, diseases: [_d('a', 3, conf: 50), _d('b', 0, tracked: 80)], t: t), needsWater: false, now: _now);
    expect(worse.score, 65);
    expect(worse.level, 1);
  });

  test('tedavisiz yakın hastalık, gübresizlik ve kötü durum', () {
    final s = healthScore(
      _p(watered: _now.subtract(const Duration(days: 9)), added: DateTime(2026, 8, 1), diseases: [_d('x', 5)]),
      needsWater: true,
      now: _now,
    );
    // 30 (gecikme, üst sınır) + 20 (hastalık) + 10 (gübre) = 60 → 40
    expect(s.score, 40);
    expect(s.label, 'Risk altında');
  });
}
