import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/plant_models.dart';
import '../services/health_score.dart';
import '../services/insight_service.dart';
import '../services/plant_provider.dart';
import '../services/reminder_service.dart';
import '../services/weather_service.dart';
import '../ui/ak/ak_kit.dart';
import '../ui/ak/watering_screens.dart' show WInsight, insightCard;
import 'chat_page.dart';
import 'helpers.dart';
import 'report_page.dart';

/// Bitkinin sensörünün sulama eşiği (ESP32'den okunduysa), yoksa %40.
double thresholdFor(PlantProvider provider, Plant p) {
  final s = p.sensorIndex == 0 ? provider.sensor1 : (p.sensorIndex == 1 ? provider.sensor2 : null);
  return s?.threshold ?? 40;
}

/// Sensör geçmişi + hava durumu uyarıları (en önemlisi başta).
List<PlantInsight> plantInsights(PlantProvider provider, Plant p) =>
    [...insightsFor(p, threshold: thresholdFor(provider, p)), ...weatherInsights(p, WeatherService.cached)]..sort((a, b) => b.severity.compareTo(a.severity));

/// Ekranlarda gösterilecek uyarı kartları; "Çiko" düğmesi uyarıyı sohbete taşır.
List<WInsight> insightCards(BuildContext context, PlantProvider provider, Iterable<Plant> plants, {bool includeInfo = true, bool seasonal = false}) => [
      for (final p in plants)
        for (final i in [...plantInsights(provider, p), if (seasonal) ...seasonalInsights(p)])
          if (includeInfo || i.severity > 0)
            WInsight(
              plant: p.name.split(' ').first,
              title: i.title,
              text: i.text,
              severity: i.severity,
              onAsk: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => FilizChatPage(plantId: p.id, ask: '${i.title} uyarısı geldi: ${i.text} Ne yapmalıyım?')),
              ),
            ),
    ]..sort((a, b) => b.severity.compareTo(a.severity));

/// Bitkinin sağlık puanı (sulama gecikmesi, sensör uyarıları, tedavi, gübre).
HealthScore plantHealth(PlantProvider provider, Plant p) =>
    healthScore(p, needsWater: plantsToWater(provider).contains(p), insights: plantInsights(provider, p));

/// Puanı düşüren etkenleri gösteren alt pencere.
Future<void> showHealthSheet(BuildContext context, Plant p, HealthScore h) => showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            t('${p.name} · sağlık ${h.score}', 19, w7, AkC.ink),
            const SizedBox(height: 4),
            t(h.factors.isEmpty ? 'Her şey yolunda; puanı düşüren bir şey yok.' : '${h.label} · puanı düşürenler:', 13, w5, AkC.muted),
            const SizedBox(height: 12),
            for (final f in h.factors)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Container(
                    width: 44,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFFDEBDD), borderRadius: BorderRadius.circular(10)),
                    alignment: Alignment.center,
                    child: t('-${f.points}', 12, w7, AkC.red),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: t(f.label, 14, w5, AkC.ink)),
                ]),
              ),
            const SizedBox(height: 4),
            t("Puan 100'den başlar; sulama, sensör uyarıları, hastalık ve gübre durumuna göre düşer.", 11, w4, AkC.muted, height: 16),
          ]),
        ),
      ),
    );

/// Önemli uyarıları (kök çürümesi, uzun susuzluk) günde bir kez bildirim olarak gönderir.
Future<void> notifyInsights(PlantProvider provider) async {
  final prefs = await SharedPreferences.getInstance();
  final today = DateTime.now().toIso8601String().substring(0, 10);
  for (final p in provider.plants) {
    for (final i in plantInsights(provider, p).where((i) => i.severity >= 2)) {
      final key = 'uyari_${p.id}_${i.kind}';
      if (prefs.getString(key) == today) continue;
      await prefs.setString(key, today);
      await ReminderService.showNow(title: '${p.name} · ${i.title}', body: i.text);
    }
  }
}

/// Ana sayfadaki zil: sulama bekleyenler + akıllı uyarılar.
Future<void> showInsightSheet(BuildContext context, PlantProvider provider, List<Plant> needing) {
  final cards = insightCards(context, provider, provider.plants);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          t('Bildirimler', 19, w7, AkC.ink),
          const SizedBox(height: 12),
          Material(
            color: const Color(0xFFE6F6EE),
            borderRadius: BorderRadius.circular(18),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              leading: const Icon(Icons.insights_outlined, color: Color(0xFF2F7A58)),
              title: t('Haftalık rapor', 14, w6, const Color(0xFF2F7A58)),
              subtitle: t('Son 7 günün bakımı ve sağlık puanları', 12, w4, AkC.body2),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFF2F7A58)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const WeeklyReportPage()));
              },
            ),
          ),
          const SizedBox(height: 10),
          if (needing.isNotEmpty) ...[
            insightCard(WInsight(plant: needing.length == 1 ? needing.first.name.split(' ').first : '${needing.length} bitki', title: 'Su bekliyor', text: needing.map((p) => p.name).join(', '), severity: 1)),
            const SizedBox(height: 10),
          ],
          for (final c in cards) ...[insightCard(c), const SizedBox(height: 10)],
          if (needing.isEmpty && cards.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: t('Yeni bildirim yok. Bitkilerin keyifli görünüyor.', 14, w5, AkC.muted, align: TextAlign.center)),
        ]),
      ),
    ),
  );
}
