// Seçenek 1 · Tanıma: kamera (106:26) ve sonuç (106:58).
import 'dart:io';

import 'package:flutter/material.dart';

import 'ak_kit.dart';
import 'disease_screens.dart' show textH, feedbackCard, kFeedbackH;

class CameraView extends StatelessWidget {
  const CameraView({
    super.key,
    required this.preview,
    required this.mode,
    this.flashOn = false,
    this.busy = false,
    this.message,
    this.onMode,
    this.onBack,
    this.onFlash,
    this.onShutter,
    this.onGallery,
    this.onFlip,
    this.onSettings,
  });

  /// Kamera görüntüsü (ekranı kaplar).
  final Widget preview;

  /// 0 Bitki, 1 Hastalık
  final int mode;
  final bool flashOn, busy;

  /// Kamera açılamadıysa gösterilecek açıklama (izin yok vb.).
  final String? message;
  final ValueChanged<int>? onMode;
  final VoidCallback? onBack, onFlash, onShutter, onGallery, onFlip, onSettings;

  static const _gallery = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M17.5 4.5H6.5C4.84315 4.5 3.5 5.84315 3.5 7.5V16.5C3.5 18.1569 4.84315 19.5 6.5 19.5H17.5C19.1569 19.5 20.5 18.1569 20.5 16.5V7.5C20.5 5.84315 19.1569 4.5 17.5 4.5Z" stroke="white" stroke-width="1.6"/><circle cx="9" cy="10" r="1.8" fill="white"/><path d="M4 17L9.5 12.5L13 15.5L16 13L20 16.5" stroke="white" stroke-width="1.6" stroke-linejoin="round"/></svg>';
  static String _flash(bool on) => '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M11.9168 2.75L4.5835 11.9167H10.0835L9.16683 19.25L17.4168 9.16667H11.9168V2.75Z" ${on ? 'fill="#F6C445" ' : ''}stroke="${on ? '#F6C445' : 'white'}" stroke-width="1.55833" stroke-linejoin="round"/></svg>';
  static const _flip = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M3.6665 11C3.6665 6.96667 6.9665 3.66667 10.9998 3.66667C13.5665 3.66667 15.8582 5.04167 17.1415 7.05833M18.3332 11C18.3332 15.0333 15.0332 18.3333 10.9998 18.3333C8.43317 18.3333 6.1415 16.9583 4.85817 14.9417M17.4165 2.75V7.33333H12.8332M4.58317 19.25V14.6667H9.1665" stroke="white" stroke-width="1.55833" stroke-linecap="round" stroke-linejoin="round"/></svg>';

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final screenH = mq.size.height / (mq.size.width / kW);
    final dark = Colors.black.withValues(alpha: 0.35);
    return AkScreen(
      height: 844,
      scroll: false,
      color: const Color(0xFF0F1A15),
      lightStatus: true,
      bottom: Stack(clipBehavior: Clip.none, children: [
        P(0, 0, IgnorePointer(child: Container(width: kW, height: 250, decoration: BoxDecoration(gradient: vgrad([(0, Colors.black.withValues(alpha: 0)), (1, Colors.black.withValues(alpha: 0.7))]))))),
        if (message == null)
          P(0, 4, IgnorePointer(
            child: SizedBox(
              width: kW,
              child: Center(
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(16)),
                  child: Center(widthFactor: 1, child: t(mode == 0 ? 'Bitkiyi kadrajın ortasına al' : 'Lekeli yaprağı kadraja al', 13, w5, Colors.white)),
                ),
              ),
            ),
          )),
        P(48, 126, GestureDetector(
          onTap: onGallery,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5)),
            alignment: Alignment.center,
            child: svgS(_gallery),
          ),
        )),
        P(156, 111, GestureDetector(
          onTap: busy || message != null ? null : onShutter,
          child: Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4)),
            alignment: Alignment.center,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: busy ? 48 : 60,
              height: busy ? 48 : 60,
              decoration: BoxDecoration(color: message != null ? Colors.white54 : Colors.white, shape: BoxShape.circle),
            ),
          ),
        )),
        P(298, 128, circleBtn(_flip, onFlip, bg: Colors.black, opacity: 0.35)),
      ]),
      bottomHeight: 250,
      children: [
        P(0, 0, SizedBox(width: kW, height: screenH, child: ClipRect(child: preview))),
        P(0, 0, IgnorePointer(child: Container(width: kW, height: 150, decoration: BoxDecoration(gradient: vgrad([(0, Colors.black.withValues(alpha: 0.55)), (1, Colors.black.withValues(alpha: 0))]))))),
        if (message == null) P(40, screenH * 186 / 844, IgnorePointer(child: CustomPaint(size: const Size(310, 384), painter: _Corners()))),
        if (message == null)
          P(40, screenH * 330 / 844, IgnorePointer(child: Container(width: 310, height: 2, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(1))))),
        if (message != null)
          P(32, screenH * 0.36, SizedBox(
            width: 326,
            child: Column(children: [
              t('Kamera açılamadı', 22, w7, Colors.white, align: TextAlign.center),
              const SizedBox(height: 10),
              t(message!, 14, w4, Colors.white70, align: TextAlign.center, height: 21),
              const SizedBox(height: 22),
              if (onSettings != null) AkPill('Ayarları aç', width: 220, height: 48, fontSize: 15, onTap: onSettings),
            ]),
          )),
        P(16, 48, circleBtn(AkI.back(Colors.white), onBack, bg: Colors.black, opacity: 0.35)),
        P(95, 50, Container(
          width: 200,
          height: 40,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: dark, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            for (var i = 0; i < 2; i++)
              GestureDetector(
                onTap: () => onMode?.call(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 97,
                  height: 34,
                  decoration: BoxDecoration(color: mode == i ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(17)),
                  alignment: Alignment.center,
                  child: t(i == 0 ? 'Bitki' : 'Hastalık', 14, mode == i ? w6 : w5, mode == i ? AkC.ink : Colors.white),
                ),
              ),
          ]),
        )),
        P(330, 48, circleBtn(_flash(flashOn), onFlash, bg: Colors.black, opacity: 0.35)),
      ],
    );
  }
}

class RecognitionResultView extends StatelessWidget {
  const RecognitionResultView({
    super.key,
    required this.name,
    required this.latin,
    required this.confidence,
    required this.info,
    required this.about,
    required this.alternatives,
    this.photo,
    this.file,
    this.onBack,
    this.onAsk,
    this.onAdd,
    this.feedback,
    this.correction,
    this.onFeedbackYes,
    this.onFeedbackNo,
  });

  /// Tanıma geri bildirimi: null sorulmadı, true doğru, false yanlış.
  final bool? feedback;
  final String? correction;
  final VoidCallback? onFeedbackYes, onFeedbackNo;
  final String name, latin, about;
  final int confidence;

  /// Işık, Sulama, Toprak, Boy
  final List<(String, String)> info;

  /// (Türkçe ad, Latince ad, yüzde)
  final List<(String, String, int)> alternatives;
  final String? photo;
  final File? file;
  final VoidCallback? onBack, onAsk, onAdd;

  static const _infoBg = [Color(0xFFFFF4E2), Color(0xFFE8F9FC), Color(0xFFF3EFE6), Color(0xFFE6F6EE)];

  @override
  Widget build(BuildContext context) {
    final aboutH = about.isEmpty ? 0.0 : textH(about, 14, 22, 358);
    final altTitleY = 688 + aboutH + 22;
    final altY = altTitleY + 32;
    final fbY = altY + (alternatives.isEmpty ? 0 : alternatives.length * 58.0) + 10;
    final height = fbY + kFeedbackH + 116;
    return AkScreen(
      height: height,
      background: vgrad([(0, const Color(0xFFABF1DE)), (0.30 * 1250 / height, const Color(0xFFE9FAF2)), (0.33 * 1250 / height, Colors.white), (1, Colors.white)]),
      bottom: Container(
        decoration: BoxDecoration(gradient: vgrad([(0, Colors.white.withValues(alpha: 0)), (0.35, Colors.white), (1, Colors.white)])),
        child: Stack(children: [
          P(16, 24, AkPill("Çiko'ya sor", width: 140, primary: false, outlined: true, fontSize: 15, onTap: onAsk)),
          P(168, 24, AkPill('+ Bitkilerime ekle', width: 206, onTap: onAdd)),
        ]),
      ),
      bottomHeight: 96,
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(0, 52, SizedBox(width: 374, child: Align(alignment: Alignment.centerRight, child: badge('%$confidence eşleşme', fg: AkC.link, dot: AkC.green, shadow: [sh(0.10, 12, 4)])))),
        P(110, 372, IgnorePointer(
          child: Container(width: 170, height: 18, decoration: BoxDecoration(borderRadius: const BorderRadius.all(Radius.elliptical(85, 9)), boxShadow: [BoxShadow(color: const Color(0xFF1E5C3A).withValues(alpha: 0.18), blurRadius: 8)])),
        )),
        if (file != null)
          P(75, 104, ClipOval(child: SizedBox(width: 240, height: 240, child: Image.file(file!, fit: BoxFit.cover))))
        else
          P(65, 104, SizedBox(width: 260, height: 270, child: plantImg(photo))),
        P(16, 414, SizedBox(width: 358, child: t(name, 30, w7, AkC.ink, maxLines: 1))),
        P(16, 454, SizedBox(width: 358, child: t(latin, 15, w4, AkC.muted, italic: true, maxLines: 1))),
        for (var i = 0; i < info.length && i < 4; i++)
          P(16 + (i % 2) * 187.0, 490 + (i ~/ 2) * 76.0, Container(
            width: 171,
            height: 66,
            decoration: BoxDecoration(color: _infoBg[i], borderRadius: BorderRadius.circular(18)),
            child: Stack(children: [
              P(14, 12, t(info[i].$1, 11, w5, AkC.body)),
              P(14, 32, SizedBox(width: 150, child: t(info[i].$2, 15, w6, AkC.ink, maxLines: 1))),
            ]),
          )),
        if (about.isNotEmpty) ...[
          P(16, 660, t('Genel bilgi', 16, w6, AkC.ink)),
          P(16, 688, SizedBox(width: 358, child: t(about, 14, w4, AkC.body2, height: 22))),
        ],
        if (alternatives.isNotEmpty) P(16, altTitleY, t('Diğer olasılıklar', 16, w6, AkC.ink)),
        for (var i = 0; i < alternatives.length; i++)
          P(16, altY + i * 58.0, Container(
            width: 358,
            height: 52,
            decoration: BoxDecoration(color: const Color(0xFFF4F8F5), borderRadius: BorderRadius.circular(16)),
            child: Stack(children: [
              P(16, 9, SizedBox(width: 280, child: t(alternatives[i].$1, 14, w6, AkC.ink, maxLines: 1))),
              P(16, 28, SizedBox(width: 280, child: t(alternatives[i].$2, 11, w4, AkC.muted, italic: true, maxLines: 1))),
              P(0, 17, SizedBox(width: 342, child: t('%${alternatives[i].$3}', 13, w6, AkC.body, align: TextAlign.right))),
            ]),
          )),
        P(16, fbY, feedbackCard(answer: feedback, correction: correction, onYes: onFeedbackYes, onNo: onFeedbackNo, question: 'Bitkiyi doğru tanıdık mı?')),
      ],
    );
  }
}

/// Kadrajın dört köşesi.
class _Corners extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const l = 34.0, r = 12.0;
    final w = size.width, h = size.height;
    for (final (sx, sy, x, y) in [(1.0, 1.0, 0.0, 0.0), (-1.0, 1.0, w, 0.0), (1.0, -1.0, 0.0, h), (-1.0, -1.0, w, h)]) {
      final path = Path()
        ..moveTo(x, y + sy * l)
        ..lineTo(x, y + sy * r)
        ..quadraticBezierTo(x, y, x + sx * r, y)
        ..lineTo(x + sx * l, y);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kamera izni yok (Figma'da ayrı çizimi yok; durum ekranlarının diliyle).
class CameraPermissionView extends StatelessWidget {
  const CameraPermissionView({super.key, this.onBack, this.onSettings, this.onGallery});
  final VoidCallback? onBack, onSettings, onGallery;

  static const _cam = '<svg width="30" height="30" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4 8C4 6.9 4.9 6 6 6H8L9.5 4H14.5L16 6H18C19.1 6 20 6.9 20 8V17C20 18.1 19.1 19 18 19H6C4.9 19 4 18.1 4 17V8Z" stroke="#87938D" stroke-width="1.6"/><circle cx="12" cy="12.5" r="3.5" stroke="#87938D" stroke-width="1.6"/><path d="M4 3L20 21" stroke="#C2410C" stroke-width="1.8" stroke-linecap="round"/></svg>';

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, AkC.mintTop), (0.5, Colors.white), (1, Colors.white)]),
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(115, 150, ill('filiz_duz', w: 160, h: 176)),
        P(290, 150, Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [sh(0.10, 14, 5)]),
          alignment: Alignment.center,
          child: svgS(_cam),
        )),
        P(0, 352, SizedBox(width: kW, child: t('Kamerana erişemiyorum', 26, w7, AkC.ink, align: TextAlign.center))),
        P(36, 394, SizedBox(width: 318, child: t('Fotoğraf çekebilmem için kamera izni gerekli. Ayarlardan izin verebilir ya da galeriden fotoğraf seçebilirsin.', 15, w4, AkC.body, align: TextAlign.center, height: 22))),
        P(16, 600, AkPill('Ayarları aç', width: 358, onTap: onSettings)),
        P(16, 668, AkPill('Galeriden seç', width: 358, primary: false, outlined: true, onTap: onGallery)),
      ],
    );
  }
}
