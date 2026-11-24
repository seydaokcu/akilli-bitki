import '../models/plant_models.dart';

/// Tedavi takibinde bir ölçüm: tarih, ilk teşhisin olasılığı (0-100), kayıt.
class TreatmentPoint {
  const TreatmentPoint(this.record, this.score);
  final DiseaseRecord record;
  final double score;
}

/// Takibin yorumu.
enum TreatmentVerdict { started, healed, improved, unchanged, worse }

class TreatmentSummary {
  const TreatmentSummary({required this.points, required this.verdict});
  final List<TreatmentPoint> points;
  final TreatmentVerdict verdict;

  TreatmentPoint get first => points.first;
  TreatmentPoint get last => points.last;
  bool get hasCheck => points.length > 1;

  String get outcomeKey => switch (verdict) {
        TreatmentVerdict.healed => 'healed',
        TreatmentVerdict.improved => 'improved',
        TreatmentVerdict.worse => 'worse',
        _ => 'unchanged',
      };
}

/// Tedavi başlangıç kaydı ve sonrasındaki kontroller.
/// Kontrolde puan: ilk teşhis sınıfının yeni fotoğraftaki olasılığı
/// ([DiseaseRecord.trackedScore]); yoksa aynı sınıf bulunduysa güveni, değilse 0.
TreatmentSummary? summarizeTreatment(Plant plant) {
  final t = plant.treatment;
  if (t == null) return null;
  final i = plant.diseaseHistory.indexWhere((r) => r.id == t.startRecordId);
  if (i == -1) return null;
  final records = plant.diseaseHistory.sublist(i);
  final points = <TreatmentPoint>[
    for (var k = 0; k < records.length; k++)
      TreatmentPoint(
        records[k],
        k == 0
            ? (records[k].confidence ?? 0)
            : (records[k].trackedScore ?? (records[k].rawClass != null && records[k].rawClass == t.rawClass ? (records[k].confidence ?? 0) : 0)),
      ),
  ];
  return TreatmentSummary(points: points, verdict: verdictFor(points));
}

TreatmentVerdict verdictFor(List<TreatmentPoint> points) {
  if (points.length < 2) return TreatmentVerdict.started;
  final last = points.last;
  if (last.record.healthy && (last.record.confidence ?? 0) >= 50) return TreatmentVerdict.healed;
  final delta = last.score - points.first.score;
  if (last.score < 20) return TreatmentVerdict.healed;
  if (delta <= -15) return TreatmentVerdict.improved;
  if (delta >= 10) return TreatmentVerdict.worse;
  return TreatmentVerdict.unchanged;
}

/// Bir kontrol fotoğrafının sonucundan, takip edilen hastalığın olasılığı (0-100).
double trackedScoreFrom({required String trackedName, required String resultName, required double resultConfidence, required List<(String, double)> top5}) {
  if (resultName == trackedName) return resultConfidence;
  for (final t in top5) {
    if (t.$1 == trackedName) return t.$2;
  }
  return 0;
}
