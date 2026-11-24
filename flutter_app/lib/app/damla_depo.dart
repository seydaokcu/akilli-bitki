import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Su deposu maskotu "Damla": depo onun gövdesidir. Su ayaklarından yukarı dolar,
/// dalgalanır, seviye değişince çalkalanır; ifade ve poz seviyeye göre 7 aşamada değişir.
/// Çizim 200×244 birimlik tuvalde yapılır, verilen boyuta ölçeklenir.

/// Aşama bilgisi: ad, renkler ve konuşma balonu replikleri.
class DamlaAsama {
  const DamlaAsama(this.no, this.ad, this.renk, this.zemin, this.replikler);
  final int no;
  final String ad;
  final Color renk, zemin;
  final List<String> replikler;

  bool get kizgin => no == 4 || no == 5;

  /// Seviyeye göre aşama; null = depo sensörü ölçüm yapamadı.
  static DamlaAsama of(double? seviye) {
    if (seviye == null) {
      return const DamlaAsama(7, 'Ölçüm yok', Color(0xFF4A5566), Color(0xFFE6E8EC), ['Depo sensörü şu an ölçüm yapamıyor.']);
    }
    final L = seviye.clamp(0, 100).toDouble();
    final p = '%${L.round()}';
    if (L >= 80) return const DamlaAsama(0, 'Dopdolu', Color(0xFF0B6FB8), Color(0xFFDDF3FF), ['Depo dopdolu, keyfim yerinde!', 'Yıldız gibi parlıyorum!']);
    if (L >= 50) return const DamlaAsama(1, 'Rahat', Color(0xFF2F7A1F), Color(0xFFE3F5D2), ['Her şey yolunda, su yeterli.', 'Selam! Depo gayet iyi.']);
    if (L >= 35) return const DamlaAsama(2, 'Hatırlatma', Color(0xFF9A6400), Color(0xFFFFF4D6), ['Depo yarıya indi, şuraya bir bak.', 'Yakında doldurmayı unutma.']);
    if (L >= 20) return DamlaAsama(3, 'Uyarı', const Color(0xFFA04F00), const Color(0xFFFFE9C7), ['Hey! Depo azalıyor, ciddiyim.', '$p kaldı, bugün doldurur musun?']);
    if (L >= 10) return DamlaAsama(4, 'Kızgın', const Color(0xFFC2321F), const Color(0xFFFFE1DD), ['Depo $p! Hemen doldur şunu!', 'Bitki susuz kalacak, haberin olsun!']);
    if (L >= 1) return const DamlaAsama(5, 'Öfke', Color(0xFFB0170A), Color(0xFFFFD3CC), ['SON UYARI! Depo bitmek üzere!', 'Beni dinlemiyorsun, değil mi?!']);
    return const DamlaAsama(6, 'Boş', Color(0xFF4A5566), Color(0xFFE6E8EC), ['Depo bomboş! Pompa çalışamaz.', 'Kuru kuru çalışamam. Doldur beni!']);
  }
}

class DamlaDepo extends StatefulWidget {
  const DamlaDepo({super.key, required this.seviye});

  /// 0–100; null ise depo sensörü ölçemiyor (boş gövde, sakin yüz).
  final double? seviye;

  @override
  State<DamlaDepo> createState() => _DamlaDepoState();
}

class _DamlaDepoState extends State<DamlaDepo> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _onceki = Duration.zero;
  double _t = 0;
  late double _gosterilen;

  double get _hedef => (widget.seviye ?? 0).clamp(0, 100).toDouble();

  @override
  void initState() {
    super.initState();
    _gosterilen = _hedef;
    _ticker = createTicker((gecen) {
      final dt = math.min(64, (gecen - _onceki).inMicroseconds / 1000.0);
      _onceki = gecen;
      setState(() {
        final yavas = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        _t = gecen.inMicroseconds / 1e6 * (yavas ? 0.3 : 1);
        // Yeni ölçüm gelince su yumuşakça akar.
        _gosterilen += (_hedef - _gosterilen) * math.min(1, dt / 1000 * 3);
      });
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asama = DamlaAsama.of(widget.seviye == null ? null : _gosterilen);
    return Semantics(
      label: widget.seviye == null ? 'Su deposu: ölçüm yok' : 'Su deposu yüzde ${widget.seviye!.round()}, ${asama.ad}',
      child: CustomPaint(
        painter: _DamlaBoyaci(
          t: _t,
          seviye: widget.seviye == null ? 0 : _gosterilen,
          fark: _hedef - _gosterilen,
          asama: asama,
          yavas: MediaQuery.maybeOf(context)?.disableAnimations ?? false,
        ),
      ),
    );
  }
}

class _DamlaBoyaci extends CustomPainter {
  _DamlaBoyaci({required this.t, required this.seviye, required this.fark, required this.asama, required this.yavas});
  final double t, seviye, fark;
  final DamlaAsama asama;
  final bool yavas;

  static const _lacivert = Color(0xFF10233F);

  static Path _govde() => Path()
    ..moveTo(100, 18)
    ..cubicTo(100, 18, 30, 100, 30, 152)
    ..arcToPoint(const Offset(170, 152), radius: const Radius.circular(70), clockwise: false)
    ..cubicTo(170, 100, 100, 18, 100, 18)
    ..close();

  Path _dalga(double taban, double gen, double boy, double faz) {
    final p = Path()..moveTo(0, 250);
    for (double x = 0; x <= 200; x += 5) {
      p.lineTo(x, taban + gen * math.sin(x / boy * 6.283 + faz));
    }
    return p
      ..lineTo(200, 250)
      ..close();
  }

  Path _cizgi(double taban, double gen, double boy, double faz) {
    final p = Path();
    for (double x = 0; x <= 200; x += 5) {
      final y = taban + gen * math.sin(x / boy * 6.283 + faz);
      x == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
    }
    return p;
  }

  Paint _cizgiBoya(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 200, size.height / 244);

    final a = asama.no;
    final olcumYok = a == 7;
    final kizgin = asama.kizgin;
    final A = a >= 3 && a <= 5 ? (a - 2) * 0.3 : 0.0;
    final bos = a == 6 || olcumYok;

    // Gövde hareketi
    double by = 0, sh = 0, rot = 0, sy = 1;
    if (a == 0) {
      final h = math.sin(t * 3.2).abs();
      by = -h * 12;
      sy = 1 + (h - .5) * .07;
    } else if (a == 1) {
      rot = math.sin(t * 2) * 4;
      by = math.sin(t * 2.2) * 3;
    } else if (a == 2) {
      rot = math.sin(t * 1.2) * 2;
      by = math.sin(t * 1.4) * 2;
    } else if (a == 3) {
      by = -math.max(0, math.sin(t * 7)) * 4;
      rot = math.sin(t * 1.5) * 2;
    } else if (kizgin) {
      sh = math.sin(t * 40) * (1.2 + A * 2.4);
      sy = 1 + math.sin(t * 11) * .025 * A;
      rot = math.sin(t * 23) * A * 1.5;
      if (a == 5) by = -math.sin(t * 4).abs() * 8;
    } else if (a == 6) {
      sy = .97;
      by = 4;
    }
    if (yavas) {
      sh = 0;
      rot *= .3;
    }

    // Gölge
    canvas.drawOval(Rect.fromCenter(center: const Offset(100, 236), width: (60 + by * 1.2) * 2, height: 14), Paint()..color = _lacivert.withValues(alpha: .09));

    // Buhar (kızgın)
    if (kizgin) {
      for (var i = 0; i < 6; i++) {
        final k = (t * .7 + i / 6) % 1;
        final yan = i.isOdd ? 1 : -1;
        final o = Offset(100 + yan * (40 + k * 30), 40 - k * 60);
        final r = 5 + k * 12 * (.6 + A * .4);
        canvas.drawCircle(o, r, Paint()..color = Colors.white.withValues(alpha: (1 - k) * .9));
        canvas.drawCircle(o, r, _cizgiBoya(const Color(0xFFE9C9C4).withValues(alpha: (1 - k) * .9), 2));
      }
    }

    canvas.save();
    canvas.translate(sh, by);
    canvas.translate(100, 230);
    canvas.rotate(rot * math.pi / 180);
    canvas.scale(2 - sy, sy);
    canvas.translate(-100, -230);

    final uzuv = bos ? const Color(0xFF9AA7B4) : kizgin ? const Color(0xFFE0766A) : const Color(0xFF5CB3EA);
    final kolBoya = _cizgiBoya(uzuv, 12);

    // Kollar (Boş aşamasında gövdenin önünde, kavuşturulmuş)
    final sallaAci = -30 + 28 * math.sin(t * 7);
    final kollar = <(Path, Path, double, Offset)>[
      (_q(36, 146, 18, 118, 26, 96), _q(164, 146, 182, 118, 174, 96), 0, const Offset(164, 146)),
      (_q(36, 150, 22, 166, 28, 184), _q(164, 146, 188, 128, 190, 104), sallaAci, const Offset(164, 146)),
      (_q(36, 150, 22, 166, 28, 184), _q(164, 150, 188, 166, 196, 186), 0, const Offset(164, 150)),
      (_q(36, 146, 14, 152, 30, 172), _q(164, 150, 188, 166, 196, 186), math.sin(t * 7) * 6, const Offset(164, 150)),
      (_q(36, 144, 12, 152, 34, 172), _q(164, 144, 188, 152, 166, 172), 0, const Offset(164, 144)),
      (_q(36, 140, 14, 118, 22, 96), _q(164, 140, 186, 118, 178, 96), math.sin(t * 14) * 10, const Offset(164, 140)),
      (_q(54, 190, 100, 212, 146, 186), _q(54, 200, 100, 178, 146, 198), 0, const Offset(100, 194)),
      (_q(36, 150, 22, 166, 28, 184), _q(164, 150, 178, 166, 172, 184), 0, const Offset(164, 150)),
    ];
    final kol = kollar[a];
    void kollariCiz() {
      canvas.drawPath(kol.$1, kolBoya);
      canvas.save();
      canvas.translate(kol.$4.dx, kol.$4.dy);
      canvas.rotate(kol.$3 * math.pi / 180);
      canvas.translate(-kol.$4.dx, -kol.$4.dy);
      canvas.drawPath(kol.$2, kolBoya);
      canvas.restore();
    }

    if (a != 6) kollariCiz();

    // Ayaklar (öfkede tepinir, uyarıda ayak vurur)
    final tepin = a == 5 ? math.sin(t * 8).abs() * 8 : a == 3 ? math.max(0, math.sin(t * 7)) * 5 : 0.0;
    final double solAyak = 230 - (a == 5 && math.sin(t * 8) > 0 ? tepin : 0).toDouble();
    final double sagAyak = 230 - (a == 5 && math.sin(t * 8) <= 0 ? tepin : a == 3 ? tepin : 0).toDouble();
    final ayakBoya = Paint()..color = uzuv;
    canvas.drawOval(Rect.fromCenter(center: Offset(80, solAyak), width: 30, height: 16), ayakBoya);
    canvas.drawOval(Rect.fromCenter(center: Offset(120, sagAyak), width: 30, height: 16), ayakBoya);

    // Cam gövde
    final govde = _govde();
    final cam = bos ? const Color(0xFFE6E9ED) : const Color(0xFFE4F3FC);
    canvas.drawPath(
      govde,
      Paint()..shader = RadialGradient(center: const Alignment(-.24, -.3), radius: .85, colors: [Colors.white, cam]).createShader(const Rect.fromLTWH(30, 18, 140, 204)),
    );

    // Su
    canvas.save();
    canvas.clipPath(govde);
    if (!olcumYok) {
      final y = 224 - seviye / 100 * 204;
      final gen = (yavas ? 1.5 : 3.5) + math.min(8, fark.abs() * .8) + A * 3;
      final su = a == 6
          ? const [Color(0xFFCBD3DB), Color(0xFF9AA7B4)]
          : kizgin
              ? const [Color(0xFFA9D7EF), Color(0xFF4E8FBF)]
              : const [Color(0xFF8FD6FA), Color(0xFF2B8FD6)];
      canvas.drawPath(_dalga(y - 3, gen * .8, 105, t * 1.6 + 1.4), Paint()..color = su[0].withValues(alpha: .55));
      canvas.drawPath(
        _dalga(y, gen, 85, -t * 2.2),
        Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: su).createShader(Rect.fromLTWH(0, y - gen, 200, 230 - y + gen)),
      );
      if (seviye > 1 && seviye < 99) canvas.drawPath(_cizgi(y, gen, 85, -t * 2.2), _cizgiBoya(Colors.white.withValues(alpha: .9), 2.6));
      // Kabarcıklar dipten yüzeye yükselir
      if (seviye > 3) {
        final kab = Paint()..color = Colors.white.withValues(alpha: .75);
        for (var i = 0; i < 7; i++) {
          final sure = 2.6 + i * .45;
          final f = (t / sure + i * .173) % 1;
          final ky = 226 - f * (226 - y);
          if (ky > y + 6) canvas.drawCircle(Offset(52 + (i * 37) % 96 + 2 * math.sin(t * 2 + i), ky), 2 + (i % 3) * 1.4, kab);
        }
      }
    }
    if (kizgin) canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 244), Paint()..color = const Color(0xFFFF3B2F).withValues(alpha: .12 + .1 * A + .08 * math.sin(t * 6)));
    canvas.restore();

    canvas.drawPath(govde, _cizgiBoya(bos ? const Color(0xFFB5BFCA) : const Color(0xFF8CC7EE), 3.5));
    canvas.drawPath(Path()
      ..moveTo(58, 112)
      ..cubicTo(51, 126, 48, 142, 50, 158), _cizgiBoya(Colors.white.withValues(alpha: .85), 7));
    canvas.drawCircle(const Offset(61, 98), 4, Paint()..color = Colors.white.withValues(alpha: .85));

    // Yüz
    canvas.save();
    canvas.translate(100, 146);
    _yuz(canvas, a);
    canvas.restore();

    if (a == 6) kollariCiz();

    // Damar (kızgın)
    if (kizgin) {
      canvas.save();
      canvas.translate(150, 66);
      final s = 1 + .18 * math.sin(t * 8);
      canvas.scale(s, s);
      final d = _cizgiBoya(const Color(0xFFE5281C), 3.6);
      canvas.drawPath(Path()
        ..moveTo(-9, -3)
        ..quadraticBezierTo(-3, -3, -3, -9)
        ..moveTo(3, -9)
        ..quadraticBezierTo(3, -3, 9, -3)
        ..moveTo(9, 3)
        ..quadraticBezierTo(3, 3, 3, 9)
        ..moveTo(-3, 9)
        ..quadraticBezierTo(-3, 3, -9, 3), d);
      canvas.restore();
    }
    canvas.restore(); // gövde hareketi

    // Işıltılar (dopdolu)
    if (a == 0) {
      final yildiz = Path()
        ..moveTo(0, -7)
        ..lineTo(1.8, -1.8)
        ..lineTo(7, 0)
        ..lineTo(1.8, 1.8)
        ..lineTo(0, 7)
        ..lineTo(-1.8, 1.8)
        ..lineTo(-7, 0)
        ..lineTo(-1.8, -1.8)
        ..close();
      for (var i = 0; i < 6; i++) {
        final ac = i / 6 * 6.283 + t * .6, r = 104.0 + (i % 2) * 12, tw = .5 + .5 * math.sin(t * 4 + i * 1.7);
        canvas.save();
        canvas.translate(100 + math.cos(ac) * r * .82, 130 + math.sin(ac) * r * .78);
        canvas.scale(.6 + tw * .7);
        canvas.drawPath(yildiz, Paint()..color = const Color(0xFFFFD54A));
        canvas.drawPath(yildiz, _cizgiBoya(Colors.white, 1));
        canvas.restore();
      }
    }

    // Ünlem (uyarı, kızgın, öfke)
    if (a >= 3 && a <= 5) {
      canvas.save();
      canvas.translate(0, math.sin(t * 5) * 4);
      canvas.translate(176, 30);
      canvas.rotate(math.sin(t * 9) * 6 * (a - 2) * math.pi / 180);
      canvas.translate(-176, -30);
      final yazi = a == 5 ? '!!' : '!';
      TextPainter tp(Paint? boya, Color? renk) => TextPainter(
            text: TextSpan(text: yazi, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 36, fontWeight: FontWeight.w800, foreground: boya, color: renk)),
            textDirection: TextDirection.ltr,
          )..layout();
      final dis = tp(_cizgiBoya(Colors.white, 5), null);
      final ic = tp(null, const Color(0xFFE5281C));
      final o = Offset(176 - ic.width / 2, 40 - ic.computeDistanceToActualBaseline(TextBaseline.alphabetic));
      dis.paint(canvas, o);
      ic.paint(canvas, o);
      canvas.restore();
    }
    canvas.restore();
  }

  static Path _q(double x0, double y0, double cx, double cy, double x1, double y1) => Path()
    ..moveTo(x0, y0)
    ..quadraticBezierTo(cx, cy, x1, y1);

  void _yuz(Canvas c, int a) {
    final dolu = Paint()..color = _lacivert;
    final beyaz = Paint()..color = Colors.white;
    Paint cz(double w) => _cizgiBoya(_lacivert, w);

    // Gözler
    if (a == 0) {
      for (final dx in [-22.0, 22.0]) {
        final p = _yildiz(dx);
        c.drawPath(p, Paint()..color = const Color(0xFFFFD54A));
        c.drawPath(p, cz(2.4));
      }
    } else if (a == 1) {
      c.drawPath(_q(-31, -8, -22, -20, -13, -8), cz(4.5));
      c.drawPath(_q(13, -8, 22, -20, 31, -8), cz(4.5));
    } else if (a == 6) {
      c.drawLine(const Offset(-30, -8), const Offset(-12, -8), cz(4.5));
      c.drawLine(const Offset(12, -8), const Offset(30, -8), cz(4.5));
      c.drawPath(_q(-30, -4, -21, 3, -12, -4), dolu);
      c.drawPath(_q(12, -4, 21, 3, 30, -4), dolu);
    } else {
      for (final dx in [-21.0, 21.0]) {
        c.drawCircle(Offset(dx, -8), 9, dolu);
        c.drawCircle(Offset(dx + 3, -11.5), 3.2, beyaz);
      }
    }
    // Kaşlar
    if (a == 2 || a == 3) {
      c.drawLine(const Offset(-32, -20), const Offset(-17, -26), cz(3.6));
      c.drawLine(const Offset(32, -20), const Offset(17, -26), cz(3.6));
    } else if (a == 4 || a == 5 || a == 6) {
      c.drawLine(const Offset(-33, -27), const Offset(-13, -19), cz(4.2));
      c.drawLine(const Offset(33, -27), const Offset(13, -19), cz(4.2));
    }
    // Ağız
    switch (a) {
      case 0:
        c.drawPath(_q(-15, 8, 0, 28, 15, 8)..close(), dolu);
        c.drawPath(_q(-7, 15, 0, 21, 7, 15), Paint()..color = const Color(0xFFFF7E93));
      case 1:
        c.drawPath(_q(-11, 9, 0, 20, 11, 9), cz(4));
      case 3:
        c.drawPath(
          Path()
            ..moveTo(-13, 14)
            ..quadraticBezierTo(-6.5, 8, 0, 14)
            ..quadraticBezierTo(6.5, 20, 13, 14),
          cz(3.8),
        );
      case 4:
        c.drawPath(_q(-12, 18, 0, 7, 12, 18), cz(4.2));
      case 5:
        c.drawOval(Rect.fromCenter(center: const Offset(0, 15), width: 24, height: 18), dolu);
        c.drawPath(_q(-8, 20, 0, 15, 8, 20), Paint()..color = const Color(0xFFFF7E93));
      default:
        c.drawPath(_q(-9, 12, 0, 15, 9, 12), cz(4));
    }
    // Yanaklar
    if (a <= 1) {
      final y = Paint()..color = const Color(0xFFFF8FA3).withValues(alpha: .55);
      c.drawOval(Rect.fromCenter(center: const Offset(-36, 7), width: 15, height: 9), y);
      c.drawOval(Rect.fromCenter(center: const Offset(36, 7), width: 15, height: 9), y);
    }
  }

  static Path _yildiz(double dx) {
    final adimlar = [(4.4, 9.0), (9.6, 1.2), (-7.0, 6.6), (1.8, 9.6), (-8.8, -4.8), (-8.8, 4.8), (1.8, -9.6), (-7.0, -6.6), (9.6, -1.2)];
    var x = dx, y = -22.0;
    final p = Path()..moveTo(x, y);
    for (final (ax, ay) in adimlar) {
      x += ax;
      y += ay;
      p.lineTo(x, y);
    }
    return p..close();
  }

  @override
  bool shouldRepaint(_DamlaBoyaci e) => true;
}
