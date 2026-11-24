// Seçenek 1 diliyle · Tedavi takibi: önce/sonra karşılaştırma, gün çubuğu, kontrol eğrisi.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ak_kit.dart';
import 'disease_screens.dart' show textH;

class TreatmentShot {
  const TreatmentShot({required this.label, required this.score, this.file, this.asset});
  final String label; // "Başlangıç · 8 Eki"
  final double score; // takip edilen hastalığın olasılığı
  final File? file;
  final String? asset;
}

/// verdict: 0 başladı, 1 iyileşti, 2 iyileşiyor, 3 değişmedi, 4 kötüleşti
class TreatmentView extends StatelessWidget {
  const TreatmentView({
    super.key,
    required this.plant,
    required this.disease,
    required this.day,
    required this.days,
    required this.checkedDays,
    required this.before,
    required this.after,
    required this.verdict,
    required this.verdictText,
    required this.scores,
    required this.care,
    required this.active,
    this.endedLabel,
    this.onBack,
    this.onMenu,
    this.onCheck,
    this.onAsk,
    this.onFinish,
  });

  final String plant, disease, verdictText, care;
  final int day, days, verdict;
  final Set<int> checkedDays;
  final TreatmentShot before;
  final TreatmentShot? after;
  final List<double> scores;
  final bool active;
  final String? endedLabel;
  final VoidCallback? onBack, onMenu, onCheck, onAsk, onFinish;

  static const _vTitle = ['Takip başladı', 'İyileşti', 'İyileşiyor', 'Değişim yok', 'Kötüleşiyor'];
  static const _vFg = [Color(0xFF1F6E8C), Color(0xFF2F7A58), Color(0xFF2F7A58), Color(0xFFB45309), AkC.red];
  static const _vBg = [Color(0xFFE8F9FC), Color(0xFFE6F6EE), Color(0xFFE6F6EE), Color(0xFFFFF4E2), Color(0xFFFDEBDD)];
  static const _vIcon = [
    '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="11" cy="11" r="8.25" stroke="#1F6E8C" stroke-width="1.65"/><path d="M11 6.5V11L14 13" stroke="#1F6E8C" stroke-width="1.65" stroke-linecap="round"/></svg>',
    '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="11" cy="11" r="8.25" fill="#5CC45A"/><path d="M7 11.5L9.8 14.2L15 8.5" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>',
    '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M3 16L8.5 10.5L12 14L19 7" stroke="#2F7A58" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/><path d="M14.5 7H19V11.5" stroke="#2F7A58" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>',
    '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4 11H18" stroke="#B45309" stroke-width="2" stroke-linecap="round"/><path d="M14.5 7.5L18 11L14.5 14.5" stroke="#B45309" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>',
    '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M3 7L8.5 12.5L12 9L19 16" stroke="#C2410C" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/><path d="M14.5 16H19V11.5" stroke="#C2410C" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>',
  ];

  @override
  Widget build(BuildContext context) {
    final vH = math.max(20.0, textH(verdictText, 13, 19, 290));
    final verdictBoxH = 44 + vH + 14;
    final chartY = 444 + verdictBoxH + 16;
    final hasChart = scores.length >= 2;
    final careY = chartY + (hasChart ? 166 : 0);
    final careH = care.isEmpty ? 0.0 : textH(care, 14, 22, 358);
    final height = careY + (care.isEmpty ? 0 : 32 + careH) + 130;
    return AkScreen(
      height: height,
      background: vgrad([(0, const Color(0xFFFBE3D3)), (0.22 * 1100 / height, const Color(0xFFFFF4EC)), (0.27 * 1100 / height, Colors.white), (1, Colors.white)]),
      bottom: Container(
        decoration: BoxDecoration(gradient: vgrad([(0, Colors.white.withValues(alpha: 0)), (0.35, Colors.white), (1, Colors.white)])),
        child: Stack(children: [
          if (active) ...[
            P(16, 24, AkPill("Çiko'ya sor", width: 140, primary: false, outlined: true, fontSize: 15, onTap: onAsk)),
            P(168, 24, AkPill(verdict == 1 ? 'Tedaviyi tamamla' : 'Kontrol fotoğrafı çek', width: 206, fontSize: 15, icon: verdict == 1 ? null : AkI.camera, onTap: verdict == 1 ? onFinish : onCheck)),
          ] else
            P(16, 24, AkPill("Çiko'ya sor", width: 358, primary: false, outlined: true, onTap: onAsk)),
        ]),
      ),
      bottomHeight: 96,
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        if (onMenu != null) P(330, 46, circleBtn(AkI.more, onMenu)),
        P(0, 58, IgnorePointer(child: SizedBox(width: kW, child: t('Tedavi takibi', 16, w6, AkC.ink, align: TextAlign.center)))),
        P(16, 108, SizedBox(width: 358, child: t(plant, 26, w7, AkC.ink, maxLines: 1))),
        P(16, 144, SizedBox(width: 358, child: t(active ? '$disease · $day. gün / $days' : '$disease · ${endedLabel ?? 'takip bitti'}', 14, w5, const Color(0xFF8A5A3C), maxLines: 1))),
        // Gün çubuğu
        for (var i = 0; i < days; i++)
          P(16 + i * (358 + 6) / days, 176, Container(
            width: (358 + 6) / days - 6,
            height: 30,
            decoration: BoxDecoration(
              color: i < day ? (checkedDays.contains(i + 1) ? AkC.orange : const Color(0xFFF7C99A)) : const Color(0xFFF1F5F2),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: checkedDays.contains(i + 1) ? svgS(AkI.check) : t('${i + 1}', 11, w6, i < day ? Colors.white : AkC.muted),
          )),
        // Önce / sonra
        P(16, 222, _shot(before, 'Başlangıç')),
        P(203, 222, after != null ? _shot(after!, 'Son kontrol') : _empty()),
        // Yorum
        P(16, 444, Container(
          width: 358,
          height: verdictBoxH,
          decoration: BoxDecoration(color: _vBg[verdict], borderRadius: BorderRadius.circular(20)),
          child: Stack(children: [
            P(16, 16, svgS(_vIcon[verdict])),
            P(48, 16, t(_vTitle[verdict], 16, w7, _vFg[verdict])),
            P(48, 42, SizedBox(width: 290, child: t(verdictText, 13, w4, AkC.body2, height: 19))),
          ]),
        )),
        if (hasChart)
          P(16, chartY, Container(
            width: 358,
            height: 150,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [sh(0.06, 16, 6)]),
            child: Stack(children: [
              P(18, 14, t('Hastalık olasılığı', 14, w6, AkC.ink)),
              P(0, 16, SizedBox(width: 340, child: t('${scores.length} ölçüm', 11, w5, AkC.muted, align: TextAlign.right))),
              P(18, 44, SizedBox(width: 322, height: 90, child: CustomPaint(painter: _Trend(scores)))),
            ]),
          )),
        if (care.isNotEmpty) ...[
          P(16, careY, t('Önerilen bakım', 16, w6, AkC.ink)),
          P(16, careY + 28, SizedBox(width: 358, child: t(care, 14, w4, AkC.body2, height: 22))),
        ],
      ],
    );
  }

  Widget _shot(TreatmentShot s, String fallback) => Container(
        width: 171,
        height: 206,
        decoration: BoxDecoration(color: const Color(0xFFEADFD6), borderRadius: BorderRadius.circular(22), boxShadow: [sh(0.10, 18, 6)]),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned.fill(child: s.file != null ? Image.file(s.file!, fit: BoxFit.cover) : Image.asset('assets/images/${s.asset ?? 'aloe_lekeli'}.png', fit: BoxFit.cover)),
          Positioned(left: 0, right: 0, bottom: 0, height: 70, child: DecoratedBox(decoration: BoxDecoration(gradient: vgrad([(0, Colors.black.withValues(alpha: 0)), (1, Colors.black.withValues(alpha: 0.55))])))),
          Positioned(left: 12, bottom: 12, right: 12, child: t(s.label, 12, w6, Colors.white, maxLines: 1)),
          Positioned(left: 10, top: 10, child: badge('%${s.score.round()}', bg: Colors.white.withValues(alpha: 0.92), fg: s.score >= 50 ? AkC.red : const Color(0xFF2F7A58), size: 12, weight: w7)),
        ]),
      );

  Widget _empty() => GestureDetector(
        onTap: active ? onCheck : null,
        child: Container(
          width: 171,
          height: 206,
          decoration: BoxDecoration(color: const Color(0xFFFFF7F0), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFF6D2B5), width: 1.5)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(width: 48, height: 48, decoration: const BoxDecoration(color: AkC.orange, shape: BoxShape.circle), alignment: Alignment.center, child: svgS(AkI.camera)),
            const SizedBox(height: 12),
            t('Kontrol fotoğrafı', 13, w6, AkC.ink),
            const SizedBox(height: 4),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: t('Aynı yaprağı benzer ışıkta çek', 11, w4, AkC.muted, align: TextAlign.center)),
          ]),
        ),
      );
}

class _Trend extends CustomPainter {
  _Trend(this.v);
  final List<double> v;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = AkC.line
      ..strokeWidth = 1;
    for (final y in [0.0, 0.5, 1.0]) {
      canvas.drawLine(Offset(0, y * size.height), Offset(size.width, y * size.height), grid);
    }
    Offset pt(int i) => Offset(v.length == 1 ? size.width / 2 : i * size.width / (v.length - 1), size.height * (1 - v[i].clamp(0, 100) / 100));
    final path = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < v.length; i++) {
      path.lineTo(pt(i).dx, pt(i).dy);
    }
    canvas.drawPath(path, Paint()
      ..color = AkC.orange
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round);
    for (var i = 0; i < v.length; i++) {
      canvas.drawCircle(pt(i), 5.5, Paint()..color = Colors.white);
      canvas.drawCircle(pt(i), 4, Paint()..color = i == v.length - 1 ? AkC.orange : const Color(0xFFF7C99A));
    }
  }

  @override
  bool shouldRepaint(_Trend old) => old.v != v;
}
