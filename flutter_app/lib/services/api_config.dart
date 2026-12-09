import 'package:shared_preferences/shared_preferences.dart';

/// Yapay zekâ sunucusunun adresi (Google Cloud Run).
///
/// Varsayılan derleme sırasında verilir:
///   flutter build apk --dart-define=API_URL=http://127.0.0.1:8765
/// USB ile bağlı telefonda `adb reverse tcp:8765 tcp:8765` sayesinde
/// 127.0.0.1 bilgisayardaki sunucuya gider (Wi-Fi gerekmez).
///
/// Kullanıcı adresi uygulama içinden (sunucu hatası ekranı) değiştirebilir;
/// seçilen adres cihazda saklanır.
class ApiConfig {
  static const String defaultUrl = String.fromEnvironment('API_URL', defaultValue: 'https://akilli-bitki-ai-719563888997.europe-west3.run.app');

  /// ngrok'un ücretsiz plandaki "bu siteye girmek üzeresin" uyarı sayfasını atlatır.
  static const Map<String, String> ekBasliklar = {'ngrok-skip-browser-warning': '1'};
  // v3: Cloud Run'a geçişte eski kayıtlı ngrok adresleri kullanılmasın.
  static const _key = 'api_base_url_v3';

  static String _baseUrl = defaultUrl;
  static String get baseUrl => _baseUrl;

  /// Uygulama açılışında kayıtlı adresi yükler.
  static Future<void> load() async {
    try {
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      if (saved != null && saved.isNotEmpty) _baseUrl = saved;
    } catch (_) {}
  }

  /// "10.57.55.41:8765" gibi girişleri http://... biçimine getirip kaydeder.
  static Future<void> save(String url) async {
    var u = url.trim();
    if (u.isEmpty) u = defaultUrl;
    // ngrok yalnızca https kabul eder; yerel adresler (IP:port) http kalır.
    final ngrok = u.contains('ngrok');
    if (!u.startsWith('http')) u = '${ngrok ? 'https' : 'http'}://$u';
    if (ngrok) u = u.replaceFirst(RegExp(r'^http://'), 'https://');
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    _baseUrl = u;
    await (await SharedPreferences.getInstance()).setString(_key, u);
  }
}
