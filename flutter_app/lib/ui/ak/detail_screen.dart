// Seçenek 1 · Bitki detay (Figma 105:26).
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'ak_kit.dart';
import 'watering_screens.dart' show WInsight, insightCard, textH17;

/// Sağlık puanı halkası (74 px).
Widget healthRing(int score, int level, {double size = 74}) {
  const colors = [AkC.green, AkC.orange, AkC.red];
  return SizedBox(
    width: size,
    height: size,
    child: Stack(alignment: Alignment.center, children: [
      Container(decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [sh(0.08, 12, 4)])),
      CustomPaint(size: Size(size, size), painter: _Ring(score / 100, colors[level])),
      Column(mainAxisSize: MainAxisSize.min, children: [
        t('$score', size * 0.3, w7, AkC.ink),
        t('sağlık', size * 0.14, w5, AkC.muted),
      ]),
    ]),
  );
}

class _Ring extends CustomPainter {
  _Ring(this.v, this.c);
  final double v;
  final Color c;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(6, 6, size.width - 12, size.height - 12);
    canvas.drawArc(r, 0, 6.2832, false, Paint()
      ..color = const Color(0xFFEEF3F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6);
    canvas.drawArc(r, -1.5708, 6.2832 * v, false, Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6);
  }

  @override
  bool shouldRepaint(_Ring old) => old.v != v || old.c != c;
}

class DetailBar {
  const DetailBar(this.label, this.value, {this.today = false});
  final String label;
  final int value;
  final bool today;
}

class DetailEvent {
  const DetailEvent(this.color, this.title, this.sub);
  final Color color;
  final String title, sub;
}

class DetailAnalysis {
  const DetailAnalysis({required this.date, required this.title, this.photo, this.file, this.onTap});
  final String date, title;
  final String? photo;
  final File? file;

  /// Tedavi takibi varsa ona gider.
  final VoidCallback? onTap;
}

class DetailView extends StatelessWidget {
  const DetailView({
    super.key,
    required this.name,
    required this.subtitle,
    required this.state,
    required this.status,
    required this.moisture,
    required this.thresholdTarget,
    required this.lastWater,
    required this.bars,
    required this.threshold,
    required this.planTitle,
    required this.planSub,
    required this.notify,
    required this.fertTitle,
    required this.fertSub,
    required this.history,
    required this.waterLabel,
    this.photo,
    this.file,
    this.analysis,
    this.onBack,
    this.onMenu,
    this.onToggleNotify,
    this.onFertilize,
    this.onAsk,
    this.onWater,
    this.onSulama,
    this.insights = const [],
    this.health,
    this.onHealth,
    this.journal,
    this.onAddPhoto,
    this.onOpenJournal,
  });

  /// Bitki günlüğü fotoğrafları (yeniden eskiye): (dosya, tarih etiketi). null ise bölüm gizli.
  final List<(File, String)>? journal;
  final VoidCallback? onAddPhoto;
  final ValueChanged<int>? onOpenJournal;

  /// Sağlık puanı: (puan 0-100, seviye 0 iyi / 1 orta / 2 kötü).
  final (int, int)? health;
  final VoidCallback? onHealth;

  /// Sensör geçmişinden çıkan uyarılar (tahmini sulama, kök çürümesi riski…).
  final List<WInsight> insights;

  final String name, subtitle, status, moisture, thresholdTarget, lastWater;

  /// 0 iyi, 1 bugün, 2 sulanmalı
  final int state;
  final String? photo;
  final File? file;
  final List<DetailBar> bars;
  final int threshold;
  final String planTitle, planSub, fertTitle, fertSub, waterLabel;
  final bool notify;
  final DetailAnalysis? analysis;
  final List<DetailEvent> history;
  final VoidCallback? onBack, onMenu, onToggleNotify, onFertilize, onAsk, onWater;

  /// Sulama planı satırına dokununca akıllı sulama paneli (eski Sulama sekmesi) açılır.
  final VoidCallback? onSulama;

  static const _plan = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M17 5H7C5.067 5 3.5 6.567 3.5 8.5V17C3.5 18.933 5.067 20.5 7 20.5H17C18.933 20.5 20.5 18.933 20.5 17V8.5C20.5 6.567 18.933 5 17 5Z" stroke="#1F6E8C" stroke-width="1.7"/><path d="M3.5 10H20.5M8 3V6.5M16 3V6.5" stroke="#1F6E8C" stroke-width="1.7" stroke-linecap="round"/></svg>';
  static const _fert = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M8 10H14L15 20C15 20.6 14.6 21 14 21H8C7.4 21 7 20.6 7 20L8 10Z" stroke="#4E7A5E" stroke-width="1.7" stroke-linejoin="round"/><path d="M9 10V7H13V10M8 4H14.5L16.5 5.5L14.5 7H8V4Z" stroke="#4E7A5E" stroke-width="1.7" stroke-linejoin="round"/></svg>';

  @override
  Widget build(BuildContext context) {
    const stFg = [Color(0xFF2F7A58), Color(0xFFB45309), AkC.red];
    final o = insights.isEmpty ? 0.0 : insights.fold<double>(0, (a, i) => a + 34 + textH17(i.text) + 10) + 4;
    final jY = (analysis != null ? 1080.0 : 972.0) + o;
    final histY = jY + (journal != null ? 142 : 0);
    final height = histY + 38 + history.length * 44.0 + 80;
    return AkScreen(
      height: height,
      background: vgrad([(0, AkC.mintTop), (0.25 * 1330 / height, AkC.mintMid), (0.29 * 1330 / height, Colors.white), (1, Colors.white)]),
      bottom: _actions(),
      bottomHeight: 96,
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(330, 46, circleBtn(AkI.more, onMenu)),
        P(70, 110, Container(width: 250, height: 250, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.65), shape: BoxShape.circle))),
        P(125, 362, ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
          child: Container(width: 140, height: 16, decoration: BoxDecoration(color: const Color(0xFF1E5C3A).withValues(alpha: 0.15), borderRadius: const BorderRadius.all(Radius.elliptical(70, 8)))),
        )),
        if (file != null)
          P(85, 120, ClipOval(child: SizedBox(width: 220, height: 220, child: plantImg(null, file: file, fit: BoxFit.cover))))
        else
          P(95, 100, SizedBox(width: 200, height: 270, child: plantImg(photo))),
        P(0, 128, SizedBox(width: 342, child: Align(alignment: Alignment.centerRight, child: badge(status, fg: stFg[state], dot: stFg[state], shadow: [sh(0.10, 12, 4)])))),
        P(16, 392, SizedBox(width: health != null ? 270 : 358, child: t(name, 30, w7, AkC.ink, maxLines: 1))),
        if (health != null) P(300, 382, GestureDetector(onTap: onHealth, child: healthRing(health!.$1, health!.$2))),
        P(16, 432, SizedBox(width: 358, child: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 13, fontStyle: FontStyle.italic, color: AkC.muted, letterSpacing: 0)))),
        P(16, 468, _stat('Toprak nemi', moisture, AkC.blue, const Color(0xFFE8F9FC), 18)),
        P(138, 468, _stat('Eşik / hedef', thresholdTarget, AkC.orange, const Color(0xFFFFF4E2), 15)),
        P(260, 468, _stat('Son sulama', lastWater, const Color(0xFF3FAE7E), const Color(0xFFE6F6EE), 15)),
        for (var i = 0; i < insights.length; i++) P(16, 570 + insights.take(i).fold<double>(0, (a, x) => a + 34 + textH17(x.text) + 10), insightCard(insights[i])),
        P(16, 570 + o, _chart()),
        P(16, 792 + o, GestureDetector(behavior: HitTestBehavior.opaque, onTap: onSulama, child: _row(const Color(0xFFE8F9FC), _plan, planTitle, planSub, akToggle(notify, onToggleNotify), 294, 23))),
        P(16, 878 + o, _row(const Color(0xFFE8EDE5), _fert, fertTitle, fertSub, _saveBtn(), 270, 22)),
        if (analysis != null) P(16, 964 + o, _analysis(analysis!)),
        if (journal != null) ...[
          P(16, jY, t('Bitki günlüğü', 16, w6, AkC.ink)),
          P(0, jY - 2, SizedBox(width: 374, child: Align(alignment: Alignment.centerRight, child: GestureDetector(onTap: onAddPhoto, child: badge('+ Fotoğraf', bg: const Color(0xFFE6F6EE), fg: AkC.link, size: 12))))),
          P(16, jY + 32, SizedBox(
            width: 358,
            height: 96,
            child: journal!.isEmpty
                ? GestureDetector(
                    onTap: onAddPhoto,
                    child: Container(
                      decoration: BoxDecoration(color: const Color(0xFFF4F8F5), borderRadius: BorderRadius.circular(18), border: Border.all(color: AkC.line)),
                      alignment: Alignment.center,
                      child: t('Haftada bir fotoğraf ekle; büyümesini zaman içinde izle.', 13, w5, AkC.muted, align: TextAlign.center),
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: journal!.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => onOpenJournal?.call(i),
                      child: SizedBox(
                        width: 78,
                        child: Column(children: [
                          ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(journal![i].$1, width: 78, height: 74, fit: BoxFit.cover)),
                          const SizedBox(height: 4),
                          t(journal![i].$2, 11, w5, AkC.muted, maxLines: 1),
                        ]),
                      ),
                    ),
                  ),
          )),
        ],
        P(16, histY, t('Bakım geçmişi', 16, w6, AkC.ink)),
        if (history.isEmpty) P(16, histY + 34, t('Henüz kayıt yok', 13, w4, AkC.muted)),
        for (var i = 0; i < history.length; i++) ...[
          P(22, histY + 38 + i * 44, Container(width: 10, height: 10, decoration: BoxDecoration(color: history[i].color, shape: BoxShape.circle))),
          if (i < history.length - 1) P(26, histY + 50 + i * 44, Container(width: 2, height: 34, color: AkC.line)),
          P(44, histY + 32 + i * 44, SizedBox(width: 320, child: t(history[i].title, 13, w6, AkC.ink, maxLines: 1))),
          P(44, histY + 50 + i * 44, SizedBox(width: 320, child: t(history[i].sub, 12, w4, AkC.muted, maxLines: 1))),
        ],
      ],
    );
  }

  Widget _stat(String label, String value, Color c, Color bg, double size) => Container(
        width: 114,
        height: 84,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Stack(children: [
          P(14, 14, t(label, 11, w5, AkC.body)),
          P(14, 40, SizedBox(width: 96, child: t(value, size, w7, c, maxLines: 1))),
        ]),
      );

  Widget _chart() {
    const bottom = 171.0; // çubuk tabanı (kart içi)
    const k = 1.5; // %1 = 1.5 px
    return Container(
      width: 358,
      height: 206,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [sh(0.06, 18, 6)]),
      child: Stack(children: [
        P(18, 16, t('Son 7 gün nem', 15, w6, AkC.ink)),
        P(0, 19, SizedBox(width: 340, child: t('– – eşik %$threshold', 11, w6, AkC.red, align: TextAlign.right))),
        if (bars.isEmpty) P(0, 96, SizedBox(width: 358, child: t('Sensör bağlanınca nem geçmişi burada görünür', 12, w5, AkC.muted, align: TextAlign.center))),
        for (var i = 0; i < bars.length && i < 7; i++) ...[
          P(22 + i * 46.0, bottom - (bars[i].value.clamp(4, 100) * k), Container(
            width: 28,
            height: bars[i].value.clamp(4, 100) * k,
            decoration: BoxDecoration(color: bars[i].today ? AkC.orange : const Color(0xFFCDEFE0), borderRadius: BorderRadius.circular(9)),
          )),
          P(8 + i * 46.0, bottom - bars[i].value.clamp(4, 100) * k - 15, SizedBox(width: 56, child: t('${bars[i].value}', 10, w6, bars[i].today ? AkC.red : AkC.body, align: TextAlign.center))),
          P(8 + i * 46.0, 178, SizedBox(width: 56, child: t(bars[i].label, 10, bars[i].today ? w6 : w5, bars[i].today ? AkC.ink : AkC.muted, align: TextAlign.center))),
        ],
        if (bars.isNotEmpty) P(18, bottom - threshold * k, CustomPaint(size: const Size(320, 1.2), painter: _Dash())),
      ]),
    );
  }

  Widget _row(Color bg, String icon, String title, String sub, Widget trailing, double tx, double ty) => Container(
        width: 358,
        height: 74,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(22)),
        child: Stack(children: [
          P(18, 25, svgS(icon)),
          P(54, 16, SizedBox(width: tx - 60, child: t(title, 15, w6, AkC.ink, maxLines: 1))),
          P(54, 40, SizedBox(width: tx - 60, child: t(sub, 12, w4, AkC.body, maxLines: 1))),
          P(tx, ty, trailing),
        ]),
      );

  Widget _saveBtn() => GestureDetector(
        onTap: onFertilize,
        child: Container(
          width: 76,
          height: 29,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          alignment: Alignment.center,
          child: t('+ Kaydet', 12, w6, AkC.ink),
        ),
      );

  Widget _analysis(DetailAnalysis a) => GestureDetector(onTap: a.onTap, child: Container(
        width: 358,
        height: 96,
        decoration: BoxDecoration(color: const Color(0xFFFAEBE0), borderRadius: BorderRadius.circular(22)),
        child: Stack(children: [
          P(14, 14, ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(width: 68, height: 68, color: Colors.white, child: plantImg(a.photo, file: a.file, fit: BoxFit.cover)),
          )),
          P(96, 16, t(a.date, 11, w5, const Color(0xFF8A5A3C))),
          P(96, 34, SizedBox(width: 248, child: t(a.title, 16, w7, AkC.ink, maxLines: 1))),
          P(96, 60, GestureDetector(
            onTap: onAsk,
            child: Container(
              height: 27,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: AkC.orange, borderRadius: BorderRadius.circular(12)),
              alignment: Alignment.center,
              child: t("Çiko'ya sor", 12, w6, Colors.white),
            ),
          )),
        ]),
      ));

  Widget _actions() => Container(
        width: kW,
        height: 96,
        decoration: BoxDecoration(gradient: vgrad([(0, Colors.white.withValues(alpha: 0)), (0.35, Colors.white), (1, Colors.white)])),
        child: Stack(children: [
          P(16, 24, AkPill('Gübre', width: 120, primary: false, outlined: true, fontSize: 15, onTap: onFertilize)),
          P(148, 24, AkPill(waterLabel, width: 226, icon: AkI.dropWhite, onTap: onWater)),
        ]),
      );
}

class _Dash extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AkC.red
      ..strokeWidth = 1.2;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(Offset(x, 0), Offset((x + 5).clamp(0, size.width), 0), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
