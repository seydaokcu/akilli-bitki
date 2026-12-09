import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/nem_gecmisi.dart';
import '../../ui/leafy/leafy_yuz.dart' show kLeafyFont;
import '../../ui/genis_fit.dart';

/// "Sera" tasarımının ortak parçaları: Cihazım, Nem Sensörleri ve Depo Doluluğu
/// ekranları bunları kullanır. Tasarım 390 genişliğinde çizildi ve ekrana ölçeklenir.

// ─────────────────────────── renkler ve yazı ───────────────────────────
abstract final class SeraRenk {
  static const murekkep = Color(0xFF2B3A1A);
  static const baslik = Color(0xFF2F4A1C);
  static const soluk = Color(0xFF5F6450);
  static const zeytin = Color(0xFF5E7F2B);
  static const yesil = Color(0xFF6E9B2F);
  static const iz = Color(0xFFE7EBCF);
  static const krem = Color(0xFFFBF6E8);
  static const cizgi = Color(0xFFE5DCC3);
  static const turuncu = Color(0xFFE9A23B);
  static const kirmizi = Color(0xFFC0392B);
}

TextStyle sts(double boy, FontWeight w, [Color c = SeraRenk.murekkep, double h = 1.25]) =>
    TextStyle(fontFamily: kLeafyFont, fontSize: boy, fontWeight: w, color: c, height: h, letterSpacing: 0);

const asset = 'assets/esp/sera';

void seraBildir(BuildContext context, String yazi) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(yazi), behavior: SnackBarBehavior.floating));
}

// ─────────────────────────── sayfa iskeleti ───────────────────────────
/// 390 genişliğindeki tasarımı ekrana ölçekler; arkada sera çizimi.
class SeraSayfa extends StatelessWidget {
  const SeraSayfa({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: const Color(0xFFF4EDDC),
        body: LayoutBuilder(builder: (context, k) {
          final s = k.maxWidth / 390;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: k.maxHeight),
              child: GenisFit(
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 390,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: k.maxHeight / s),
                    child: Stack(children: [
                      const Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: SeraArkaBoyaci())))),
                      Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        SizedBox(height: mq.padding.top / s + 6),
                        ...children,
                        SizedBox(height: 40 + mq.padding.bottom / s),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Sera arka planı: cam kemerler, çerçeve çizgileri, raflarda saksılar, alt köşelerde yapraklar.
class SeraArkaBoyaci extends CustomPainter {
  const SeraArkaBoyaci();

  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(r, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFE4EAD2), Color(0xFFEEEEDC), Color(0xFFF5EFE0), Color(0xFFF4EDDC)],
        stops: [0, .22, .45, 1],
      ).createShader(r));
    // cam kemer
    final kemer = Path()
      ..moveTo(-60, 460)
      ..quadraticBezierTo(195, -150, 450, 460)
      ..close();
    c.drawPath(kemer, Paint()
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: .55), Colors.white.withValues(alpha: 0)])
          .createShader(const Rect.fromLTWH(0, 0, 390, 460)));
    final beyaz = Paint()
      ..color = Colors.white.withValues(alpha: .8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    c.drawPath(Path()
      ..moveTo(-60, 460)
      ..quadraticBezierTo(195, -150, 450, 460), beyaz);
    c.drawPath(Path()
      ..moveTo(-10, 460)
      ..quadraticBezierTo(195, -60, 400, 460), beyaz);
    final ince = Paint()
      ..color = Colors.white.withValues(alpha: .55)
      ..strokeWidth = 1.5;
    for (final x in const <double>[195, 118, 272, 52, 338]) {
      c.drawLine(Offset(x, x == 195 ? 6 : (x == 52 || x == 338 ? 120 : 40)), Offset(x, 460), ince);
    }
    for (final y in const <double>[150, 250, 350]) {
      c.drawLine(Offset(-20, y), Offset(410, y), ince);
    }
    // raflarda saksılar
    final yaprak = Paint()..color = const Color(0xFF8DB04A).withValues(alpha: .5);
    final saksi = Paint()..color = const Color(0xFFD49A66).withValues(alpha: .55);
    final raf = Paint()..color = const Color(0xFFC9A876).withValues(alpha: .55);
    void rafCiz(double x, double y, bool sol) {
      c.drawRRect(RRect.fromLTRBR(x - 6, y, x + 52, y + 6, const Radius.circular(2)), raf);
      final px = x + 8;
      c.drawPath(Path()
        ..moveTo(px, y)
        ..lineTo(px + 30, y)
        ..lineTo(px + 26, y - 26)
        ..lineTo(px + 4, y - 26)
        ..close(), saksi);
      final m = Offset(px + 15, y - 26);
      c.drawPath(Path()
        ..moveTo(m.dx, m.dy)
        ..cubicTo(m.dx - 13, m.dy - 24, m.dx - 23, m.dy - 28, m.dx - 31, m.dy - 28)
        ..cubicTo(m.dx - 21, m.dy - 10, m.dx - 11, m.dy - 2, m.dx, m.dy), yaprak);
      c.drawPath(Path()
        ..moveTo(m.dx, m.dy)
        ..cubicTo(m.dx + 7, m.dy - 28, m.dx + 21, m.dy - 38, m.dx + 33, m.dy - 38)
        ..cubicTo(m.dx + 25, m.dy - 18, m.dx + 13, m.dy - 4, m.dx, m.dy), yaprak);
      c.drawPath(Path()
        ..moveTo(m.dx, m.dy)
        ..cubicTo(m.dx - 5, m.dy - 28, m.dx - 1, m.dy - 44, m.dx + 7, m.dy - 54)
        ..cubicTo(m.dx + 11, m.dy - 32, m.dx + 7, m.dy - 12, m.dx, m.dy), yaprak);
    }

    rafCiz(0, 250, true);
    rafCiz(344, 236, false);
    // alt köşe yaprakları
    final b = s.height;
    final yp = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFFA3C463), Color(0xFF5E8A2C)], begin: Alignment.topLeft, end: Alignment.bottomRight)
          .createShader(Rect.fromLTWH(0, b - 150, 390, 150));
    for (final ayna in [false, true]) {
      c.save();
      if (ayna) {
        c.translate(390, 0);
        c.scale(-1, 1);
      }
      c.drawPath(Path()
        ..moveTo(-10, b)
        ..cubicTo(4, b - 46, 30, b - 76, 78, b - 88)
        ..cubicTo(62, b - 52, 34, b - 22, -10, b), yp..color = yp.color.withValues(alpha: .85));
      c.drawPath(Path()
        ..moveTo(-10, b)
        ..cubicTo(26, b - 28, 64, b - 34, 108, b - 28)
        ..cubicTo(74, b - 10, 36, b, -10, b), yp);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

// ─────────────────────────── üst çubuk, düğmeler, sekmeler ───────────────────────────
class SeraYuvarlakDugme extends StatelessWidget {
  const SeraYuvarlakDugme({super.key, required this.etiket, required this.onTap, required this.child});
  final String etiket;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: etiket,
        child: Material(
          color: const Color(0xFFF7F0DE),
          shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2)),
          elevation: 3,
          shadowColor: const Color(0x66504620),
          child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 48, height: 48, child: Center(child: child))),
        ),
      );
}

class SeraUstCubuk extends StatelessWidget {
  const SeraUstCubuk({super.key, required this.ikon, required this.baslik, this.sag, this.boy = 24});
  final Widget ikon;
  final String baslik;
  final Widget? sag;
  final double boy;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 60,
        child: Stack(alignment: Alignment.center, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            ikon,
            const SizedBox(width: 8),
            Semantics(header: true, child: Text(baslik, style: sts(boy, FontWeight.w800, SeraRenk.baslik))),
          ]),
          Positioned(
            left: 16,
            child: SeraYuvarlakDugme(
              etiket: 'Geri',
              onTap: () => Navigator.maybePop(context),
              child: const Icon(Icons.arrow_back_rounded, size: 24, color: SeraRenk.baslik),
            ),
          ),
          if (sag != null) Positioned(right: 16, child: sag!),
        ]),
      );
}

class SeraSekme extends StatelessWidget {
  const SeraSekme({super.key, required this.secili, required this.onSec});
  final int secili;
  final ValueChanged<int> onSec;

  @override
  Widget build(BuildContext context) {
    Widget sekme(int i, String yazi) {
      final on = secili == i;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: GestureDetector(
            onTap: () => onSec(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: on ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7C9A3E), Color(0xFF5A7A28)]) : null,
              ),
              child: Text(yazi, style: sts(15, FontWeight.w700, on ? Colors.white : SeraRenk.murekkep)),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(54, 8, 54, 0),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SeraRenk.krem,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x80504620), blurRadius: 14, offset: Offset(0, 6), spreadRadius: -10)],
      ),
      child: Row(children: [sekme(0, 'Genel Bakış'), sekme(1, 'Sensör Detayı')]),
    );
  }
}

// ─────────────────────────── kartlar ───────────────────────────
/// İçerikleri toplayan yarı saydam büyük panel.
class SeraPanel extends StatelessWidget {
  const SeraPanel({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 10),
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        decoration: BoxDecoration(
          color: const Color(0xC7FAF5E8),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white.withValues(alpha: .9), width: 2),
          boxShadow: const [BoxShadow(color: Color(0x99504620), blurRadius: 36, offset: Offset(0, 18), spreadRadius: -24)],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 12), children[i]],
        ]),
      );
}

class SeraKart extends StatelessWidget {
  const SeraKart({super.key, required this.child, this.padding = const EdgeInsets.all(14)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFDF9EF), Color(0xFFF7F0DF)]),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Color(0x8C5A501E), blurRadius: 22, offset: Offset(0, 10), spreadRadius: -16)],
        ),
        child: child,
      );
}

/// Kart başlığı ve kısa açıklama (simge solda).
class SeraBilgiKarti extends StatelessWidget {
  const SeraBilgiKarti({super.key, required this.ikon, required this.baslik, required this.metin});
  final Widget ikon;
  final String baslik, metin;

  @override
  Widget build(BuildContext context) => SeraKart(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ikon,
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(baslik, style: sts(16, FontWeight.w800)),
              const SizedBox(height: 3),
              Text(metin, style: sts(13.5, FontWeight.w500, const Color(0xFF4A4F3E), 1.45)),
            ]),
          ),
        ]),
      );
}

/// Sera tarzı hap düğme (açık yeşil ya da krem).
class SeraHapDugme extends StatelessWidget {
  const SeraHapDugme({super.key, required this.yazi, required this.onTap, this.ikon, this.vurgulu = false, this.tehlike = false, this.bekliyor = false, this.etiket});
  final String yazi;
  final VoidCallback onTap;
  final Widget? ikon;
  final bool vurgulu, tehlike, bekliyor;
  final String? etiket;

  @override
  Widget build(BuildContext context) {
    final renkler = tehlike
        ? const [Color(0xFFF8E4DA), Color(0xFFF1D2C4)]
        : vurgulu
            ? const [Color(0xFFEEF4D6), Color(0xFFDCE8B4)]
            : const [SeraRenk.krem, SeraRenk.krem];
    return Semantics(
      button: true,
      label: etiket ?? yazi,
      excludeSemantics: true,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: renkler),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white),
          boxShadow: const [BoxShadow(color: Color(0x40505A1E), blurRadius: 12, offset: Offset(0, 5), spreadRadius: -6)],
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: bekliyor ? null : onTap,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (bekliyor)
                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: SeraRenk.zeytin))
              else if (ikon != null)
                ikon!,
              const SizedBox(width: 8),
              Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(yazi, style: sts(14, FontWeight.w700)))),
            ]),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────── göstergeler ───────────────────────────
/// Yüzde halkası: içinde isteğe bağlı damla simgesi, büyük yüzde ve etiket.
class NemHalkasi extends StatelessWidget {
  const NemHalkasi({super.key, required this.deger, required this.etiket, this.boyut = 126, this.kalinlik = 12, this.renk = SeraRenk.yesil, this.damla = true, this.soluk = false});
  final double? deger;
  final String etiket;
  final double boyut, kalinlik;
  final Color renk;
  final bool damla, soluk;

  @override
  Widget build(BuildContext context) {
    final v = deger?.clamp(0, 100).toDouble();
    return Semantics(
      label: '$etiket ${v == null ? 'ölçülemedi' : 'yüzde ${v.round()}'}',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: boyut,
        child: Stack(alignment: Alignment.center, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: (v ?? 0) / 100),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, o, __) => CustomPaint(size: Size.square(boyut), painter: _HalkaBoyaci(o, kalinlik, renk)),
          ),
          Opacity(
            opacity: soluk ? .55 : 1,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (damla) ...[DamlaSimge(boy: boyut * .15, renk: renk), const SizedBox(height: 4)],
              Text(v == null ? '–' : '%${v.round()}', style: sts(boyut * .2, FontWeight.w800, SeraRenk.murekkep, 1)),
              const SizedBox(height: 4),
              Text(etiket, textAlign: TextAlign.center, style: sts(boyut >= 140 ? 13 : 12, FontWeight.w600, const Color(0xCC233018), 1.2)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _HalkaBoyaci extends CustomPainter {
  _HalkaBoyaci(this.oran, this.k, this.renk);
  final double oran, k;
  final Color renk;

  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(k / 2 + 1, k / 2 + 1, s.width - k - 2, s.height - k - 2);
    c.drawArc(r, 0, math.pi * 2, false, Paint()
      ..color = SeraRenk.iz
      ..style = PaintingStyle.stroke
      ..strokeWidth = k);
    if (oran > 0) {
      c.drawArc(r, -math.pi / 2, math.pi * 2 * oran, false, Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = k
        ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_HalkaBoyaci o) => o.oran != oran || o.renk != renk;
}

/// Son 24 saatlik nem grafiği. Veri [NemGecmisi]'nden gelir.
class NemGrafik extends StatelessWidget {
  const NemGrafik({super.key, required this.ornekler, this.genislik = 330, this.yukseklik = 150});
  final List<NemOrnek> ornekler;
  final double genislik, yukseklik;

  static const renk1 = SeraRenk.yesil, renk2 = SeraRenk.turuncu;

  @override
  Widget build(BuildContext context) {
    final simdi = DateTime.now();
    final az = ornekler.where((o) => o.bitki1 != null || o.bitki2 != null).length < 2;
    String saat(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:00';
    final etiketler = [for (var i = 5; i >= 1; i--) saat(simdi.subtract(Duration(hours: i * 4))), 'Şimdi'];
    return Semantics(
      label: az ? 'Nem grafiği: henüz yeterli veri yok' : 'Son 24 saatte iki bitkinin toprak nemi',
      excludeSemantics: true,
      child: Column(children: [
        SizedBox(
          width: genislik,
          height: yukseklik,
          child: Stack(children: [
            CustomPaint(size: Size(genislik, yukseklik), painter: _GrafikBoyaci(ornekler, simdi)),
            if (az)
              Positioned.fill(
                left: 36,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: SeraRenk.krem, borderRadius: BorderRadius.circular(12)),
                    child: Text('Grafik için veri toplanıyor.\nUygulama açıkken 10 dakikada bir kaydedilir.', textAlign: TextAlign.center, style: sts(12, FontWeight.w600, SeraRenk.soluk, 1.35)),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 22),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (final e in etiketler) SizedBox(width: 40, child: Text(e, textAlign: TextAlign.center, style: sts(11, FontWeight.w600, SeraRenk.soluk))),
          ]),
        ),
      ]),
    );
  }
}

class _GrafikBoyaci extends CustomPainter {
  _GrafikBoyaci(this.o, this.simdi);
  final List<NemOrnek> o;
  final DateTime simdi;

  static const sol = 36.0, sag = 8.0, ust = 8.0, alt = 6.0;

  @override
  void paint(Canvas c, Size s) {
    final iw = s.width - sol - sag, ih = s.height - ust - alt;
    double y(double v) => ust + ih * (1 - v.clamp(0, 100) / 100);
    final bas = simdi.subtract(const Duration(hours: 24));
    double x(DateTime t) => sol + iw * (t.difference(bas).inSeconds / 86400).clamp(0, 1);
    final izgara = Paint()
      ..color = const Color(0xFFECE4CF)
      ..strokeWidth = 1;
    for (final v in [0, 25, 50, 75, 100]) {
      c.drawLine(Offset(sol, y(v.toDouble())), Offset(s.width - sag, y(v.toDouble())), izgara);
      final tp = TextPainter(text: TextSpan(text: '%$v', style: sts(11, FontWeight.w500, const Color(0xFF4A4F3E))), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, Offset(0, y(v.toDouble()) - tp.height / 2));
    }
    void seri(double? Function(NemOrnek) al, Color renk) {
      final p = [for (final e in o) if (al(e) != null) Offset(x(e.zaman), y(al(e)!))];
      if (p.length < 2) return;
      final yol = Path()..moveTo(p.first.dx, p.first.dy);
      for (var i = 1; i < p.length; i++) {
        final a = p[i - 1], b = p[i], dx = (b.dx - a.dx) / 2.5;
        yol.cubicTo(a.dx + dx, a.dy, b.dx - dx, b.dy, b.dx, b.dy);
      }
      final alan = Path.from(yol)
        ..lineTo(p.last.dx, y(0))
        ..lineTo(p.first.dx, y(0))
        ..close();
      c.drawPath(alan, Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [renk.withValues(alpha: .22), renk.withValues(alpha: 0)])
            .createShader(Rect.fromLTWH(0, ust, s.width, ih)));
      c.drawPath(yol, Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round);
      c.drawCircle(p.last, 4.5, Paint()..color = Colors.white);
      c.drawCircle(p.last, 4.5, Paint()
        ..color = renk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }

    seri((e) => e.bitki2, NemGrafik.renk2);
    seri((e) => e.bitki1, NemGrafik.renk1);
  }

  @override
  bool shouldRepaint(_GrafikBoyaci e) => e.o.length != o.length || e.simdi.minute != simdi.minute;
}

// ─────────────────────────── maskotlar ───────────────────────────
/// Damla'nın 7 hali (+ ölçüm yok) için durağan görsel; uygulamadaki DamlaParlak'tan üretildi.
class DamlaResmi extends StatelessWidget {
  const DamlaResmi({super.key, required this.asama, required this.boyut});
  final int asama;
  final double boyut;

  @override
  Widget build(BuildContext context) => Image.asset('$asset/damla_$asama.webp', width: boyut, height: boyut * 488 / 464, fit: BoxFit.contain, excludeFromSemantics: true);
}

// ─────────────────────────── küçük simgeler ───────────────────────────
class DamlaSimge extends StatelessWidget {
  const DamlaSimge({super.key, this.boy = 20, this.renk = SeraRenk.yesil, this.kalinlik = 1.8});
  final double boy, kalinlik;
  final Color renk;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(boy * .8, boy), painter: _DamlaBoyaci(renk, kalinlik));
}

class _DamlaBoyaci extends CustomPainter {
  _DamlaBoyaci(this.renk, this.k);
  final Color renk;
  final double k;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 16, s.height / 20);
    final p = Paint()
      ..color = renk
      ..style = PaintingStyle.stroke
      ..strokeWidth = k * 16 / s.width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawPath(Path()
      ..moveTo(8, 1.2)
      ..cubicTo(8, 1.2, 1.4, 8.6, 1.4, 12.8)
      ..arcToPoint(const Offset(14.6, 12.8), radius: const Radius.circular(6.6), clockwise: false)
      ..cubicTo(14.6, 8.6, 8, 1.2, 8, 1.2)
      ..close(), p);
    c.drawPath(Path()
      ..moveTo(5, 13.2)
      ..arcToPoint(const Offset(8, 16.2), radius: const Radius.circular(3), clockwise: false), p);
  }

  @override
  bool shouldRepaint(_DamlaBoyaci o) => o.renk != renk;
}

/// İki yaprak (başlık çipleri ve süsler için).
class YaprakCifti extends StatelessWidget {
  const YaprakCifti({super.key, this.genislik = 24, this.acik = const Color(0xFF8DB04A), this.koyu = const Color(0xFF5F8A2E)});
  final double genislik;
  final Color acik, koyu;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(genislik, genislik * 26 / 34), painter: _YaprakBoyaci(acik, koyu));
}

class _YaprakBoyaci extends CustomPainter {
  _YaprakBoyaci(this.a, this.k);
  final Color a, k;

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 34, s.height / 26);
    c.drawPath(Path()
      ..moveTo(17, 25)
      ..cubicTo(15, 17, 9, 11, 2, 9)
      ..cubicTo(3, 18, 9, 24, 17, 25), Paint()..color = a);
    c.drawPath(Path()
      ..moveTo(17, 25)
      ..cubicTo(19, 17, 25, 11, 32, 9)
      ..cubicTo(31, 18, 25, 24, 17, 25), Paint()..color = k);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

/// Su deposu simgesi (kapaklı, içinde dalgalı su).
class DepoSimge extends StatelessWidget {
  const DepoSimge({super.key, this.boy = 30});
  final double boy;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(boy * 28 / 30, boy), painter: const _DepoBoyaci());
}

class _DepoBoyaci extends CustomPainter {
  const _DepoBoyaci();

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 28, s.height / 30);
    c.drawRRect(RRect.fromLTRBR(8, 1, 20, 6, const Radius.circular(1.5)), Paint()..color = const Color(0xFF5F8A2E));
    final g = RRect.fromLTRBR(2, 5, 26, 29, const Radius.circular(6));
    c.drawRRect(g, Paint()..color = const Color(0xFFEAF1D4));
    c.save();
    c.clipRRect(g);
    c.drawPath(Path()
      ..moveTo(3, 17)
      ..cubicTo(7, 14, 10, 18, 14, 16)
      ..cubicTo(18, 14, 21, 14, 25, 16)
      ..lineTo(26, 30)
      ..lineTo(2, 30)
      ..close(), Paint()..color = const Color(0xFF8DB04A));
    c.restore();
    c.drawRRect(g, Paint()
      ..color = const Color(0xFF4E7426)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

/// Sulama kabı simgesi.
class SulamaKabi extends StatelessWidget {
  const SulamaKabi({super.key, this.boy = 24});
  final double boy;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(boy, boy * 22 / 26), painter: const _KapBoyaci());
}

class _KapBoyaci extends CustomPainter {
  const _KapBoyaci();

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 26, s.height / 22);
    final k = Paint()
      ..color = const Color(0xFF4E6E22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawPath(Path()
      ..moveTo(5, 7)
      ..lineTo(16, 7)
      ..lineTo(16, 18)
      ..quadraticBezierTo(16, 20, 14, 20)
      ..lineTo(7, 20)
      ..quadraticBezierTo(5, 20, 5, 18)
      ..close(), k);
    c.drawLine(const Offset(16, 10), const Offset(23, 6), k);
    c.drawPath(Path()
      ..moveTo(5, 10)
      ..cubicTo(2, 10, 2, 6, 5, 6), k);
    c.drawPath(Path()
      ..moveTo(8, 7)
      ..lineTo(8, 4)
      ..lineTo(13, 4)
      ..lineTo(13, 7), k);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

/// Maskotun yanındaki sarı "parıltı" çizgileri.
class Parilti extends StatelessWidget {
  const Parilti({super.key, this.boy = 30});
  final double boy;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(boy), painter: const _PariltiBoyaci());
}

class _PariltiBoyaci extends CustomPainter {
  const _PariltiBoyaci();

  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 30);
    final p = Paint()
      ..color = const Color(0xFFF2B33D)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(2, 18), const Offset(12, 28), p);
    c.drawLine(const Offset(10, 6), const Offset(18, 20), p);
    c.drawLine(const Offset(24, 2), const Offset(26, 16), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

/// Hero alanının iki yanındaki yaprak kümeleri.
class HeroYapraklari extends StatelessWidget {
  const HeroYapraklari({super.key, this.yukseklik = 138});
  final double yukseklik;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(390, yukseklik), painter: _HeroYaprakBoyaci(yukseklik));
}

class _HeroYaprakBoyaci extends CustomPainter {
  _HeroYaprakBoyaci(this.h);
  final double h;

  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFFA9C86B), Color(0xFF5F8B2E)], begin: Alignment.topLeft, end: Alignment.bottomRight)
          .createShader(Rect.fromLTWH(0, 0, 390, h));
    for (final ayna in [false, true]) {
      c.save();
      if (ayna) {
        c.translate(390, 0);
        c.scale(-1, 1);
      }
      c.drawPath(Path()
        ..moveTo(30, h)
        ..cubicTo(34, h - 34, 50, h - 54, 78, h - 66)
        ..cubicTo(76, h - 34, 60, h - 14, 30, h), p);
      c.drawPath(Path()
        ..moveTo(70, h)
        ..cubicTo(78, h - 22, 94, h - 32, 112, h - 34)
        ..cubicTo(104, h - 16, 90, h - 4, 70, h), p);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}
