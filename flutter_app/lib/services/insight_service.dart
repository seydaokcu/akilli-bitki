import '../models/plant_models.dart';

/// Sensör geçmişinden çıkarılan uyarı / tahmin.
class PlantInsight {
  const PlantInsight({required this.kind, required this.title, required this.text, required this.severity, this.when});

  /// forecast | water_now | overwater | dry
  final String kind;
  final String title, text;

  /// 0 bilgi, 1 dikkat, 2 uyarı
  final int severity;
  final DateTime? when;

  /// Çiko'ya bağlam olarak giden tek satır.
  String get summary => '$title: $text';
}

const _trWeekday = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

/// "bugün 14:00", "yarın 09:00", "Çarşamba 18:00"
String relativeTime(DateTime t, DateTime now) {
  final d0 = DateTime(now.year, now.month, now.day);
  final d1 = DateTime(t.year, t.month, t.day);
  final diff = d1.difference(d0).inDays;
  final hh = '${t.hour.toString().padLeft(2, '0')}:00';
  if (diff <= 0) return 'bugün $hh';
  if (diff == 1) return 'yarın $hh';
  return '${_trWeekday[t.weekday - 1]} $hh';
}

bool _succulent(Plant p) {
  final s = '${p.name} ${p.latinName ?? ''}'.toLowerCase();
  return ['aloe', 'kaktüs', 'kaktus', 'cact', 'sansevieria', 'paşa kılıcı', 'sukulent', 'echeveria', 'haworthia'].any(s.contains);
}

/// Nem geçmişinden (saatlik örnekler) uyarılar üretir. En önemlisi başta.
///
/// * forecast / water_now: son sulamadan beri nem düşüş hızına (doğrusal regresyon)
///   göre eşiğe ne zaman ineceği.
/// * overwater: son 3 günün %80'inden fazlası çok nemli → kök çürümesi riski.
/// * dry: son 24 saattir eşiğin altında.
List<PlantInsight> insightsFor(Plant p, {double threshold = 40, DateTime? now}) {
  if (!p.iotEnabled) return const [];
  now ??= DateTime.now();
  final readings = [...p.moistureHistory]..sort((a, b) => a.time.compareTo(b.time));
  final cur = p.currentMoisture;
  if (cur != null && (readings.isEmpty || now.difference(readings.last.time).inMinutes >= 10)) {
    readings.add(MoistureReading(time: now, moisture: cur));
  }
  if (readings.length < 2) return const [];
  final out = <PlantInsight>[];
  final last = readings.last;

  // Kuru kalma: sondan geriye eşiğin altındaki kesintisiz süre.
  var dryFrom = last.time;
  for (var i = readings.length - 1; i >= 0 && readings[i].moisture < threshold; i--) {
    dryFrom = readings[i].time;
  }
  final dryHours = last.moisture < threshold ? last.time.difference(dryFrom).inHours : 0;
  if (dryHours >= 24) {
    out.add(PlantInsight(kind: 'dry', severity: 2, title: 'Uzun süre susuz', text: '$dryHours saattir nem eşiğin (%${threshold.round()}) altında. Sulamayı ve pompayı kontrol et.'));
  }

  // Aşırı nem: son 72 saat.
  final wetLimit = _succulent(p) ? 60.0 : 80.0;
  final recent = readings.where((r) => now!.difference(r.time).inHours <= 72).toList();
  if (recent.length >= 12) {
    final wet = recent.where((r) => r.moisture >= wetLimit).length / recent.length;
    if (wet >= 0.8) {
      out.add(PlantInsight(
        kind: 'overwater',
        severity: 2,
        title: 'Kök çürümesi riski',
        text: 'Son 3 gündeki ölçümlerin çoğu (%${(wet * 100).round()}) %${wetLimit.round()} üstünde. ${_succulent(p) ? '${p.name} kuru toprağı sever; ' : ''}eşiği düşür ya da drenajı kontrol et.',
      ));
    }
  }

  // Sulama tahmini: son belirgin artıştan (sulama) sonraki düşüş.
  var start = 0;
  for (var i = 1; i < readings.length; i++) {
    if (readings[i].moisture - readings[i - 1].moisture > 5) start = i;
  }
  final seg = readings.sublist(start).where((r) => now!.difference(r.time).inHours <= 72).toList();
  if (last.moisture <= threshold && dryHours < 24) {
    out.add(PlantInsight(kind: 'water_now', severity: 1, title: 'Şimdi sulanmalı', text: 'Nem %${last.moisture.round()}, eşik %${threshold.round()}.'));
  } else if (seg.length >= 3 && seg.last.time.difference(seg.first.time).inHours >= 3) {
    final t0 = seg.first.time;
    final xs = [for (final r in seg) r.time.difference(t0).inMinutes / 60.0];
    final ys = [for (final r in seg) r.moisture];
    final n = xs.length;
    final mx = xs.reduce((a, b) => a + b) / n, my = ys.reduce((a, b) => a + b) / n;
    var sxy = 0.0, sxx = 0.0;
    for (var i = 0; i < n; i++) {
      sxy += (xs[i] - mx) * (ys[i] - my);
      sxx += (xs[i] - mx) * (xs[i] - mx);
    }
    final slope = sxx == 0 ? 0.0 : sxy / sxx; // % / saat
    if (slope < -0.05) {
      final hours = (last.moisture - threshold) / -slope;
      final when = last.time.add(Duration(minutes: (hours * 60).round()));
      if (hours <= 24 * 7) {
        out.add(PlantInsight(
          kind: 'forecast',
          severity: hours <= 12 ? 1 : 0,
          title: 'Tahmini sulama',
          text: '${relativeTime(when, now)} civarı · nem saatte %${(-slope).toStringAsFixed(1)} düşüyor',
          when: when,
        ));
      }
    }
  }

  out.sort((a, b) => b.severity.compareTo(a.severity));
  return out;
}

/// Mevsime göre bakım önerileri (bilgi seviyesi; yalnız bitki detayında gösterilir).
///
/// * İlkbahar (Mart-Mayıs): ayda bir gübre; 1 yılı geçen bitkide saksı değiştirme
/// * Yaz (Haziran-Ağustos): dış mekânda sabah erken sulama
/// * Sonbahar (Eylül-Kasım): dış mekânda soğuğa hazırlık
/// * Kış (Aralık-Şubat): sık sulama planını seyrekleştir, gübreyi durdur
List<PlantInsight> seasonalInsights(Plant p, {DateTime? now}) {
  now ??= DateTime.now();
  final m = now.month;
  final loc = p.location.toLowerCase();
  final outdoor = loc.contains('balkon') || loc.contains('bahçe') || loc.contains('bahce');
  final out = <PlantInsight>[];
  if (m >= 3 && m <= 5) {
    final fert = p.lastFertilized == null || now.difference(p.lastFertilized!).inDays > 30;
    if (fert) out.add(const PlantInsight(kind: 'season', severity: 0, title: 'Bahar: büyüme dönemi', text: 'Yeni yapraklar için ayda bir sıvı gübre ver.'));
    final repotted = p.careLog.any((e) => e.type == 'repot' && now!.difference(e.date).inDays < 365);
    if (!repotted && now.difference(p.addedDate).inDays >= 365) {
      out.add(const PlantInsight(kind: 'repot', severity: 0, title: 'Saksı değiştirme zamanı', text: 'Bir yıldır aynı saksıda; kökler büyüdüyse bir boy büyük saksıya al.'));
    }
  } else if (m >= 6 && m <= 8) {
    if (outdoor) out.add(const PlantInsight(kind: 'season', severity: 0, title: 'Yaz bakımı', text: 'Sıcakta toprak hızlı kurur; sabah erken sula, öğle güneşinden koru.'));
  } else if (m >= 9 && m <= 11) {
    if (outdoor) out.add(const PlantInsight(kind: 'season', severity: 0, title: 'Sonbahar hazırlığı', text: 'Geceler serinliyor; soğuğa hassas bitkileri içeri almaya hazırlan.'));
  } else {
    if ((p.wateringPlan?.intervalDays ?? 3) <= 4) {
      out.add(const PlantInsight(kind: 'season', severity: 0, title: 'Kış: dinlenme dönemi', text: 'Sulama aralığını uzat (ör. 6-7 gün), gübreyi bahara kadar durdur.'));
    }
  }
  return out;
}
