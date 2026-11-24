// Tasarım5 · Açılış ekranı: "Kamera geri çekilir" giriş animasyonu + Leafy'nin bekleme döngüsü (göz kırpma yok).
// Katmanlar 390×895 tasarım tuvalinde tam boy PNG/WebP (assets/acilis), ekran genişliğine ölçeklenir.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const double _kW = 390, _kH = 895;
const Offset _origin = Offset(220, 560); // kameranın geri çekildiği nokta (Leafy'nin yüzü)

class AcilisView extends StatefulWidget {
  const AcilisView({super.key, this.onRegister, this.onLogin});
  final VoidCallback? onRegister, onLogin;

  @override
  State<AcilisView> createState() => _AcilisViewState();
}

class _AcilisViewState extends State<AcilisView> with TickerProviderStateMixin {
  // Giriş: 2,8 sn; bekleme: sonsuz döngü.
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(milliseconds: 4800));
  double _lift = 0; // kısa ekranda düğmelerin yukarı kayma miktarı (tasarım birimi)

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light, statusBarBrightness: Brightness.dark));
    _intro.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _idle.repeat();
      }
    });
    // İlk karede görseller hazır olsun diye önbelleğe al, sonra başlat.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.wait([for (final n in _layers) precacheImage(AssetImage('assets/acilis/$n.webp'), context)]);
      if (!mounted) return;
      _intro.forward();
    });
  }

  static const _layers = ['gokyuzu', 'puf', 'cali', 'baslik', 'alt_baslik', 'bulut_sol', 'bulut_sag', 'isik', 'yaprak_sol', 'zemin_astar', 'maskot', 'yaprak_sag', 'zemin', 'on_bulut', 'alt_not'];

  @override
  void dispose() {
    _intro.dispose();
    _idle.dispose();
    super.dispose();
  }

  // ── zaman yardımcıları (ms cinsinden aralık → 0..1) ──
  double _t(double from, double dur, [Curve c = const Cubic(.22, 1, .36, 1)]) {
    final ms = _intro.value * 2800;
    return c.transform(((ms - from) / dur).clamp(0.0, 1.0));
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  /// Kamera: katman [depth] kat büyükten 1'e iner.
  Widget _cam(String name, double depth, {Offset slide = Offset.zero, double slideFrom = 0, double slideDur = 0, double fadeFrom = -1}) {
    final k = _t(0, 2200);
    final s = _lerp(depth, 1, k);
    var dx = 0.0;
    if (slideDur > 0) dx = slide.dx * (1 - _t(slideFrom, slideDur));
    final op = fadeFrom >= 0 ? _t(fadeFrom, 900, Curves.easeOut) : 1.0;
    return _layer(name, transform: Matrix4.identity()
      ..translate(_origin.dx + dx, _origin.dy)
      ..scale(s)
      ..translate(-_origin.dx, -_origin.dy), opacity: op);
  }

  Widget _layer(String name, {Matrix4? transform, double opacity = 1}) {
    Widget w = Image.asset('assets/acilis/$name.webp', width: _kW, height: _kH, fit: BoxFit.fill, gaplessPlayback: true, filterQuality: FilterQuality.medium);
    if (transform != null) w = Transform(transform: transform, child: w);
    if (opacity < 1) w = Opacity(opacity: opacity.clamp(0, 1), child: w);
    return Positioned.fill(child: IgnorePointer(child: w));
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: const Color(0xFFFBF4E2),
        body: LayoutBuilder(builder: (context, c) {
          // Genişliğe sığdır; ekran kısaysa üstten kırp (gökyüzü), uzunsa alt krem zemin uzar.
          final scale = c.maxWidth / _kW;
          final canvasH = _kH * scale;
          // Ekran kısaysa: üstten en fazla 40 birim kırp, kalan açığı alttaki düğmeleri yukarı alarak kapat.
          final deficit = math.max(0.0, (canvasH - c.maxHeight) / scale);
          final cropTop = math.min(deficit, 40.0);
          _lift = deficit - cropTop;
          final top = -cropTop * scale;
          return Stack(children: [
            Positioned(
              left: 0,
              top: top,
              width: c.maxWidth,
              height: canvasH,
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox(width: _kW, height: _kH, child: _scene()),
              ),
            ),
          ]);
        }),
      ),
    );
  }

  Widget _scene() {
    return AnimatedBuilder(
      animation: Listenable.merge([_intro, _idle]),
      builder: (context, _) {
        final idle = _idle.value * 2 * math.pi;
        final breath = _intro.isCompleted ? math.sin(idle * 3) : 0.0; // ~1,6 sn nefes
        final sway = _intro.isCompleted ? math.sin(idle * 2) : 0.0;

        // Başlık: 1,5 sn'de bulanıktan netleşir
        final ht = _t(1500, 900);
        final title = Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: ht,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 8 * (1 - ht), sigmaY: 8 * (1 - ht)),
                child: Transform.scale(scale: _lerp(1.6, 1, ht), origin: const Offset(0, 175 - _kH / 2), child: Image.asset('assets/acilis/baslik.webp', width: _kW, height: _kH, fit: BoxFit.fill)),
              ),
            ),
          ),
        );

        // Maskot: kamera + nefes (alt merkezden)
        final mk = _lerp(2.6, 1, _t(0, 2200));
        final mascot = Positioned.fill(
          child: IgnorePointer(
            child: Transform(
              transform: Matrix4.identity()
                ..translate(_origin.dx, _origin.dy)
                ..scale(mk)
                ..translate(-_origin.dx, -_origin.dy)
                ..translate(195.0, 668.0 - 3 * (breath + 1) / 2)
                ..scale(1 + 0.006 * (breath + 1), 1 - 0.005 * (breath + 1))
                ..translate(-195.0, -668.0),
              child: Image.asset('assets/acilis/maskot.webp', width: _kW, height: _kH, fit: BoxFit.fill),
            ),
          ),
        );

        Widget swayLeaf(String n, double depth, double dx, double from, Offset pivot, double amp) {
          final k = _lerp(depth, 1, _t(0, 2200));
          final slide = dx * (1 - _t(from, 1600));
          final rot = amp * sway * math.pi / 180;
          return _layer(n,
              opacity: _t(0, 600, Curves.easeOut),
              transform: Matrix4.identity()
                ..translate(_origin.dx + slide, _origin.dy)
                ..scale(k)
                ..translate(-_origin.dx, -_origin.dy)
                ..translate(pivot.dx, pivot.dy)
                ..rotateZ(rot)
                ..translate(-pivot.dx, -pivot.dy));
        }

        final st = _t(1900, 500, Curves.easeOut);
        final b1 = Cubic(.34, 1.56, .64, 1).transform(((_intro.value * 2800 - 2100) / 600).clamp(0.0, 1.0));
        final b2 = Cubic(.34, 1.56, .64, 1).transform(((_intro.value * 2800 - 2190) / 600).clamp(0.0, 1.0));

        return Stack(clipBehavior: Clip.hardEdge, children: [
          _cam('gokyuzu', 1.15),
          _cam('puf', 1.3),
          _cam('cali', 1.35),
          title,
          _layer('alt_baslik', opacity: st),
          _cam('bulut_sol', 1.5),
          _cam('bulut_sag', 1.5),
          _layer('isik',
              opacity: _intro.isCompleted ? 0.72 + 0.28 * math.sin(idle * 5) : 1,
              transform: Matrix4.identity()
                ..translate(_origin.dx, _origin.dy)
                ..scale(_lerp(2, 1, _t(0, 2200)))
                ..translate(-_origin.dx, -_origin.dy)),
          swayLeaf('yaprak_sol', 3.2, -120, 700, const Offset(0, 600), 2.5),
          _cam('zemin_astar', 2.4),
          mascot,
          swayLeaf('yaprak_sag', 3.2, 120, 750, const Offset(390, 640), -3),
          _cam('zemin', 2.4),
          _cam('on_bulut', 2.4), // maskotun altını ve sağ yaprağın dibini örten bulut kümesi
          _layer('alt_not', opacity: _t(2350, 500, Curves.easeOut), transform: Matrix4.translationValues(0, -_lift, 0)),
          _button(top: 698 - _lift, w: 320, h: 63, t: b1, primary: true, label: 'Hemen Kayıt Ol', onTap: widget.onRegister),
          _button(top: 769 - _lift, w: 321, h: 58, t: b2, primary: false, label: 'Giriş Yap', onTap: widget.onLogin),
        ]);
      },
    );
  }

  Widget _button({required double top, required double w, required double h, required double t, required bool primary, required String label, VoidCallback? onTap}) {
    return Positioned(
      left: 33,
      top: top,
      width: w,
      height: h,
      child: Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 40 * (1 - t)),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: t > 0.9 ? onTap : null,
              borderRadius: BorderRadius.circular(h / 2),
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(h / 2),
                  gradient: primary ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1F2A4A), Color(0xFF121A33)]) : null,
                  color: primary ? null : const Color(0xFFFFFBF2),
                  border: primary ? null : Border.all(color: const Color(0xFF5E7A5A), width: 1.6),
                  boxShadow: primary ? const [BoxShadow(color: Color(0x40141932), blurRadius: 14, offset: Offset(0, 6))] : null,
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(label, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 16.5, fontWeight: FontWeight.w600, color: primary ? Colors.white : const Color(0xFF15203A))),
                  if (primary) ...[const SizedBox(width: 22), const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 24)],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
