import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/yerel_cihaz_service.dart';
import '../ui/leafy/leafy_yuz.dart' show kLeafyFont;
import 'damla_depo.dart';
import 'esp_yerel_test_page.dart';

/// ESP32 sekmesinin "Cihazım" ekranı (eşleşmeden sonra açılır).
/// Tasarım 390 genişliğinde çizildi ve ekrana ölçeklenir: saksılı arka plan
/// görseldir; değerler (canlı şeridi, iki bitkinin nemi, depo) kartın canlı
/// verisinden gelir ve görselin üstüne yazılır. Su deposu "Damla" maskotudur.
class EspDurumPage extends StatefulWidget {
  const EspDurumPage({super.key});

  @override
  State<EspDurumPage> createState() => _EspDurumPageState();
}

class _EspDurumPageState extends State<EspDurumPage> {
  static const _lacivert = Color(0xFF031440);
  static const _zemin = Color(0xFFFAF3E3);

  /// Arka plan görselinin tasarım ölçüsündeki yüksekliği (1408×2575 px → 390 genişlik).
  static const _gorselBoy = 2575 * 390 / 1408;

  Timer? _yenile, _replikSayac;
  SensorDurumu? _durum;
  String? _hata;
  bool _ilk = true, _blinkGonderiliyor = false;
  int _replik = 0;

  @override
  void initState() {
    super.initState();
    _oku();
    _yenile = Timer.periodic(const Duration(seconds: 2), (_) => _oku());
    _replikSayac = Timer.periodic(const Duration(seconds: 5), (_) => setState(() => _replik++));
  }

  @override
  void dispose() {
    _yenile?.cancel();
    _replikSayac?.cancel();
    super.dispose();
  }

  Future<void> _oku() async {
    final r = await YerelCihazService.durum();
    if (!mounted) return;
    setState(() {
      _ilk = false;
      _hata = r.hata;
      if (r.hata == null) _durum = r.durum;
    });
  }

  Future<void> _blink() async {
    HapticFeedback.lightImpact();
    setState(() => _blinkGonderiliyor = true);
    final h = await YerelCihazService.blink();
    if (!mounted) return;
    setState(() => _blinkGonderiliyor = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(h ?? 'Kart LED’i 5 kez yakıp söndürdü ✓')));
  }

  Future<void> _kodDegistir() async {
    _yenile?.cancel();
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const EspYerelTestPage()));
  }

  TextStyle _ts(double boy, FontWeight w, Color c, {double h = 1}) => TextStyle(fontFamily: kLeafyFont, fontSize: boy, fontWeight: w, color: c, height: h);

  /// Canlı şeridindeki yazı ve renk.
  (String, Color) get _serit {
    if (_ilk) return ('Bağlanıyor…', const Color(0xFF6B7183));
    if (_hata != null) {
      final h = _hata!.contains('kodu yanlış') ? 'Eşleşme kodu yanlış, kodu yeniden gir' : 'Karta ulaşılamıyor';
      return (h, const Color(0xFFB3261E));
    }
    final d = _durum;
    if (d == null) return ('Kart bağlı, ilk ölçüm bekleniyor…', const Color(0xFF8A6100));
    if (!d.guncel) return ('Karttan bir süredir veri gelmiyor', const Color(0xFF8A6100));
    return ('Canlı • kart ${YerelCihazService.kimlik ?? ''}', const Color(0xFF2E7D32));
  }

  @override
  Widget build(BuildContext context) {
    final d = _durum;
    final canli = _hata == null && d != null && d.guncel;
    final depo = d?.depoDoluluk;
    final asama = DamlaAsama.of(depo);
    final (seritYazi, seritRenk) = _serit;
    final kizgin = canli && (asama.no == 4 || asama.no == 5);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _zemin,
        body: LayoutBuilder(builder: (context, k) {
          final olcek = k.maxWidth / 390;
          final boy = (k.maxHeight / olcek).clamp(_gorselBoy, 2000.0);
          return SingleChildScrollView(
            child: SizedBox(
              width: k.maxWidth,
              height: boy * olcek,
              child: FittedBox(
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 390,
                  height: boy,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned(left: 0, top: 0, width: 390, height: _gorselBoy, child: Image.asset('assets/esp/cihazim_zemin.webp', fit: BoxFit.fill)),

                    // Öfke/kızgın aşamada ekran kenarı kırmızı yanar
                    if (kizgin)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                radius: 1.05,
                                colors: [Colors.transparent, const Color(0xFFFF3B2F).withValues(alpha: asama.no == 5 ? .32 : .14)],
                                stops: const [.72, 1],
                              ),
                            ),
                          ),
                        ),
                      ),

                    _dokun(22.7, 57.6, 38.5, 38, 19, 'Geri', () => Navigator.pop(context)),

                    // Canlı şeridi
                    Positioned(left: 43.1, top: 123.9, child: Container(width: 8.3, height: 8.3, decoration: BoxDecoration(color: seritRenk, shape: BoxShape.circle))),
                    Positioned(left: 61.5, top: 121.56, width: 255, child: Text(seritYazi, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(12.76, FontWeight.w700, seritRenk))),

                    // Bitki 1 ve Bitki 2 nemi
                    ..._bitki(106.6, d?.bitki1Nem, canli),
                    ..._bitki(274.4, d?.bitki2Nem, canli),

                    // Su deposu: Damla
                    Positioned(left: 8, top: 368, width: 200, height: 244, child: Opacity(opacity: canli || d != null ? 1 : .6, child: DamlaDepo(seviye: depo))),
                    Positioned(
                      left: 212,
                      top: 392,
                      width: 156,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Su deposu', style: _ts(15, FontWeight.w800, _lacivert, h: 1.3)),
                        Text(depo == null ? '–' : '%${depo.round()}', style: _ts(44, FontWeight.w800, asama.no >= 4 && asama.no <= 6 ? asama.renk : _lacivert, h: 1.05)),
                        Text('doluluk', style: _ts(12.5, FontWeight.w600, const Color(0xFF6B7183), h: 1.4)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: asama.zemin, borderRadius: BorderRadius.circular(999)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(width: 7, height: 7, decoration: BoxDecoration(color: asama.renk, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Text(asama.ad, style: _ts(11.5, FontWeight.w800, asama.renk, h: 1.2)),
                          ]),
                        ),
                      ]),
                    ),
                    Positioned(left: 210, top: 520, width: 158, child: _balon(asama)),

                    // LED Blink (düğme görselin içinde; dokunma alanı üstte)
                    _dokun(29.4, 622.2, 320.8, 52, 26, 'LED Blink', _blinkGonderiliyor ? null : _blink),
                    if (_blinkGonderiliyor)
                      const Positioned(left: 29.4, top: 622.2, width: 320.8, height: 52, child: IgnorePointer(child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: _lacivert))))),
                    _dokun(118, 680, 152, 44, 12, 'Eşleşme kodunu değiştir', _kodDegistir),
                  ]),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Bir bitkinin yüzdesi ve saksının altındaki etiket (görseldeki "Kuru" etiketinin üstüne çizilir).
  List<Widget> _bitki(double merkez, double? nem, bool canli) {
    final g = nem?.round();
    final (etiket, renk, zemin) = g == null
        ? ('Ölçüm yok', const Color(0xFF6B7183), const Color(0xFFF1ECE2))
        : g < 30
            ? ('Kuru', const Color(0xFFD9822B), const Color(0xFFFEE3D0))
            : g > 70
                ? ('Çok ıslak', const Color(0xFF2F7CC4), const Color(0xFFDCEAF8))
                : ('İyi', const Color(0xFF3F8A22), const Color(0xFFE2F0D2));
    return [
      Positioned(
        left: merkez - 60,
        top: 240.18,
        width: 120,
        child: Text(g == null ? '–' : '%$g', textAlign: TextAlign.center, style: _ts(24.18, FontWeight.w800, _lacivert.withValues(alpha: canli ? 1 : .55))),
      ),
      Positioned(
        left: merkez - 50,
        top: 322.7,
        width: 100,
        height: 22.2,
        child: Center(
          child: Container(
            constraints: const BoxConstraints(minWidth: 48.2),
            height: 22.2,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: zemin,
              borderRadius: BorderRadius.circular(11.1),
              boxShadow: const [BoxShadow(color: Color(0x2E783C14), blurRadius: 2, offset: Offset(0, 1))],
            ),
            // Genişlik yazı kadar (en az görseldeki etiket kadar); "Kuru" görseldekiyle birebir örtüşür.
            child: Center(widthFactor: 1, child: Text(etiket, style: _ts(12.4, FontWeight.w800, renk))),
          ),
        ),
      ),
    ];
  }

  Widget _balon(DamlaAsama asama) {
    final (zemin, renk) = switch (asama.no) {
      5 => (const Color(0xFFE5281C), Colors.white),
      4 => (const Color(0xFFFFE6E1), const Color(0xFF8E1E12)),
      6 => (const Color(0xFF4A5566), Colors.white),
      _ => (Colors.white, const Color(0xFF10233F)),
    };
    final yazi = asama.replikler[_replik % asama.replikler.length];
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(left: -7, top: 22, child: Transform.rotate(angle: .785, child: Container(width: 14, height: 14, decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(2))))),
      Container(
        width: 158,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: zemin,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Color(0x3310233F), blurRadius: 22, offset: Offset(0, 10), spreadRadius: -14)],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(yazi, key: ValueKey(yazi), style: _ts(12.5, FontWeight.w700, renk, h: 1.35)),
        ),
      ),
    ]);
  }

  Widget _dokun(double l, double t, double w, double h, double r, String etiket, VoidCallback? onTap) => Positioned(
        left: l,
        top: t,
        width: w,
        height: h,
        child: Semantics(
          button: true,
          label: etiket,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(r),
            child: InkWell(borderRadius: BorderRadius.circular(r), onTap: onTap),
          ),
        ),
      );
}
