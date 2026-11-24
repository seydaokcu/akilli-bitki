// Seçenek 1 · Sulama: panel (108:50), canlı sulama (108:162), ESP32 bağlı değil (110:362), eşik ayarı.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ak_kit.dart';
import 'disease_screens.dart' show textH;

const _sky = Color(0xFFCDEFFA);
const _teal = Color(0xFF1F6E8C);

class WSensor {
  const WSensor({
    required this.index,
    required this.plant,
    required this.moisture,
    required this.threshold,
    required this.warn,
    required this.valve,
    this.photo,
    this.file,
    this.onWater,
    this.onThreshold,
  });
  final int index;
  final String plant, valve;
  final double moisture, threshold;
  final bool warn;
  final String? photo;
  final File? file;
  final VoidCallback? onWater, onThreshold;
}

/// Sensör geçmişinden çıkan uyarı (Akıllı uyarılar).
class WInsight {
  const WInsight({required this.plant, required this.title, required this.text, required this.severity, this.onAsk});
  final String plant, title, text;

  /// 0 bilgi, 1 dikkat, 2 uyarı
  final int severity;
  final VoidCallback? onAsk;
}

Widget insightCard(WInsight i, {double width = 358}) {
  const bg = [Color(0xFFE8F9FC), Color(0xFFFFF4E2), Color(0xFFFDEBDD)];
  const fg = [_teal, Color(0xFFB45309), AkC.red];
  final icon = i.severity == 0
      ? '<svg width="20" height="20" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="11" cy="11" r="8.25" stroke="#1F6E8C" stroke-width="1.65"/><path d="M11 6.5V11L14 13" stroke="#1F6E8C" stroke-width="1.65" stroke-linecap="round"/></svg>'
      : '<svg width="20" height="20" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M11 3L20 18.5H2L11 3Z" stroke="${i.severity == 2 ? '#C2410C' : '#B45309'}" stroke-width="1.65" stroke-linejoin="round"/><path d="M11 9V13" stroke="${i.severity == 2 ? '#C2410C' : '#B45309'}" stroke-width="1.65" stroke-linecap="round"/><circle cx="11" cy="15.6" r="1" fill="${i.severity == 2 ? '#C2410C' : '#B45309'}"/></svg>';
  return Container(
    width: width,
    padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
    decoration: BoxDecoration(color: bg[i.severity], borderRadius: BorderRadius.circular(18)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 1), child: svgS(icon)),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          t('${i.plant} · ${i.title}', 14, w6, fg[i.severity], maxLines: 1),
          const SizedBox(height: 3),
          t(i.text, 12, w4, AkC.body2, height: 17),
        ]),
      ),
      if (i.onAsk != null)
        GestureDetector(
          onTap: i.onAsk,
          child: Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: t('Çiko', 12, w6, AkC.ink),
          ),
        ),
    ]),
  );
}

class WateringPanelView extends StatelessWidget {
  const WateringPanelView({super.key, required this.host, required this.sensors, required this.decisionTitle, required this.decisionText, this.onNav, this.onBack, this.onAuto, this.insights = const [], this.vacation, this.vacationSub, this.onVacation, this.water});
  final String host, decisionTitle, decisionText;

  /// Tatil modu anahtarı (null ise gizli).
  final bool? vacation;
  final String? vacationSub;
  final VoidCallback? onVacation;

  /// Su tüketimi özeti: (başlık, alt satır), ör. ("Bu ay ~3,2 L", "18 sulama · 12 otomatik").
  final (String, String)? water;
  final List<WSensor> sensors;
  final List<WInsight> insights;
  /// null ise alt menü yok (bitki detayından açılan sayfa).
  final ValueChanged<int>? onNav;

  /// Geri düğmesi; sayfa olarak açıldığında "Sulama" etiketinin yerine çıkar.
  final VoidCallback? onBack;
  final VoidCallback? onAuto;

  static const _alert = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M11 19.25C15.5563 19.25 19.25 15.5563 19.25 11C19.25 6.44365 15.5563 2.75 11 2.75C6.44365 2.75 2.75 6.44365 2.75 11C2.75 15.5563 6.44365 19.25 11 19.25Z" stroke="#EB8E2C" stroke-width="1.65"/><path d="M11 6.41666V11.9167" stroke="#EB8E2C" stroke-width="1.65" stroke-linecap="round"/><circle cx="11" cy="15.125" r="1.1" fill="#EB8E2C"/></svg>';

  @override
  Widget build(BuildContext context) {
    final v = vacation != null ? 84.0 : 0.0;
    final wH = water != null ? 84.0 : 0.0;
    final endY = 334 + v + sensors.length * 246.0 + wH;
    final insH = [for (final i in insights) 34 + textH17(i.text) + 10];
    final insTotal = insights.isEmpty ? 0.0 : 32 + insH.fold<double>(0, (a, b) => a + b);
    final height = endY + insTotal + 27 + 30 + kNavLayerH;
    return AkScreen(
      height: height,
      background: vgrad([(0, _sky), (0.22 * 1180 / height, const Color(0xFFEEF9FC)), (0.27 * 1180 / height, Colors.white), (1, Colors.white)]),
      bottom: onNav == null ? null : navLayer(3, onNav!),
      bottomHeight: onNav == null ? 0 : kNavLayerH,
      children: [
        P(213, 44, ill('sensor', w: 171, h: 108)),
        onBack == null
            ? P(16, 48, t('Sulama', 14, w5, _teal))
            : P(8, 36, GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onBack,
                child: Padding(padding: const EdgeInsets.all(8), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _teal), const SizedBox(width: 6), t('Bitkiye dön', 14, w6, _teal)])),
              )),
        P(16, 70, t('Akıllı sulama', 28, w7, AkC.ink)),
        P(16, 116, badge('ESP32 bağlı · $host', fg: const Color(0xFF2F7A58), dot: AkC.green)),
        P(16, 172, Container(
          width: 358,
          height: 70,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [sh(0.06, 16, 6)]),
          child: Stack(children: [
            P(18, 14, t('Otomatik sulama', 15, w6, AkC.ink)),
            P(18, 38, t('Nem eşiğin altına düşünce sular · 30 sn döngü', 12, w4, AkC.muted)),
            P(294, 21, akToggle(true, onAuto)),
          ]),
        )),
        if (vacation != null)
          P(16, 256, GestureDetector(
            onTap: onVacation,
            child: Container(
              width: 358,
              height: 70,
              decoration: BoxDecoration(color: vacation! ? const Color(0xFFFFF4E2) : Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [sh(0.06, 16, 6)]),
              child: Stack(children: [
                P(18, 14, t(vacation! ? 'Tatil modu açık' : 'Tatil modu', 15, w6, vacation! ? const Color(0xFFB45309) : AkC.ink)),
                P(18, 38, SizedBox(width: 260, child: t(vacationSub ?? 'Eşikleri %5 yükseltir, bitkiler daha erken sulanır', 12, w4, AkC.muted, maxLines: 1))),
                P(294, 21, akToggle(vacation!, onVacation)),
              ]),
            ),
          )),
        P(16, 256 + v, Container(
          width: 358,
          height: 62,
          decoration: BoxDecoration(color: const Color(0xFFFFF4E2), borderRadius: BorderRadius.circular(18)),
          child: Stack(children: [
            P(16, 20, svgS(_alert)),
            P(48, 12, SizedBox(width: 296, child: t(decisionTitle, 14, w6, AkC.ink, maxLines: 1))),
            P(48, 34, SizedBox(width: 296, child: t(decisionText, 12, w4, const Color(0xFF8A5A3C), maxLines: 1))),
          ]),
        )),
        for (var i = 0; i < sensors.length; i++) P(16, 334 + v + i * 246.0, _card(sensors[i])),
        if (water != null)
          P(16, 334 + v + sensors.length * 246.0 - 2, Container(
            width: 358,
            height: 70,
            decoration: BoxDecoration(color: const Color(0xFFE8F9FC), borderRadius: BorderRadius.circular(20)),
            child: Stack(children: [
              P(16, 23, svgS(AkI.navDrop(AkC.blue))),
              P(52, 14, SizedBox(width: 290, child: t(water!.$1, 15, w6, _teal, maxLines: 1))),
              P(52, 38, SizedBox(width: 290, child: t(water!.$2, 12, w4, AkC.body, maxLines: 1))),
            ]),
          )),
        if (insights.isNotEmpty) P(16, endY + 2, t('Akıllı uyarılar', 16, w6, AkC.ink)),
        for (var i = 0; i < insights.length; i++) P(16, endY + 32 + insH.take(i).fold<double>(0, (a, b) => a + b), insightCard(insights[i])),
        P(16, endY + insTotal + 2, badge("10 sn'de bir yenileniyor", bg: const Color(0xFFF4F8F5), fg: AkC.body, dot: AkC.blue)),
      ],
    );
  }

  Widget _card(WSensor s) {
    final fg = s.warn ? AkC.red : const Color(0xFF2F7A58);
    final mark = 18 + 322 * (s.threshold.clamp(0, 100) / 100);
    return Container(
      width: 358,
      height: 232,
      decoration: BoxDecoration(color: s.warn ? const Color(0xFFFFF7F0) : const Color(0xFFF2FAF6), borderRadius: BorderRadius.circular(24), border: Border.all(color: s.warn ? const Color(0xFFF6D2B5) : const Color(0xFFD7EEE2))),
      child: Stack(children: [
        if (s.file != null)
          P(250, 22, ClipOval(child: SizedBox(width: 92, height: 92, child: Image.file(s.file!, fit: BoxFit.cover))))
        else
          P(238, 14, SizedBox(width: 110, height: 140, child: plantImg(s.photo))),
        P(18, 18, t('SENSÖR ${s.index}', 11, w6, AkC.muted)),
        P(18, 36, SizedBox(width: 210, child: t(s.plant, 20, w7, AkC.ink, maxLines: 1))),
        P(18, 66, t('%${s.moisture.round()}', 44, w7, fg)),
        P(s.moisture.round() >= 100 ? 140 : 114, 84, badge(s.warn ? 'Sulanmalı' : 'İyi', bg: s.warn ? const Color(0xFFFDEBDD) : const Color(0xFFE2F5EA), fg: fg, dot: s.warn ? AkC.red : AkC.green)),
        P(18, 132, Container(width: 322, height: 10, decoration: BoxDecoration(color: AkC.line, borderRadius: BorderRadius.circular(5)))),
        P(18, 132, Container(width: 322 * (s.moisture.clamp(0, 100) / 100), height: 10, decoration: BoxDecoration(color: s.warn ? AkC.orange : AkC.blue, borderRadius: BorderRadius.circular(5)))),
        P(mark - 1.5, 128, Container(width: 3, height: 18, decoration: BoxDecoration(color: AkC.ink, borderRadius: BorderRadius.circular(2)))),
        P(mark - 40, 148, SizedBox(width: 80, child: t('eşik %${s.threshold.round()}', 11, w5, AkC.body, align: TextAlign.center))),
        P(18, 172, SizedBox(width: 322, child: t(s.valve, 12, w4, AkC.muted, maxLines: 1))),
        P(18, 190, _small('Manuel sula', true, 105, s.onWater)),
        P(142, 190, _small('Eşik ayarla', false, 99, s.onThreshold)),
      ]),
    );
  }

  Widget _small(String label, bool primary, double w, VoidCallback? onTap) => Container(
        width: w,
        height: primary ? 36 : 38,
        decoration: BoxDecoration(color: primary ? AkC.orange : Colors.white, borderRadius: BorderRadius.circular(20), border: primary ? null : Border.all(color: AkC.line)),
        child: tap(Center(child: t(label, 13, w6, primary ? Colors.white : AkC.ink)), onTap, radius: 20),
      );
}

// ─────────────────────────── Canlı sulama ───────────────────────────

class LiveWateringView extends StatelessWidget {
  const LiveWateringView({
    super.key,
    required this.plant,
    required this.sensorId,
    required this.start,
    required this.current,
    required this.target,
    required this.elapsed,
    required this.started,
    this.photo,
    this.file,
    this.onBack,
    this.onStop,
  });
  final String plant, elapsed;
  final int sensorId;
  final double start, current, target;
  final bool started;
  final String? photo;
  final File? file;
  final VoidCallback? onBack, onStop;

  @override
  Widget build(BuildContext context) {
    final p = target <= start ? 0.0 : ((current - start) / (target - start)).clamp(0.0, 1.0);
    return AkScreen(
      height: 844,
      background: vgrad([(0, _sky), (0.55, const Color(0xFFF0FAFD)), (1, Colors.white)]),
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(0, 56, SizedBox(width: 374, child: Align(alignment: Alignment.centerRight, child: badge('CANLI · Sensör $sensorId', fg: _teal, dot: AkC.blue)))),
        P(16, 108, SizedBox(width: 358, child: t('$plant sulanıyor', 24, w7, AkC.ink, align: TextAlign.center, maxLines: 1))),
        P(60, 158, Container(width: 270, height: 270, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.7), shape: BoxShape.circle))),
        P(66, 164, SizedBox(width: 258, height: 258, child: TweenAnimationBuilder<double>(
          tween: Tween(end: p),
          duration: const Duration(milliseconds: 600),
          builder: (_, v, __) => CustomPaint(painter: _Ring(v)),
        ))),
        if (file != null)
          P(115, 213, ClipOval(child: SizedBox(width: 160, height: 160, child: Image.file(file!, fit: BoxFit.cover))))
        else
          P(130, 196, SizedBox(width: 130, height: 170, child: plantImg(photo))),
        P(0, 442, SizedBox(width: kW, child: t('%${current.round()}', 48, w7, AkC.ink, align: TextAlign.center))),
        P(0, 500, SizedBox(width: kW, child: t('Başlangıç %${start.round()}  →  hedef %${target.round()}', 14, w5, AkC.body, align: TextAlign.center))),
        P(16, 548, _state('Vana $sensorId', started ? 'Açık' : 'Açılıyor…', AkC.blue)),
        P(140, 548, _state('Pompa', started ? 'Çalışıyor' : 'Bekliyor', AkC.blue)),
        P(264, 548, _state('Süre', '$elapsed / 01:00', AkC.ink, size: 13)),
        P(0, 640, SizedBox(width: kW, child: t("Hedefe ulaşınca ya da 01:00'da kendiliğinden durur.", 13, w4, AkC.body, align: TextAlign.center))),
        P(16, 756, Container(
          width: 358,
          height: 60,
          decoration: BoxDecoration(color: AkC.ink, borderRadius: BorderRadius.circular(30), boxShadow: [sh(0.20, 18, 8)]),
          child: tap(
            Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (onStop == null)
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                else
                  Container(width: 14, height: 14, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 10),
                t('Sulamayı durdur', 16, w6, Colors.white),
              ]),
            ),
            onStop,
            radius: 30,
          ),
        )),
      ],
    );
  }

  Widget _state(String label, String value, Color c, {double size = 15}) => Container(
        width: 110,
        height: 70,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [sh(0.05, 14, 5)]),
        child: Stack(children: [
          P(14, 13, t(label, 11, w5, AkC.muted)),
          P(14, 36, SizedBox(width: 90, child: t(value, size, w6, c, maxLines: 1))),
        ]),
      );
}

class _Ring extends CustomPainter {
  _Ring(this.v);
  final double v;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(14, 14, size.width - 28, size.height - 28);
    canvas.drawArc(r, 0, math.pi * 2, false, Paint()
      ..color = const Color(0xFFDCEFF6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14);
    if (v <= 0) return;
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false, Paint()
      ..shader = const SweepGradient(colors: [AkC.blue, Color(0xFF6FD0F2)], transform: GradientRotation(-math.pi / 2)).createShader(r)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 14);
  }

  @override
  bool shouldRepaint(_Ring old) => old.v != v;
}

// ─────────────────────────── ESP32 bağlı değil ───────────────────────────

class WateringOfflineView extends StatelessWidget {
  const WateringOfflineView({super.key, required this.ip, required this.reconnecting, required this.demo, this.onNav, this.onBack, this.onReconnect});
  final TextEditingController ip;
  final bool reconnecting;

  /// (etiket, değer) · örnek veri kartları
  final List<(String, String)> demo;
  /// null ise alt menü yok (bitki detayından açılan sayfa).
  final ValueChanged<int>? onNav;

  /// Geri düğmesi; sayfa olarak açıldığında "Sulama" etiketinin yerine çıkar.
  final VoidCallback? onBack;
  final VoidCallback? onReconnect;

  static const _wifi = '<svg width="26" height="26" viewBox="0 0 26 26" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M2.16699 9.75C8.12533 4.33333 17.8753 4.33333 23.8337 9.75M5.95866 13.5417C9.96699 9.96667 16.0337 9.96667 20.042 13.5417M9.75033 17.3333C11.592 15.8167 14.4087 15.8167 16.2503 17.3333" stroke="#87938D" stroke-width="1.84167" stroke-linecap="round"/><circle cx="13" cy="21.125" r="1.52" fill="#87938D"/><path d="M4.33301 3.25L21.6663 22.75" stroke="#C2410C" stroke-width="1.95" stroke-linecap="round"/></svg>';

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, _sky), (0.45, Colors.white), (1, Colors.white)]),
      bottom: onNav == null ? null : navLayer(3, onNav!),
      bottomHeight: onNav == null ? 0 : kNavLayerH,
      children: [
        onBack == null
            ? P(16, 48, t('Sulama', 14, w5, _teal))
            : P(8, 36, GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onBack,
                child: Padding(padding: const EdgeInsets.all(8), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _teal), const SizedBox(width: 6), t('Bitkiye dön', 14, w6, _teal)])),
              )),
        P(16, 70, t('Akıllı sulama', 28, w7, AkC.ink)),
        P(16, 116, Container(
          width: 358,
          height: 40,
          padding: const EdgeInsets.only(left: 14),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(color: const Color(0xFFFFF4E2), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF6D2B5))),
          child: t('Örnek veri — gerçek ölçüm değil', 13, w6, const Color(0xFFB5651D)),
        )),
        P(125, 176, ill('filiz_duz', w: 136, h: 150)),
        P(268, 190, Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [sh(0.10, 12, 4)]),
          alignment: Alignment.center,
          child: svgS(_wifi),
        )),
        P(0, 344, SizedBox(width: kW, child: t('Sulama cihazına bağlanamadım', 22, w7, AkC.ink, align: TextAlign.center))),
        P(30, 382, SizedBox(width: 330, child: t('Telefon ve ESP32 aynı Wi-Fi ağında olmalı. Bağlanana kadar manuel sulama ve eşik ayarı kapalı.', 14, w4, AkC.body, align: TextAlign.center, height: 21))),
        P(16, 452, AkField(label: 'ESP32 adresi', controller: ip, keyboard: TextInputType.url, hint: '192.168.1.100')),
        P(16, 548, AkPill('Yeniden bağlan', width: 358, loading: reconnecting, onTap: onReconnect)),
        for (var i = 0; i < demo.length && i < 2; i++)
          P(16 + i * 187.0, 624, Opacity(
            opacity: 0.85,
            child: Container(
              width: 171,
              height: 74,
              decoration: BoxDecoration(color: const Color(0xFFF1F5F2), borderRadius: BorderRadius.circular(18)),
              child: Stack(children: [
                P(14, 12, SizedBox(width: 150, child: t(demo[i].$1, 11, w5, AkC.muted, maxLines: 1))),
                P(14, 32, t(demo[i].$2, 22, w7, const Color(0xFF9AA7A0))),
                P(117, 40, Container(
                  width: 40,
                  height: 17,
                  decoration: BoxDecoration(color: const Color(0xFFFFF4E2), borderRadius: BorderRadius.circular(8)),
                  alignment: Alignment.center,
                  child: t('örnek', 10, w6, const Color(0xFFB5651D)),
                )),
              ]),
            ),
          )),
      ],
    );
  }
}

// ─────────────────────────── Eşik ayarı ───────────────────────────

/// Figma'da ayrı çizimi yok; sulama panelinin diliyle.
class ThresholdView extends StatelessWidget {
  const ThresholdView({super.key, required this.sensor, required this.plant, required this.value, required this.onChanged, this.onCancel, this.onSave, this.saving = false});
  final int sensor;
  final String plant;
  final double value;
  final bool saving;
  final ValueChanged<double> onChanged;
  final VoidCallback? onCancel, onSave;

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, _sky), (0.4, Colors.white), (1, Colors.white)]),
      children: [
        P(16, 46, circleBtn(AkI.back(), onCancel)),
        P(0, 58, IgnorePointer(child: SizedBox(width: kW, child: t('Eşik ayarı', 16, w6, AkC.ink, align: TextAlign.center)))),
        P(213, 110, ill('sensor', w: 171, h: 108)),
        P(16, 120, t('SENSÖR $sensor', 11, w6, AkC.muted)),
        P(16, 138, SizedBox(width: 200, child: t(plant, 24, w7, AkC.ink, maxLines: 2))),
        P(16, 250, Container(
          width: 358,
          height: 210,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [sh(0.06, 18, 6)]),
          child: Stack(children: [
            P(0, 22, SizedBox(width: 358, child: t('%${value.round()}', 48, w7, AkC.blue, align: TextAlign.center))),
            P(0, 84, SizedBox(width: 358, child: t('Nem bu değerin altına düşünce sulanır', 13, w5, AkC.body, align: TextAlign.center))),
            P(10, 112, SizedBox(
              width: 338,
              child: SliderTheme(
                data: SliderThemeData(
                  trackHeight: 10,
                  activeTrackColor: AkC.blue,
                  inactiveTrackColor: AkC.line,
                  thumbColor: Colors.white,
                  overlayColor: AkC.blue.withValues(alpha: 0.12),
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13, elevation: 3),
                ),
                child: Slider(value: value, min: 10, max: 90, divisions: 80, onChanged: onChanged),
              ),
            )),
            P(24, 166, t('%10 · kuru sever', 11, w5, AkC.muted)),
            P(0, 166, SizedBox(width: 334, child: t('%90 · nemli sever', 11, w5, AkC.muted, align: TextAlign.right))),
          ]),
        )),
        P(16, 480, Container(
          width: 358,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFE8F9FC), borderRadius: BorderRadius.circular(18)),
          child: t('Sukulentler için %25–35, tropik yapraklılar için %40–50 iyi bir başlangıçtır. Hedef nem, eşiğin 20 puan üstüdür.', 13, w4, _teal, height: 19),
        )),
        P(16, 668, AkPill('Kaydet', width: 358, loading: saving, onTap: onSave)),
        P(16, 736, AkPill('Vazgeç', width: 358, primary: false, outlined: true, onTap: onCancel)),
      ],
    );
  }
}

/// insightCard içindeki 12 px metnin yüksekliği ("Çiko" düğmesine yer bırakarak).
double textH17(String s) => textH(s, 12, 17, 252);

