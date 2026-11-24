// Hava durumu veri modelleri (Open-Meteo). Servis: services/weather_service.dart, arayüz: ui/leafy/hava_seridi.dart.

/// Günlük hava görünümü; WMO hava kodundan türetilir.
enum HavaTuru { gunesli, parcali, bulutlu, sisli, yagmurlu, karli, firtina }

/// WMO weather_code → [HavaTuru] (https://open-meteo.com/en/docs, "WMO Weather interpretation codes").
HavaTuru havaTuruKoddan(int code) {
  if (code == 0) return HavaTuru.gunesli;
  if (code <= 2) return HavaTuru.parcali;
  if (code == 3) return HavaTuru.bulutlu;
  if (code == 45 || code == 48) return HavaTuru.sisli;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return HavaTuru.karli;
  if (code >= 95) return HavaTuru.firtina;
  return HavaTuru.yagmurlu; // 51-67 çisenti/yağmur, 80-82 sağanak
}

const havaTuruAdi = {
  HavaTuru.gunesli: 'Güneşli',
  HavaTuru.parcali: 'Parçalı bulutlu',
  HavaTuru.bulutlu: 'Bulutlu',
  HavaTuru.sisli: 'Sisli',
  HavaTuru.yagmurlu: 'Yağmurlu',
  HavaTuru.karli: 'Karlı',
  HavaTuru.firtina: 'Fırtınalı',
};

class WeatherDay {
  const WeatherDay({required this.date, required this.min, required this.max, required this.rainMm, required this.rainProb, this.code = 0});
  final DateTime date;
  final double min, max, rainMm;
  final int rainProb;

  /// WMO hava kodu.
  final int code;

  HavaTuru get tur => havaTuruKoddan(code);

  Map<String, dynamic> toJson() => {'d': date.toIso8601String(), 'mn': min, 'mx': max, 'r': rainMm, 'p': rainProb, 'c': code};
  factory WeatherDay.fromJson(Map<String, dynamic> j) => WeatherDay(
        date: DateTime.parse(j['d'] as String),
        min: (j['mn'] as num).toDouble(),
        max: (j['mx'] as num).toDouble(),
        rainMm: (j['r'] as num).toDouble(),
        rainProb: (j['p'] as num).toInt(),
        code: (j['c'] as num).toInt(),
      );
}

class WeatherForecast {
  const WeatherForecast({required this.city, required this.current, required this.days, required this.fetchedAt, this.lat = 0, this.lon = 0});

  /// Gösterilen konum adı, ör. "Seyhan, Adana".
  final String city;
  final double current;
  final List<WeatherDay> days;
  final DateTime fetchedAt;
  final double lat, lon;

  Map<String, dynamic> toJson() => {'city': city, 'cur': current, 'at': fetchedAt.toIso8601String(), 'lat': lat, 'lon': lon, 'days': [for (final d in days) d.toJson()]};
  factory WeatherForecast.fromJson(Map<String, dynamic> j) => WeatherForecast(
        city: j['city'] as String,
        current: (j['cur'] as num).toDouble(),
        fetchedAt: DateTime.parse(j['at'] as String),
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        days: [for (final d in j['days'] as List) WeatherDay.fromJson(Map<String, dynamic>.from(d as Map))],
      );
}

/// Şehir/ilçe arama sonucu (Open-Meteo geocoding).
class CityResult {
  const CityResult(this.name, this.region, this.lat, this.lon, {this.province});
  final String name, region;
  final double lat, lon;

  /// İl (admin1); ilçe aramasında "Kadıköy, İstanbul" etiketi için.
  final String? province;

  String get label => province == null || province == name ? name : '$name, $province';
}

/// Hava şeridinin durumu.
enum HavaDurumu { yukleniyor, hazir, izinYok, konumKapali, konumAlinamadi, hata }
