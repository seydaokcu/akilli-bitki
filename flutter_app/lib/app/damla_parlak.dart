import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'damla_depo.dart' show DamlaAsama;

/// Depo Doluluğu ekranındaki parlak, tombul "Damla" maskotu. İçindeki su seviyeye göre
/// yükselir ve dalgalanır; yüz, kollar, renk ve hareket [DamlaAsama]'nın 7 haline
/// (+ ölçüm yok) göre değişir. Çizim 240×276 birimlik tuvalde (x: -20…220) yapılır.
class DamlaParlak extends StatefulWidget {
  const DamlaParlak({super.key, required this.seviye});

  /// 0–100; null ise depo sensörü ölçemiyor.
  final double? seviye;

  @override
  State<DamlaParlak> createState() => _DamlaParlakState();
}

class _DamlaParlakState extends State<DamlaParlak> with SingleTickerProviderStateMixin {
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
        painter: _Boyaci(
          t: _t,
          seviye: widget.seviye == null ? null : _gosterilen,
          a: asama.no,
          yavas: MediaQuery.maybeOf(context)?.disableAnimations ?? false,
        ),
      ),
    );
  }
}

class _Boyaci extends CustomPainter {
  _Boyaci({required this.t, required this.seviye, required this.a, required this.yavas});
  final double t;
  final double? seviye;
  final int a;
  final bool yavas;

  static const _yuz = Color(0xFF1D2B4F);

  static Path _govde() => Path()
    ..moveTo(100, 30)
    ..cubicTo(92, 52, 18, 112, 18, 152)
    ..cubicTo(18, 196, 56, 224, 100, 224)
    ..cubicTo(144, 224, 182, 196, 182, 152)
    ..cubicTo(182, 112, 108, 52, 100, 30)
    ..close();

  Paint _kalem(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static Path _q(double x0, double y0, double cx, double cy, double x1, double y1) => Path()
    ..moveTo(x0, y0)
    ..quadraticBezierTo(cx, cy, x1, y1);

  Path _dalga(double taban, double gen, double faz) {
    final p = Path()..moveTo(0, 250);
    for (double x = 0; x <= 200; x += 5) {
      p.lineTo(x, taban + gen * math.sin(x / 100 * 6.283 + faz));
    }
    return p
      ..lineTo(200, 250)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 240, size.height / 276);
    canvas.translate(20, 0);

    final olcumYok = a == 7, gri = a >= 6, kizgin = a == 4 || a == 5;
    final uzuv = gri ? const Color(0xFFAAB6C2) : kizgin ? const Color(0xFFE8908A) : const Color(0xFF9CCBF0);

    // Gölge
    canvas.drawOval(Rect.fromCenter(center: const Offset(100, 238), width: 124, height: 12), Paint()..color = const Color(0x1F3C5028));

    // Gövde hareketi
    double dx = 0, dy = 0;
    final h = yavas ? 0.3 : 1.0;
    switch (a) {
      case 0:
        dy = -math.sin(t * 4.5).abs() * 10 * h;
      case 1:
        dy = math.sin(t * 3.9) * 3 * h;
      case 2:
        dy = math.sin(t * 3.9) * 2 * h;
      case 3:
        dy = -math.max(0, math.sin(t * 7)) * 4 * h;
      case 4:
        dx = yavas ? 0 : math.sin(t * 50) * 1.5;
      case 5:
        dx = yavas ? 0 : math.sin(t * 50) * 3;
        dy = -math.sin(t * 5).abs() * 5 * h;
      case 6:
        dy = 4;
    }
    canvas.save();
    canvas.translate(dx, dy);

    // Kollar (Boş'ta gövdenin önünde, sarılır)
    final kol = _kalem(uzuv, 16);
    switch (a) {
      case 0 || 1:
        canvas.drawPath(_q(26, 150, 4, 152, -4, 136), kol);
        canvas.save();
        if (a == 1) {
          canvas.translate(174, 150);
          canvas.rotate(math.sin(t * 7) * .35 * h);
          canvas.translate(-174, -150);
        }
        canvas.drawPath(_q(174, 150, 196, 146, 202, 128), kol);
        canvas.restore();
      case 2 || 3 || 7:
        canvas.drawPath(_q(24, 156, 8, 170, 12, 188), kol);
        canvas.drawPath(_q(176, 156, 192, 170, 188, 188), kol);
      case 4 || 5:
        canvas.drawPath(_q(24, 150, 2, 162, 20, 182), kol);
        canvas.drawPath(_q(176, 150, 198, 162, 180, 182), kol);
    }
    final ayak = Paint()..color = uzuv;
    canvas.drawOval(Rect.fromCenter(center: const Offset(78, 226), width: 40, height: 20), ayak);
    canvas.drawOval(Rect.fromCenter(center: const Offset(122, 226), width: 40, height: 20), ayak);

    // Cam gövde
    final govde = _govde();
    canvas.drawPath(
      govde,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.24, -.3),
          radius: .75,
          colors: [Colors.white, const Color(0xFFF1F8FE), gri ? const Color(0xFFE2E6EB) : const Color(0xFFD6EAFA)],
          stops: const [0, .6, 1],
        ).createShader(const Rect.fromLTWH(18, 30, 164, 194)),
    );

    // Su
    canvas.save();
    canvas.clipPath(govde);
    if (!olcumYok) {
      final y = 224 - (seviye ?? 0) / 100 * 194;
      final su = gri
          ? const [Color(0xFFCBD3DB), Color(0xFF9AA7B4)]
          : kizgin
              ? const [Color(0xFFA9D7EF), Color(0xFF4E8FBF)]
              : const [Color(0xFF9EDCFB), Color(0xFF3FA6E6)];
      final gen = yavas ? 2.0 : 4.0;
      canvas.drawPath(_dalga(y - 3, gen, t * 1.6 + 1.4), Paint()..color = su[0].withValues(alpha: .45));
      canvas.drawPath(
        _dalga(y, gen, -t * 2.2),
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [su[0].withValues(alpha: .8), su[1].withValues(alpha: .8)])
              .createShader(Rect.fromLTWH(0, y - gen, 200, 230 - y + gen)),
      );
      if ((seviye ?? 0) > 3) {
        final kab = Paint()..color = Colors.white.withValues(alpha: .7);
        for (var i = 0; i < 6; i++) {
          final f = (t / (2.4 + i * .5) + i * .17) % 1;
          final ky = 222 - f * (222 - y);
          if (ky > y + 6) canvas.drawCircle(Offset(56 + (i * 29) % 90 + 2 * math.sin(t * 2 + i), ky), 2 + (i % 3) * 1.2, kab);
        }
      }
    }
    if (kizgin) canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 240), Paint()..color = const Color(0xFFFF3B2F).withValues(alpha: a == 5 ? .22 : .12));
    canvas.restore();

    canvas.drawPath(govde, _kalem(const Color(0xFFA9D3F2), 3.5));
    canvas.drawPath(Path()
      ..moveTo(52, 118)
      ..cubicTo(42, 132, 38, 148, 40, 166), _kalem(Colors.white.withValues(alpha: .9), 8));
    canvas.drawCircle(const Offset(60, 102), 5, Paint()..color = Colors.white.withValues(alpha: .9));

    // Yüz
    canvas.save();
    canvas.translate(100, 140);
    canvas.scale(1.25);
    _yuzCiz(canvas);
    canvas.restore();

    if (a == 6) canvas.drawPath(_q(52, 196, 100, 216, 148, 192), kol);

    // Buhar ve damar (kızgın, öfke)
    if (kizgin) {
      for (var i = 0; i < 2; i++) {
        final k = (t / (1.4 + i * .3) + i * .5) % 1;
        final o = Offset(i == 0 ? 58 : 142, 34 - k * 40);
        final r = 9.0 + i;
        canvas.drawCircle(o, r, Paint()..color = Colors.white.withValues(alpha: 1 - k));
        canvas.drawCircle(o, r, _kalem(const Color(0xFFE9C9C4).withValues(alpha: 1 - k), 2));
      }
      final d = _kalem(const Color(0xFFE5281C), 3.6);
      canvas.drawPath(Path()
        ..moveTo(140, 84)
        ..quadraticBezierTo(146, 84, 146, 78)
        ..moveTo(152, 78)
        ..quadraticBezierTo(152, 84, 158, 84)
        ..moveTo(152, 96)
        ..quadraticBezierTo(152, 90, 158, 90)
        ..moveTo(140, 90)
        ..quadraticBezierTo(146, 90, 146, 96), d);
    }
    canvas.restore(); // gövde hareketi

    // Süsler
    if (a == 1) {
      final s = _kalem(const Color(0xFFF7C531), 6);
      canvas.drawLine(const Offset(10, 56), const Offset(-2, 42), s);
      canvas.drawLine(const Offset(24, 50), const Offset(22, 34), s);
      canvas.drawLine(const Offset(4, 72), const Offset(-10, 68), s);
    }
    if (a == 0) {
      const yerler = [(-4.0, 51.0, 7.0), (200.0, 97.0, 7.0), (-12.0, 157.0, 5.0), (206.0, 183.0, 5.0)];
      for (var i = 0; i < yerler.length; i++) {
        final (x, y, r) = yerler[i];
        final op = .3 + .7 * (.5 + .5 * math.sin(t * 5 + i * 1.7));
        canvas.drawPath(_yildiz(x, y, r), Paint()..color = const Color(0xFFFFD54A).withValues(alpha: op));
      }
    }
    if (a == 3) {
      canvas.drawPath(Path()
        ..moveTo(160, 72)
        ..cubicTo(160, 72, 153, 81, 153, 86)
        ..arcToPoint(const Offset(167, 86), radius: const Radius.circular(7), clockwise: false)
        ..cubicTo(167, 81, 160, 72, 160, 72), Paint()..color = const Color(0xFF9FD3F5));
    }
    if (a == 3 || a == 5) {
      final yazi = a == 5 ? '!!' : '!';
      TextPainter tp(Paint? boya, Color? renk) => TextPainter(
            text: TextSpan(text: yazi, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 42, fontWeight: FontWeight.w800, foreground: boya, color: renk)),
            textDirection: TextDirection.ltr,
          )..layout();
      final ic = tp(null, const Color(0xFFE5281C));
      final o = Offset(182 - ic.width / 2, 62 - ic.computeDistanceToActualBaseline(TextBaseline.alphabetic) + math.sin(t * 6) * 3 * h);
      tp(_kalem(Colors.white, 4), null).paint(canvas, o);
      ic.paint(canvas, o);
    }
    canvas.restore();
  }

  static Path _yildiz(double x, double y, double r) {
    final k = r * .43;
    return Path()
      ..moveTo(x, y - r)
      ..lineTo(x + k, y - k)
      ..lineTo(x + r, y)
      ..lineTo(x + k, y + k)
      ..lineTo(x, y + r)
      ..lineTo(x - k, y + k)
      ..lineTo(x - r, y)
      ..lineTo(x - k, y - k)
      ..close();
  }

  void _yuzCiz(Canvas c) {
    final dolu = Paint()..color = _yuz;
    final beyaz = Paint()..color = Colors.white;
    final dil = Paint()..color = const Color(0xFFF2788A);
    final yanak = Paint()..color = const Color(0xFFFF9AAE).withValues(alpha: .7);
    void gozler(double r, double y) {
      for (final x in [-20.0, 20.0]) {
        c.drawCircle(Offset(x, y), r, dolu);
        c.drawCircle(Offset(x + 2.5, y - 2.5), r * .35, beyaz);
      }
    }

    switch (a) {
      case 0:
        for (final x in [-21.0, 21.0]) {
          final p = Path()
            ..moveTo(x, -16)
            ..relativeLineTo(3, 7)
            ..relativeLineTo(7, 1)
            ..relativeLineTo(-5, 5)
            ..relativeLineTo(1, 7)
            ..relativeLineTo(-6, -3)
            ..relativeLineTo(-6, 3)
            ..relativeLineTo(1, -7)
            ..relativeLineTo(-5, -5)
            ..relativeLineTo(7, -1)
            ..close();
          c.drawPath(p, Paint()..color = const Color(0xFFFFD54A));
          c.drawPath(p, _kalem(_yuz, 2));
        }
        c.drawPath(_q(-14, 8, 0, 26, 14, 8)..close(), dolu);
        c.drawPath(_q(-7, 15, 0, 21, 7, 15), dil);
        c.drawOval(Rect.fromCenter(center: const Offset(-32, 9), width: 14, height: 9), yanak);
        c.drawOval(Rect.fromCenter(center: const Offset(32, 9), width: 14, height: 9), yanak);
      case 1:
        gozler(7, -6);
        c.drawPath(_q(-11, 8, 0, 22, 11, 8)..close(), dolu);
        c.drawPath(_q(-6, 14, 0, 19, 6, 14), dil);
        c.drawOval(Rect.fromCenter(center: const Offset(-32, 6), width: 15, height: 9), yanak);
        c.drawOval(Rect.fromCenter(center: const Offset(32, 6), width: 15, height: 9), yanak);
      case 2:
        gozler(7, -6);
        c.drawLine(const Offset(-30, -20), const Offset(-14, -23), _kalem(_yuz, 3.4));
        c.drawLine(const Offset(30, -20), const Offset(14, -23), _kalem(_yuz, 3.4));
        c.drawPath(_q(-8, 11, 0, 14, 8, 11), _kalem(_yuz, 3.6));
      case 3:
        gozler(7.5, -6);
        c.drawLine(const Offset(-31, -18), const Offset(-15, -25), _kalem(_yuz, 3.6));
        c.drawLine(const Offset(31, -18), const Offset(15, -25), _kalem(_yuz, 3.6));
        c.drawPath(
          Path()
            ..moveTo(-12, 14)
            ..quadraticBezierTo(-6, 9, 0, 14)
            ..quadraticBezierTo(6, 19, 12, 14),
          _kalem(_yuz, 3.6),
        );
      case 4:
        c.drawCircle(const Offset(-20, -5), 6.5, dolu);
        c.drawCircle(const Offset(20, -5), 6.5, dolu);
        c.drawLine(const Offset(-32, -24), const Offset(-12, -15), _kalem(_yuz, 4.2));
        c.drawLine(const Offset(32, -24), const Offset(12, -15), _kalem(_yuz, 4.2));
        c.drawPath(_q(-11, 17, 0, 8, 11, 17), _kalem(_yuz, 4));
      case 5:
        c.drawCircle(const Offset(-20, -4), 6.5, dolu);
        c.drawCircle(const Offset(20, -4), 6.5, dolu);
        c.drawLine(const Offset(-33, -25), const Offset(-11, -14), _kalem(_yuz, 5));
        c.drawLine(const Offset(33, -25), const Offset(11, -14), _kalem(_yuz, 5));
        c.drawOval(Rect.fromCenter(center: const Offset(0, 15), width: 22, height: 17), dolu);
        c.drawPath(_q(-6, 19.5, 0, 15, 6, 19.5), dil);
      case 6:
        c.drawPath(_q(-29, -6, -20, 1, -11, -6), _kalem(_yuz, 4));
        c.drawPath(_q(11, -6, 20, 1, 29, -6), _kalem(_yuz, 4));
        c.drawLine(const Offset(-30, -16), const Offset(-14, -22), _kalem(_yuz, 3.6));
        c.drawLine(const Offset(30, -16), const Offset(14, -22), _kalem(_yuz, 3.6));
        c.drawPath(_q(-10, 17, 0, 9, 10, 17), _kalem(_yuz, 4));
        final gozyasi = Paint()..color = const Color(0xFF7CC4F2);
        for (final x in [-24.0, 24.0]) {
          c.drawPath(Path()
            ..moveTo(x, 2)
            ..cubicTo(x, 2, x - 4, 8, x - 4, 11)
            ..arcToPoint(Offset(x + 4, 11), radius: const Radius.circular(4), clockwise: false)
            ..cubicTo(x + 4, 8, x, 2, x, 2), gozyasi);
        }
      default:
        c.drawCircle(const Offset(-19, -6), 5, dolu);
        c.drawCircle(const Offset(19, -6), 5, dolu);
        c.drawLine(const Offset(-8, 12), const Offset(8, 12), _kalem(_yuz, 3.6));
    }
  }

  @override
  bool shouldRepaint(_Boyaci e) => true;
}
