import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_config.dart';

/// Yerel ağdaki ESP32 köprü sunucusu (esp_server, FastAPI, port 8000) ile konuşur.
/// Kart sunucuya WebSocket ile bağlıdır; uygulama kimlik + eşleşme koduyla komut gönderir.
///
/// Sunucu adresi:
///  - Boş (varsayılan): ana sunucu adresi + /esp  (ör. https://xxx.ngrok-free.app/esp).
///    Yapay zekâ sunucusu bu istekleri bilgisayardaki esp_server'a aktarır; böylece
///    uygulama farklı ağlardan da karta ulaşır.
///  - Doğrudan: 127.0.0.1:8000 (emülatör, adb reverse) ya da 192.168.137.1:8000 (etkin nokta).
class YerelCihazService {
  static const varsayilanSunucu = String.fromEnvironment('ESP_SERVER', defaultValue: '');
  static const _kSunucu = 'esp_sunucu_v2', _kKimlik = 'esp_test_kimlik', _kKod = 'esp_test_kod';

  static String sunucu = varsayilanSunucu;
  static String? kimlik, kod;

  static bool get kayitli => (kimlik ?? '').isNotEmpty && (kod ?? '').isNotEmpty;

  static Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    sunucu = p.getString(_kSunucu) ?? varsayilanSunucu;
    kimlik = p.getString(_kKimlik);
    kod = p.getString(_kKod);
  }

  static Future<void> kaydet({String? sunucuAdresi, String? cihazKimligi, String? eslesmeKodu}) async {
    final p = await SharedPreferences.getInstance();
    if (sunucuAdresi != null) await p.setString(_kSunucu, sunucu = sunucuAdresi.trim());
    if (cihazKimligi != null) await p.setString(_kKimlik, kimlik = kimlikDuzelt(cihazKimligi));
    if (eslesmeKodu != null) await p.setString(_kKod, kod = kodDuzelt(eslesmeKodu));
  }

  static Future<void> unut() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kKimlik);
    await p.remove(_kKod);
    kimlik = kod = null;
  }

  static String kimlikDuzelt(String s) => s.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');
  static String kodDuzelt(String s) => s.toUpperCase().replaceAll(RegExp(r'\s'), '');

  /// Ekranda gösterilen adres.
  static String get gorunenSunucu => sunucu.trim().isEmpty ? '${ApiConfig.baseUrl}/esp' : sunucu;

  static Uri _adres(String yol) {
    if (sunucu.trim().isEmpty) return Uri.parse('${ApiConfig.baseUrl}/esp$yol');
    var s = sunucu.trim();
    if (!s.startsWith('http')) s = 'http://$s';
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    return Uri.parse('$s$yol');
  }

  /// Hata metni ya da (başarılıysa) sunucunun JSON cevabı.
  static Future<({String? hata, Map<String, dynamic>? veri})> _post(String yol, Map<String, Object?> govde) async {
    try {
      final r = await http
          .post(_adres(yol), headers: {'Content-Type': 'application/json', ...ApiConfig.ekBasliklar}, body: jsonEncode(govde))
          .timeout(const Duration(seconds: 15));
      final v = jsonDecode(utf8.decode(r.bodyBytes));
      if (r.statusCode == 200 && v is Map<String, dynamic>) return (hata: null, veri: v);
      return (hata: '${v is Map ? v['detail'] : r.body}', veri: null);
    } catch (_) {
      return (hata: 'Sunucuya ulaşılamadı ($gorunenSunucu). Sunucu açık mı, adres doğru mu?', veri: null);
    }
  }

  /// Kimlik ve kodu sunucuda doğrular; başarılıysa kaydeder ve null döner.
  static Future<String?> eslestir(String cihazKimligi, String eslesmeKodu) async {
    final r = await _post('/eslestir', {'cihazKimligi': kimlikDuzelt(cihazKimligi), 'eslesmeKodu': kodDuzelt(eslesmeKodu)});
    if (r.hata != null) return r.hata;
    await kaydet(cihazKimligi: cihazKimligi, eslesmeKodu: eslesmeKodu);
    return null;
  }

  /// Kartın son sensör ölçümü. Hata varsa [hata] doludur.
  static Future<({String? hata, SensorDurumu? durum})> durum() async {
    final r = await _post('/durum', {'cihazKimligi': kimlik, 'eslesmeKodu': kod});
    if (r.hata != null) return (hata: r.hata, durum: null);
    final v = r.veri!;
    if (v['veriVar'] != true) return (hata: null, durum: null);
    double? sayi(String k) => (v[k] as num?)?.toDouble();
    return (
      hata: null,
      durum: SensorDurumu(
        bitki1Nem: sayi('bitki1Nem'),
        bitki2Nem: sayi('bitki2Nem'),
        depoDoluluk: sayi('depoDoluluk'),
        saniyeOnce: sayi('saniyeOnce') ?? 0,
      ),
    );
  }

  /// Karttaki LED'i [sayi] kez yakıp söndürür. Hata metni ya da null döner.
  static Future<String?> blink({int sayi = 5}) async {
    final r = await _post('/blink', {'cihazKimligi': kimlik, 'eslesmeKodu': kod, 'sayi': sayi});
    if (r.hata != null) return r.hata;
    if (r.veri?['kartCevabi'] == null) return 'Komut gönderildi ama kart 5 sn içinde cevap vermedi.';
    return null;
  }
}

/// Kartın gönderdiği son ölçüm. Sensör ölçemediyse ilgili değer null olur.
class SensorDurumu {
  const SensorDurumu({this.bitki1Nem, this.bitki2Nem, this.depoDoluluk, this.saniyeOnce = 0});
  final double? bitki1Nem, bitki2Nem, depoDoluluk;

  /// Ölçümün sunucuya ulaşmasının üzerinden geçen süre.
  final double saniyeOnce;

  /// Kart 1 sn'de bir ölçüm gönderir; 10 sn'den eski ölçüm "bağlantı yok" sayılır.
  bool get guncel => saniyeOnce < 10;
}
