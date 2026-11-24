import 'dart:async';

import 'package:flutter/material.dart';

import '../services/iot_service.dart';
import '../ui/leafy/cihaz_durum_view.dart';
import '../ui/leafy/cihaz_ekle_view.dart';
import '../services/yerel_cihaz_service.dart';
import 'esp_durum_page.dart';
import 'esp_yerel_test_page.dart';
import 'helpers.dart';

/// Sulama cihazı (ESP32) sekmesi: eşleştirilmişse Cihazım sayfası, değilse rehber → kimlik ve kod → kontrol listesi.
/// (Önceden Profil'deki "Sulama cihazı (ESP32)" satırındaydı; artık alt menüdeki ESP32 sekmesi açar.)
Future<void> sulamaCihaziAc(BuildContext context) async {
  await IoTService.ensureLoaded();
  await YerelCihazService.yukle();
  if (!context.mounted) return;
  // Yerel ağ (WebSocket sunucusu) ile eşleştirilmiş kart: doğrudan canlı durum ekranı.
  if (YerelCihazService.kayitli) {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const EspDurumPage()));
    return;
  }
  if (IoTService.deviceId != null) {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const CihazimPage()));
    return;
  }
  // 1. adım: kaydırmalı rehber; 2. adım: Serial Monitor görünümlü kimlik ve kod formu.
  final sonuc = await Navigator.push<String>(
    context,
    MaterialPageRoute(
      builder: (ctx) => CihazRehberView(
        onBack: () => Navigator.pop(ctx),
        onKodGir: () async {
          final s = await Navigator.push<String>(
            ctx,
            MaterialPageRoute(
              builder: (c2) => CihazKodView(
                onBack: () => Navigator.pop(c2),
                onEslestir: YerelCihazService.eslestir,
                onTamam: () => Navigator.pop(c2, 'ok'),
                onIp: () => Navigator.pop(c2, 'ip'),
              ),
            ),
          );
          if (s != null && ctx.mounted) Navigator.pop(ctx, s);
        },
      ),
    ),
  );
  if (!context.mounted) return;
  // Yerel ağ testi: FastAPI sunucusu üzerinden WebSocket ile karttaki LED'i yakıp söndürür.
  if (sonuc == 'ip') {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const EspYerelTestPage()));
    return;
  }
  if (sonuc != 'ok') return;
  // 3. adım: eşleşen kartın canlı ölçümleri (Bitki 1 / Bitki 2 nemi, depo doluluğu).
  await Navigator.push(context, MaterialPageRoute(builder: (_) => const EspDurumPage()));
}

// ignore: unused_element
Future<void> _espAdresiDuzenle(BuildContext context) async {
  final c = TextEditingController(text: IoTService.esp32BaseUrl.replaceFirst(RegExp(r'^https?://'), ''));
  final v = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Sulama cihazı (ESP32)'),
      content: TextField(controller: c, autofocus: true, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'IP adresi', hintText: '192.168.1.100')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
        TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kaydet')),
      ],
    ),
  );
  if (v == null || v.isEmpty) return;
  IoTService.esp32BaseUrl = v.startsWith('http') ? v : 'http://$v';
  await IoTService.fetchSensorData();
  if (!context.mounted) return;
  toast(context, IoTService.lastConnected ? 'ESP32 bağlandı' : 'ESP32\'ye ulaşılamadı', error: !IoTService.lastConnected);
}

/// Eşleştirilmiş kartın ekranda görünen adı.
String cihazAdi(String id) => 'Sulama kartı ${id.length >= 12 ? id.substring(8) : id}';

/// "4 sn önce" gibi; zaman yoksa "—".
String onceYazi(DateTime? t, {bool once = true}) {
  if (t == null) return '—';
  final d = DateTime.now().difference(t);
  final s = d.inSeconds < 1 ? 'şimdi' : d.inSeconds < 60 ? '${d.inSeconds} sn' : d.inMinutes < 60 ? '${d.inMinutes} dk' : d.inHours < 24 ? '${d.inHours} sa' : '${d.inDays} gün';
  return once && s != 'şimdi' ? '$s önce' : s;
}

/// Wi-Fi sinyali: (değer, açıklama).
(String, String) sinyalYazi(int? rssi) {
  if (rssi == null) return ('—', 'sinyal');
  final k = rssi >= -60 ? 'iyi' : rssi >= -75 ? 'orta' : 'zayıf';
  return ('$rssi', 'dBm · $k');
}

String calismaYazi(int? sn) {
  if (sn == null) return '—';
  final d = Duration(seconds: sn);
  return d.inHours > 0 ? '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}' : '${d.inMinutes} dk';
}

/// Kartın durumunu canlı dinleyen ve saniyede bir yeniden çizen sayfa tabanı
/// ("4 sn önce" yazıları ve bağlı/kopuk kararı zamanla değişir).
abstract class _CanliState<T extends StatefulWidget> extends State<T> {
  CihazDurumu? durum;
  StreamSubscription<CihazDurumu?>? _abone;
  Timer? _saat;

  @override
  void initState() {
    super.initState();
    _abone = IoTService.durumAkisi().listen((d) {
      if (!mounted) return;
      setState(() => durum = d);
      durumGeldi(d);
    }, onError: (_) {});
    _saat = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
      saniye();
    });
  }

  void durumGeldi(CihazDurumu? d) {}
  void saniye() {}

  bool get bagli => durum?.canli ?? false;
  String get kimlik => IoTService.deviceId ?? '';

  @override
  void dispose() {
    _abone?.cancel();
    _saat?.cancel();
    super.dispose();
  }
}

// ─────────────── 3B · Bağlandı: kontrol listesi ───────────────

class CihazKontrolPage extends StatefulWidget {
  const CihazKontrolPage({super.key});

  @override
  State<CihazKontrolPage> createState() => _CihazKontrolPageState();
}

class _CihazKontrolPageState extends _CanliState<CihazKontrolPage> {
  /// Kart 15 sn'de bir yazar; bu sürede yeni haber gelmezse madde takılır.
  static const _bekleme = Duration(seconds: 40);
  DateTime _basla = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final gecen = DateTime.now().difference(_basla);
    final haber = bagli
        ? KontrolMaddesi('Karttan ilk haber', KontrolDurumu.tamam, onceYazi(durum?.zaman))
        : gecen > _bekleme
            ? KontrolMaddesi('Karttan ilk haber', KontrolDurumu.hata, '${gecen.inSeconds} sn')
            : const KontrolMaddesi('Karttan ilk haber', KontrolDurumu.bekliyor, 'bekleniyor');
    final (sDeger, sAlt) = sinyalYazi(durum?.rssi);
    return CihazKontrolView(
      maddeler: [
        const KontrolMaddesi('Kod doğrulandı', KontrolDurumu.tamam),
        const KontrolMaddesi('Kart hesabına bağlandı', KontrolDurumu.tamam),
        haber,
        bagli ? KontrolMaddesi('Wi-Fi sinyali', KontrolDurumu.tamam, durum?.rssi == null ? '' : '$sDeger ${sAlt.split(' · ').last}') : const KontrolMaddesi('Wi-Fi sinyali', KontrolDurumu.bos),
      ],
      onBack: () => Navigator.pop(context),
      onTekrar: () => setState(() => _basla = DateTime.now()),
      onDevam: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PompaPage())),
    );
  }
}

// ─────────────── 4A · Pompa ───────────────

class PompaPage extends StatefulWidget {
  const PompaPage({super.key});

  @override
  State<PompaPage> createState() => _PompaPageState();
}

class _PompaPageState extends _CanliState<PompaPage> {
  /// Gönderilen komutun beklenen sonucu (true = açık) ve gönderildiği an.
  bool? _hedef;
  DateTime? _gonderim;

  /// Kart komutu en geç ~2 sn'de görür; bu kadar beklenir.
  static const _cevapSuresi = Duration(seconds: 12);

  @override
  void durumGeldi(CihazDurumu? d) {
    if (_hedef != null && d?.pompa == _hedef) setState(() => _hedef = null);
  }

  @override
  void saniye() {
    if (_hedef != null && _gonderim != null && DateTime.now().difference(_gonderim!) > _cevapSuresi) {
      setState(() => _hedef = null);
      toast(context, 'Kart komutu uygulamadı. Kartın açık ve internete bağlı olduğundan emin ol.', error: true);
    }
  }

  Future<void> _gonder(bool ac) async {
    setState(() {
      _hedef = ac;
      _gonderim = DateTime.now();
    });
    final ok = await IoTService.pompa(ac);
    if (!mounted || ok) return;
    setState(() => _hedef = null);
    toast(context, 'Komut gönderilemedi. İnternet bağlantını kontrol et.', error: true);
  }

  @override
  Widget build(BuildContext context) {
    final acik = durum?.pompa == true;
    final hal = !bagli
        ? PompaHali.yok
        : _hedef == true
            ? PompaHali.gonderildi
            : _hedef == false
                ? PompaHali.kapaniyor
                : acik
                    ? PompaHali.acik
                    : PompaHali.kapali;
    // Kart kalan süreyi 3 sn'de bir yazar; aradaki saniyeler burada sayılır.
    final kalan = acik && durum?.zaman != null ? (durum!.kalanSn - DateTime.now().difference(durum!.zaman!).inSeconds).clamp(0, 60) : 0;
    final yazi = switch (hal) {
      PompaHali.kapali => 'Pompa kapalı · son haber ${onceYazi(durum?.zaman)}',
      PompaHali.gonderildi => 'Komut buluta yazıldı. Kart en geç 2 saniyede görecek.',
      PompaHali.acik => 'Kart pompayı açtığını bildirdi.',
      PompaHali.kapaniyor => 'Kapatma komutu buluta yazıldı.',
      PompaHali.yok => durum?.zaman == null ? 'Karttan henüz haber yok. Kartın açık ve Wi-Fi’a bağlı olduğundan emin ol.' : 'Son haber ${onceYazi(durum?.zaman)}. Kartın açık ve Wi-Fi’a bağlı olduğundan emin ol.',
    };
    return PompaView(
      ad: cihazAdi(kimlik),
      kimlik: kimlik,
      hal: hal,
      kalanSn: kalan,
      durumYazisi: yazi,
      onDokun: hal == PompaHali.kapali ? () => _gonder(true) : hal == PompaHali.acik ? () => _gonder(false) : null,
      onTekrar: () async {
        final d = await IoTService.durumOku();
        if (mounted) setState(() => durum = d ?? durum);
      },
      onBack: () => Navigator.pop(context),
    );
  }
}

// ─────────────── 5B · Cihazım ───────────────

class CihazimPage extends StatefulWidget {
  const CihazimPage({super.key});

  @override
  State<CihazimPage> createState() => _CihazimPageState();
}

class _CihazimPageState extends _CanliState<CihazimPage> {
  Future<void> _kaldir() async {
    final ad = cihazAdi(kimlik);
    final evet = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$ad kaldırılsın mı?'),
        content: const Text('Kart senin hesabından ayrılır. Otomatik sulama kartın içinde çalışmaya devam eder. Aynı kodla yeniden ekleyebilirsin.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kaldır', style: TextStyle(color: Color(0xFFD9443A)))),
        ],
      ),
    );
    if (evet != true) return;
    await IoTService.unpair();
    if (!mounted) return;
    toast(context, 'Cihaz hesabından ayrıldı');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final (s, sAlt) = bagli ? sinyalYazi(durum?.rssi) : ('—', 'sinyal');
    return CihazimView(
      ad: cihazAdi(kimlik),
      kimlik: kimlik,
      bagli: bagli,
      sinyal: s,
      sinyalAlt: sAlt,
      sonHaber: onceYazi(durum?.zaman, once: false),
      calisma: bagli ? calismaYazi(durum?.uptime) : '—',
      onBack: () => Navigator.pop(context),
      onPompa: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PompaPage())),
      onKaldir: _kaldir,
      onYenile: () async {
        final d = await IoTService.durumOku();
        if (mounted) setState(() => durum = d ?? durum);
      },
    );
  }
}
