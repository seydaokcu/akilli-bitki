// Tasarım5 · Leafy yüzü: giriş/kayıt formlarına tepki veren ortak parçalar.
// E-posta/ad yazılırken gözleriyle yazıyı izler, şifre alanında elleriyle gözlerini kapatır,
// şifre gösterilince bir eli aralanır; hatada başını sallar, işlem sürerken sevinir. Göz kırpma yok.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

const double kLeafyW = 390, kLeafyH = 844;
const kLeafyNavy = Color(0xFF0F1438), kLeafyLime = Color(0xFFB6E61F), kLeafyCream = Color(0xFFFFF8E6);
const kLeafyFont = 'PlusJakartaSans';

/// Leafy'nin forma verdiği anlık tepki (ebeveyn ekran belirler).
enum LeafyTepki { normal, uzgun, mutlu }

/// Yaylı değer: hedefe yay fiziğiyle gider (eller hafifçe sekerek yerine oturur).
class _Yay {
  _Yay(this.k, this.d);
  final double k, d;
  double v = 0, hiz = 0, hedef = 0;
  bool adim(double dt) {
    hiz += (k * (hedef - v) - d * hiz) * dt;
    v += hiz * dt;
    final dur = (hedef - v).abs() < 0.001 && hiz.abs() < 0.001;
    if (dur) {
      v = hedef;
      hiz = 0;
    }
    return !dur;
  }
}

/// Leafy yüzünün hareketlerini yöneten karışım. Ekran durumu [yuzTepki] ile hedef verir, [leafyYuz] çizer.
mixin LeafyYuzMixin<T extends StatefulWidget> on TickerProviderStateMixin<T> {
  late final Ticker _yTicker = createTicker(_yTick);
  late final AnimationController _sars = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
  Duration _son = Duration.zero;
  final _px = _Yay(380, 38), _py = _Yay(380, 38), _kas = _Yay(260, 26), _egL = _Yay(260, 26), _egR = _Yay(260, 26);
  final _elL = _Yay(170, 17), _elR = _Yay(170, 17), _aralik = _Yay(200, 20), _mutlu = _Yay(220, 24), _agiz = _Yay(220, 24);
  late final List<_Yay> _hepsi = [_px, _py, _kas, _egL, _egR, _elL, _elR, _aralik, _mutlu, _agiz];

  /// Metnin imlece kadar olan kısmının alan genişliğine oranı (0..1): göz bebeği buna bakar.
  double imlecOrani(TextEditingController c, {double genislik = 230}) {
    final t = c.text;
    final sel = c.selection;
    final pos = sel.isValid ? sel.extentOffset.clamp(0, t.length) : t.length;
    final tp = TextPainter(text: TextSpan(text: t.substring(0, pos), style: const TextStyle(fontFamily: kLeafyFont, fontSize: 15, fontWeight: FontWeight.w600)), textDirection: TextDirection.ltr)..layout();
    return (tp.width / genislik).clamp(0.0, 1.0);
  }

  /// Tepki hedefleri. [izlenen] odaktaki metin alanı (ad/e-posta), [sifre] şifre alanı odakta mı.
  void yuzTepki({bool mutlu = false, bool uzgun = false, bool sifre = false, bool sifreAcik = false, TextEditingController? izlenen}) {
    double px = 0, py = 0, kas = 0, egL = 0, egR = 0, elL = 0, elR = 0, aralik = 0, mt = 0, agiz = 0;
    if (mutlu) {
      mt = 1; agiz = 1; kas = -12;
    } else if (uzgun) {
      kas = 2; egL = 14; egR = -14; py = 4;
    } else if (sifre) {
      elL = 1; elR = 1; kas = -6;
      if (sifreAcik) { aralik = 1; px = -13; py = -22; }
    } else if (izlenen != null) {
      px = -18 + imlecOrani(izlenen) * 36; py = -22;
      final h = (izlenen.text.length / 14).clamp(0.0, 1.0);
      kas = -4 - h * 8; agiz = h > .2 ? 1 : 0;
    }
    final hedef = [px, py, kas, egL, egR, elL, elR, aralik, mt, agiz];
    for (var i = 0; i < _hepsi.length; i++) {
      _hepsi[i].hedef = hedef[i];
    }
    if (!_yTicker.isActive) {
      _son = Duration.zero;
      _yTicker.start();
    }
  }

  /// Başını iki yana sallar (hatalı giriş).
  void yuzSalla() => _sars.forward(from: 0);

  void _yTick(Duration t) {
    final dt = _son == Duration.zero ? 1 / 60 : ((t - _son).inMicroseconds / 1e6).clamp(0.0, 1 / 30);
    _son = t;
    var hareket = false;
    for (final y in _hepsi) {
      hareket = y.adim(dt) | hareket;
    }
    setState(() {});
    if (!hareket) _yTicker.stop();
  }

  void yuzKapat() {
    _yTicker.dispose();
    _sars.dispose();
  }

  /// Yüz katmanı (390×844 tuvalinde tam boy). [kubbe]: alttan bakan limon gövde çizilsin mi;
  /// [dy]: yüzün giriş ekranındaki yerine göre dikey kayması; [kirpAlt]: eller bu çizginin altında gizli kalır.
  Widget leafyYuz({bool kubbe = true, double dy = 0, double? kirpAlt}) {
    return Positioned.fill(child: IgnorePointer(child: AnimatedBuilder(
      animation: _sars,
      builder: (context, _) => CustomPaint(painter: _LeafyPainter(
        px: _px.v, py: _py.v, kas: _kas.v, egL: _egL.v, egR: _egR.v, elL: _elL.v, elR: _elR.v,
        aralik: _aralik.v, mutlu: _mutlu.v, agiz: _agiz.v, sars: _sarsinti(_sars.value), kubbe: kubbe, dy: dy, kirpAlt: kirpAlt)),
    )));
  }

  static double _sarsinti(double t) {
    if (t <= 0 || t >= 1) return 0;
    const k = [0.0, -14.0, 12.0, -8.0, 0.0];
    final f = t * 4, i = f.floor().clamp(0, 3);
    return k[i] + (k[i + 1] - k[i]) * (f - i);
  }
}

/// Leafy'nin kubbesi, yüzü ve elleri (390×844 tasarım koordinatları; yüz giriş ekranındaki yerinde).
class _LeafyPainter extends CustomPainter {
  _LeafyPainter({required this.px, required this.py, required this.kas, required this.egL, required this.egR, required this.elL, required this.elR, required this.aralik, required this.mutlu, required this.agiz, required this.sars, required this.kubbe, required this.dy, this.kirpAlt});
  final double px, py, kas, egL, egR, elL, elR, aralik, mutlu, agiz, sars, dy;
  final bool kubbe;
  final double? kirpAlt;

  static final _govde = Paint()..color = kLeafyLime;
  static final _filiz = Paint()..color = const Color(0xFFE4F8A6);
  static final _beyaz = Paint()..color = Colors.white;
  static final _lac = Paint()..color = kLeafyNavy;
  static final _burun = Paint()..color = const Color(0xFF3B4A12);
  static final _el = Paint()..color = const Color(0xFFA5D615);
  static final _cizgi = Paint()..color = const Color(0xFF86B10F)..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round;
  static Paint _kalem(double w, [double o = 1]) => Paint()..color = kLeafyNavy.withValues(alpha: o)..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / kLeafyW, size.height / kLeafyH);
    if (kirpAlt != null) c.clipRect(Rect.fromLTRB(0, 0, kLeafyW, kirpAlt!));
    c.translate(0, dy);
    if (kubbe) c.drawRRect(RRect.fromLTRBAndCorners(-20, 600, 410, 900, topLeft: const Radius.circular(200), topRight: const Radius.circular(200)), _govde);
    for (final (x, y, rx, ry, a) in [(185.0, 586.0, 9.0, 15.0, -28.0), (203.0, 584.0, 9.0, 13.0, 32.0)]) {
      c.save();
      c.translate(x, y);
      c.rotate(a * math.pi / 180);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2), _filiz);
      c.restore();
    }
    c.save();
    c.translate(sars, 0);
    for (final (path, cx, eg) in [(_yay(79, 624, 111, 602, 145, 618), 112.0, egL), (_yay(245, 618, 279, 602, 311, 624), 278.0, egR)]) {
      c.save();
      c.translate(cx, 612 + kas);
      c.rotate(eg * math.pi / 180);
      c.translate(-cx, -612);
      c.drawPath(path, _kalem(10));
      c.restore();
    }
    // gözler (mutluyken ^ ^ çizgisine dönüşür)
    final acik = 1 - mutlu.clamp(0.0, 1.0);
    for (final (cx, bx) in [(114.0, 132.0), (276.0, 258.0)]) {
      if (acik > 0.01) {
        c.saveLayer(Rect.fromCircle(center: Offset(cx, 698), radius: 64), Paint()..color = Colors.white.withValues(alpha: acik));
        c.drawCircle(Offset(cx, 698), 62, _beyaz);
        c.clipPath(Path()..addOval(Rect.fromCircle(center: Offset(cx, 698), radius: 62)));
        // göz bebeği gözün içinde kalsın (merkezden en fazla 24 birim)
        var d = Offset(bx - cx + px, 6 + py);
        if (d.distance > 24) d = d / d.distance * 24;
        final o = Offset(cx, 698) + d;
        c.drawCircle(o, 36, _lac);
        c.drawCircle(o + const Offset(13, -16), 9.5, _beyaz);
        c.drawCircle(o + const Offset(-10, 17), 4, Paint()..color = Colors.white.withValues(alpha: .85));
        c.restore();
      }
      if (mutlu > 0.01) c.drawPath(Path()..moveTo(cx - 34, 706)..quadraticBezierTo(cx, 668, cx + 34, 706), _kalem(9, mutlu.clamp(0.0, 1.0)));
    }
    c.drawCircle(const Offset(185, 758), 4.5, _burun);
    c.drawCircle(const Offset(205, 758), 4.5, _burun);
    if (agiz > 0.01) c.drawPath(Path()..moveTo(180, 784)..quadraticBezierTo(195, 796, 210, 784), _kalem(5, agiz.clamp(0.0, 1.0)));
    c.restore();
    // eller: aşağıdan çıkar; şifre gösterilince sağ el aralanır
    _elCiz(c, 114, false, 300 * (1 - elL), 0);
    _elCiz(c, 276, true, 300 * (1 - elR), aralik);
    c.restore();
  }

  Path _yay(double x0, double y0, double cx, double cy, double x1, double y1) => Path()..moveTo(x0, y0)..quadraticBezierTo(cx, cy, x1, y1);

  void _elCiz(Canvas c, double cx, bool ayna, double kayma, double ar) {
    if (kayma >= 299) return;
    c.save();
    c.translate(26 * ar, kayma + 78 * ar);
    c.translate(cx, 760);
    c.rotate(16 * ar * math.pi / 180);
    c.translate(-cx, -760);
    c.translate(cx, 712);
    c.drawRRect(RRect.fromLTRBR(-44, 40, 44, 300, const Radius.circular(44)), _el);
    c.drawRRect(RRect.fromLTRBR(-60, -44, 60, 84, const Radius.circular(48)), _el);
    final p = ayna ? const [(-34.0, -46.0, 21.0), (2.0, -56.0, 22.0), (38.0, -44.0, 21.0)] : const [(-38.0, -44.0, 21.0), (-2.0, -56.0, 22.0), (34.0, -46.0, 21.0)];
    for (final (x, y, r) in p) {
      c.drawCircle(Offset(x, y), r, _el);
    }
    for (final (x, y) in ayna ? const [(-16.0, -34.0), (20.0, -30.0)] : const [(-20.0, -30.0), (16.0, -34.0)]) {
      c.drawLine(Offset(x, y), Offset(x, y + 22), _cizgi);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_LeafyPainter o) => true;
}

/// Leafy formlarının metin alanı (giriş: krem + limon çerçeve, kayıt: açık limon dolgu).
class LeafyAlan extends StatefulWidget {
  const LeafyAlan({
    super.key,
    required this.controller,
    required this.focus,
    required this.ipucu,
    this.gizli = false,
    this.onGoz,
    this.klavye,
    this.sonraki,
    this.gonder,
    this.limon = false,
    this.buyukHarf = TextCapitalization.none,
  });
  final TextEditingController controller;
  final FocusNode focus;
  final String ipucu;
  final bool gizli, limon;
  final VoidCallback? onGoz, sonraki, gonder;
  final TextInputType? klavye;
  final TextCapitalization buyukHarf;
  @override
  State<LeafyAlan> createState() => _LeafyAlanState();
}

class _LeafyAlanState extends State<LeafyAlan> {
  @override
  void initState() {
    super.initState();
    widget.focus.addListener(_yenile);
  }

  @override
  void dispose() {
    widget.focus.removeListener(_yenile);
    super.dispose();
  }

  void _yenile() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final odak = widget.focus.hasFocus;
    final limon = widget.limon;
    final ipucuRenk = limon ? const Color(0xFF8DB810) : const Color(0xFFA39E8C);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(left: 20, right: widget.onGoz != null ? 4 : 16),
      decoration: BoxDecoration(
        color: limon ? const Color(0xFFC9F03F) : const Color(0xFFFFFDF5),
        borderRadius: BorderRadius.circular(16),
        border: limon
            ? Border.all(color: odak ? kLeafyNavy.withValues(alpha: .55) : const Color(0x00000000), width: 1.8)
            : Border.all(color: odak ? const Color(0xFF9ECC12) : const Color(0xFFC9EC5A), width: 1.8),
        boxShadow: odak && !limon ? const [BoxShadow(color: Color(0x40B6E61F), spreadRadius: 4)] : null,
      ),
      child: Row(children: [
        Expanded(child: TextField(
          controller: widget.controller,
          focusNode: widget.focus,
          obscureText: widget.gizli,
          keyboardType: widget.klavye,
          textCapitalization: widget.buyukHarf,
          autocorrect: false,
          enableSuggestions: !widget.gizli && widget.klavye == null,
          textInputAction: widget.gonder != null ? TextInputAction.done : TextInputAction.next,
          onSubmitted: (_) => (widget.gonder ?? widget.sonraki)?.call(),
          cursorColor: kLeafyNavy,
          style: const TextStyle(fontFamily: kLeafyFont, fontSize: 15, fontWeight: FontWeight.w600, color: kLeafyNavy),
          decoration: InputDecoration(
            isCollapsed: true,
            filled: false,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            hintText: widget.ipucu,
            hintStyle: TextStyle(fontFamily: kLeafyFont, fontSize: 15, fontWeight: FontWeight.w600, color: ipucuRenk),
          ),
        )),
        if (widget.onGoz != null)
          IconButton(
            onPressed: widget.onGoz,
            tooltip: widget.gizli ? 'Şifreyi göster' : 'Şifreyi gizle',
            icon: Icon(widget.gizli ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 21, color: limon ? const Color(0xFF7FA80E) : const Color(0xFFA39E8C)),
          ),
      ]),
    );
  }
}

/// Leafy formlarının düğmesi.
class LeafyDugme extends StatelessWidget {
  const LeafyDugme({super.key, required this.yazi, required this.dolgu, required this.yaziRenk, this.cerceve, this.ikon, this.onTap, this.yukleniyor = false});
  final String yazi;
  final Color? dolgu, cerceve;
  final Color yaziRenk;
  final Widget? ikon;
  final bool yukleniyor;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(16);
    return Material(
      color: dolgu ?? Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: r, side: cerceve == null ? BorderSide.none : BorderSide(color: cerceve!, width: 2)),
      child: InkWell(
        onTap: onTap,
        borderRadius: r,
        child: Center(child: yukleniyor
            ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: yaziRenk))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (ikon != null) ...[ikon!, const SizedBox(width: 10)],
                Flexible(child: Text(yazi, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: kLeafyFont, fontSize: 16, fontWeight: FontWeight.w700, color: yaziRenk))),
              ])),
      ),
    );
  }
}

/// Metin bağlantısı (dokunulabilir yazı).
class LeafyBag extends StatelessWidget {
  const LeafyBag({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(10), child: Padding(padding: const EdgeInsets.all(8), child: child)));
}

/// Tasarım tuvalini (390×844) ekran genişliğine ölçekler. Kısa ekranda alta yaslanır;
/// klavye açıkken [gorunsun] çizgisi (tasarım birimi) klavyenin üstünde kalacak kadar yukarı kayar,
/// ama [ustSinir] çizgisi ekranın üstünden çıkmaz.
class LeafyTuval extends StatelessWidget {
  const LeafyTuval({super.key, required this.child, required this.gorunsun, required this.ustSinir, this.arkaPlan = kLeafyCream});
  final Widget child;
  final double gorunsun, ustSinir;
  final Color arkaPlan;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: arkaPlan,
      resizeToAvoidBottomInset: false,
      body: LayoutBuilder(builder: (context, c) {
        final s = c.maxWidth / kLeafyW;
        final canvasH = kLeafyH * s;
        var top = math.min(0.0, c.maxHeight - canvasH);
        final kb = mq.viewInsets.bottom;
        if (kb > 0) {
          final gerek = top + gorunsun * s - (c.maxHeight - kb) + 8;
          final sinir = top + ustSinir * s - mq.padding.top - 8;
          top -= gerek.clamp(0.0, math.max(0.0, sinir));
        }
        return Stack(children: [
          Positioned(left: 0, top: top, width: c.maxWidth, height: canvasH,
              child: FittedBox(fit: BoxFit.fill, child: SizedBox(width: kLeafyW, height: kLeafyH, child: child))),
        ]);
      }),
    );
  }
}