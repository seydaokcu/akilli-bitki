import 'package:shared_preferences/shared_preferences.dart';

/// Çiko sohbetinde soru hakkı.
/// Her gün [gunlukUcretsiz] ücretsiz soru verilir (gece yarısı yenilenir).
/// Ödüllü reklam izleyen kullanıcı [reklamOdulu] ek hak kazanır; kazanılan ek haklar
/// gün değişse de kaybolmaz. Hak, yalnızca soru başarıyla yanıtlanınca düşer.
class ChatHakki {
  ChatHakki._();

  static const gunlukUcretsiz = 2;
  static const reklamOdulu = 2;

  static const _kGun = 'chat_hak_gun';
  static const _kKullanilan = 'chat_hak_kullanilan';
  static const _kEk = 'chat_hak_ek';

  static String _bugun() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  static Future<SharedPreferences> _prefs() async {
    final p = await SharedPreferences.getInstance();
    if (p.getString(_kGun) != _bugun()) {
      await p.setString(_kGun, _bugun());
      await p.setInt(_kKullanilan, 0);
    }
    return p;
  }

  /// Kalan toplam soru hakkı (bugünkü ücretsiz + kazanılmış ek).
  static Future<int> kalan() async {
    final p = await _prefs();
    final ucretsiz = (gunlukUcretsiz - (p.getInt(_kKullanilan) ?? 0)).clamp(0, gunlukUcretsiz);
    return ucretsiz + (p.getInt(_kEk) ?? 0);
  }

  /// Bir hak düşer: önce bugünkü ücretsiz haktan, bitmişse kazanılmış ek haktan.
  static Future<void> kullan() async {
    final p = await _prefs();
    final kullanilan = p.getInt(_kKullanilan) ?? 0;
    if (kullanilan < gunlukUcretsiz) {
      await p.setInt(_kKullanilan, kullanilan + 1);
    } else {
      final ek = p.getInt(_kEk) ?? 0;
      if (ek > 0) await p.setInt(_kEk, ek - 1);
    }
  }

  /// Ödüllü reklam izlendi: [reklamOdulu] ek hak eklenir.
  static Future<void> odulEkle() async {
    final p = await _prefs();
    await p.setInt(_kEk, (p.getInt(_kEk) ?? 0) + reklamOdulu);
  }
}
