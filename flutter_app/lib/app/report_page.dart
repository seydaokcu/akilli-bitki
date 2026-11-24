import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/plant_provider.dart';
import '../services/reminder_service.dart';
import '../services/weekly_report.dart';
import '../ui/leafy/diger_view.dart';
import '../ui/ak/ak_kit.dart';
import '../ui/ak/report_screen.dart';
import 'chat_page.dart';
import 'insights.dart';

WeeklyReport buildWeeklyReport(PlantProvider provider) =>
    weeklyReport(provider.plants, {for (final p in provider.plants) p.id: plantHealth(provider, p)});

/// Haftalık bakım raporu.
class WeeklyReportPage extends StatelessWidget {
  const WeeklyReportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final r = buildWeeklyReport(provider);
    final f = DateFormat('d MMMM', 'tr');
    return RaporView(
      range: '${f.format(r.from)} – ${f.format(r.to)}',
      stats: [
        ReportStat('Sulama', '${r.waterings}${r.autoWaterings > 0 ? ' (${r.autoWaterings} oto)' : ''}', const Color(0xFFE8F9FC), AkC.blue),
        ReportStat('Kullanılan su', r.waterMl > 0 ? (r.waterMl >= 1000 ? '${(r.waterMl / 1000).toStringAsFixed(1).replaceAll('.', ',')} L' : '${r.waterMl} ml') : '—', const Color(0xFFE6F6EE), const Color(0xFF3FAE7E)),
        ReportStat('Gübre · analiz', '${r.fertilizings} · ${r.analyses}', const Color(0xFFFFF4E2), AkC.orange),
      ],
      highlights: r.highlights.isEmpty ? const ['Sakin bir hafta; özel bir durum yok.'] : r.highlights,
      plants: [
        for (final p in r.plants)
          ReportPlant(
            name: p.name,
            score: p.health.score,
            level: p.health.level,
            sub: [
              '${p.waterings} sulama',
              if (p.note != null) p.note!,
              if (p.note == null && p.health.factors.isNotEmpty) p.health.factors.first.label,
            ].join(' · '),
          ),
      ],
      onBack: () => Navigator.pop(context),
      onAsk: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FilizChatPage(ask: 'Bu haftaki bakım raporumu yorumlar mısın, neye dikkat etmeliyim? ${r.summary}')),
      ),
    );
  }
}

/// Pazartesi (ya da sonrasında ilk açılışta) haftada bir "raporun hazır" bildirimi.
Future<void> notifyWeeklyReport(PlantProvider provider) async {
  if (provider.plants.isEmpty) return;
  final now = DateTime.now();
  final monday = DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
  final key = monday.toIso8601String().substring(0, 10);
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getString('haftalik_rapor') == key) return;
  await prefs.setString('haftalik_rapor', key);
  final r = buildWeeklyReport(provider);
  await ReminderService.showNow(
    title: 'Haftalık raporun hazır',
    body: r.highlights.isNotEmpty ? r.highlights.first : '${r.waterings} sulama, ${r.fertilizings} gübre · bitkilerin iyi görünüyor',
  );
}
