import '../models/plant_models.dart';
import 'insight_service.dart';
import 'treatment_logic.dart';

/// Puanı düşüren bir etken: açıklama ve kaç puan düşürdüğü.
class HealthFactor {
  const HealthFactor(this.label, this.points);
  final String label;
  final int points;
}

class HealthScore {
  const HealthScore(this.score, this.factors);
  final int score;
  final List<HealthFactor> factors;

  /// 0 iyi (≥80), 1 orta (50-79), 2 kötü (<50)
  int get level => score >= 80 ? 0 : (score >= 50 ? 1 : 2);
  String get label => const ['Sağlıklı', 'İlgi bekliyor', 'Risk altında'][level];
}

/// Bitkinin 0-100 sağlık puanı. 100'den başlar; her etken açıklamasıyla puan düşürür.
///
/// * Sulama: gecikme (plan) ya da sensör uyarıları
/// * Hastalık: süren tedavi (gidişata göre) ya da son 30 günde tedavisiz teşhis
/// * Gübre: 45 günü geçen gübresizlik (bitki 30 günden eskiyse)
HealthScore healthScore(Plant p, {required bool needsWater, List<PlantInsight> insights = const [], DateTime? now}) {
  now ??= DateTime.now();
  final f = <HealthFactor>[];

  // Sulama
  final sensorWater = insights.any((i) => i.kind == 'dry' || i.kind == 'water_now');
  if (!sensorWater && needsWater) {
    final interval = p.wateringPlan?.intervalDays ?? 3;
    final late = p.lastWatered == null ? interval : now.difference(p.lastWatered!).inDays - interval;
    f.add(HealthFactor(late > 0 ? 'Sulama $late gün gecikti' : 'Bugün sulanmalı', late > 0 ? (10 + late * 5).clamp(10, 30) : 5));
  }
  for (final i in insights) {
    switch (i.kind) {
      case 'dry':
        f.add(const HealthFactor('Uzun süre susuz kaldı', 25));
      case 'water_now':
        f.add(const HealthFactor('Nem eşiğin altında', 10));
      case 'overwater':
        f.add(const HealthFactor('Toprak sürekli çok nemli', 20));
      case 'frost':
        f.add(const HealthFactor('Don riski', 15));
      case 'heat':
        f.add(const HealthFactor('Sıcak dalgası', 8));
    }
  }

  // Hastalık
  final t = p.treatment;
  if (t != null && t.active) {
    final s = summarizeTreatment(p);
    final (label, pts) = switch (s?.verdict) {
      TreatmentVerdict.worse => ('Hastalık kötüleşiyor', 35),
      TreatmentVerdict.unchanged => ('Tedavi sürüyor, değişim yok', 25),
      TreatmentVerdict.improved => ('Tedavi sürüyor, iyileşiyor', 10),
      TreatmentVerdict.healed => ('İyileşti, takip tamamlanmadı', 0),
      _ => ('Tedavi yeni başladı', 25),
    };
    if (pts > 0) f.add(HealthFactor(label, pts));
  } else {
    final recent = p.diseaseHistory.where((r) => !r.healthy && now!.difference(r.date).inDays <= 30).toList();
    if (recent.isNotEmpty && (t == null || t.endedAt == null || t.endedAt!.isBefore(recent.last.date))) {
      f.add(const HealthFactor('Son 30 günde hastalık bulundu', 20));
    }
  }

  // Gübre
  if (now.difference(p.addedDate).inDays >= 30) {
    final days = p.lastFertilized == null ? null : now.difference(p.lastFertilized!).inDays;
    if (days == null || days > 45) f.add(HealthFactor(days == null ? 'Hiç gübrelenmedi' : '$days gündür gübre yok', 10));
  }

  f.sort((a, b) => b.points.compareTo(a.points));
  final score = (100 - f.fold<int>(0, (a, x) => a + x.points)).clamp(0, 100);
  return HealthScore(score, f);
}
