import '../models/plant_models.dart';

/// Takvimde bir gün kaydı.
class CalEntry {
  const CalEntry({required this.day, required this.plant, required this.kind, required this.done, this.gorev, this.gorevGunu});
  final DateTime day;
  final String plant;

  /// water | fertilize | check | repot | prune | photo | note
  final String kind;

  /// Yapıldı (bakım günlüğünden) mı, planlı mı.
  final bool done;

  /// Kullanıcının eklediği görevse görev ve görevin düştüğü gün (taşınan görevde [day]'den önce).
  final OzelGorev? gorev;
  final DateTime? gorevGunu;

  String get label => switch (kind) {
        'water' => done ? 'Sulandı' : 'Sulama günü',
        'fertilize' => done ? 'Gübrelendi' : 'Gübre zamanı',
        'check' => 'Tedavi kontrol fotoğrafı',
        'repot' => 'Saksı değiştirildi',
        'prune' => 'Budandı',
        'photo' => 'Günlüğe fotoğraf',
        _ => 'Not',
      };
}

DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

/// [month] ayının bakım takvimi: geçmiş günler bakım günlüğünden (yapılanlar),
/// bugün ve sonrası plandan (sulama aralığı, ayda bir gübre, tedavinin 3. ve 7. günü).
List<CalEntry> calendarFor(List<Plant> plants, DateTime month, {DateTime? now}) {
  now ??= DateTime.now();
  final today = _d(now);
  final first = DateTime(month.year, month.month, 1);
  final last = DateTime(month.year, month.month + 1, 0);
  bool inMonth(DateTime d) => !d.isBefore(first) && !d.isAfter(last);
  final out = <CalEntry>[];

  for (final p in plants) {
    for (final e in p.careLog) {
      final d = _d(e.date);
      if (inMonth(d)) out.add(CalEntry(day: d, plant: p.name, kind: e.type, done: true));
    }
    // Planlı sulama: son sulamadan itibaren aralık katları.
    final interval = p.wateringPlan?.intervalDays ?? 3;
    final base = p.lastWatered == null ? today : _d(p.lastWatered!);
    var next = p.lastWatered == null ? today : base.add(Duration(days: interval));
    // Gecikmiş sulama bugüne yazılır (ana sayfadaki "su bekliyor" ile tutarlı).
    if (next.isBefore(today)) next = today;
    for (var d = next; !d.isAfter(last); d = d.add(Duration(days: interval))) {
      if (inMonth(d) && !out.any((x) => x.done && x.kind == 'water' && x.plant == p.name && x.day == d)) {
        out.add(CalEntry(day: d, plant: p.name, kind: 'water', done: false));
      }
    }
    // Gübre: son gübreden 30 gün sonra (hiç yoksa bugün).
    final fert = p.lastFertilized == null ? today : _d(p.lastFertilized!).add(const Duration(days: 30));
    final fd = fert.isBefore(today) ? today : fert;
    if (inMonth(fd)) out.add(CalEntry(day: fd, plant: p.name, kind: 'fertilize', done: false));
    // Kullanıcı görevleri: bugünden sonraki günler planlı; bugün, bugün düşenler ve yapılmayıp taşınanlar.
    for (final o in p.ozelGorevler) {
      for (final g in gorevGunleri(o, last)) {
        if (!inMonth(g) || g.isBefore(today)) continue;
        if (g == today && gorevKaydi(p, o, g) != null) continue; // yapıldıysa günlükten gelir
        out.add(CalEntry(day: g, plant: p.name, kind: 'gorev', done: false, gorev: o, gorevGunu: g));
      }
      if (inMonth(today)) {
        for (final g in gorevGunleri(o, today.subtract(const Duration(days: 1)))) {
          if (gorevKaydi(p, o, g) == null) out.add(CalEntry(day: today, plant: p.name, kind: 'gorev', done: false, gorev: o, gorevGunu: g));
        }
      }
    }
    // Tedavi kontrolleri.
    final t = p.treatment;
    if (t != null && t.active) {
      for (final k in const [2, 6]) {
        final d = _d(t.start).add(Duration(days: k));
        if (inMonth(d) && !d.isBefore(today)) out.add(CalEntry(day: d, plant: p.name, kind: 'check', done: false));
      }
    }
  }
  out.sort((a, b) {
    final c = a.day.compareTo(b.day);
    return c != 0 ? c : a.plant.compareTo(b.plant);
  });
  return out;
}

/// [p] bitkisinin sulaması [d] gününde gecikmiş mi: son sulamadan (yoksa eklenme gününden) sulama aralığı
/// kadar gün geçtiği hâlde o gün sulanmamışsa. Bugün için "bekliyor", geçmiş için "yapılmadı" demektir.
bool sulamaGecikti(Plant p, DateTime d) {
  d = _d(d);
  final eklendi = _d(p.addedDate);
  if (d.isBefore(eklendi)) return false;
  final sulama = <DateTime>{
    for (final e in p.careLog)
      if (e.type == 'water') _d(e.date),
    if (p.lastWatered != null) _d(p.lastWatered!),
  };
  if (sulama.contains(d)) return false;
  final once = sulama.where((s) => s.isBefore(d));
  final taban = once.isEmpty ? eklendi : once.reduce((a, b) => a.isAfter(b) ? a : b);
  return d.difference(taban).inDays >= (p.wateringPlan?.intervalDays ?? 3);
}

/// [o] görevinin [son] gününe kadar düştüğü günler.
Iterable<DateTime> gorevGunleri(OzelGorev o, DateTime son) sync* {
  final bas = _d(o.baslangic);
  son = _d(son);
  for (var i = 0;; i++) {
    final g = switch (o.tekrar) {
      'hafta' => DateTime(bas.year, bas.month, bas.day + 7 * i),
      'ay' => DateTime(bas.year, bas.month + i, bas.day),
      _ => bas,
    };
    if (g.isAfter(son) || (o.tekrar == 'bir' && i > 0)) return;
    // Ayın 31'i gibi olmayan günler bir sonraki aya taşmasın.
    if (o.tekrar == 'ay' && g.day != bas.day) continue;
    yield g;
  }
}

/// [o] görevinin [gun] tekrarı için bakım kaydı (yapılmadıysa null).
CareEvent? gorevKaydi(Plant p, OzelGorev o, DateTime gun) {
  gun = _d(gun);
  for (final e in p.careLog) {
    if (e.gorevId == o.id && e.gorevGunu != null && _d(e.gorevGunu!) == gun) return e;
  }
  return null;
}

/// Takvimde bir günün özeti: o gün yapılan bakım türleri, sulaması geciken bitkiler ve tedavi.
class GunOzeti {
  GunOzeti({this.bitkiVar = false});

  /// Gün, ilk bitkinin eklendiği günden sonra mı.
  bool bitkiVar;

  /// O gün yapılan bakım türleri (water, fertilize, prune…).
  final Set<String> yapilan = {};

  /// Sulama günü geldiği hâlde o gün sulanmamış bitkiler (görev ertesi güne taşınır).
  final List<Plant> geciken = [];

  /// Kullanıcının bu gün için eklediği ama o gün yapılmayan görevler.
  final List<(Plant, OzelGorev)> ozelKacan = [];

  /// Dünden kalan bir sulama ya da görev bu gün yapıldı (geç yapıldı).
  bool gec = false;

  /// O gün tedavisi süren bitki var mı.
  bool tedavi = false;
}

/// [month] ayının gün gün özeti (yalnız bugüne kadar olan günler doldurulur).
Map<int, GunOzeti> ayOzeti(List<Plant> plants, DateTime month, {DateTime? now}) {
  final today = _d(now ?? DateTime.now());
  final last = DateTime(month.year, month.month + 1, 0);
  final out = <int, GunOzeti>{};
  for (var d = DateTime(month.year, month.month, 1); !d.isAfter(last) && !d.isAfter(today); d = DateTime(d.year, d.month, d.day + 1)) {
    out[d.day] = GunOzeti(bitkiVar: plants.any((p) => !_d(p.addedDate).isAfter(d)));
  }
  for (final p in plants) {
    for (final e in p.careLog) {
      final d = _d(e.date);
      if (d.year == month.year && d.month == month.month) out[d.day]?.yapilan.add(e.type);
    }
    for (final MapEntry(key: gun, value: o) in out.entries) {
      final d = DateTime(month.year, month.month, gun);
      if (sulamaGecikti(p, d)) {
        o.geciken.add(p);
      } else if (!d.isBefore(_d(p.addedDate)) && p.careLog.any((e) => e.type == 'water' && _d(e.date) == d) && sulamaGecikti(p, DateTime(d.year, d.month, d.day - 1))) {
        o.gec = true;
      }
    }
    for (final o in p.ozelGorevler) {
      for (final g in gorevGunleri(o, today.subtract(const Duration(days: 1)))) {
        if (g.year != month.year || g.month != month.month) continue;
        final k = gorevKaydi(p, o, g);
        if (k == null || _d(k.date).isAfter(g)) out[g.day]?.ozelKacan.add((p, o));
      }
    }
    for (final e in p.careLog) {
      if (e.gorevGunu == null) continue;
      final d = _d(e.date);
      if (d.year == month.year && d.month == month.month && _d(e.gorevGunu!).isBefore(d)) out[d.day]?.gec = true;
    }
    final t = p.treatment;
    if (t != null) {
      final bas = _d(t.start);
      final son = t.endedAt != null ? _d(t.endedAt!) : (t.active ? today : bas.add(Duration(days: t.days)));
      for (final MapEntry(key: gun, value: o) in out.entries) {
        final d = DateTime(month.year, month.month, gun);
        if (!d.isBefore(bas) && !d.isAfter(son)) o.tedavi = true;
      }
    }
  }
  return out;
}
