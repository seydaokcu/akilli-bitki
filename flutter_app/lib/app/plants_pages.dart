import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../database/plant_database.dart';
import '../models/plant_models.dart';
import '../services/auth_service.dart';
import '../services/iot_service.dart';
import '../services/plant_provider.dart';
import '../services/reminder_service.dart';
import '../services/widget_service.dart';
import '../services/yerel_cihaz_service.dart';
import '../ui/ak/ak_kit.dart';
import '../ui/ak/home_screen.dart';
import '../ui/leafy/hava_seridi.dart';
import '../ui/leafy/bitki_view.dart';
import '../ui/leafy/sulama_view.dart';
import '../ui/leafy/ana_sayfa_view.dart';
import '../ui/ak/detail_screen.dart';
import 'chat_page.dart';
import 'analysis_pages.dart' show RecognitionTab;
import 'calendar_page.dart';
import 'helpers.dart';
import 'insights.dart';
import 'treatment_page.dart';
import 'watering_pages.dart';
import 'journal_page.dart';
import 'plant_list_page.dart';
import 'report_page.dart';

/// Sekme değiştirme isteği (0 Bitkilerim, 1 Hastalık, 2 Tanıma, 3 Sulama).
typedef GoTab = void Function(int tab);

// ─────────────────────────── 01 · Bitkilerim ───────────────────────────
class PlantsTab extends StatefulWidget {
  const PlantsTab({super.key, required this.goTab});
  final GoTab goTab;

  @override
  State<PlantsTab> createState() => _PlantsTabState();
}

class _PlantsTabState extends State<PlantsTab> {
  bool _reportChecked = false;
  Timer? _sensorTimer;

  @override
  void initState() {
    super.initState();
    // Canlı saksı: sekme görünürken sensörlü bitkilerin nemini 15 sn'de bir yenile.
    _sensorTimer = Timer.periodic(const Duration(seconds: 15), (_) => _yenileSensor());
    WidgetsBinding.instance.addPostFrameCallback((_) => _yenileSensor());
  }

  // Sekme görünür mü? Zamanlayıcı geri çağrısında context'e bakmak güvenli değil
  // (widget geçici olarak deaktif olabilir), bu yüzden değeri burada saklıyoruz.
  bool _tickerEnabled = true;
  // Aynı sebeple sağlayıcı da burada saklanır: deaktif widget'ta context.read hata atar.
  PlantProvider? _provider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _provider = Provider.of<PlantProvider>(context, listen: false);
  }

  @override
  void deactivate() {
    _tickerEnabled = false;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
  }

  @override
  void dispose() {
    _sensorTimer?.cancel();
    super.dispose();
  }

  Future<void> _yenileSensor() async {
    if (!mounted || !_tickerEnabled) return;
    final provider = _provider;
    if (provider == null || !provider.plants.any((p) => p.iotEnabled)) return;
    final d = await IoTService.fetchSensorData();
    if (!mounted) return;
    if (IoTService.lastConnected) {
      for (final s in d) {
        provider.updateSensorData(s.sensorId, s.moisture);
      }
    }
    setState(() {});
  }

  void _openAdd() => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddPlantPage()));

  void _openPlant(Plant p) => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantDetailPage(plantId: p.id, goTab: widget.goTab)));

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    if (provider.isLoading) {
      return const Scaffold(backgroundColor: Color(0xFFFBF6EA), body: Center(child: CircularProgressIndicator(color: Color(0xFF8DBE16))));
    }
    if (provider.plants.isEmpty) {
      final user = AuthService.instance.currentUser;
      final first = (user?.displayName ?? '').trim().split(' ').first;
      return BosRafView(
        dateLabel: DateFormat('d MMMM y', 'tr').format(DateTime.now()),
        greeting: first.isEmpty ? 'Merhaba' : 'Merhaba $first',
        onAdd: _openAdd,
        // Canlı bitki tanıma kamerası (ortadaki düğme artık Çiko sohbetini açıyor).
        onRecognize: () => Navigator.push(context, MaterialPageRoute(builder: (ctx) => RecognitionTab(goTab: (i) {
          Navigator.pop(ctx);
          if (i != 0) widget.goTab(i);
        }, active: true))),
        onNav: widget.goTab,
      );
    }
    final plants = provider.plants;
    final now = DateTime.now();
    if (!_reportChecked) {
      _reportChecked = true;
      notifyWeeklyReport(provider);
    }
    final needing = plantsToWater(provider);
    // Ana ekran widget'ı: bugün su bekleyenler ve sıradaki sulama.
    final upcoming = [
      for (var d = 1; d <= 7; d++)
        for (final p in plants)
          if (isWateringDay(p, DateTime(now.year, now.month, now.day).add(Duration(days: d)))) (d, p.name),
    ];
    WidgetService.update(
      title: needing.isEmpty ? 'Bitkilerin keyifli' : '${needing.length} bitki su bekliyor',
      line1: needing.isEmpty ? 'Bugün sulanacak bitki yok' : joinNames([for (final p in needing) p.name]),
      line2: upcoming.isEmpty ? '' : 'Sıradaki: ${upcoming.first.$2} · ${upcoming.first.$1 == 1 ? 'yarın' : '${upcoming.first.$1} gün sonra'}',
      bekleyen: needing.isNotEmpty,
      hafta: [
        for (final (g, y) in haftaYuzleri(plants))
          '${const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][g.weekday - 1]}|${g.day}|${y.name}|${DateUtils.isSameDay(g, now) ? 1 : 0}',
      ].join(';'),
    );
    final user = AuthService.instance.currentUser;
    final first = (user?.displayName ?? '').trim().split(' ').first;
    final sensorlu = plants.any((p) => p.iotEnabled && p.currentMoisture != null);
    final uyari = plants.where((p) => plantInsights(provider, p).any((i) => i.severity > 0)).length;
    final sirali = [...needing, ...plants.where((p) => !needing.contains(p))];

    final gorevler = <AnaGorev>[
      for (final p in needing)
        AnaGorev(
          baslik: '${accusative(p.name.split(' ').first)} sula',
          alt: capitalize(p.location),
          onTap: () => _openPlant(p),
          onDone: () => provider.waterPlant(p.id),
        ),
      for (final tp in provider.plantsInTreatment.take(2))
        AnaGorev(
          su: false,
          baslik: '${tp.name.split(' ').first} tedavisini kontrol et',
          alt: '${tp.treatment!.diseaseName.split(' - ').last} · ${tp.treatment!.dayIndex.clamp(1, tp.treatment!.days)}/${tp.treatment!.days}. gün',
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TreatmentPage(plantId: tp.id))),
          onDone: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TreatmentPage(plantId: tp.id))),
        ),
      for (final p in plants.where((p) => now.difference(p.lastFertilized ?? p.addedDate).inDays >= 30).take(1))
        AnaGorev(
          su: false,
          baslik: '${accusative(p.name.split(' ').first)} gübrele',
          alt: capitalize(p.location),
          onTap: () => _openPlant(p),
          onDone: () => provider.fertilizePlant(p.id, p.fertilizerType ?? 'Sıvı gübre'),
        ),
    ];

    // Gün bitmeden yapılmamış görev kalırsa akşam 20:00 hatırlatması (yapılınca kaldırılır).
    unawaited(ReminderService.aksamHatirlat(
      gorev: gorevler.length,
      govde: needing.isNotEmpty ? '${joinNames([for (final p in needing) p.name])} su bekliyor, gün bitmeden sulayalım.' : 'Bugünkü bakımları yapmayı unutma.',
    ));

    return AnaSayfaView(
      ad: first.isEmpty ? 'Bitki dostu' : first,
      avatar: user?.photoURL == null ? null : NetworkImage(user!.photoURL!),
      bildirim: uyari + needing.length,
      kartAlt: needing.isEmpty ? 'Bugün sulanacak bitkin yok.' : '${needing.length} bitkin sulama bekliyor.',
      canli: !sensorlu ? null : canliEtiket(),
      canliBagli: IoTService.lastConnected,
      bitkiler: [for (final p in sirali) anaBitki(p, needing.contains(p), () => _openPlant(p))],
      gorevler: gorevler,
      onBell: () => showInsightSheet(context, provider, needing),
      onLeafy: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FilizChatPage())),
      // Sulama artık bitki detayında: su bekleyen ilk bitkiyi, yoksa akıllı sulama panelini aç.
      onKart: () => needing.isNotEmpty ? _openPlant(needing.first) : Navigator.push(context, MaterialPageRoute(builder: (_) => const SulamaPage())),
      onTumBitkiler: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlantListPage(goTab: widget.goTab))),
      onTumGorevler: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarPage())),
      hafta: [
        for (final (g, y) in haftaYuzleri(plants))
          AnaHaftaGunu(
            kisa: const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][g.weekday - 1],
            gun: g.day,
            yuz: y.asset,
            bugun: DateUtils.isSameDay(g, now),
            anlam: y.anlam,
          ),
      ],
      onTakvim: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarPage())),
      hava: const HavaSeridi(),
      onNav: widget.goTab,
    );
  }
}

/// "Canlı · 2 dk önce" / "Son ölçüm · 1 sa önce".
String canliEtiket() {
  final t = IoTService.lastReadAt;
  if (t == null) return 'Sensör · ölçüm bekleniyor';
  final d = DateTime.now().difference(t);
  final once = d.inMinutes < 1 ? 'az önce' : (d.inHours < 1 ? '${d.inMinutes} dk önce' : '${d.inHours} sa önce');
  return '${IoTService.lastConnected ? 'Canlı' : 'Son ölçüm'} · $once';
}

/// Türüne göre ideal toprak nemi aralığı (%): kaktüs ve sukulentler kuru sever.
(double, double) idealNem(Plant p) {
  final s = '${p.name} ${p.latinName ?? ''}'.toLowerCase();
  const kurak = ['kaktüs', 'kaktus', 'cactus', 'sukulent', 'succulent', 'aloe', 'paşa kılıcı', 'sansevieria', 'echeveria', 'haworthia'];
  return kurak.any(s.contains) ? (10, 30) : (40, 70);
}

/// Ana sayfa bitki kartı verisi (Tasarım5).
AnaBitki anaBitki(Plant p, bool susadi, VoidCallback onTap) {
  final s = '${p.name} ${p.latinName ?? ''}'.toLowerCase();
  final ImageProvider foto;
  if (p.imagePath != null && File(p.imagePath!).existsSync()) {
    foto = FileImage(File(p.imagePath!));
  } else if (s.contains('monstera') || s.contains('deve tabanı')) {
    foto = const AssetImage('assets/ana/monstera.webp');
  } else if (s.contains('pothos') || s.contains('epipremnum') || s.contains('para bitkisi')) {
    foto = const AssetImage('assets/ana/pothos.webp');
  } else if (s.contains('kakt') || s.contains('cactus')) {
    foto = const AssetImage('assets/ana/kaktus.webp');
  } else {
    foto = AssetImage('assets/images/${photoKeyFor(p.name, p.latinName) ?? 'pothos'}.png');
  }
  final nem = p.iotEnabled ? p.currentMoisture : null;
  final ideal = idealNem(p);
  final now = DateTime.now();
  final last = p.lastWatered ?? p.addedDate;
  final kalan = (p.wateringPlan?.intervalDays ?? 3) - DateTime(now.year, now.month, now.day).difference(DateTime(last.year, last.month, last.day)).inDays;
  return AnaBitki(
    ad: p.name,
    durum: susadi ? 'Sulama zamanı' : (kalan <= 0 ? 'Bugün sulanacak' : (kalan == 1 ? 'Yarın' : '$kalan gün sonra')),
    susadi: susadi,
    durumIkon: nem != null && nem >= ideal.$1 && nem <= ideal.$2,
    nem: nem,
    ideal: ideal,
    foto: foto,
    onTap: onTap,
  );
}

/// Ana sayfadaki yuvarlak bitki avatarı verisi.
HomePlant homePlant(Plant p, List<Plant> needing, VoidCallback onTap) {
  final st = plantState(p, needing);
  final key = photoKeyFor(p.name, p.latinName);
  final file = key == null && p.imagePath != null && File(p.imagePath!).existsSync() ? File(p.imagePath!) : null;
  return HomePlant(
    name: p.name.length > 11 ? p.name.split(' ').first : p.name,
    value: p.iotEnabled && p.currentMoisture != null ? '%${p.currentMoisture!.round()}' : (st == 2 ? 'susadı' : (st == 1 ? 'bugün' : 'iyi')),
    state: st,
    photo: st == 2 && key == 'aloe' ? 'aloe_susuz' : key,
    file: file,
    onTap: onTap,
  );
}

// ─────────────────────────── 02 · Bitki Detay ───────────────────────────
class PlantDetailPage extends StatefulWidget {
  const PlantDetailPage({super.key, required this.plantId, required this.goTab});
  final String plantId;
  final GoTab goTab;

  @override
  State<PlantDetailPage> createState() => _PlantDetailPageState();
}

class _PlantDetailPageState extends State<PlantDetailPage> {
  Future<void> _toggleNotify(Plant p) async {
    final plan = p.wateringPlan;
    p.wateringPlan = WateringPlan(
      intervalDays: plan?.intervalDays ?? 3,
      preferredTime: plan?.preferredTime ?? const TimeOfDay(hour: 9, minute: 0),
      notificationsEnabled: !(plan?.notificationsEnabled ?? true),
    );
    await context.read<PlantProvider>().updatePlant(p);
  }

  Future<void> _fertilize(BuildContext context, Plant plant) async {
    final c = TextEditingController(text: plant.fertilizerType ?? '');
    final type = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gübreleme kaydı'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Gübre türü', hintText: 'Örn. NPK 10-10-10')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kaydet')),
        ],
      ),
    );
    if (type == null || !context.mounted) return;
    await context.read<PlantProvider>().fertilizePlant(plant.id, type.isEmpty ? 'Genel gübre' : type);
    if (context.mounted) toast(context, 'Gübreleme kaydedildi');
  }

  Future<void> _menu(BuildContext context, Plant plant) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.yard_outlined), title: const Text('Saksısı değiştirildi'), onTap: () => Navigator.pop(ctx, 'repot')),
          ListTile(leading: const Icon(Icons.content_cut), title: const Text('Budandı'), onTap: () => Navigator.pop(ctx, 'prune')),
          ListTile(leading: const Icon(Icons.edit_note), title: const Text('Not ekle'), onTap: () => Navigator.pop(ctx, 'note')),
          ListTile(leading: const Icon(Icons.delete_outline, color: Color(0xFFD62828)), title: const Text('Bitkiyi sil'), onTap: () => Navigator.pop(ctx, 'delete')),
        ]),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice != 'delete') {
      String? note;
      if (choice == 'note') {
        final c = TextEditingController();
        note = await showDialog<String>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Not ekle'),
            content: TextField(controller: c, autofocus: true, maxLines: 3, decoration: const InputDecoration(hintText: 'Örn. yeni yaprak çıkardı')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
              TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Kaydet')),
            ],
          ),
        );
        if (note == null || note.isEmpty || !context.mounted) return;
      }
      await context.read<PlantProvider>().addCare(plant.id, CareEvent(type: choice, date: DateTime.now(), note: note));
      if (context.mounted) toast(context, const {'repot': 'Saksı değişimi kaydedildi', 'prune': 'Budama kaydedildi', 'note': 'Not kaydedildi'}[choice]!);
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bitkiyi sil'),
        content: Text('${plant.name} ve kayıtları silinecek. Emin misin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sil', style: TextStyle(color: Color(0xFFD62828)))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await context.read<PlantProvider>().deletePlant(plant.id);
    if (context.mounted) Navigator.pop(context);
  }

  /// Bitki günlüğüne fotoğraf ekler (kamera ya da galeri).
  Future<void> _addPhoto(BuildContext context, Plant plant) async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Fotoğraf çek'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Galeriden seç'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (src == null || !context.mounted) return;
    final file = await pickPhoto(context, src, screenTitle: 'Bitki günlüğü');
    if (file == null || !context.mounted) return;
    final now = DateTime.now();
    final path = await persistPhoto(file, 'gunluk_${plant.id}_${now.millisecondsSinceEpoch}');
    if (path == null || !context.mounted) return;
    await context.read<PlantProvider>().addCare(plant.id, CareEvent(type: 'photo', date: now, photo: path));
    if (context.mounted) toast(context, 'Günlüğe eklendi');
  }

  Future<void> _water(BuildContext context, Plant plant) async {
    final provider = context.read<PlantProvider>();
    if (plant.iotEnabled && plant.sensorIndex != null && IoTService.lastConnected) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => ManualWateringPage(sensorId: plant.sensorIndex! + 1, plant: plant)));
      return;
    }
    await provider.waterPlant(plant.id);
    if (context.mounted) toast(context, '${plant.name} sulandı olarak kaydedildi');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final idx = provider.plants.indexWhere((p) => p.id == widget.plantId);
    if (idx == -1) return const Scaffold(backgroundColor: Colors.white);
    final p = provider.plants[idx];
    final st = plantState(p, plantsToWater(provider));
    final key = photoKeyFor(p.name, p.latinName);
    final m = p.iotEnabled ? p.currentMoisture : null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final plan = p.wateringPlan;
    final notify = plan?.notificationsEnabled ?? true;
    final time = plan == null ? '09:00' : '${plan.preferredTime.hour.toString().padLeft(2, '0')}:${plan.preferredTime.minute.toString().padLeft(2, '0')}';

    // Son 7 gün: her günün son ölçümü.
    final bars = <DetailBar>[];
    for (var i = 6; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final rs = p.moistureHistory.where((r) => DateUtils.isSameDay(r.time, day)).toList();
      final v = i == 0 && m != null ? m : (rs.isEmpty ? null : rs.last.moisture);
      if (v == null) continue;
      bars.add(DetailBar(i == 0 ? 'Bugün' : capitalize(DateFormat('EEE', 'tr').format(day).replaceAll('.', '')), v.round(), today: i == 0));
    }

    final disease = p.diseaseHistory.isEmpty ? null : (p.diseaseHistory.toList()..sort((a, b) => a.date.compareTo(b.date))).last;
    final f = DateFormat('d MMMM', 'tr');
    final logged = p.careLog.where((e) => e.type != 'photo').toList();
    final hasWaterLog = logged.any((e) => e.type == 'water'), hasFertLog = logged.any((e) => e.type == 'fertilize');
    const kinds = {
      'water': ('Sulandı', AkC.blue),
      'fertilize': ('Gübrelendi', Color(0xFF4E7A5E)),
      'repot': ('Saksısı değiştirildi', Color(0xFFB5651D)),
      'prune': ('Budandı', Color(0xFF3FAE7E)),
      'note': ('Not', AkC.muted),
    };
    final shared = provider.householdId != null;
    String sub(CareEvent e) => (shared && e.by != null ? '${e.by} · ' : '') + switch (e.type) {
          'water' => '${_ago(e.date)} · ${f.format(e.date)}${e.source == 'auto' ? ' · otomatik' : ''}${e.ml != null ? ' · ~${e.ml} ml' : ''}',
          'fertilize' => '${f.format(e.date)}${e.note != null ? ' · ${e.note}' : ''}',
          'note' => '${f.format(e.date)} · ${e.note ?? ''}',
          _ => f.format(e.date),
        };
    final events = <(DateTime, DetailEvent)>[
      for (final e in logged)
        if (kinds[e.type] != null) (e.date, DetailEvent(kinds[e.type]!.$2, kinds[e.type]!.$1, sub(e))),
      if (!hasWaterLog && p.lastWatered != null) (p.lastWatered!, DetailEvent(AkC.blue, 'Sulandı', '${_ago(p.lastWatered!)} · ${f.format(p.lastWatered!)}')),
      for (final d in p.diseaseHistory) (d.date, DetailEvent(AkC.red, 'Hastalık analizi', '${f.format(d.date)} · ${d.diseaseName}')),
      if (!hasFertLog && p.lastFertilized != null) (p.lastFertilized!, DetailEvent(const Color(0xFF4E7A5E), 'Gübrelendi', f.format(p.lastFertilized!))),
      (p.addedDate, DetailEvent(AkC.green, 'Eklendi', DateFormat('d MMMM y', 'tr').format(p.addedDate))),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    final photos = [for (final e in p.careLog.where((e) => e.type == 'photo' && e.photo != null && File(e.photo!).existsSync())) e]..sort((a, b) => b.date.compareTo(a.date));

    final health = plantHealth(provider, p);
    // Türün kaynaklı sulama eşiği (toprak nemi, %); tür tanınmazsa null.
    final esik = PlantDatabase.sulamaEsigi(p.latinName) ?? PlantDatabase.sulamaEsigi(p.name);
    return BitkiDetayView(
      journal: [for (final e in photos) (File(e.photo!), f.format(e.date))],
      onAddPhoto: () => _addPhoto(context, p),
      onOpenJournal: (i) => Navigator.push(context, MaterialPageRoute(builder: (_) => JournalPage(plantId: p.id, initialNewestFirst: i))),
      health: (health.score, health.level),
      onHealth: () => showHealthSheet(context, p, health),
      insights: insightCards(context, provider, [p], seasonal: true),
      name: p.name,
      sensor: p.iotEnabled && p.sensorIndex != null ? p.sensorIndex! + 1 : null,
      subtitle: [if ((p.latinName ?? '').isNotEmpty) p.latinName!, capitalize(p.location.isEmpty ? 'ev' : p.location), sensorLabel(p)].join(' · '),
      state: st,
      status: const ['İyi durumda', 'Bugün sulanacak', 'Sulanmalı'][st],
      photo: st == 2 && key == 'aloe' ? 'aloe_susuz' : key,
      file: key == null && p.imagePath != null && File(p.imagePath!).existsSync() ? File(p.imagePath!) : null,
      moisture: m != null ? '%${m.round()}' : '—',
      thresholdTarget: esik != null ? '%$esik / %${PlantDatabase.hedefNem(esik)}' : '—',
      lastWater: p.lastWatered == null ? 'Kayıt yok' : _ago(p.lastWatered!),
      threshold: esik ?? 40,
      bars: bars,
      planTitle: 'Sulama planı ›',
      planSub: '${plan?.intervalDays ?? 3} günde bir · $time · bildirim ${notify ? 'açık' : 'kapalı'}',
      notify: notify,
      onToggleNotify: () => _toggleNotify(p),
      fertTitle: p.lastFertilized == null ? 'Gübre kaydı yok' : 'Son gübre · ${DateFormat('d MMMM', 'tr').format(p.lastFertilized!)}',
      fertSub: p.fertilizerType ?? 'İlk gübrelemeyi kaydet',
      analysis: disease == null
          ? null
          : DetailAnalysis(
              date: p.treatment?.active ?? false
                  ? 'Tedavi takibi · ${p.treatment!.dayIndex.clamp(1, p.treatment!.days)}. gün'
                  : 'Son analiz · ${DateFormat('d MMMM', 'tr').format(disease.date)}',
              title: '${disease.diseaseName.split(' - ').last}${disease.confidence != null ? ' · %${disease.confidence!.round()}' : ''}',
              onTap: p.treatment == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => TreatmentPage(plantId: p.id))),
              photo: key,
              file: disease.imagePath != null && File(disease.imagePath!).existsSync() ? File(disease.imagePath!) : null,
            ),
      history: [for (final e in events.take(4)) e.$2],
      waterLabel: m != null ? "Sula · %60'a kadar" : 'Sulandı olarak kaydet',
      onBack: () => Navigator.pop(context),
      onMenu: () => _menu(context, p),
      onWater: () => _water(context, p),
      onSulama: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SulamaPage())),
      onFertilize: () => _fertilize(context, p),
      onAsk: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FilizChatPage(
            plantId: p.id,
            photo: disease?.imagePath != null && File(disease!.imagePath!).existsSync() ? File(disease.imagePath!) : null,
            diagnosis: disease == null ? null : FilizDiagnosis(name: disease.diseaseName, date: disease.date, description: disease.description, treatment: disease.treatment),
          ),
        ),
      ),
    );
  }

  static String _ago(DateTime d) {
    final n = DateTime.now().difference(d).inDays;
    return n <= 0 ? 'Bugün' : '$n gün önce';
  }
}

// ─────────────────────────── 03 · Bitki Ekle ───────────────────────────
class AddPlantPage extends StatefulWidget {
  const AddPlantPage({super.key, this.name = '', this.latin = '', this.image});
  final String name, latin;
  final File? image;

  @override
  State<AddPlantPage> createState() => _AddPlantPageState();
}

class _AddPlantPageState extends State<AddPlantPage> {
  late final _name = TextEditingController(text: widget.name);
  late final _latin = TextEditingController(text: widget.latin);
  String _location = 'Ev';
  int _interval = 3;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  late File? _image = widget.image;
  bool _iot = false;
  int? _sensor;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _latin.dispose();
    super.dispose();
  }

  String? _busy(List<Plant> plants, int sensor) {
    for (final p in plants) {
      if (p.iotEnabled && p.sensorIndex == sensor - 1) return '${dative(p.name)} bağlı';
    }
    return null;
  }

  Future<void> _pick(ImageSource src) async {
    final f = await pickPhoto(context, src, screenTitle: 'Bitki Ekle');
    if (f != null) setState(() => _image = f);
  }

  Future<void> _photoSheet() async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Fotoğraf çek'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Galeriden seç'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (src != null) await _pick(src);
  }

  Future<void> _pickTime() async {
    final v = await showTimePicker(context: context, initialTime: _time);
    if (v != null) setState(() => _time = v);
  }

  String get _timeLabel => '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      toast(context, 'Bitki adını yaz', error: true);
      return;
    }
    if (_iot && _sensor == null) {
      toast(context, 'Boş bir sensör seç ya da IoT\'yi kapat', error: true);
      return;
    }
    setState(() => _saving = true);
    final plant = Plant(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      latinName: _latin.text.trim().isEmpty ? null : _latin.text.trim(),
      location: _location.toLowerCase(),
      addedDate: DateTime.now(),
      wateringPlan: WateringPlan(intervalDays: _interval, preferredTime: _time),
      imagePath: _image?.path,
      iotEnabled: _iot,
      sensorIndex: _iot ? _sensor! - 1 : null,
    );
    try {
      await context.read<PlantProvider>().addPlant(plant);
      // Sensöre bağlanan bitkinin türe özel eşiği karta yazılır (kart eşleşmişse).
      final esik = PlantDatabase.sulamaEsigi(plant.latinName) ?? PlantDatabase.sulamaEsigi(plant.name);
      if (plant.iotEnabled && plant.sensorIndex != null && esik != null) {
        final bitki = plant.sensorIndex! + 1;
        unawaited(() async {
          await YerelCihazService.yukle();
          if (YerelCihazService.kayitli) await YerelCihazService.esik(bitki, esik);
        }());
      }
      if (!mounted) return;
      final first = DateTime.now().add(Duration(days: _interval));
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => BitkiEklendiView(
            title: '$name eklendi',
            body: 'Bitkilerinin arasına katıldı. İlk sulama ${DateFormat('d MMMM', 'tr').format(first)} $_timeLabel; sana haber vereceğim.',
            photo: photoKeyFor(plant.name, plant.latinName),
            file: photoKeyFor(plant.name, plant.latinName) == null ? _image : null,
            onOpen: () => Navigator.pushReplacement(ctx, MaterialPageRoute(builder: (_) => PlantDetailPage(plantId: plant.id, goTab: (_) {}))),
            onAddAnother: () => Navigator.pushReplacement(ctx, MaterialPageRoute(builder: (_) => const AddPlantPage())),
          ),
        ),
      );
    } catch (e) {
      if (mounted) toast(context, 'Kaydedilemedi: $e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plants = context.watch<PlantProvider>().plants;
    final name = _name.text.trim();
    final key = photoKeyFor(name, _latin.text);
    return BitkiEkleView(
      name: _name,
      latin: _latin,
      location: _location,
      file: _image,
      photo: _image == null ? key : null,
      fromRecognition: widget.name.isNotEmpty,
      iotEnabled: _iot,
      sensor1Busy: _busy(plants, 1),
      sensor2Busy: _busy(plants, 2),
      selectedSensor: _sensor,
      interval: _interval,
      time: _timeLabel,
      loading: _saving,
      onBack: () => Navigator.pop(context),
      onPhoto: _photoSheet,
      onLocation: (v) => setState(() => _location = v),
      onToggleIot: () => setState(() {
        _iot = !_iot;
        if (!_iot) _sensor = null;
      }),
      onSelectSensor: (s) => setState(() => _sensor = s),
      onInterval: (d) => setState(() => _interval = (_interval + d).clamp(1, 30)),
      onTime: _pickTime,
      onSubmit: _saving ? null : _submit,
    );
  }
}

/// Çıkış için kullanılan basit yardımcı (Bitkilerim menüsünden).
Future<void> confirmSignOut(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Çıkış yap'),
      content: const Text('Hesabından çıkmak istiyor musun?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Çıkış yap')),
      ],
    ),
  );
  if (ok == true) await AuthService.instance.signOut();
}

/// Hesabı ve bulut verilerini kalıcı olarak silme (Profil → Hesabı sil).
Future<void> confirmDeleteAccount(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hesabı sil'),
      content: const Text(
          'Hesabın, bitkilerin, analiz geçmişin ve Çiko sohbetlerin kalıcı olarak silinir. Bu işlem geri alınamaz.\n\n'
          'Ortak bir evdeysen evden ayrılırsın; evdeki bitkiler diğer üyelerde kalır.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFC2410C)),
          child: const Text('Kalıcı olarak sil'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final m = ScaffoldMessenger.of(context);
  try {
    await AuthService.instance.deleteAccount();
    m.showSnackBar(const SnackBar(content: Text('Hesabın silindi.')));
  } on FirebaseAuthException catch (e) {
    if (e.code == 'requires-recent-login') {
      await AuthService.instance.signOut();
      m.showSnackBar(const SnackBar(
          duration: Duration(seconds: 6),
          content: Text('Verilerin silindi. Güvenlik için hesabı silmeden önce yeniden giriş yapman gerekiyor; giriş yapıp Profil → Hesabı sil adımını tekrarla.')));
    } else {
      m.showSnackBar(SnackBar(content: Text(AuthService.messageFor(e))));
    }
  } catch (e) {
    m.showSnackBar(const SnackBar(content: Text('Hesap silinemedi. İnternet bağlantını kontrol edip tekrar dene.')));
  }
}

// Döngüsel içe aktarmayı önlemek için sulama sayfası ayrı dosyada.
// ignore: directives_ordering
// ManualWateringPage: watering_pages.dart
class ManualWateringPage extends StatefulWidget {
  const ManualWateringPage({super.key, required this.sensorId, this.plant});
  final int sensorId;
  final Plant? plant;

  @override
  State<ManualWateringPage> createState() => _ManualWateringPageState();
}

class _ManualWateringPageState extends State<ManualWateringPage> {
  double _start = 0, _current = 0, _target = 60;
  int _seconds = 0;
  bool _stopping = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  Future<void> _begin() async {
    final data = await IoTService.fetchSensorData();
    final s = data.where((d) => d.sensorId == widget.sensorId).firstOrNull;
    if (s == null || !IoTService.lastConnected) {
      if (!mounted) return;
      toast(context, 'Sulama cihazına ulaşılamıyor. Cihazın açık ve internete bağlı olduğundan emin ol.', error: true);
      Navigator.pop(context);
      return;
    }
    _start = _current = s.moisture;
    _target = s.threshold + 20;
    final ok = await IoTService.triggerWatering(widget.sensorId);
    if (!mounted) return;
    if (!ok) {
      toast(context, 'Sulama komutu gönderilemedi. ESP32 bağlantısını kontrol et.', error: true);
      Navigator.pop(context);
      return;
    }
    setState(() => _started = true);
    _tick();
  }

  Future<void> _tick() async {
    while (mounted && !_stopping) {
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted || _stopping) return;
      _seconds += 2;
      final data = await IoTService.fetchSensorData();
      final s = data.where((d) => d.sensorId == widget.sensorId).firstOrNull;
      if (s != null) setState(() => _current = s.moisture);
      // Cihaz 60 sn sınırını kendisi uygular; uygulama da aynı sınırda durur.
      if (_current >= _target || _seconds >= 60) {
        await _stop(done: true);
        return;
      }
    }
  }

  Future<void> _stop({bool done = false}) async {
    if (_stopping) return;
    _stopping = true;
    await IoTService.stopWatering(widget.sensorId);
    if (widget.plant != null && mounted) await context.read<PlantProvider>().waterPlant(widget.plant!.id, seconds: _seconds, source: 'manual');
    if (!mounted) return;
    toast(context, done ? 'Sulama tamamlandı · nem %${_current.round()}' : 'Sulama durduruldu');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.plant?.name ?? 'Sensör ${widget.sensorId}';
    final mm = (_seconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_seconds % 60).toString().padLeft(2, '0');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _stop();
      },
      child: CanliSulamaView(
        plant: name,
        sensorId: widget.sensorId,
        start: _start,
        current: _current,
        target: _target,
        elapsed: '$mm:$ss',
        started: _started,
        photo: photoKeyFor(widget.plant?.name, widget.plant?.latinName),
        file: photoKeyFor(widget.plant?.name, widget.plant?.latinName) == null && widget.plant?.imagePath != null && File(widget.plant!.imagePath!).existsSync() ? File(widget.plant!.imagePath!) : null,
        onBack: _stop,
        onStop: _started ? _stop : null,
      ),
    );
  }
}
