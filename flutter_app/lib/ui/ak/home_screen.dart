// Seçenek 1 · Ana sayfa "Bugün" (Figma 96:50).
import 'dart:io';

import 'package:flutter/material.dart';

import 'ak_kit.dart';

enum HomeTaskKind { water, smart, fertilize, treatment }

class HomeDay {
  const HomeDay(this.label, this.number, {this.selected = false, this.dot = false});
  final String label, number;
  final bool selected, dot;
}

class HomeTask {
  const HomeTask({required this.kind, required this.title, required this.sub, this.progressLabel = '', this.progress = 0, this.sensors = const [], this.onTap});
  final HomeTaskKind kind;
  final String title, sub, progressLabel;
  final double progress;

  /// Akıllı sulama kartı: (bitki, nem %, eşik altında mı)
  final List<(String, double, bool)> sensors;
  final VoidCallback? onTap;
}

class HomePlant {
  const HomePlant({required this.name, required this.value, required this.state, this.photo, this.file, this.onTap});
  final String name, value;

  /// 0 iyi, 1 bugün, 2 susadı
  final int state;
  final String? photo;
  final File? file;
  final VoidCallback? onTap;
}

class HomeView extends StatelessWidget {
  const HomeView({
    super.key,
    required this.dateLabel,
    required this.dayName,
    required this.days,
    required this.title,
    required this.subtitle,
    required this.tasks,
    required this.plants,
    required this.chip,
    required this.onChip,
    required this.onNav,
    this.streak,
    this.hasNotification = false,
    this.onBell,
    this.onCalendar,
    this.onAllPlants,
    this.onDay,
  });

  final String dateLabel, dayName, title, subtitle;
  final List<HomeDay> days;
  final List<HomeTask> tasks;
  final List<HomePlant> plants;
  final int chip;
  final ValueChanged<int> onChip, onNav;
  final ValueChanged<int>? onDay;
  final int? streak;
  final bool hasNotification;
  final VoidCallback? onBell, onAllPlants;

  /// Bakım takvimi (zilin solundaki düğme).
  final VoidCallback? onCalendar;

  static const _chipLabels = ['Tümü', 'Sulama', 'Gübre', 'Kontrol'];
  static const _chipW = [109.0, 126.0, 118.0, 126.0];

  bool _visible(HomeTask tk) => switch (chip) {
        1 => tk.kind == HomeTaskKind.water || tk.kind == HomeTaskKind.smart,
        2 => tk.kind == HomeTaskKind.fertilize,
        3 => tk.kind == HomeTaskKind.treatment,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final shown = tasks.where(_visible).toList();
    final cardsEnd = shown.isEmpty ? 476 + 70.0 : 476 + shown.length * 131.0 - 17;
    final plantsY = cardsEnd + 25;
    final height = plantsY + 34 + 104 + 140;

    return AkScreen(
      height: height,
      background: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, 297 / height, 342 / height, 1],
        colors: const [AkC.mintTop, AkC.mintMid, Colors.white, Colors.white],
      ),
      bottom: navLayer(0, onNav),
      bottomHeight: kNavLayerH,
      children: [
        P(16, 40, t(dateLabel, 14, w5, const Color(0xFF2E4F43))),
        P(16, 60, t(dayName, 28, w6, AkC.ink)),
        if (onCalendar != null)
          P(278, 46, circleBtn('<svg width="22" height="22" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M17 5H7C5.067 5 3.5 6.567 3.5 8.5V17C3.5 18.933 5.067 20.5 7 20.5H17C18.933 20.5 20.5 18.933 20.5 17V8.5C20.5 6.567 18.933 5 17 5Z" stroke="#1E3B30" stroke-width="1.7"/><path d="M3.5 10H20.5M8 3V6.5M16 3V6.5" stroke="#1E3B30" stroke-width="1.7" stroke-linecap="round"/></svg>', onCalendar, opacity: 0.90)),
        P(330, 46, Stack(clipBehavior: Clip.none, children: [
          circleBtn(AkI.bell, onBell, opacity: 0.90),
          if (hasNotification)
            Positioned(left: 26, top: 10, child: IgnorePointer(child: Container(width: 9, height: 9, decoration: BoxDecoration(color: AkC.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5))))),
        ])),
        for (var i = 0; i < days.length && i < 6; i++) P(15 + i * 72 - 28, 126, _dayPill(days[i], i)),
        P(0, 184, IgnorePointer(child: ill('cicek_seridi', w: kW, h: 130))),
        P(0, 288, fadeToWhite(kW, 40)),
        P(16, 324, t(title, 22, w6, AkC.ink)),
        P(16, 355, t(subtitle, 12, w4, AkC.muted)),
        if (streak != null && streak! > 0)
          P(0, 330, SizedBox(
            width: 374,
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                height: 30,
                padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
                decoration: BoxDecoration(color: const Color(0xFFE9F8D9), borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [svgS(AkI.leafGreen), const SizedBox(width: 6), t('$streak gün seri', 12, w6, AkC.link)]),
              ),
            ),
          )),
        P(0, 382, SizedBox(
          width: kW,
          height: 78,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            itemCount: 4,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _chip(i),
          ),
        )),
        for (var i = 0; i < shown.length; i++) P(16, 476 + i * 131.0, _taskCard(shown[i])),
        if (shown.isEmpty)
          P(16, 476, Container(
            width: 358,
            height: 70,
            decoration: BoxDecoration(color: const Color(0xFFF4F8F5), borderRadius: BorderRadius.circular(22)),
            alignment: Alignment.center,
            child: t('Bu başlıkta bugün iş yok', 14, w5, AkC.muted),
          )),
        P(16, plantsY, t('Bitkilerim', 18, w6, AkC.ink)),
        P(300, plantsY - 4, tap(Padding(padding: const EdgeInsets.all(8), child: t('Tümü (${plants.length})', 13, w6, AkC.link)), onAllPlants, radius: 10)),
        P(0, plantsY + 34, SizedBox(
          width: kW,
          height: 110,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: plants.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => _plant(plants[i]),
          ),
        )),
      ],
    );
  }

  Widget _dayPill(HomeDay d, int i) {
    final on = d.selected;
    return GestureDetector(
      onTap: onDay == null ? null : () => onDay!(i),
      child: Container(
        width: 56,
        height: 66,
        decoration: BoxDecoration(
          color: on ? AkC.orange : const Color(0xFFF4FCF8).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [on ? sh(0.16, 16, 6) : sh(0.07, 14, 6)],
        ),
        child: Stack(children: [
          Positioned(left: 0, right: 0, top: 13, child: t(d.label, 14, w5, on ? Colors.white : AkC.ink, align: TextAlign.center)),
          Positioned(left: 0, right: 0, top: 35, child: t(d.number, 12, w4, on ? Colors.white : AkC.ink, align: TextAlign.center)),
          if (d.dot) Positioned(left: 25.5, top: 55, child: Container(width: 5, height: 5, decoration: BoxDecoration(color: on ? Colors.white : AkC.orange, shape: BoxShape.circle))),
        ]),
      ),
    );
  }

  Widget _chip(int i) {
    final on = chip == i;
    final icons = [_hands, _can, _spray, _mag];
    return GestureDetector(
      onTap: () => onChip(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: _chipW[i],
        height: 58,
        decoration: BoxDecoration(color: on ? AkC.orange : Colors.white, borderRadius: BorderRadius.circular(29), boxShadow: [on ? sh(0.16, 16, 6) : sh(0.07, 16, 6)]),
        padding: const EdgeInsets.only(left: 16),
        child: Row(children: [svgS(icons[i](on ? '#FFFFFF' : '#1E3B30')), const SizedBox(width: 10), t(_chipLabels[i], 15, w6, on ? Colors.white : AkC.ink)]),
      ),
    );
  }

  static const _taskStyle = {
    HomeTaskKind.water: (Color(0xFFE8F9FC), 'kova', Color(0xFF3DB2E0), Color(0xFFD0E6EE), Color(0xFF4BBDE6)),
    HomeTaskKind.smart: (Color(0xFFE6F6EE), 'sensor', Color(0xFF3FAE7E), Color(0xFFCFE9DC), Color(0xFF3FAE7E)),
    HomeTaskKind.fertilize: (Color(0xFFE8EDE5), 'sprey', Color(0xFF6E9D7E), Color(0xFFD6DFD3), Color(0xFF5E8E6E)),
    HomeTaskKind.treatment: (Color(0xFFFAEBE0), 'buyutec', Color(0xFFC46A2B), Color(0xFFF1D9C8), Color(0xFFEB8E2C)),
  };

  Widget _taskCard(HomeTask tk) {
    final st = _taskStyle[tk.kind]!;
    return GestureDetector(
      onTap: tk.onTap,
      child: Container(
        width: 358,
        height: 114,
        decoration: BoxDecoration(color: st.$1, borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned(left: 182, top: 0, child: IgnorePointer(child: ill(st.$2, w: 180, h: 114))),
          Positioned(left: 20, top: 18, child: t(tk.title, 17, w6, AkC.ink)),
          Positioned(left: 20, top: 44, child: SizedBox(width: 205, child: t(tk.sub, 12, w4, const Color(0xFF6E7B76), maxLines: 1))),
          if (tk.kind == HomeTaskKind.smart)
            for (var i = 0; i < tk.sensors.length && i < 2; i++) ...[
              Positioned(left: 20, top: 62 + i * 22.0, child: SizedBox(width: 40, child: t(tk.sensors[i].$1, 11, w5, AkC.ink, maxLines: 1))),
              Positioned(left: 60, top: 68 + i * 22.0, child: _bar(92, 5, tk.sensors[i].$2 / 100, const Color(0xFFCFE9DC), tk.sensors[i].$3 ? AkC.orange : const Color(0xFF3FAE7E))),
              Positioned(left: 160, top: 62 + i * 22.0, child: t('%${tk.sensors[i].$2.round()}', 11, w6, tk.sensors[i].$3 ? AkC.red : const Color(0xFF2F7A58))),
            ]
          else ...[
            Positioned(left: 20, top: 68, child: t(tk.progressLabel, 13, w6, st.$3)),
            Positioned(left: 20, top: 90, child: _bar(200, 4, tk.progress, st.$4, st.$5)),
          ],
        ]),
      ),
    );
  }

  Widget _bar(double w, double h, double v, Color track, Color fill) => SizedBox(
        width: w,
        height: h,
        child: Stack(children: [
          Container(width: w, height: h, decoration: BoxDecoration(color: track, borderRadius: BorderRadius.circular(h / 2))),
          Container(width: (w * v.clamp(0.0, 1.0)).clamp(h, w), height: h, decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(h / 2))),
        ]),
      );

  Widget _plant(HomePlant p) {
    const ring = [AkC.green, Color(0xFFB45309), AkC.red];
    const txt = [AkC.link, Color(0xFFB45309), AkC.red];
    return GestureDetector(
      onTap: p.onTap,
      child: SizedBox(
        width: 80,
        height: 104,
        child: Stack(children: [
          Positioned(left: 4, top: 0, child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: const Color(0xFFF3F7F4), shape: BoxShape.circle, border: Border.all(color: ring[p.state], width: 2.5)),
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
            child: plantImg(p.photo, file: p.file, fit: p.file != null ? BoxFit.cover : BoxFit.contain),
          )),
          Positioned(left: -10, right: -10, top: 78, child: t(p.name, 12, w6, AkC.ink, align: TextAlign.center, maxLines: 1)),
          Positioned(left: 0, right: 0, top: 93, child: t(p.value, 11, w5, txt[p.state], align: TextAlign.center)),
        ]),
      ),
    );
  }
}

String _hands(String c) => '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M12 12V7M12 9C12 6.5 10 5 7.5 5.3C7.5 7.8 9.4 9.4 12 9ZM12 8C12 5.8 13.8 4.3 16.4 4.6C16.2 7 14.3 8.4 12 8Z" stroke="$c" stroke-width="1.4" stroke-linejoin="round"/><path d="M3 13L6.5 16.5C7.2 17.2 8.1 17.6 9 17.6H11.5M11.5 17.6V20M11.5 17.6L9 15M21 13L17.5 16.5C16.8 17.2 15.9 17.6 15 17.6H12.5M12.5 17.6V20M12.5 17.6L15 15" stroke="$c" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/></svg>';
String _can(String c) => '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M6 9H15V18C15 19.1 14.1 20 13 20H8C6.9 20 6 19.1 6 18V9Z" stroke="$c" stroke-width="1.4"/><path d="M15 12L20 8.5M20 8.5L21 9.8M20 8.5L19 7.3" stroke="$c" stroke-width="1.4" stroke-linecap="round"/><path d="M8 9C8 6.8 9.3 5.5 10.5 5.5C11.7 5.5 13 6.8 13 9" stroke="$c" stroke-width="1.4"/></svg>';
String _spray(String c) => '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M8 10H14L15 20C15 20.6 14.6 21 14 21H8C7.4 21 7 20.6 7 20L8 10Z" stroke="$c" stroke-width="1.4" stroke-linejoin="round"/><path d="M9 10V7H13V10M8 4H14.5L16.5 5.5L14.5 7H8V4Z" stroke="$c" stroke-width="1.4" stroke-linejoin="round"/></svg>';
String _mag(String c) => '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="10.5" cy="10.5" r="6.5" stroke="$c" stroke-width="1.4"/><path d="M15.5 15.5L20 20" stroke="$c" stroke-width="1.6" stroke-linecap="round"/><path d="M8 12C8 9.5 9.6 8 12 8" stroke="$c" stroke-width="1.4" stroke-linecap="round"/></svg>';

/// Boş raf (Figma 110:74): henüz bitki yokken ana sekme.
class EmptyPlantsView extends StatelessWidget {
  const EmptyPlantsView({super.key, required this.dateLabel, required this.greeting, required this.onRecognize, required this.onAdd, required this.onNav});
  final String dateLabel, greeting;
  final VoidCallback onRecognize, onAdd;
  final ValueChanged<int> onNav;

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, AkC.mintTop), (0.55, Colors.white), (1, Colors.white)]),
      bottom: navLayer(0, onNav),
      bottomHeight: kNavLayerH,
      children: [
        P(16, 40, t(dateLabel, 14, w5, const Color(0xFF2E4F43))),
        P(16, 60, SizedBox(width: 358, child: t(greeting, 28, w6, AkC.ink, maxLines: 1))),
        P(0, 300, IgnorePointer(child: ill('cicek_seridi', w: kW, h: 130))),
        P(115, 230, ill('filiz_duz', w: 160, h: 176)),
        P(0, 452, SizedBox(width: kW, child: t('Rafın henüz boş', 26, w7, AkC.ink, align: TextAlign.center))),
        P(36, 494, SizedBox(width: 318, child: t('İlk bitkini ekleyelim. Fotoğraf çek, türünü ben bulayım; bakımını birlikte takip edelim.', 15, w4, AkC.body, align: TextAlign.center, height: 22))),
        P(16, 600, AkPill('Bitkimi tanı', width: 358, onTap: onRecognize)),
        P(16, 668, AkPill('Elle ekle', width: 358, primary: false, outlined: true, onTap: onAdd)),
      ],
    );
  }
}
