// Seçenek 1 diliyle · Haftalık bakım raporu.
import 'package:flutter/material.dart';

import 'ak_kit.dart';
import 'detail_screen.dart' show healthRing;
import 'disease_screens.dart' show textH;

class ReportStat {
  const ReportStat(this.label, this.value, this.bg, this.fg);
  final String label, value;
  final Color bg, fg;
}

class ReportPlant {
  const ReportPlant({required this.name, required this.score, required this.level, required this.sub});
  final String name, sub;
  final int score, level;
}

class WeeklyReportView extends StatelessWidget {
  const WeeklyReportView({super.key, required this.range, required this.stats, required this.highlights, required this.plants, this.onBack, this.onAsk});
  final String range;
  final List<ReportStat> stats;
  final List<String> highlights;
  final List<ReportPlant> plants;
  final VoidCallback? onBack, onAsk;

  @override
  Widget build(BuildContext context) {
    final hH = [for (final h in highlights) math(textH(h, 14, 20, 300)) + 28];
    const hlY = 300.0;
    final hlEnd = hlY + 32 + hH.fold<double>(0, (a, b) => a + b + 8);
    final plY = hlEnd + 16;
    final height = plY + 32 + plants.length * 92.0 + 120;
    return AkScreen(
      height: height,
      background: vgrad([(0, AkC.mintTop), (0.25 * 900 / height, AkC.mintMid), (0.3 * 900 / height, Colors.white), (1, Colors.white)]),
      bottom: Container(
        decoration: BoxDecoration(gradient: vgrad([(0, Colors.white.withValues(alpha: 0)), (0.35, Colors.white), (1, Colors.white)])),
        child: Stack(children: [P(16, 24, AkPill("Raporu Çiko'yla konuş", width: 358, onTap: onAsk))]),
      ),
      bottomHeight: 96,
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(0, 58, IgnorePointer(child: SizedBox(width: kW, child: t('Haftalık rapor', 16, w6, AkC.ink, align: TextAlign.center)))),
        P(16, 108, t('Bu hafta', 26, w7, AkC.ink)),
        P(16, 144, t(range, 14, w5, AkC.link)),
        for (var i = 0; i < stats.length && i < 3; i++)
          P(16 + i * 122.0, 182, Container(
            width: 114,
            height: 92,
            decoration: BoxDecoration(color: stats[i].bg, borderRadius: BorderRadius.circular(20)),
            child: Stack(children: [
              P(14, 14, SizedBox(width: 90, child: t(stats[i].label, 11, w5, AkC.body, maxLines: 2))),
              P(14, 52, SizedBox(width: 92, child: t(stats[i].value, 20, w7, stats[i].fg, maxLines: 1))),
            ]),
          )),
        P(16, hlY, t('Öne çıkanlar', 16, w6, AkC.ink)),
        for (var i = 0; i < highlights.length; i++)
          P(16, hlY + 32 + hH.take(i).fold<double>(0, (a, b) => a + b + 8), Container(
            width: 358,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(color: const Color(0xFFF4F8F5), borderRadius: BorderRadius.circular(16)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(width: 8, height: 8, margin: const EdgeInsets.only(top: 6, right: 12), decoration: const BoxDecoration(color: AkC.orange, shape: BoxShape.circle)),
              Expanded(child: t(highlights[i], 14, w5, AkC.ink, height: 20)),
            ]),
          )),
        P(16, plY, t('Bitkilerin', 16, w6, AkC.ink)),
        for (var i = 0; i < plants.length; i++)
          P(16, plY + 32 + i * 92.0, Container(
            width: 358,
            height: 80,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [sh(0.06, 14, 5)]),
            child: Stack(children: [
              P(12, 9, healthRing(plants[i].score, plants[i].level, size: 62)),
              P(86, 18, SizedBox(width: 256, child: t(plants[i].name, 15, w6, AkC.ink, maxLines: 1))),
              P(86, 42, SizedBox(width: 256, child: t(plants[i].sub, 12, w4, AkC.muted, maxLines: 1))),
            ]),
          )),
      ],
    );
  }

  static double math(double v) => v < 20 ? 20 : v;
}
