import '../models/plant_models.dart';
import 'health_score.dart';
import 'treatment_logic.dart';

class PlantWeek {
  const PlantWeek({required this.name, required this.health, required this.waterings, this.note});
  final String name;
  final HealthScore health;
  final int waterings;
  final String? note;
}

/// Son 7 günün bakım özeti.
class WeeklyReport {
  const WeeklyReport({
    required this.from,
    required this.to,
    required this.waterings,
    required this.autoWaterings,
    required this.waterMl,
    required this.fertilizings,
    required this.analyses,
    required this.plants,
    required this.highlights,
  });
  final DateTime from, to;
  final int waterings, autoWaterings, waterMl, fertilizings, analyses;
  final List<PlantWeek> plants;
  final List<String> highlights;

  /// Çiko'ya bağlam olarak giden kısa metin.
  String get summary => [
        'Son 7 gün: $waterings sulama ($autoWaterings otomatik), ${waterMl > 0 ? '~$waterMl ml su, ' : ''}$fertilizings gübre, $analyses hastalık analizi.',
        for (final p in plants) '${p.name}: sağlık ${p.health.score}${p.health.factors.isEmpty ? '' : ' (${p.health.factors.map((f) => f.label).join(', ')})'}',
      ].join(' ');
}

/// [health]: bitki id → sağlık puanı (uygulama katmanı uyarılarla hesaplar).
WeeklyReport weeklyReport(List<Plant> plants, Map<String, HealthScore> health, {DateTime? now}) {
  now ??= DateTime.now();
  final from = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6));
  bool inWeek(DateTime d) => !d.isBefore(from) && !d.isAfter(now!);

  var water = 0, auto = 0, ml = 0, fert = 0, analyses = 0;
  final rows = <PlantWeek>[];
  final highlights = <String>[];
  for (final p in plants) {
    final events = p.careLog.where((e) => inWeek(e.date)).toList();
    final w = events.where((e) => e.type == 'water').toList();
    water += w.length;
    auto += w.where((e) => e.source == 'auto').length;
    ml += w.fold<int>(0, (a, e) => a + (e.ml ?? 0));
    fert += events.where((e) => e.type == 'fertilize').length;
    analyses += p.diseaseHistory.where((r) => inWeek(r.date)).length;

    String? note;
    final t = p.treatment;
    if (t != null && (t.active || (t.endedAt != null && inWeek(t.endedAt!)))) {
      final s = summarizeTreatment(p);
      final disease = t.diseaseName.split(' - ').last.toLowerCase();
      if (!t.active) {
        note = '$disease tedavisi tamamlandı';
      } else if (s != null && s.hasCheck) {
        note = '$disease: %${s.first.score.round()} → %${s.last.score.round()}';
      } else {
        note = '$disease tedavisi sürüyor, kontrol fotoğrafı bekleniyor';
      }
      highlights.add('${p.name} · $note');
    }
    final h = health[p.id];
    if (h != null) rows.add(PlantWeek(name: p.name, health: h, waterings: w.length, note: note));
  }
  rows.sort((a, b) => a.health.score.compareTo(b.health.score));
  if (rows.isNotEmpty && rows.first.health.factors.isNotEmpty) {
    highlights.insert(0, '${rows.first.name} ilgi bekliyor: ${rows.first.health.factors.first.label.toLowerCase()}');
  }
  if (water == 0 && plants.isNotEmpty) highlights.add('Bu hafta hiç sulama kaydı yok');
  if (rows.isNotEmpty && rows.every((r) => r.health.factors.isEmpty)) highlights.add('Bütün bitkilerin sağlıklı görünüyor');

  return WeeklyReport(from: from, to: now, waterings: water, autoWaterings: auto, waterMl: ml, fertilizings: fert, analyses: analyses, plants: rows, highlights: highlights);
}
