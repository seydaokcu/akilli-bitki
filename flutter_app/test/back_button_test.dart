// Geri düğmesi (sol üst, 16,46) başlık metninin altında kalıp dokunuşu kaçırmasın.
import 'package:akilli_bitki_app/ui/ak/add_screen.dart';
import 'package:akilli_bitki_app/ui/ak/calendar_screen.dart';
import 'package:akilli_bitki_app/ui/ak/profile_screen.dart';
import 'package:akilli_bitki_app/ui/ak/report_screen.dart';
import 'package:akilli_bitki_app/ui/ak/treatment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> expectBackWorks(WidgetTester tester, Widget Function(VoidCallback onBack) build) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Testte gerçek yazı tipi yüklenmediği için metin taşmaları olabilir; geri düğmesiyle ilgisiz.
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    var tapped = 0;
    await tester.pumpWidget(MaterialApp(home: build(() => tapped++)));
    await tester.tapAt(const Offset(38, 68));
    await tester.pump();
    expect(tapped, 1);
  }

  testWidgets('takvim', (t) => expectBackWorks(
        t,
        (b) => CalendarView(monthLabel: 'Ekim 2026', firstWeekday: 4, daysInMonth: 31, today: 10, selected: 10, dots: const {}, dayLabel: 'Bugün', items: const [], onBack: b),
      ));

  testWidgets('haftalık rapor', (t) => expectBackWorks(t, (b) => WeeklyReportView(range: '', stats: const [], highlights: const [], plants: const [], onBack: b)));

  testWidgets('bitki listesi', (t) => expectBackWorks(t, (b) => PlantListView(items: const [], query: TextEditingController(), onBack: b, onAdd: () {})));

  testWidgets('yeni bitki', (t) => expectBackWorks(
        t,
        (b) => AddPlantView(name: TextEditingController(), latin: TextEditingController(), location: 'Ev', iotEnabled: false, interval: 3, time: '09:00', loading: false, onBack: b),
      ));

  testWidgets('tedavi takibi', (t) => expectBackWorks(
        t,
        (b) => TreatmentView(
          plant: 'Aloe',
          disease: 'Leke',
          day: 1,
          days: 7,
          checkedDays: const {},
          before: const TreatmentShot(label: '', score: 50, asset: 'aloe'),
          after: null,
          verdict: 0,
          verdictText: '',
          scores: const [],
          care: '',
          active: true,
          onBack: b,
        ),
      ));
}
