import 'package:akilli_bitki_app/models/plant_models.dart';
import 'package:akilli_bitki_app/services/treatment_logic.dart';
import 'package:flutter_test/flutter_test.dart';

DiseaseRecord _r(String id, int day, {double? conf, String raw = 'Aloe_LeafSpot', String name = 'Aloe - Yaprak Lekesi', double? tracked}) => DiseaseRecord(
      id: id,
      date: DateTime(2026, 10, 1 + day),
      diseaseName: name,
      description: '',
      treatment: '',
      confidence: conf,
      rawClass: raw,
      trackedScore: tracked,
    );

Plant _plant(List<DiseaseRecord> records) => Plant(
      id: 'p',
      name: 'Aloe Vera',
      location: 'balkon',
      addedDate: DateTime(2026, 9, 1),
      diseaseHistory: records,
      treatment: TreatmentTrack(diseaseName: 'Aloe - Yaprak Lekesi', rawClass: 'Aloe_LeafSpot', start: DateTime(2026, 10, 1), startRecordId: 'a'),
    );

void main() {
  test('ilk fotoğrafta takip başladı', () {
    final s = summarizeTreatment(_plant([_r('a', 0, conf: 81)]))!;
    expect(s.verdict, TreatmentVerdict.started);
    expect(s.first.score, 81);
  });

  test('olasılık düşünce iyileşiyor', () {
    final s = summarizeTreatment(_plant([_r('a', 0, conf: 81), _r('b', 3, conf: 60, tracked: 34)]))!;
    expect(s.verdict, TreatmentVerdict.improved);
    expect(s.last.score, 34);
  });

  test('sağlıklı sınıf yüksek güvenle iyileşti', () {
    final s = summarizeTreatment(_plant([
      _r('a', 0, conf: 81),
      _r('b', 7, conf: 88, raw: 'Aloe_Healthy', name: 'Aloe - Sağlıklı', tracked: 6),
    ]))!;
    expect(s.verdict, TreatmentVerdict.healed);
  });

  test('olasılık artınca kötüleşiyor, takip öncesi kayıtlar sayılmaz', () {
    final p = _plant([_r('eski', -5, conf: 40), _r('a', 0, conf: 55), _r('b', 3, conf: 75, tracked: 75)]);
    final s = summarizeTreatment(p)!;
    expect(s.points.length, 2);
    expect(s.verdict, TreatmentVerdict.worse);
  });

  test('kontrol puanı top5 içinden bulunur', () {
    expect(trackedScoreFrom(trackedName: 'Aloe - Yaprak Lekesi', resultName: 'Aloe - Sağlıklı', resultConfidence: 70, top5: const [('Aloe - Sağlıklı', 70), ('Aloe - Yaprak Lekesi', 22)]), 22);
    expect(trackedScoreFrom(trackedName: 'Aloe - Yaprak Lekesi', resultName: 'Aloe - Yaprak Lekesi', resultConfidence: 64, top5: const []), 64);
    expect(trackedScoreFrom(trackedName: 'Aloe - Yaprak Lekesi', resultName: 'Aloe - Pas Hastalığı', resultConfidence: 60, top5: const []), 0);
  });

  test('tedavi ve analizler JSON ile korunur', () {
    final p = _plant([_r('a', 0, conf: 81), _r('b', 3, conf: 60, tracked: 34)]);
    final back = Plant.fromJson(p.toJson());
    expect(back.diseaseHistory.length, 2);
    expect(back.diseaseHistory.last.trackedScore, 34);
    expect(back.treatment!.startRecordId, 'a');
    expect(summarizeTreatment(back)!.verdict, TreatmentVerdict.improved);
  });
}
