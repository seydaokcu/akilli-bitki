// Tasarım5 · 03 Tarama (Figma 275:561): tam ekran kamera, konuşma balonlu Leafy, tarama çerçevesi,
// Bitki Tanıma / Hastalık Tespiti modları, galeri, deklanşör, kamera çevirme ve ipucu kartı.
// Üst öğeler tasarımın üstüne, alt öğeler ekranın altına göre yerleşir (tasarım 390 × 957).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_yuz.dart' show kLeafyFont, kLeafyNavy;
import '../genis_fit.dart';

TextStyle _ts(double size, FontWeight w, Color c, {double? h}) => TextStyle(fontFamily: kLeafyFont, fontSize: size, fontWeight: w, color: c, height: h);

/// Tarama modu: 0 bitki tanıma, 1 hastalık tespiti.
class TaramaView extends StatelessWidget {
  const TaramaView({
    super.key,
    required this.preview,
    required this.mode,
    this.flashOn = false,
    this.busy = false,
    this.message,
    this.galeri,
    this.onMode,
    this.onBack,
    this.onFlash,
    this.onShutter,
    this.onGallery,
    this.onFlip,
    this.onSettings,
  });

  final Widget preview;
  final int mode;
  final bool flashOn, busy;

  /// Kamera açılamadıysa açıklama (izin yok vb.).
  final String? message;

  /// Galeri düğmesinde gösterilecek son fotoğraf (yoksa simge).
  final ImageProvider? galeri;
  final ValueChanged<int>? onMode;
  final VoidCallback? onBack, onFlash, onShutter, onGallery, onFlip, onSettings;

  static const _tasarimH = 957.0;

  // Mod başına balon ve ipucu metni: (kalın kısım öncesi, kalın, sonrası) + ipucu
  static const _balon = {
    1: ('', 'Yaprağı net', ' bir şekilde görüntüle, ben analiz edeceğim! 🔍'),
    0: ('', 'Bitkinin tamamını', ' kadraja al, türünü hemen bulayım! 🌿'),
  };
  static const _ipucu = {
    1: 'En iyi sonuç için yaprağı iyi ışıkta ve net şekilde çek.',
    0: 'Bitkiyi düz bir zeminde, gölgesiz ve bütün hâlde çek.',
  };

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(builder: (context, c) {
          final s = c.maxWidth / 390;
          final h = c.maxHeight / s; // ekran yüksekliği, tasarım biriminde
          final alt = h - _tasarimH; // alt öğeler için kaydırma
          final navPad = mq.padding.bottom / s;
          return Stack(children: [
            Positioned.fill(child: preview),
            // okunabilirlik için üst ve alt hafif karartma
            const Positioned(left: 0, right: 0, top: 0, height: 170, child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66000000), Color(0x00000000)]))))),
            Positioned(left: 0, right: 0, bottom: 0, height: 340 * s, child: const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0x8C000000), Color(0x00000000)]))))),
            Positioned(left: 0, top: 0, width: 390 * s, height: c.maxHeight, child: GenisFit(
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              child: SizedBox(width: 390, height: h, child: _katman(h, alt - navPad * 0.6)),
            )),
          ]);
        }),
      ),
    );
  }

  Widget _katman(double h, double alt) {
    final b = _balon[mode] ?? _balon[1]!;
    final cerceveAlt = 583 + alt;
    return Stack(clipBehavior: Clip.none, children: [
      // geri ve flaş
      Positioned(left: 13, top: 52, child: _dugme(onBack, SvgPicture.string(_geri, width: 26, height: 26), size: 50, etiket: 'Geri')),
      Positioned(left: 321, top: 58, child: _dugme(onFlash, Container(
        width: 45,
        height: 46,
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .28), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: .14))),
        alignment: Alignment.center,
        child: SvgPicture.string(_flas(flashOn), width: 22, height: 22),
      ), radius: 14, etiket: flashOn ? 'Flaşı kapat' : 'Flaşı aç')),
      // Leafy ve konuşma balonu
      Positioned(left: 0, top: 94, width: 160, child: IgnorePointer(child: Image.asset('assets/ana/tarama_leafy.webp', fit: BoxFit.fitWidth))),
      Positioned(left: 110, top: 87, child: IgnorePointer(child: CustomPaint(
        painter: _BalonPainter(),
        child: Container(
          width: 207,
          padding: const EdgeInsets.fromLTRB(32, 14, 10, 14),
          constraints: const BoxConstraints(minHeight: 103),
          alignment: Alignment.centerLeft,
          child: Text.rich(TextSpan(children: [
            TextSpan(text: b.$1),
            TextSpan(text: b.$2, style: const TextStyle(fontWeight: FontWeight.w800)),
            TextSpan(text: b.$3),
          ]), style: _ts(13.8, FontWeight.w500, kLeafyNavy, h: 21 / 13.8)),
        ),
      ))),
      // tarama çerçevesi (köşeler)
      Positioned(left: 24, top: 215, width: 342, height: cerceveAlt - 215, child: IgnorePointer(child: CustomPaint(painter: _CercevePainter()))),
      // modlar: eşit genişlikte iki seçenek, her birinde kendi ikonu
      Positioned(left: 12, top: 613 + alt, child: _mod(0, 'Bitki Tanıma', 178, _tanimaSvg)),
      Positioned(left: 200, top: 613 + alt, child: _mod(1, 'Hastalık Tespiti', 178, _hastalikSvg)),
      // galeri, deklanşör, çevir
      Positioned(left: 33, top: 702 + alt, child: _dugme(onGallery, Container(
        width: 67,
        height: 67,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .28),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: .5), width: 1.5),
          image: galeri == null ? null : DecorationImage(image: galeri!, fit: BoxFit.cover),
        ),
        alignment: Alignment.center,
        child: galeri == null ? SvgPicture.string(_galeriSvg, width: 26, height: 26) : null,
      ), radius: 14, etiket: 'Galeriden seç')),
      Positioned(left: 142, top: 687 + alt, child: _dugme(busy ? null : onShutter, Container(
        width: 98,
        height: 98,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4.5), color: Colors.black.withValues(alpha: .18)),
        alignment: Alignment.center,
        child: Container(
          width: 76,
          height: 76,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: busy ? const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: kLeafyNavy)) : null,
        ),
      ), radius: 49, etiket: 'Fotoğraf çek')),
      Positioned(left: 287, top: 702 + alt, child: _dugme(onFlip, Container(
        width: 67,
        height: 67,
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .28), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: .14))),
        alignment: Alignment.center,
        child: SvgPicture.string(_cevir, width: 30, height: 30),
      ), radius: 16, etiket: 'Kamerayı çevir')),
      // ipucu
      Positioned(left: 22, top: 836 + alt, width: 344, child: Container(
        constraints: const BoxConstraints(minHeight: 78),
        padding: const EdgeInsets.fromLTRB(20, 14, 18, 14),
        decoration: BoxDecoration(color: const Color(0xFFFFF6E2).withValues(alpha: .96), borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))]),
        child: Row(children: [
          const Text('💡', style: TextStyle(fontSize: 26)),
          const SizedBox(width: 18),
          Expanded(child: Text(_ipucu[mode] ?? _ipucu[1]!, style: _ts(14.5, FontWeight.w500, const Color(0xFF2E3550), h: 22 / 14.5))),
        ]),
      )),
      if (message != null)
        Positioned(left: 24, right: 24, top: 330, child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: const Color(0xFFFFF6E2), borderRadius: BorderRadius.circular(20)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message!, textAlign: TextAlign.center, style: _ts(14.5, FontWeight.w500, kLeafyNavy, h: 1.45)),
            if (onSettings != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onSettings, child: Text('Ayarları aç', style: _ts(15, FontWeight.w700, const Color(0xFF3E7A2E)))),
            ],
          ]),
        )),
    ]);
  }

  Widget _mod(int m, String ad, double w, String Function(String renk) ikon) {
    final on = mode == m;
    final renk = on ? kLeafyNavy : Colors.white;
    return _dugme(onMode == null ? null : () => onMode!(m), AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: w,
      height: 45,
      decoration: BoxDecoration(
        color: on ? Colors.white : Colors.black.withValues(alpha: .28),
        borderRadius: BorderRadius.circular(23),
        border: on ? null : Border.all(color: Colors.white.withValues(alpha: .14)),
        boxShadow: on ? const [BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3))] : null,
      ),
      alignment: Alignment.center,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SvgPicture.string(ikon(on ? '#15203A' : 'white'), width: 20, height: 20),
        const SizedBox(width: 7),
        Text(ad, maxLines: 1, style: _ts(15.5, on ? FontWeight.w800 : FontWeight.w600, renk)),
      ]),
    ), radius: 23, etiket: ad, secili: on);
  }

  static Widget _dugme(VoidCallback? onTap, Widget child, {double radius = 12, double? size, String? etiket, bool? secili}) {
    Widget w = Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(radius), child: size == null ? child : SizedBox(width: size, height: size, child: Center(child: child))));
    if (etiket != null) w = Semantics(button: true, selected: secili, label: etiket, child: w);
    return w;
  }
}

/// Krem konuşma balonu; sol kenardan Leafy'ye uzanan kuyruk.
class _BalonPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    const kx = 14.0; // gövdenin başladığı x
    final r = RRect.fromLTRBR(kx, 0, s.width, s.height, const Radius.circular(18));
    final kuyruk = Path()
      ..moveTo(kx + 2, s.height * .42)
      ..quadraticBezierTo(kx - 6, s.height * .52, 0, s.height * .52)
      ..quadraticBezierTo(kx - 2, s.height * .62, kx + 2, s.height * .66)
      ..close();
    final p = Path()..addRRect(r)..addPath(kuyruk, Offset.zero);
    c.drawShadow(p, Colors.black, 6, false);
    c.drawPath(p, Paint()..color = const Color(0xFFFFF8E7));
  }

  @override
  bool shouldRepaint(_BalonPainter o) => false;
}

/// Tarama çerçevesinin dört köşesi.
class _CercevePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 4.5..strokeCap = StrokeCap.round;
    const l = 50.0, r = 22.0, i = 3.0;
    void kose(double x, double y, double dx, double dy) {
      final path = Path()
        ..moveTo(x, y + dy * l)
        ..lineTo(x, y + dy * r)
        ..quadraticBezierTo(x, y, x + dx * r, y)
        ..lineTo(x + dx * l, y);
      c.drawPath(path, p);
    }

    kose(i, i, 1, 1);
    kose(s.width - i, i, -1, 1);
    kose(s.width - i, s.height - i, -1, -1);
    kose(i, s.height - i, 1, -1);
  }

  @override
  bool shouldRepaint(_CercevePainter o) => false;
}

// Bitki Tanıma: iki yapraklı filiz. Hastalık Tespiti: içinde artı olan büyüteç.
String _tanimaSvg(String c) => '<svg width="20" height="20" viewBox="0 0 20 20" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M10 17.5V10.5M10 11c0-3-2-4.8-5.5-4.8 0 3 2 4.8 5.5 4.8ZM10 9.5c0-3.4 2.2-5.6 6-5.6 0 3.4-2.2 5.6-6 5.6Z" stroke="$c" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>';
String _hastalikSvg(String c) => '<svg width="20" height="20" viewBox="0 0 20 20" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="8.8" cy="8.8" r="5.6" stroke="$c" stroke-width="1.8"/><path d="M13 13l4 4M8.8 6.4v4.8M6.4 8.8h4.8" stroke="$c" stroke-width="1.8" stroke-linecap="round"/></svg>';
const _geri = '<svg width="26" height="26" viewBox="0 0 26 26" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M22 13H4M11 5L3.5 13L11 21" stroke="white" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/></svg>';
String _flas(bool on) => '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M12.5 2L4.5 12.2H10.4L9.4 20L17.5 9.6H11.6L12.5 2Z" fill="${on ? '#F6C445' : 'white'}"/></svg>';
const _cevir = '<svg width="30" height="30" viewBox="0 0 30 30" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M23.5 11.5A9 9 0 0 0 7.2 9.2M6.5 18.5a9 9 0 0 0 16.3 2.3" stroke="white" stroke-width="2.3" stroke-linecap="round"/><path d="M6.2 5.2V9.8H10.8M23.8 24.8V20.2H19.2" stroke="white" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const _galeriSvg = '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M17.5 4.5H6.5C4.84315 4.5 3.5 5.84315 3.5 7.5V16.5C3.5 18.1569 4.84315 19.5 6.5 19.5H17.5C19.1569 19.5 20.5 18.1569 20.5 16.5V7.5C20.5 5.84315 19.1569 4.5 17.5 4.5Z" stroke="white" stroke-width="1.6"/><circle cx="9" cy="10" r="1.8" fill="white"/><path d="M4 17L9.5 12.5L13 15.5L16 13L20 16.5" stroke="white" stroke-width="1.6" stroke-linejoin="round"/></svg>';