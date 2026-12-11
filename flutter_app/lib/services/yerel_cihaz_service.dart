import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ESP32 sulama kartıyla Firebase Realtime Database üzerinden konuşur.
///
/// Kart internete çıkan herhangi bir Wi-Fi'a bağlanıp ölçümlerini
/// `devices/{kimlik}/latest` altına yazar, komutları `devices/{kimlik}/commands`
/// altından alır. Bilgisayar, köprü sunucusu ya da ngrok gerekmez.
///
/// Eşleşme: uygulama `devices/{kimlik}/members/{uid}` altına kartın eşleşme kodunu
/// yazar; veritabanı kuralları kodu kartın kaydettiği gizli kodla karşılaştırır.
/// Aynı kart birden fazla telefona eşleştirilebilir.
class YerelCihazService {
  static const _kKimlik = 'esp_test_kimlik', _kKod = 'esp_test_kod';
  static const _dbUrl = 'https://akilli-bitki-default-rtdb.europe-west1.firebasedatabase.app';
  static FirebaseDatabase get _db => FirebaseDatabase.instanceFor(app: Firebase.app(), databaseURL: _dbUrl);

  static String? kimlik, kod;

  static bool get kayitli => (kimlik ?? '').isNotEmpty && (kod ?? '').isNotEmpty;

  /// Telefon saati ile Firebase sunucu saati arasındaki fark (ms).
  static int _saatFarki = 0;
  static bool _saatFarkiAlindi = false;

  /// Son geçerli ölçümler: 'depo' (su deposu %), 'nem1', 'nem2' (toprak nemi %) ve zamanları.
  /// Kart bağlı değilken ya da sensör o an ölçemediğinde ekranda bu değerler gösterilir;
  /// uygulama kapansa da saklanır.
  static const sonOlcumAdlari = ['depo', 'nem1', 'nem2'];
  static final Map<String, ({double deger, DateTime zaman})> sonOlcum = {};
  static final Map<String, DateTime> _sonYazim = {};

  static double? get sonDepo => sonOlcum['depo']?.deger;
  static DateTime? get sonDepoZamani => sonOlcum['depo']?.zaman;

  /// Kullanıcının istediği eşikler (bitki → %). Kart o an çevrimdışıysa eşik komutu
  /// kaybolabiliyor; uygulama bu değeri saklar ve kart farklı bildirdikçe yeniden gönderir.
  static final Map<int, int> istenenEsik = {};
  static final Map<int, DateTime> _esikGonderimi = {};

  static Future<void> yukle() async {
    final p = await SharedPreferences.getInstance();
    kimlik = p.getString(_kKimlik);
    kod = p.getString(_kKod);
    for (final b in const [1, 2]) {
      final e = p.getInt('esp_istenen_esik_$b');
      if (e != null) istenenEsik[b] = e;
    }
    for (final ad in sonOlcumAdlari) {
      final d = p.getDouble('esp_son_$ad');
      final z = DateTime.tryParse(p.getString('esp_son_${ad}_zamani') ?? '');
      if (d != null && z != null && !sonOlcum.containsKey(ad)) sonOlcum[ad] = (deger: d, zaman: z);
    }
  }

  /// Karttan gelen geçerli bir ölçümü son değer olarak kaydeder ([ad]: depo, nem1, nem2).
  /// Bellekte her ölçümde, diskte en fazla dakikada bir (ya da değer değişince) güncellenir.
  static Future<void> olcumKaydet(String ad, double deger) async {
    final simdi = DateTime.now();
    final eski = sonOlcum[ad];
    final degisti = eski == null || (eski.deger - deger).abs() >= 1;
    sonOlcum[ad] = (deger: deger, zaman: simdi);
    final son = _sonYazim[ad];
    if (!degisti && son != null && simdi.difference(son).inSeconds < 60) return;
    _sonYazim[ad] = simdi;
    final p = await SharedPreferences.getInstance();
    await p.setDouble('esp_son_$ad', deger);
    await p.setString('esp_son_${ad}_zamani', simdi.toIso8601String());
  }

  static Future<void> kaydet({String? cihazKimligi, String? eslesmeKodu}) async {
    final p = await SharedPreferences.getInstance();
    if (cihazKimligi != null) await p.setString(_kKimlik, kimlik = kimlikDuzelt(cihazKimligi));
    if (eslesmeKodu != null) await p.setString(_kKod, kod = kodDuzelt(eslesmeKodu));
  }

  static Future<void> unut() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final k = kimlik;
    if (uid != null && k != null) {
      try {
        await _db.ref('devices/$k/members/$uid').remove().timeout(const Duration(seconds: 8));
      } catch (_) {}
    }
    final p = await SharedPreferences.getInstance();
    await p.remove(_kKimlik);
    await p.remove(_kKod);
    kimlik = kod = null;
  }

  static String kimlikDuzelt(String s) => s.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');
  static String kodDuzelt(String s) => s.toUpperCase().replaceAll(RegExp(r'\s'), '');

  static const _zamanAsimi = Duration(seconds: 10);
  static const _internetYok = 'Buluta ulaşılamadı. Telefonun internet bağlantısını kontrol et.';

  // Android eklentisi get() için yetki hatasını 'unknown' koduyla, metinde "Permission denied" diye verebiliyor.
  static bool _yetkiYok(Object e) =>
      e is FirebaseException && (e.code.contains('permission') || '${e.message} $e'.toLowerCase().contains('permission denied'));

  /// Bu telefonu karta üye yapar (kod kartın kodu değilse kurallar reddeder).
  static Future<String?> _uyeOl(String k, String c) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 'Önce uygulamaya giriş yapmalısın.';
    try {
      await _db.ref('devices/$k/members/$uid').set(c).timeout(_zamanAsimi);
      return null;
    } catch (e) {
      if (_yetkiYok(e)) {
        return 'Kimlik ya da eşleşme kodu yanlış, ya da kart henüz internete bağlanmadı. '
            'Kartın Wi-Fi\'a bağlı olduğundan emin ol.';
      }
      debugPrint('Kart eşleştirme hatası: $e');
      return _internetYok;
    }
  }

  /// Kimlik ve kodu bulutta doğrular; başarılıysa kaydeder ve null döner.
  static Future<String?> eslestir(String cihazKimligi, String eslesmeKodu) async {
    final k = kimlikDuzelt(cihazKimligi), c = kodDuzelt(eslesmeKodu);
    if (k.length != 12) return 'Cihaz kimliği 12 karakter olmalı (örnek: 68094759B118).';
    if (c.length < 6) return 'Eşleşme kodunu kontrol et (kartın ekranındaki 7 karakter).';
    final h = await _uyeOl(k, c);
    if (h != null) return h;
    await kaydet(cihazKimligi: k, eslesmeKodu: c);
    return null;
  }

  /// İşlemi yapar; yetki hatası alırsa (eski sürümden kalan eşleşme) üyeliği yenileyip bir kez tekrar dener.
  static Future<T> _yetkiyleDene<T>(Future<T> Function() islem) async {
    try {
      return await islem();
    } catch (e) {
      if (!_yetkiYok(e) || !kayitli) rethrow;
      final h = await _uyeOl(kimlik!, kod!);
      if (h != null) throw _Hata(h);
      return await islem();
    }
  }

  static Future<void> _saatFarkiniAl() async {
    if (_saatFarkiAlindi) return;
    try {
      final e = await _db.ref('.info/serverTimeOffset').once().timeout(const Duration(seconds: 5));
      _saatFarki = (e.snapshot.value as num?)?.toInt() ?? 0;
      _saatFarkiAlindi = true;
    } catch (_) {}
  }

  /// Kartın son ölçümü. Hata varsa [hata] doludur.
  static Future<({String? hata, SensorDurumu? durum})> durum() async {
    if (!kayitli) return (hata: 'Kart eşleştirilmedi.', durum: null);
    await _saatFarkiniAl();
    try {
      final snap = await _yetkiyleDene(() => _db.ref('devices/$kimlik/latest').get().timeout(_zamanAsimi));
      final v = snap.value;
      if (v is! Map) return (hata: null, durum: null);
      double? sayi(String k) => (v[k] as num?)?.toDouble();
      final ts = (v['ts'] as num?)?.toInt();
      final simdi = DateTime.now().millisecondsSinceEpoch + _saatFarki;
      return (
        hata: null,
        durum: SensorDurumu(
          bitki1Nem: sayi('bitki1Nem'),
          bitki2Nem: sayi('bitki2Nem'),
          depoDoluluk: sayi('depoDoluluk'),
          saniyeOnce: ts == null ? 1e9 : (simdi - ts) / 1000,
          esik1: (v['esik1'] as num?)?.toInt(),
          esik2: (v['esik2'] as num?)?.toInt(),
          vana1: v['vana1'] == true,
          vana2: v['vana2'] == true,
          pompa: v['pompa'] == true,
          sulananBitki: (v['sulananBitki'] as num?)?.toInt() ?? 0,
        ),
      );
    } on _Hata catch (e) {
      return (hata: e.mesaj, durum: null);
    } catch (e) {
      debugPrint('Kart durumu okunamadı: $e');
      return (hata: _yetkiYok(e) ? 'Bu karta erişim yok; kartı yeniden eşleştir.' : _internetYok, durum: null);
    }
  }

  /// Kartın kısa Türkçe karakter kullanmayan cevaplarını uygulama diline çevirir.
  static String _kartMesaji(String m) => switch (m) {
        'baska bir sulama suruyor' => 'Başka bir sulama sürüyor.',
        'bitki 1 veya 2 olmali' => 'Bitki 1 ya da 2 olmalı.',
        'esik %5 ile %95 arasinda olmali' => 'Eşik %5 ile %95 arasında olmalı.',
        _ => m,
      };

  /// Kart cevabındaki "otomatik_durduruldu:<bitki>:<nem>:<esik>" uyarısını Türkçe metne çevirir.
  static String? otomatikDurdurmaUyarisi(String? mesaj) {
    if (mesaj == null || !mesaj.startsWith('otomatik_durduruldu:')) return null;
    final p = mesaj.split(':');
    if (p.length < 4) return 'Otomatik sulama başlamıştı ama elle durduruldu. Nem hâlâ eşiğin altında.';
    return 'Otomatik sulama başlamıştı ama elle durduruldu. Bitki ${p[1]} nemi %${p[2]}, '
        'eşiğin (%${p[3]}) altında. Otomatik sulama 5 dk sonra yeniden başlayabilir.';
  }

  /// Komutu buluta yazar ve kartın cevabını (latest/cevap) bekler. Hata metni ya da null döner.
  static Future<String?> _komut(Map<String, Object?> govde) async => (await _komutCevap(govde)).hata;

  /// [_komut] gibi; başarıda kartın cevap mesajını da döner.
  /// Kart 15 sn içinde cevap vermezse komut geri alınır: kart sonradan açılınca beklenmedik sulama olmasın.
  static Future<({String? hata, String? mesaj})> _komutCevap(Map<String, Object?> govde) async {
    if (!kayitli) return (hata: 'Kart eşleştirilmedi.', mesaj: null);
    final ref = _db.ref('devices/$kimlik/commands').push();
    final cevapRef = _db.ref('devices/$kimlik/latest/cevap');
    final tamam = Completer<Map<Object?, Object?>?>();
    StreamSubscription<DatabaseEvent>? dinleyici;
    Timer? sure;
    try {
      dinleyici = cevapRef.onValue.listen((e) {
        final v = e.snapshot.value;
        if (v is Map && v['id'] == ref.key && !tamam.isCompleted) tamam.complete(v);
      }, onError: (_) {});
      await _yetkiyleDene(() => ref.set({...govde, 'at': ServerValue.timestamp}).timeout(_zamanAsimi));
      sure = Timer(const Duration(seconds: 15), () {
        if (!tamam.isCompleted) tamam.complete(null);
      });
      final c = await tamam.future;
      if (c == null) {
        unawaited(ref.remove().catchError((_) {}));
        return (hata: 'Kart cevap vermedi. Kart açık ve Wi-Fi\'a bağlı mı?', mesaj: null);
      }
      if (c['durum'] == 'hata') return (hata: _kartMesaji('${c['mesaj']}'), mesaj: null);
      return (hata: null, mesaj: c['mesaj']?.toString());
    } on _Hata catch (e) {
      return (hata: e.mesaj, mesaj: null);
    } catch (e) {
      debugPrint('Kart komutu gönderilemedi: $e');
      return (hata: _yetkiYok(e) ? 'Bu karta erişim yok; kartı yeniden eşleştir.' : _internetYok, mesaj: null);
    } finally {
      sure?.cancel();
      await dinleyici?.cancel();
    }
  }

  /// Karttaki LED'i [sayi] kez yakıp söndürür. Hata metni ya da null döner.
  static Future<String?> blink({int sayi = 5}) => _komut({'komut': 'blink', 'sayi': sayi});

  /// [bitki] (1 ya da 2) vanasını ve pompayı açar; kart hedef neme ulaşınca
  /// ya da 60 sn dolunca kendisi kapatır. Hata metni ya da null döner.
  static Future<String?> sula(int bitki) => _komut({'komut': 'sula', 'bitki': bitki});

  /// Vana ve pompayı hemen kapatır. [uyari]: otomatik sulama nem eşiğin altındayken
  /// elle durdurulduysa gösterilecek metin.
  static Future<({String? hata, String? uyari})> durdur() async {
    final c = await _komutCevap({'komut': 'durdur'});
    return (hata: c.hata, uyari: otomatikDurdurmaUyarisi(c.mesaj));
  }

  /// [bitki] için sulama eşiğini (%5–%95) karta kaydeder ve istenen eşik olarak saklar.
  /// [sulamaBasladi]: nem yeni eşiğin altında olduğu için kart sulamaya başladı.
  static Future<({String? hata, bool sulamaBasladi})> esik(int bitki, int deger) async {
    final v = deger.clamp(5, 95);
    istenenEsik[bitki] = v;
    _esikGonderimi[bitki] = DateTime.now();
    final p = await SharedPreferences.getInstance();
    await p.setInt('esp_istenen_esik_$bitki', v);
    final c = await _komutCevap({'komut': 'esik', 'bitki': bitki, 'deger': v});
    return (hata: c.hata, sulamaBasladi: (c.mesaj ?? '').contains('sulama basladi'));
  }

  /// Kartın bildirdiği eşik kullanıcının istediğinden farklıysa (komut kart çevrimdışıyken
  /// kaybolduysa) eşiği yeniden gönderir; en fazla 20 sn'de bir.
  static Future<void> esikleriEsitle(SensorDurumu d) async {
    for (final b in const [1, 2]) {
      final istenen = istenenEsik[b], kart = d.esik(b);
      if (istenen == null || kart == null || istenen == kart) continue;
      final son = _esikGonderimi[b];
      if (son != null && DateTime.now().difference(son).inSeconds < 20) continue;
      _esikGonderimi[b] = DateTime.now();
      unawaited(_komut({'komut': 'esik', 'bitki': b, 'deger': istenen}));
    }
  }
}

class _Hata implements Exception {
  _Hata(this.mesaj);
  final String mesaj;
}

/// Kartın gönderdiği son ölçüm. Sensör ölçemediyse ilgili değer null olur.
class SensorDurumu {
  const SensorDurumu({
    this.bitki1Nem,
    this.bitki2Nem,
    this.depoDoluluk,
    this.saniyeOnce = 0,
    this.esik1,
    this.esik2,
    this.vana1 = false,
    this.vana2 = false,
    this.pompa = false,
    this.sulananBitki = 0,
  });
  final double? bitki1Nem, bitki2Nem, depoDoluluk;

  /// Karttaki sulama eşikleri (%). Eski yazılımlı kartta null.
  final int? esik1, esik2;

  /// Röle durumları ve şu an sulanan bitki (0: sulama yok).
  final bool vana1, vana2, pompa;
  final int sulananBitki;

  int? esik(int bitki) => bitki == 1 ? esik1 : esik2;

  /// Ölçümün buluta yazılmasının üzerinden geçen süre.
  final double saniyeOnce;

  /// Kart 5 sn'de bir ölçüm yazar; 20 sn'den eski ölçüm "bağlantı yok" sayılır.
  bool get guncel => saniyeOnce < 20;
}
