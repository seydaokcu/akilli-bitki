// Seçenek 1 · Hastalık akışı: başlangıç (107:26), bölge seçimi (107:121), analiz,
// sonuç (103:26), düşük güven (110:338), sunucu hatası (110:295).
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ak_kit.dart';

const _peach = Color(0xFFFBE3D3);

/// Sabit genişlikte metnin yüksekliği (değişken uzunluklu açıklamaları yerleştirmek için).
double textH(String s, double size, double lh, double width, {FontWeight w = w4}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: size, fontWeight: w, height: lh / size, letterSpacing: 0)),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  return tp.height;
}

/// "Bu teşhis doğru mu?" kartı. [answer]: null sorulmadı, true doğru, false yanlış.
const double kFeedbackH = 112;

Widget feedbackCard({required bool? answer, String? correction, VoidCallback? onYes, VoidCallback? onNo, String question = 'Bu teşhis doğru mu?'}) {
  if (answer != null) {
    return Container(
      width: 358,
      height: kFeedbackH,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFE6F6EE), borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        Container(width: 34, height: 34, decoration: const BoxDecoration(color: AkC.green, shape: BoxShape.circle), alignment: Alignment.center, child: svgS(AkI.check)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            t('Teşekkürler, kaydedildi', 15, w7, const Color(0xFF2F7A58)),
            const SizedBox(height: 4),
            t(answer ? 'Doğru sonuçlar modelin güvenini ölçmemize yardım eder.' : 'Düzeltme: ${correction ?? 'bilinmiyor'}. Bu veri modelin yeniden eğitiminde kullanılacak.', 12, w4, AkC.body2, height: 17, maxLines: 3),
          ]),
        ),
      ]),
    );
  }
  return Container(
    width: 358,
    height: kFeedbackH,
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AkC.line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      t(question, 15, w6, AkC.ink),
      const SizedBox(height: 2),
      t('Cevabın modeli geliştirmek için kaydedilir.', 12, w4, AkC.muted),
      const Spacer(),
      Row(children: [
        _fbBtn('Evet, doğru', const Color(0xFFE6F6EE), const Color(0xFF2F7A58), onYes),
        const SizedBox(width: 8),
        _fbBtn('Hayır, yanlış', const Color(0xFFFDEBDD), AkC.red, onNo),
      ]),
    ]),
  );
}

Widget _fbBtn(String label, Color bg, Color fg, VoidCallback? onTap) => Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), child: t(label, 13, w6, fg)),
      ),
    );

Widget _photo(File? file, String? asset, {BoxFit fit = BoxFit.cover}) =>
    file != null ? Image.file(file, fit: fit) : Image.asset('assets/images/${asset ?? 'aloe_lekeli'}.png', fit: fit);

// ─────────────────────────── Başlangıç ───────────────────────────

class DiseaseStartView extends StatelessWidget {
  const DiseaseStartView({super.key, required this.onCamera, required this.onGallery, required this.onNav});
  final VoidCallback onCamera, onGallery;
  final ValueChanged<int> onNav;

  static const _tips = [
    ('1', AkC.orange, Color(0xFFFFF4E2), 'Yaprağa yakından çek', 'Lekeli kısım kadrajı doldursun'),
    ('2', AkC.blue, Color(0xFFE8F9FC), 'İyi ışık, gölgesiz', 'Gün ışığı en iyisidir'),
    ('3', Color(0xFF3FAE7E), Color(0xFFE6F6EE), 'Bulanık olmasın', 'Telefonu sabit tut, odaklan'),
  ];
  static const _species = [(16.0, 580.0, 'Aloe'), (75.0, 580.0, 'Kaktüs'), (147.0, 580.0, 'Para bitkisi'), (241.0, 580.0, 'Paşa kılıcı'), (16.0, 618.0, 'Kurdele çiçeği')];

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, _peach), (0.34, const Color(0xFFFFF6EF)), (0.40, Colors.white), (1, Colors.white)]),
      bottom: navLayer(1, onNav),
      bottomHeight: kNavLayerH,
      children: [
        P(16, 48, t('Hastalık analizi', 14, w5, const Color(0xFF8A5A3C))),
        P(16, 70, t('Yaprağın neyi var?', 28, w7, AkC.ink)),
        P(75, 116, ill('buyutec', w: 261, h: 165)),
        P(16, 300, t('Daha doğru sonuç için', 16, w6, AkC.ink)),
        for (var i = 0; i < 3; i++)
          P(16, 332 + i * 70.0, Container(
            width: 358,
            height: 62,
            decoration: BoxDecoration(color: _tips[i].$3, borderRadius: BorderRadius.circular(18)),
            child: Stack(children: [
              P(14, 16, Container(width: 30, height: 30, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), alignment: Alignment.center, child: t(_tips[i].$1, 14, w7, _tips[i].$2))),
              P(56, 12, t(_tips[i].$4, 14, w6, AkC.ink)),
              P(56, 33, t(_tips[i].$5, 12, w4, AkC.body)),
            ]),
          )),
        P(16, 552, t('Desteklenen bitkiler · 5 tür, 16 durum', 14, w6, AkC.ink)),
        for (final s in _species)
          P(s.$1, s.$2, Container(
            height: 29,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: const Color(0xFFF4F8F5), borderRadius: BorderRadius.circular(15)),
            alignment: Alignment.center,
            child: t(s.$3, 12, w5, AkC.ink),
          )),
        P(16, 668, AkPill('Galeri', width: 120, primary: false, outlined: true, onTap: onGallery)),
        P(148, 668, AkPill('Fotoğraf çek', width: 226, onTap: onCamera)),
      ],
    );
  }
}

// ─────────────────────────── Bölge seçimi ───────────────────────────

/// Fotoğraf alanı: tasarımda (0,110) konumunda 390×600.
const double kCropW = 390, kCropH = 600;

class CropView extends StatelessWidget {
  const CropView({super.key, required this.selection, this.file, this.asset, this.onBack, this.onUseAll, this.onAnalyze, this.onPanStart, this.onPanUpdate});
  final Rect selection;
  final File? file;
  final String? asset;
  final VoidCallback? onBack, onUseAll, onAnalyze;
  final GestureDragStartCallback? onPanStart;
  final GestureDragUpdateCallback? onPanUpdate;

  @override
  Widget build(BuildContext context) {
    final s = selection;
    const dim = Color(0x80000000);
    return AkScreen(
      height: 844,
      scroll: false,
      color: const Color(0xFF0F1A15),
      lightStatus: true,
      bottom: Container(
        color: const Color(0xFF0F1A15),
        child: Stack(children: [
          P(16, 26, Container(
            width: 166,
            height: 56,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(28)),
            child: tap(Center(child: t('Tümünü kullan', 15, w6, Colors.white)), onUseAll, radius: 28),
          )),
          P(194, 26, AkPill('Analiz et', width: 180, onTap: onAnalyze, loading: onAnalyze == null)),
        ]),
      ),
      bottomHeight: 134,
      children: [
        P(0, 110, GestureDetector(
          onPanStart: onPanStart,
          onPanUpdate: onPanUpdate,
          child: SizedBox(
            width: kCropW,
            height: kCropH,
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              Positioned.fill(child: _photo(file, asset, fit: BoxFit.contain)),
              P(0, 0, Container(width: kCropW, height: s.top, color: dim)),
              P(0, s.bottom, Container(width: kCropW, height: math.max(0, kCropH - s.bottom), color: dim)),
              P(0, s.top, Container(width: s.left, height: s.height, color: dim)),
              P(s.right, s.top, Container(width: math.max(0, kCropW - s.right), height: s.height, color: dim)),
              P(s.left, s.top, IgnorePointer(child: Container(width: s.width, height: s.height, decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white, width: 2))))),
              for (final c in [s.topLeft, s.topRight, s.bottomLeft, s.bottomRight])
                P(c.dx - 9, c.dy - 9, Container(width: 18, height: 18, decoration: BoxDecoration(color: AkC.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)))),
              if (s.top > 44)
                P(0, s.top - 42, IgnorePointer(
                  child: SizedBox(
                    width: kCropW,
                    child: Center(
                      child: Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(color: dim, borderRadius: BorderRadius.circular(16)),
                        child: Center(widthFactor: 1, child: t('Parmağınla lekeli kısmın etrafını çiz', 13, w5, Colors.white)),
                      ),
                    ),
                  ),
                )),
            ]),
          ),
        )),
        P(16, 48, circleBtn(AkI.back(Colors.white), onBack, opacity: 0.15, shadow: false)),
        P(0, 58, IgnorePointer(child: SizedBox(width: kW, child: t('Hastalıklı bölgeyi seç', 17, w6, Colors.white, align: TextAlign.center)))),
      ],
    );
  }
}

// ─────────────────────────── Analiz sürüyor ───────────────────────────

/// Figma'da ayrı çizimi yok; düşük güven ekranının diliyle.
class AnalysisProgressView extends StatelessWidget {
  const AnalysisProgressView({super.key, required this.title, required this.progress, required this.steps, this.file, this.asset, this.onCancel, this.peach = true});
  final String title;
  final double progress;

  /// (durum, metin): durum 'done' | 'now' | 'todo'
  final List<(String, String)> steps;
  final File? file;
  final String? asset;
  final VoidCallback? onCancel;
  final bool peach;

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, peach ? _peach : AkC.mintTop), (0.5, Colors.white), (1, Colors.white)]),
      children: [
        P(16, 46, circleBtn(AkI.back(), onCancel)),
        P(83, 98, SizedBox(width: 224, height: 224, child: CustomPaint(painter: _Ring(progress)))),
        P(95, 110, Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(color: const Color(0xFFEADFD6), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 6), boxShadow: [sh(0.12, 20, 8)]),
          clipBehavior: Clip.antiAlias,
          child: _photo(file, asset),
        )),
        P(0, 304, Center(
          child: Container(
            width: 74,
            height: 32,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [sh(0.10, 12, 4)]),
            alignment: Alignment.center,
            child: t('%${(progress * 100).round()}', 14, w7, AkC.orange),
          ),
        ), w: kW),
        P(0, 362, SizedBox(width: kW, child: t(title, 24, w7, AkC.ink, align: TextAlign.center))),
        P(0, 400, SizedBox(width: kW, child: t('Birkaç saniye sürer, ekrandan ayrılma.', 15, w4, AkC.body, align: TextAlign.center))),
        P(16, 450, Container(
          width: 358,
          height: steps.length * 52.0 + 12,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [sh(0.06, 16, 6)]),
          child: Stack(children: [
            for (var i = 0; i < steps.length; i++) ...[
              P(18, 20 + i * 52.0, _stepDot(steps[i].$1)),
              P(52, 22 + i * 52.0, SizedBox(width: 290, child: t(steps[i].$2, 14, steps[i].$1 == 'todo' ? w5 : w6, steps[i].$1 == 'todo' ? AkC.muted : AkC.ink, maxLines: 1))),
            ],
          ]),
        )),
        P(16, 700, AkPill('Vazgeç', width: 358, primary: false, outlined: true, onTap: onCancel)),
      ],
    );
  }

  Widget _stepDot(String st) {
    if (st == 'done') {
      return Container(width: 22, height: 22, decoration: const BoxDecoration(color: AkC.green, shape: BoxShape.circle), alignment: Alignment.center, child: svgS(AkI.check));
    }
    if (st == 'now') return const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: AkC.orange));
    return Container(width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AkC.line, width: 2)));
  }
}

class _Ring extends CustomPainter {
  _Ring(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(3, 3, size.width - 6, size.height - 6);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..color = const Color(0xFFF3E6DC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, Paint()
      ..color = AkC.orange
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6);
  }

  @override
  bool shouldRepaint(_Ring old) => old.v != v;
}

// ─────────────────────────── Sonuç ───────────────────────────

class DiseaseResultView extends StatelessWidget {
  const DiseaseResultView({
    super.key,
    required this.label,
    required this.title,
    required this.confidence,
    required this.resnet,
    required this.efficientnet,
    required this.meaning,
    required this.care,
    required this.tips,
    this.file,
    this.asset,
    this.onBack,
    this.onShare,
    this.onSave,
    this.onAsk,
    this.saveLabel = 'Kaydet',
    this.feedback,
    this.correction,
    this.onFeedbackYes,
    this.onFeedbackNo,
  });

  /// Teşhis geri bildirimi: null sorulmadı, true doğru, false yanlış.
  final bool? feedback;
  final String? correction;
  final VoidCallback? onFeedbackYes, onFeedbackNo;

  /// Kaydet düğmesi: hastalıkta "Takibe al", sağlıklıda "Kaydet".
  final String saveLabel;

  /// "Aloe Vera · 10 Ekim"
  final String label, title, meaning, care;
  final int confidence, resnet, efficientnet;
  final List<String> tips;
  final File? file;
  final String? asset;
  final VoidCallback? onBack, onShare, onSave, onAsk;

  static const _share = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M10.9999 13.75V3.66667M14.6666 7.33333L10.9999 3.66667L7.33325 7.33333" stroke="#1E3B30" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round"/><path d="M4.58325 11V16.5C4.58325 17.5083 5.40825 18.3333 6.41659 18.3333H15.5833C16.5916 18.3333 17.4166 17.5083 17.4166 16.5V11" stroke="#1E3B30" stroke-width="1.65" stroke-linecap="round"/></svg>';
  static const _chat = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M3.66675 5.49996C3.66675 4.49163 4.49175 3.66663 5.50008 3.66663H16.5001C17.5084 3.66663 18.3334 4.49163 18.3334 5.49996V13.75C18.3334 14.7583 17.5084 15.5833 16.5001 15.5833H9.16675L5.50008 18.3333V15.5833C4.49175 15.5833 3.66675 14.7583 3.66675 13.75V5.49996Z" fill="white"/><circle cx="8.25" cy="9.625" r="1.1" fill="#EB8E2C"/><circle cx="11" cy="9.625" r="1.1" fill="#EB8E2C"/><circle cx="13.75" cy="9.625" r="1.1" fill="#EB8E2C"/></svg>';
  static const _tipC = [(AkC.blue, Color(0xFFE8F9FC)), (Color(0xFF3FAE7E), Color(0xFFE6F6EE)), (AkC.orange, Color(0xFFFFF4E2))];

  @override
  Widget build(BuildContext context) {
    final titleH = math.max(35.0, textH(title, 28, 35, 250, w: w7));
    final d = titleH - 35; // uzun teşhis adı iki satıra iner
    final mH = textH(meaning, 14, 22, 358);
    final cH = textH(care, 14, 22, 358);
    final careY = 780 + d + mH + 22;
    final tipsTitleY = careY + 28 + cH + 22;
    final tipsY = tipsTitleY + 32;
    final noteY = tipsY + (tips.isEmpty ? 0 : tips.length * 56.0 - 8) + 16;
    final fbY = noteY + 17 + 16;
    final height = fbY + kFeedbackH + 115;
    return AkScreen(
      height: height,
      background: vgrad([(0, _peach), (0.22 * 1280 / height, const Color(0xFFFFF4EC)), (0.27 * 1280 / height, Colors.white), (1, Colors.white)]),
      bottom: Container(
        decoration: BoxDecoration(gradient: vgrad([(0, Colors.white.withValues(alpha: 0)), (0.35, Colors.white), (1, Colors.white)])),
        child: Stack(children: [
          P(16, 24, AkPill(saveLabel, width: 150, primary: false, outlined: true, fontSize: 15, onTap: onSave)),
          P(178, 24, AkPill("Çiko'ya sor", width: 196, icon: _chat, onTap: onAsk)),
        ]),
      ),
      bottomHeight: 96,
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(330, 46, circleBtn(_share, onShare)),
        P(0, 58, IgnorePointer(child: SizedBox(width: kW, child: t('Hastalık analizi', 16, w6, AkC.ink, align: TextAlign.center)))),
        P(16, 106, Container(
          width: 358,
          height: 250,
          decoration: BoxDecoration(color: const Color(0xFFEADFD6), borderRadius: BorderRadius.circular(26), boxShadow: [sh(0.12, 24, 10)]),
          clipBehavior: Clip.antiAlias,
          child: _photo(file, asset),
        )),
        P(30, 120, badge(label, bg: Colors.white.withValues(alpha: 0.92))),
        P(16, 378, t('Olası hastalık', 13, w5, AkC.muted)),
        P(16, 398, SizedBox(width: 250, child: t(title, 28, w7, AkC.ink, height: 35))),
        P(272, 400, Container(
          width: 102,
          height: 36,
          decoration: BoxDecoration(color: const Color(0xFFFDEBDD), borderRadius: BorderRadius.circular(18)),
          alignment: Alignment.center,
          child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            t('%$confidence', 16, w7, AkC.red),
            const SizedBox(width: 6),
            t('güven', 12, w5, AkC.red),
          ]),
        )),
        P(16, 452 + d, Container(
          width: 358,
          height: 108,
          decoration: BoxDecoration(color: const Color(0xFFF4F8F5), borderRadius: BorderRadius.circular(22)),
          child: Stack(children: [
            P(18, 16, t('İki model ne dedi', 14, w6, AkC.ink)),
            ..._model(44, 'ResNet50 · ağırlık %75', resnet),
            ..._model(74, 'EfficientNet-B0 · ağırlık %25', efficientnet),
          ]),
        )),
        P(16, 578 + d, Container(
          width: 358,
          height: 150,
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFE6F6EE), Color(0xFFCFF0E1)], begin: Alignment.topCenter, end: Alignment.bottomCenter), borderRadius: BorderRadius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onAsk,
              child: Stack(children: [
                P(237, 27, ill('filiz_duz', w: 115, h: 127)),
                P(18, 16, badge('Akıllı asistan', bg: Colors.white.withValues(alpha: 0.8), fg: AkC.link, dot: AkC.green, size: 11)),
                P(18, 44, SizedBox(width: 220, child: t('Aklına takılan bir şey mi var?', 17, w7, AkC.ink, height: 22))),
                P(18, 92, SizedBox(width: 210, child: t('Çiko bu teşhisi biliyor. Tedaviyi, nedenini, diğer bitkilerini sor.', 12, w4, AkC.body2, height: 17))),
              ]),
            ),
          ),
        )),
        P(16, 752 + d, t('Nedir?', 16, w6, AkC.ink)),
        P(16, 780 + d, SizedBox(width: 358, child: t(meaning, 14, w4, AkC.body2, height: 22))),
        P(16, careY, t('Önerilen bakım', 16, w6, AkC.ink)),
        P(16, careY + 28, SizedBox(width: 358, child: t(care, 14, w4, AkC.body2, height: 22))),
        if (tips.isNotEmpty) P(16, tipsTitleY, t('Korunmak için', 16, w6, AkC.ink)),
        for (var i = 0; i < tips.length; i++)
          P(16, tipsY + i * 56, Container(
            width: 358,
            height: 48,
            decoration: BoxDecoration(color: _tipC[i % 3].$2, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              const SizedBox(width: 18),
              Container(width: 10, height: 10, decoration: BoxDecoration(color: _tipC[i % 3].$1, shape: BoxShape.circle)),
              const SizedBox(width: 12),
              Expanded(child: t(tips[i], 14, w5, AkC.ink, maxLines: 1)),
              const SizedBox(width: 12),
            ]),
          )),
        P(16, noteY, SizedBox(width: 358, child: t('Bu sonuç kesin teşhis değildir. Emin değilsen bir uzmana danış.', 12, w4, AkC.muted, height: 17))),
        P(16, fbY, feedbackCard(answer: feedback, correction: correction, onYes: onFeedbackYes, onNo: onFeedbackNo)),
      ],
    );
  }

  List<Widget> _model(double y, String label, int v) => [
        P(18, y, t(label, 12, w5, AkC.body)),
        P(196, y + 5, Container(width: 110, height: 6, decoration: BoxDecoration(color: const Color(0xFFDCE7E0), borderRadius: BorderRadius.circular(3)))),
        P(196, y + 5, Container(width: 110 * (v.clamp(0, 100) / 100), height: 6, decoration: BoxDecoration(color: AkC.orange, borderRadius: BorderRadius.circular(3)))),
        P(316, y, t('%$v', 12, w6, AkC.ink)),
      ];
}

// ─────────────────────────── Düşük güven ───────────────────────────

class LowConfidenceView extends StatelessWidget {
  const LowConfidenceView({super.key, required this.confidence, required this.best, this.file, this.asset, this.onBack, this.onRetake, this.onShowAnyway});
  final int confidence;
  final String best;
  final File? file;
  final String? asset;
  final VoidCallback? onBack, onRetake, onShowAnyway;

  static const _chips = [(16.0, 506.0, AkC.orange, Color(0xFFFFF4E2), 'Yaprağa yaklaş'), (147.0, 506.0, AkC.blue, Color(0xFFE8F9FC), 'Gün ışığında çek'), (16.0, 546.0, Color(0xFF3FAE7E), Color(0xFFE6F6EE), 'Telefonu sabit tut')];

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, const Color(0xFFFFF4E2)), (0.5, Colors.white), (1, Colors.white)]),
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(95, 110, Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(color: const Color(0xFFEADFD6), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 6), boxShadow: [sh(0.12, 20, 8)]),
          clipBehavior: Clip.antiAlias,
          child: _photo(file, asset),
        )),
        P(0, 292, SizedBox(
          width: kW,
          child: Center(
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [sh(0.10, 12, 4)]),
              child: Center(widthFactor: 1, child: t('%$confidence güven', 14, w7, AkC.orange)),
            ),
          ),
        )),
        P(0, 350, SizedBox(width: kW, child: t('Sonuçtan tam emin değiliz', 24, w7, AkC.ink, align: TextAlign.center))),
        P(30, 390, SizedBox(width: 330, child: t('En olası sonuç $best, ama fotoğraf yeterince net değil. Daha yakından ve iyi ışıkta tekrar çekersen daha doğru söylerim.', 15, w4, AkC.body, align: TextAlign.center, height: 22))),
        for (final c in _chips)
          P(c.$1, c.$2, Container(
            height: 31,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: c.$4, borderRadius: BorderRadius.circular(14)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 7, height: 7, decoration: BoxDecoration(color: c.$3, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              t(c.$5, 12, w5, AkC.ink),
            ]),
          )),
        P(16, 600, AkPill('Yeniden çek', width: 358, onTap: onRetake)),
        P(16, 668, AkPill('Yine de sonucu gör', width: 358, primary: false, outlined: true, onTap: onShowAnyway)),
      ],
    );
  }
}

// ─────────────────────────── Sunucu hatası ───────────────────────────

class ServerErrorView extends StatelessWidget {
  const ServerErrorView({super.key, required this.server, this.error, this.file, this.asset, this.onBack, this.onRetry, this.onSettings, this.peach = true});
  final String server;
  final String? error;
  final File? file;
  final String? asset;
  final VoidCallback? onBack, onRetry, onSettings;
  final bool peach;

  static const _cloud = '<svg width="34" height="34" viewBox="0 0 34 34" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M9.91667 25.5H24.0833C27.2 25.5 29.75 22.95 29.75 19.8333C29.75 16.8583 27.4833 14.45 24.5083 14.1667C23.8 10.2 20.4 7.08333 16.2917 7.08333C12.0417 7.08333 8.5 10.4833 8.35833 14.5917C5.95 15.3 4.25 17.425 4.25 19.8333C4.25 22.95 6.8 25.5 9.91667 25.5Z" stroke="#C2410C" stroke-width="2.26667"/><path d="M5.66699 5.66667L28.3337 28.3333" stroke="#C2410C" stroke-width="2.26667" stroke-linecap="round"/></svg>';

  @override
  Widget build(BuildContext context) {
    final hasPhoto = file != null || asset != null;
    return AkScreen(
      height: 844,
      background: vgrad([(0, peach ? _peach : AkC.mintTop), (0.5, Colors.white), (1, Colors.white)]),
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(115, 150, ill('filiz_duz', w: 160, h: 176)),
        P(290, 150, Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [sh(0.10, 14, 5)]),
          alignment: Alignment.center,
          child: svgS(_cloud),
        )),
        P(0, 352, SizedBox(width: kW, child: t('Sunucuya ulaşamadım', 26, w7, AkC.ink, align: TextAlign.center))),
        P(36, 394, SizedBox(width: 318, child: t('${hasPhoto ? 'Fotoğrafın kaybolmadı. ' : ''}Yapay zekâ sunucusu kapalı ya da adresi değişmiş olabilir.', 15, w4, AkC.body, align: TextAlign.center, height: 22))),
        P(16, 470, Container(
          width: 358,
          height: 72,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [sh(0.06, 14, 5)]),
          child: Stack(children: [
            if (hasPhoto)
              P(12, 12, ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 48, height: 48, child: _photo(file, asset))))
            else
              P(12, 12, Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFFDEBDD), borderRadius: BorderRadius.circular(12)), alignment: Alignment.center, child: svgS(_cloud, w: 26, h: 26))),
            P(72, 16, SizedBox(width: 270, child: t(hasPhoto ? 'Fotoğraf hazır bekliyor' : (error ?? 'Bağlantı yok'), 14, w6, AkC.ink, maxLines: 1))),
            P(72, 38, SizedBox(width: 270, child: t('Adres: $server${hasPhoto && error != null ? ' · $error' : ''}', 12, w4, AkC.muted, maxLines: 1))),
          ]),
        )),
        P(16, 600, AkPill(hasPhoto ? 'Aynı fotoğrafla tekrar dene' : 'Tekrar dene', width: 358, onTap: onRetry)),
        P(16, 668, AkPill('Sunucu adresini düzenle', width: 358, primary: false, outlined: true, onTap: onSettings)),
      ],
    );
  }
}
