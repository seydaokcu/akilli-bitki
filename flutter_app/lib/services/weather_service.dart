import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/plant_models.dart';
import '../models/weather_models.dart';
import 'insight_service.dart';
import 'location_service.dart';

export '../models/weather_models.dart';

/// Open-Meteo ile 5 günlük hava tahmini (API anahtarı gerektirmez).
///
/// Konum iki kipte çalışır:
/// * otomatik: cihaz konumu (izin istenir; reddedilirse [durum] = izinYok, uygulama çalışmaya devam eder)
/// * elle: kullanıcının seçtiği şehir/ilçe; kullanıcı "Mevcut konumumu kullan" diyene kadar korunur.
///
/// Tahmin, konumu ve zamanıyla birlikte SharedPreferences'ta saklanır; aynı konum için
/// en fazla saatte bir istek atılır, istek başarısız olursa son tahmin gösterilmeye devam eder.
class WeatherService {
  static WeatherForecast? cached;

  /// Arayüzün dinlediği durum ve tahmin.
  static final durum = ValueNotifier<HavaDurumu>(HavaDurumu.yukleniyor);
  static final tahmin = ValueNotifier<WeatherForecast?>(null);

  /// Konum izni kalıcı olarak reddedildi (yalnız ayarlardan açılabilir).
  static bool izinKalici = false;

  static const _kCity = 'hava_sehir', _kLat = 'hava_lat', _kLon = 'hava_lon', _kMod = 'hava_mod', _kCache = 'hava_tahmin';
  static const _tazelik = Duration(minutes: 60);
  static const gunSayisi = 5;
  static Future<WeatherForecast?>? _suren;

  /// Elle seçilmiş konum var mı? Varsayılan otomatik konumdur.
  static Future<bool> elleMi() async => (await SharedPreferences.getInstance()).getString(_kMod) == 'elle';

  /// Gösterilen konumun adı (elle seçilen şehir ya da son algılanan konum).
  static Future<String?> savedCity() async {
    final p = await SharedPreferences.getInstance();
    if (await elleMi()) return p.getString(_kCity);
    return cached?.city;
  }

  static Future<List<CityResult>> searchCity(String q) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {'name': q, 'count': '10', 'language': 'tr'});
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    final list = (jsonDecode(utf8.decode(res.bodyBytes))['results'] as List?) ?? const [];
    return [
      for (final r in list)
        CityResult(
          r['name'].toString(),
          [r['admin2'], r['admin1'], r['country']].whereType<String>().where((s) => s != r['name']).toSet().join(', '),
          (r['latitude'] as num).toDouble(),
          (r['longitude'] as num).toDouble(),
          province: r['admin1'] as String?,
        ),
    ];
  }

  /// Elle konum seçer ve tahmini hemen yeniler.
  static Future<void> setCity(CityResult c) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMod, 'elle');
    await prefs.setString(_kCity, c.label);
    await prefs.setDouble(_kLat, c.lat);
    await prefs.setDouble(_kLon, c.lon);
    await refresh(force: true);
  }

  /// Otomatik konuma döner (izin yoksa ister).
  static Future<void> useCurrentLocation() async {
    await (await SharedPreferences.getInstance()).setString(_kMod, 'gps');
    await refresh(force: true);
  }

  /// Konumu belirler ve gerekirse tahmini indirir. Aynı anda gelen çağrılar tek isteği paylaşır.
  static Future<WeatherForecast?> refresh({bool force = false}) {
    return _suren ??= _yenile(force).whenComplete(() => _suren = null);
  }

  static Future<WeatherForecast?> _yenile(bool force) async {
    final prefs = await SharedPreferences.getInstance();
    if (cached == null) {
      final s = prefs.getString(_kCache);
      if (s != null) {
        try {
          cached = WeatherForecast.fromJson(jsonDecode(s) as Map<String, dynamic>);
        } catch (_) {}
      }
    }
    if (tahmin.value == null && cached != null) tahmin.value = cached;
    if (tahmin.value == null || force) durum.value = HavaDurumu.yukleniyor;

    double lat, lon;
    String? ad;
    if (await elleMi()) {
      final la = prefs.getDouble(_kLat), lo = prefs.getDouble(_kLon);
      if (la == null || lo == null) {
        await prefs.setString(_kMod, 'gps');
        return _yenile(force);
      }
      (lat, lon, ad) = (la, lo, prefs.getString(_kCity));
    } else {
      final k = await LocationService.konumAl(adCoz: false);
      switch (k) {
        case KonumBulundu():
          (lat, lon) = (k.lat, k.lon);
          izinKalici = false;
        case KonumIzniYok():
          izinKalici = k.kalici;
          durum.value = HavaDurumu.izinYok;
          return cached;
        case KonumServisiKapali():
          durum.value = HavaDurumu.konumKapali;
          return cached;
        case KonumAlinamadi():
          durum.value = cached != null ? HavaDurumu.hazir : HavaDurumu.konumAlinamadi;
          return cached;
      }
      // Aynı yerdeysek önceki adı kullan; değilse yeniden çöz.
      final c = cached;
      ad = (c != null && _yakin(c, lat, lon) && c.city != 'Mevcut konum') ? c.city : await LocationService.yerAdi(lat, lon);
      ad ??= 'Mevcut konum';
    }

    final c = cached;
    if (!force && c != null && c.city == ad && _yakin(c, lat, lon) && DateTime.now().difference(c.fetchedAt) < _tazelik && _bugunVar(c)) {
      tahmin.value = c;
      durum.value = HavaDurumu.hazir;
      return c;
    }

    try {
      final f = await _indir(lat, lon, ad ?? 'Seçili konum');
      cached = f;
      tahmin.value = f;
      durum.value = HavaDurumu.hazir;
      await prefs.setString(_kCache, jsonEncode(f.toJson()));
    } catch (e) {
      debugPrint('Hava durumu alınamadı: $e');
      // Aynı konumun eski tahmini varsa onu göstermeye devam et.
      final eski = cached;
      if (eski != null && eski.city == ad && _yakin(eski, lat, lon)) {
        tahmin.value = eski;
        durum.value = HavaDurumu.hazir;
      } else {
        durum.value = HavaDurumu.hata;
      }
    }
    return cached;
  }

  static bool _yakin(WeatherForecast f, double lat, double lon) => (f.lat - lat).abs() < 0.05 && (f.lon - lon).abs() < 0.05;

  /// Önbellekteki tahmin bugünü ve ilerisini kapsıyor mu?
  static bool _bugunVar(WeatherForecast f) {
    final n = DateTime.now();
    final bugun = DateTime(n.year, n.month, n.day);
    return f.days.isNotEmpty && !f.days.first.date.isAfter(bugun) && !f.days.last.date.isBefore(bugun);
  }

  static Future<WeatherForecast> _indir(double lat, double lon, String ad) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': lat.toStringAsFixed(4),
      'longitude': lon.toStringAsFixed(4),
      'current': 'temperature_2m',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max',
      'timezone': 'auto',
      'forecast_days': '$gunSayisi',
    });
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    final d = j['daily'] as Map<String, dynamic>;
    final n = (d['time'] as List).length;
    double v(String k, int i) => ((d[k] as List?)?[i] as num?)?.toDouble() ?? 0;
    return WeatherForecast(
      city: ad,
      lat: lat,
      lon: lon,
      current: (((j['current'] as Map?)?['temperature_2m']) as num?)?.toDouble() ?? v('temperature_2m_max', 0),
      fetchedAt: DateTime.now(),
      days: [
        for (var i = 0; i < n; i++)
          WeatherDay(
            date: DateTime.parse((d['time'] as List)[i] as String),
            min: v('temperature_2m_min', i),
            max: v('temperature_2m_max', i),
            rainMm: v('precipitation_sum', i),
            rainProb: v('precipitation_probability_max', i).round(),
            code: v('weather_code', i).round(),
          ),
      ],
    );
  }
}

/// Dış mekândaki (balkon, bahçe) bitkiler için bugün/yarın hava uyarıları.
///
/// * frost: en düşük ≤ 3 °C → içeri al
/// * heat: en yüksek ≥ 33 °C → gölgeye al, sabah erken sula
/// * rain: yalnız bahçe; ≥ 5 mm ya da %70+ olasılıkla ≥ 2 mm → sulamayı ertele
List<PlantInsight> weatherInsights(Plant p, WeatherForecast? f, {DateTime? now}) {
  if (f == null) return const [];
  final loc = p.location.toLowerCase();
  final outdoor = loc.contains('balkon') || loc.contains('bahçe') || loc.contains('bahce');
  if (!outdoor) return const [];
  now ??= DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final out = <PlantInsight>[];
  String when(DateTime d) => d.difference(today).inDays <= 0 ? 'Bugün' : 'Yarın';
  final next = f.days.where((d) => d.date.difference(today).inDays >= 0 && d.date.difference(today).inDays <= 1).toList();

  final cold = next.where((d) => d.min <= 3).toList();
  if (cold.isNotEmpty) {
    final d = cold.reduce((a, b) => a.min <= b.min ? a : b);
    out.add(PlantInsight(kind: 'frost', severity: 2, title: 'Don riski', text: '${when(d.date)} gece ${d.min.round()}°C bekleniyor; bitkini içeri al ya da örtüyle koru.'));
  }
  final hot = next.where((d) => d.max >= 33).toList();
  if (hot.isNotEmpty) {
    final d = hot.reduce((a, b) => a.max >= b.max ? a : b);
    out.add(PlantInsight(kind: 'heat', severity: 1, title: 'Sıcak dalgası', text: '${when(d.date)} ${d.max.round()}°C; öğle güneşinden koru, sabah erken sula.'));
  }
  if (loc.contains('bahçe') || loc.contains('bahce')) {
    final wet = next.where((d) => d.rainMm >= 5 || (d.rainProb >= 70 && d.rainMm >= 2)).toList();
    if (wet.isNotEmpty) {
      final d = wet.first;
      out.add(PlantInsight(kind: 'rain', severity: 0, title: 'Yağmur bekleniyor', text: '${when(d.date)} ${d.rainMm.toStringAsFixed(d.rainMm < 10 ? 1 : 0).replaceAll('.', ',')} mm yağış; sulamayı erteleyebilirsin.'));
    }
  }
  return out;
}
