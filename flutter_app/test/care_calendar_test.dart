import 'package:akilli_bitki_app/models/plant_models.dart';
import 'package:akilli_bitki_app/services/care_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 10, 10, 10);

void main() {
  test('yapılanlar günlükten, planlılar aralıktan gelir', () {
    final p = Plant(
      id: 'a',
      name: 'Aloe',
      location: 'ev',
      addedDate: DateTime(2026, 9, 1),
      lastWatered: DateTime(2026, 10, 8, 9),
      lastFertilized: DateTime(2026, 9, 20),
      wateringPlan: WateringPlan(intervalDays: 7, preferredTime: const TimeOfDay(hour: 9, minute: 0)),
      careLog: [CareEvent(type: 'water', date: DateTime(2026, 10, 8, 9)), CareEvent(type: 'prune', date: DateTime(2026, 10, 2))],
    );
    final c = calendarFor([p], DateTime(2026, 10), now: _now);
    final water = c.where((e) => e.kind == 'water').toList();
    expect(water.where((e) => e.done).single.day, DateTime(2026, 10, 8));
    expect([for (final e in water.where((e) => !e.done)) e.day.day], [15, 22, 29]);
    expect(c.singleWhere((e) => e.kind == 'fertilize').day, DateTime(2026, 10, 20));
    expect(c.any((e) => e.kind == 'prune' && e.done), isTrue);
  });

  test('tedavinin 3. ve 7. günü kontrol', () {
    final p = Plant(
      id: 'a',
      name: 'Aloe',
      location: 'ev',
      addedDate: DateTime(2026, 9, 1),
      lastWatered: _now,
      lastFertilized: _now,
      treatment: TreatmentTrack(diseaseName: 'x', start: DateTime(2026, 10, 9), startRecordId: 'r'),
    );
    final checks = calendarFor([p], DateTime(2026, 10), now: _now).where((e) => e.kind == 'check').map((e) => e.day.day);
    expect(checks, [11, 15]);
  });

  test('gecikmiş sulama bugüne yazılır', () {
    final p = Plant(id: 'a', name: 'Pothos', location: 'ev', addedDate: DateTime(2026, 9, 1), lastWatered: DateTime(2026, 10, 1), lastFertilized: _now);
    final water = calendarFor([p], DateTime(2026, 10), now: _now).where((e) => e.kind == 'water' && !e.done).map((e) => e.day.day);
    expect(water, [10, 13, 16, 19, 22, 25, 28, 31]);
  });

  test('kaçırılan sulama günü geciken, ertesi gün geç yapılan sulama gec olur', () {
    final su = [DateTime(2026, 10, 1), DateTime(2026, 10, 4), DateTime(2026, 10, 7), DateTime(2026, 10, 12)];
    final p = Plant(
      id: 'm',
      name: 'Monstera Deliciosa',
      location: 'ev',
      addedDate: DateTime(2026, 9, 1),
      lastWatered: su.last,
      wateringPlan: WateringPlan(intervalDays: 3, preferredTime: const TimeOfDay(hour: 9, minute: 0)),
      careLog: [for (final d in su) CareEvent(type: 'water', date: d)],
    );
    final o = ayOzeti([p], DateTime(2026, 10), now: DateTime(2026, 10, 17, 10));
    expect([for (final e in o.entries) if (e.value.geciken.isNotEmpty) e.key], [10, 11, 15, 16, 17]);
    expect([for (final e in o.entries) if (e.value.gec) e.key], [1, 12]); // 1 Ekim: eklendiğinden beri ilk sulama, gecikmeli
    expect(sulamaGecikti(p, DateTime(2026, 10, 9)), isFalse);
    expect(sulamaGecikti(p, DateTime(2026, 10, 10)), isTrue);
  });

  test('kullanıcı görevi: haftalık tekrar, kaçırılınca kızgın, geç yapılınca uykulu ve bugüne taşınır', () {
    final o = OzelGorev(id: 'g1', tur: 'leaf', baslangic: DateTime(2026, 10, 5), tekrar: 'hafta');
    final p = Plant(
      id: 'm',
      name: 'Monstera',
      location: 'ev',
      addedDate: DateTime(2026, 9, 1),
      lastWatered: DateTime(2026, 10, 16),
      wateringPlan: WateringPlan(intervalDays: 30, preferredTime: const TimeOfDay(hour: 9, minute: 0)),
      careLog: [
        CareEvent(type: 'water', date: DateTime(2026, 10, 16)),
        CareEvent(type: 'note', date: DateTime(2026, 10, 5, 9), gorevId: 'g1', gorevGunu: DateTime(2026, 10, 5)),
        CareEvent(type: 'note', date: DateTime(2026, 10, 13, 9), gorevId: 'g1', gorevGunu: DateTime(2026, 10, 12)),
      ],
      ozelGorevler: [o],
    );
    final now = DateTime(2026, 10, 20, 10);
    expect(gorevGunleri(o, DateTime(2026, 10, 31)).map((d) => d.day), [5, 12, 19, 26]);
    final oz = ayOzeti([p], DateTime(2026, 10), now: now);
    expect([for (final e in oz.entries) if (e.value.ozelKacan.isNotEmpty) e.key], [12, 19]);
    expect(oz[13]!.gec, isTrue);
    final bugun = calendarFor([p], DateTime(2026, 10), now: now).where((e) => e.kind == 'gorev' && e.day == DateTime(2026, 10, 20)).toList();
    expect(bugun.single.gorevGunu, DateTime(2026, 10, 19));
    final planli = calendarFor([p], DateTime(2026, 10), now: now).where((e) => e.kind == 'gorev' && e.day.day == 26);
    expect(planli.length, 1);
  });

  test('aylık görev 31 olmayan aylarda atlanır', () {
    final o = OzelGorev(id: 'g', tur: 'fertilize', baslangic: DateTime(2026, 1, 31), tekrar: 'ay');
    expect(gorevGunleri(o, DateTime(2026, 5, 31)).map((d) => d.month), [1, 3, 5]);
  });

  test('json: kullanıcı görevleri ve görev kaydı saklanır', () {
    final p = Plant(id: 'a', name: 'A', location: 'ev', addedDate: DateTime(2026, 1, 1), ozelGorevler: [OzelGorev(id: 'x', tur: 'other', metin: 'Sisle', baslangic: DateTime(2026, 2, 1), tekrar: 'ay')], careLog: [CareEvent(type: 'note', date: DateTime(2026, 2, 1), gorevId: 'x', gorevGunu: DateTime(2026, 2, 1))]);
    final q = Plant.fromJson(p.toJson());
    expect(q.ozelGorevler.single.metin, 'Sisle');
    expect(q.ozelGorevler.single.tekrar, 'ay');
    expect(q.careLog.single.gorevId, 'x');
  });
}
