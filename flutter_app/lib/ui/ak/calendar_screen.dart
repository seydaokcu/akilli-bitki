// Seçenek 1 diliyle · Bakım takvimi (ay görünümü + seçili günün listesi).
import 'package:flutter/material.dart';

import 'ak_kit.dart';

class CalItem {
  const CalItem({required this.title, required this.sub, required this.color, required this.done});
  final String title, sub;
  final Color color;
  final bool done;
}

class CalendarView extends StatelessWidget {
  const CalendarView({
    super.key,
    required this.monthLabel,
    required this.firstWeekday,
    required this.daysInMonth,
    required this.today,
    required this.selected,
    required this.dots,
    required this.dayLabel,
    required this.items,
    this.onPrev,
    this.onNext,
    this.onSelect,
    this.onBack,
  });

  final String monthLabel, dayLabel;

  /// Ayın 1'inin haftanın kaçıncı günü olduğu (1 Pzt … 7 Paz).
  final int firstWeekday, daysInMonth;

  /// Bugün bu aydaysa gün numarası, değilse 0.
  final int today, selected;

  /// Gün → en fazla 3 renk noktası.
  final Map<int, List<Color>> dots;
  final List<CalItem> items;
  final VoidCallback? onPrev, onNext, onBack;
  final ValueChanged<int>? onSelect;

  static const _w = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  @override
  Widget build(BuildContext context) {
    final rows = ((firstWeekday - 1 + daysInMonth) / 7).ceil();
    final gridH = rows * 52.0;
    final listY = 180 + gridH + 24;
    final height = listY + 36 + (items.isEmpty ? 60 : items.length * 70.0) + 40;
    return AkScreen(
      height: height,
      background: vgrad([(0, AkC.mintTop), (0.22 * 900 / height, AkC.mintMid), (0.28 * 900 / height, Colors.white), (1, Colors.white)]),
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(0, 58, IgnorePointer(child: SizedBox(width: kW, child: t('Bakım takvimi', 16, w6, AkC.ink, align: TextAlign.center)))),
        P(16, 104, SizedBox(width: 250, child: t(monthLabel, 24, w7, AkC.ink))),
        P(286, 100, circleBtn(AkI.back(), onPrev)),
        P(330, 100, Transform.flip(flipX: true, child: circleBtn(AkI.back(), onNext))),
        for (var i = 0; i < 7; i++) P(16 + i * 51.0, 156, SizedBox(width: 51, child: t(_w[i], 11, w6, i >= 5 ? AkC.orange : AkC.muted, align: TextAlign.center))),
        for (var d = 1; d <= daysInMonth; d++) _cell(d),
        P(16, listY, t(dayLabel, 16, w6, AkC.ink)),
        if (items.isEmpty) P(16, listY + 36, t('Bu gün için bakım yok.', 13, w5, AkC.muted)),
        for (var i = 0; i < items.length; i++)
          P(16, listY + 36 + i * 70.0, Container(
            width: 358,
            height: 60,
            decoration: BoxDecoration(color: items[i].done ? const Color(0xFFF4F8F5) : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AkC.line)),
            child: Row(children: [
              const SizedBox(width: 14),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: items[i].done ? items[i].color : Colors.white, shape: BoxShape.circle, border: Border.all(color: items[i].color, width: 2)),
                alignment: Alignment.center,
                child: items[i].done ? svgS(AkI.check) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  t(items[i].title, 14, w6, AkC.ink, maxLines: 1),
                  const SizedBox(height: 2),
                  t(items[i].sub, 12, w4, AkC.muted, maxLines: 1),
                ]),
              ),
            ]),
          )),
      ],
    );
  }

  Widget _cell(int d) {
    final idx = firstWeekday - 1 + d - 1;
    final x = 16 + (idx % 7) * 51.0, y = 180 + (idx ~/ 7) * 52.0;
    final sel = d == selected, isToday = d == today;
    final c = dots[d] ?? const [];
    return P(x, y, GestureDetector(
      onTap: () => onSelect?.call(d),
      child: Container(
        width: 47,
        height: 48,
        decoration: BoxDecoration(
          color: sel ? AkC.orange : (isToday ? const Color(0xFFFFF4E2) : Colors.transparent),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          t('$d', 15, sel || isToday ? w7 : w5, sel ? Colors.white : AkC.ink),
          const SizedBox(height: 4),
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (final col in c.take(3))
              Container(width: 5, height: 5, margin: const EdgeInsets.symmetric(horizontal: 1.5), decoration: BoxDecoration(color: sel ? Colors.white : col, shape: BoxShape.circle)),
            if (c.isEmpty) const SizedBox(height: 5),
          ]),
        ]),
      ),
    ));
  }
}
