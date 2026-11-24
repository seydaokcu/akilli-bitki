import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/plant_models.dart';
import '../services/iot_service.dart';
import '../services/plant_provider.dart';
import '../ui/leafy/sulama_view.dart';
import '../ui/ak/watering_screens.dart';
import '../services/vacation_service.dart';
import 'helpers.dart';
import 'insights.dart';
import 'plants_pages.dart';

// ─────────────────────────── 08 · Akıllı Sulama / 12 · Demo Modu ───────────────────────────
/// Akıllı sulama paneli (ESP32 sensörleri, pompa, tatil modu). Eskiden alt menüde sekmeydi;
/// artık bitki detayından [SulamaPage] olarak açılır.
class WateringTab extends StatefulWidget {
  const WateringTab({super.key, required this.goTab, required this.active, this.onBack});
  final GoTab goTab;

  /// Sayfa olarak açıldıysa geri düğmesi; alt menü gizlenir.
  final VoidCallback? onBack;

  /// Sekme görünürken sensörler 10 sn'de bir okunur.
  final bool active;

  @override
  State<WateringTab> createState() => _WateringTabState();
}

class _WateringTabState extends State<WateringTab> {
  List<IoTSensorData> _data = [];
  bool _yuklendi = false;
  Timer? _timer;
  bool _reconnecting = false;
  final _autoStart = <int, DateTime>{};
  bool _vacation = false;
  DateTime? _vacationSince;

  Future<void> _toggleVacation() async {
    final turnOn = !_vacation;
    final ok = turnOn ? await VacationService.enable({for (final s in _data) s.sensorId: s.threshold}) : await VacationService.disable();
    if (!mounted) return;
    if (!ok) {
      toast(context, 'ESP32\'ye ulaşılamadı; eşikler değiştirilemedi', error: true);
      return;
    }
    setState(() {
      _vacation = turnOn;
      _vacationSince = turnOn ? DateTime.now() : null;
    });
    toast(context, turnOn ? 'Tatil modu açık: eşikler %${VacationService.boost.round()} yükseltildi' : 'Tatil modu kapandı: eski eşikler geri yüklendi');
    _refresh();
  }

  /// Bu ayın sulama ve tahmini su özeti (bakım günlüğünden).
  (String, String)? _waterSummary(List<Plant> plants) {
    final now = DateTime.now();
    final events = [for (final p in plants) ...p.careLog.where((e) => e.type == 'water' && e.date.year == now.year && e.date.month == now.month)];
    if (events.isEmpty) return null;
    final ml = events.fold<int>(0, (a, e) => a + (e.ml ?? 0));
    final auto = events.where((e) => e.source == 'auto').length;
    final liters = ml >= 1000 ? '${(ml / 1000).toStringAsFixed(1).replaceAll('.', ',')} L' : '$ml ml';
    return (
      ml > 0 ? '${DateFormat('MMMM', 'tr').format(now)}: ~$liters su' : '${DateFormat('MMMM', 'tr').format(now)}: ${events.length} sulama',
      '${events.length} sulama · $auto otomatik · pompa ${PlantProvider.pumpMlPerSecond.round()} ml/sn',
    );
  }
  late final _ip = TextEditingController(text: IoTService.esp32BaseUrl.replaceFirst(RegExp(r'^https?://'), ''));

  @override
  void initState() {
    super.initState();
    VacationService.state().then((s) {
      if (mounted) {
        setState(() {
          _vacation = s.$1;
          _vacationSince = s.$2;
        });
      }
    });
    _refresh();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant WateringTab old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) {
      _schedule();
      if (widget.active) _refresh();
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (widget.active) _timer = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
  }

  Future<void> _refresh() async {
    final d = await IoTService.fetchSensorData();
    if (!mounted) return;
    setState(() {
      _data = d;
      _yuklendi = true;
    });
    // Sensöre bağlı bitkilerin nemini güncelle
    final provider = context.read<PlantProvider>();
    if (IoTService.lastConnected) {
      for (final s in d) {
        provider.updateSensorData(s.sensorId, s.moisture);
        // Cihazın kendi (otomatik) sulamasını süresiyle günlüğe yaz: vana açık→kapalı geçişi.
        final started = _autoStart[s.sensorId];
        if (s.isWatering && started == null) {
          _autoStart[s.sensorId] = DateTime.now();
        } else if (!s.isWatering && started != null) {
          _autoStart.remove(s.sensorId);
          final p = _plantFor(provider.plants, s.sensorId);
          if (p != null) unawaited(provider.waterPlant(p.id, seconds: DateTime.now().difference(started).inSeconds.clamp(1, 60), source: 'auto'));
        }
      }
      unawaited(notifyInsights(provider));
    }
  }

  Future<void> _reconnect() async {
    final ip = _ip.text.trim();
    if (ip.isEmpty) return;
    setState(() => _reconnecting = true);
    IoTService.esp32BaseUrl = ip.startsWith('http') ? ip : 'http://$ip';
    await _refresh();
    if (!mounted) return;
    setState(() => _reconnecting = false);
    toast(context, IoTService.lastConnected ? 'ESP32 bağlandı' : 'ESP32\'ye hâlâ ulaşılamıyor', error: !IoTService.lastConnected);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ip.dispose();
    super.dispose();
  }

  Plant? _plantFor(List<Plant> plants, int sensorId) {
    for (final p in plants) {
      if (p.iotEnabled && p.sensorIndex == sensorId - 1) return p;
    }
    return null;
  }

  void _threshold(IoTSensorData s, Plant? p) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ThresholdPage(sensorId: s.sensorId, plantName: p?.name ?? 'Sensör ${s.sensorId}', initial: s.threshold)),
      ).then((_) => _refresh());

  WSensor _sensor(IoTSensorData s, Plant? p, VoidCallback onWater) {
    final key = photoKeyFor(p?.name, p?.latinName);
    final file = key == null && p?.imagePath != null && File(p!.imagePath!).existsSync() ? File(p.imagePath!) : null;
    final last = p?.lastWatered == null ? 'kayıt yok' : DateFormat('d MMMM', 'tr').format(p!.lastWatered!);
    return WSensor(
      index: s.sensorId,
      plant: p?.name ?? 'Bitki atanmadı',
      moisture: s.moisture,
      threshold: s.threshold,
      warn: s.needsWatering,
      valve: 'Vana ${s.sensorId}: ${s.isWatering ? 'açık' : 'kapalı'} · son sulama $last',
      photo: s.needsWatering && key == 'aloe' ? 'aloe_susuz' : key,
      file: file,
      onWater: onWater,
      onThreshold: () => _threshold(s, p),
    );
  }

  void _water(IoTSensorData s, Plant? p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ManualWateringPage(sensorId: s.sensorId, plant: p))).then((_) => _refresh());

  @override
  Widget build(BuildContext context) {
    final plants = context.watch<PlantProvider>().plants;
    if (!_yuklendi) {
      return const Scaffold(backgroundColor: Color(0xFFFBF6EA), body: Center(child: CircularProgressIndicator(color: Color(0xFF8DBE16))));
    }
    final p1 = _plantFor(plants, 1), p2 = _plantFor(plants, 2);

    // Bağlantı yoksa yalnız cihazdan gerçekten gelmiş son değerler gösterilir.
    if (!IoTService.lastConnected || _data.length < 2) {
      String short(Plant? p, int i) => 'Sensör $i · ${p?.name.split(' ').first ?? 'boş'}';
      return CihazYokView(
        ip: _ip,
        reconnecting: _reconnecting,
        onReconnect: _reconnect,
        onNav: widget.onBack == null ? widget.goTab : null,
        onBack: widget.onBack,
        demo: [for (final s in _data) (short(s.sensorId == 1 ? p1 : p2, s.sensorId), '%${s.moisture.round()}')],
      );
    }
    final s1 = _data[0], s2 = _data[1];

    final decision = IoTService.evaluateWatering(s1, s2);
    final first = decision.priority.isNotEmpty ? (decision.priority.first == 1 ? s1 : s2) : null;
    final firstPlant = first == null ? null : (first.sensorId == 1 ? p1 : p2);
    final gap = first == null ? 0 : (first.threshold - first.moisture).round();

    return SulamaPaneliView(
      host: IoTService.esp32BaseUrl.replaceFirst(RegExp(r'^https?://'), ''),
      decisionTitle: first == null ? 'Sistem kararı: sulama gerekmiyor' : 'Sistem kararı: ${firstPlant?.name.split(' ').first ?? 'Sensör ${first.sensorId}'} sulanacak',
      decisionText: first == null ? 'İki bitki de yeterli nemde' : 'Sensör ${first.sensorId} nemi eşiğin $gap puan altında',
      sensors: [_sensor(s1, p1, () => _water(s1, p1)), _sensor(s2, p2, () => _water(s2, p2))],
      onNav: widget.onBack == null ? widget.goTab : null,
        onBack: widget.onBack,
      onAuto: () => toast(context, 'Otomatik sulama cihazda, eşik değerine göre çalışır'),
      insights: insightCards(context, context.read<PlantProvider>(), [if (p1 != null) p1, if (p2 != null) p2]),
      vacation: _vacation,
      vacationSub: _vacation && _vacationSince != null ? '${DateTime.now().difference(_vacationSince!).inDays + 1}. gün · eşikler %${VacationService.boost.round()} yüksek' : null,
      onVacation: _toggleVacation,
      water: _waterSummary(plants),
    );
  }
}

/// Bitki detayından açılan akıllı sulama sayfası.
class SulamaPage extends StatelessWidget {
  const SulamaPage({super.key});

  @override
  Widget build(BuildContext context) => WateringTab(goTab: (_) {}, active: true, onBack: () => Navigator.pop(context));
}

// ─────────────────────────── 09 · Eşik Ayarı ───────────────────────────
class ThresholdPage extends StatefulWidget {
  const ThresholdPage({super.key, required this.sensorId, required this.plantName, required this.initial});
  final int sensorId;
  final String plantName;
  final double initial;

  @override
  State<ThresholdPage> createState() => _ThresholdPageState();
}

class _ThresholdPageState extends State<ThresholdPage> {
  late double _value = widget.initial.clamp(10, 90).roundToDouble();
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await IoTService.setThreshold(widget.sensorId, _value);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      toast(context, 'Eşik %${_value.round()} olarak kaydedildi');
      Navigator.pop(context);
    } else {
      toast(context, 'Eşik gönderilemedi. ESP32 bağlantısını kontrol et.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return EsikView(
      sensor: widget.sensorId,
      plant: widget.plantName,
      value: _value,
      saving: _saving,
      onChanged: (v) => setState(() => _value = v),
      onCancel: () => Navigator.pop(context),
      onSave: _saving ? null : _save,
    );
  }
}
