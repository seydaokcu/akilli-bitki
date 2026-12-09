import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../models/plant_models.dart';
import '../services/ad_service.dart';
import '../services/ai_service.dart';
import '../services/feedback_service.dart';
import '../services/api_config.dart';
import '../services/plant_provider.dart';
import '../services/plant_service.dart';
import '../services/reminder_service.dart';
import '../services/treatment_logic.dart';
import '../ui/ak/disease_screens.dart';
import '../ui/leafy/akis_view.dart';
import '../ui/leafy/analiz_view.dart';
import '../ui/leafy/tanima_view.dart';
import '../ui/leafy/tarama_view.dart';
import 'chat_page.dart';
import 'helpers.dart';
import 'treatment_page.dart';
import 'plants_pages.dart';

/// Oturum içindeki son tanımalar ve son hastalık analizi (Figma'daki kartlar için).
class AnalysisHistory {
  static final List<(String, String, String)> recent = [];
  static (String, String, String)? lastDisease;
}

String _errorText(Object e) {
  final s = e.toString();
  if (e is TimeoutException || s.contains('TimeoutException')) return 'Bağlantı zaman aşımı';
  if (e is SocketException || s.contains('SocketException') || s.contains('Connection')) return 'Sunucuya bağlanılamadı';
  if (s.contains('Sunucu hatası')) return s.replaceAll('Exception: ', '').split('\n').first;
  return 'Beklenmeyen hata';
}

/// Sunucu adresini düzenleme penceresi; kaydedince [onSaved] (yeniden dene) çağrılır.
Future<void> editServerUrl(BuildContext context, {VoidCallback? onSaved}) async {
  final c = TextEditingController(text: ApiConfig.baseUrl.replaceFirst(RegExp(r'^https?://'), ''));
  final v = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Yapay zekâ sunucusu'),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(controller: c, autofocus: true, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Adres', hintText: '127.0.0.1:8765')),
        const SizedBox(height: 12),
        const Text('USB ile bağlıyken: 127.0.0.1:8765\nAynı Wi-Fi ağındayken: bilgisayarın IP adresi, ör. 192.168.1.25:8765', style: TextStyle(fontSize: 12)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, ApiConfig.defaultUrl), child: const Text('Varsayılan')),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
        TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Kaydet')),
      ],
    ),
  );
  if (v == null) return;
  await ApiConfig.save(v);
  if (context.mounted) toast(context, 'Sunucu: ${ApiConfig.baseUrl}');
  onSaved?.call();
}

/// "Hayır, yanlış" sonrası doğru sınıfı seçtiren pencere. Dönen: seçilen ad ya da 'Bilmiyorum'.
Future<String?> _pickCorrection(BuildContext context, String title, List<String> options) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(shrinkWrap: true, children: [
            Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
            for (final o in options) ListTile(title: Text(o), onTap: () => Navigator.pop(ctx, o)),
            ListTile(title: const Text('Bilmiyorum'), onTap: () => Navigator.pop(ctx, 'Bilmiyorum')),
          ]),
        ),
      ),
    );

String get _serverHost => ApiConfig.baseUrl.replaceFirst(RegExp(r'^https?://'), '');

/// Analiz sırasında ilerlemeyi ve adımları canlandırır.
mixin _ProgressMixin<T extends StatefulWidget> on State<T> {
  double progress = 0.08;
  Timer? _timer;

  void startProgress() {
    _timer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (!mounted) return;
      setState(() => progress = math.min(0.92, progress + (0.95 - progress) * 0.035));
    });
  }

  void stopProgress() => _timer?.cancel();

  List<(String, String)> stepsFor(List<String> labels) {
    final active = (progress * labels.length).floor().clamp(0, labels.length - 1);
    return [for (var i = 0; i < labels.length; i++) (i < active ? 'done' : (i == active ? 'now' : 'todo'), labels[i])];
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

// ─────────────────────────── 04 · Tanıma sekmesi ───────────────────────────
class RecognitionTab extends StatefulWidget {
  const RecognitionTab({super.key, required this.goTab, this.active = false});
  final GoTab goTab;

  /// Sekme görünür mü; kamera yalnız görünürken açık tutulur.
  final bool active;

  @override
  State<RecognitionTab> createState() => _RecognitionTabState();
}

class _RecognitionTabState extends State<RecognitionTab> with WidgetsBindingObserver {
  List<CameraDescription>? _cams;
  CameraController? _cam;
  int _camIdx = 0;
  int _mode = 1; // 0 bitki tanıma, 1 hastalık tespiti
  File? _sonFoto;
  bool _flash = false;
  bool _busy = false;
  String? _error;
  bool _denied = false;
  // Galeri seçici ya da kırpma/sonuç sayfası açıkken true: kamera bu sürede açılmaz.
  bool _acik = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.active) _init();
  }

  @override
  void didUpdateWidget(RecognitionTab old) {
    super.didUpdateWidget(old);
    if (widget.active != old.active) widget.active ? _init() : _close();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _close();
    } else if (state == AppLifecycleState.resumed && widget.active && !_acik && ModalRoute.of(context)?.isCurrent == true) {
      _init();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cam?.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    final c = _cam;
    _cam = null;
    if (mounted) setState(() {});
    await c?.dispose();
  }

  Future<void> _init() async {
    if (_cam != null) return;
    try {
      _cams ??= await availableCameras();
      if (_cams!.isEmpty) {
        if (mounted) setState(() => _error = 'Bu cihazda kamera bulunamadı. Galeriden fotoğraf seçebilirsin.');
        return;
      }
      final c = CameraController(_cams![_camIdx % _cams!.length], ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      await c.setFlashMode(_flash ? FlashMode.always : FlashMode.off);
      // Başlatma sürerken üstte başka sayfa açıldıysa (galeriden dönüşte kırpma/sonuç
      // sayfası) kamerayı arkada açık bırakma: bellek tüketir, emülatörde ekranı dondurur.
      if (!mounted || !widget.active || _acik || ModalRoute.of(context)?.isCurrent != true) {
        await c.dispose();
        return;
      }
      setState(() {
        _cam = c;
        _error = null;
        _denied = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      final denied = e.code.contains('Access') || e.code.contains('ermission');
      setState(() {
        _denied = denied;
        _error = denied ? 'Kamera izni verilmedi. Ayarlardan izin verebilir ya da galeriden fotoğraf seçebilirsin.' : 'Kamera başlatılamadı (${e.code}). Galeriden fotoğraf seçebilirsin.';
      });
    }
  }

  Future<void> _open(File f) async {
    _acik = true;
    try {
      await _close();
      if (!mounted) return;
      setState(() => _sonFoto = f);
      if (_mode == 0) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => RecognitionFlowPage(file: f)));
        AdService.analizBitti();
      } else {
        final chosen = await Navigator.push<File>(context, MaterialPageRoute(builder: (_) => CropPage(file: f)));
        if (chosen != null && mounted) {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => DiseaseFlowPage(file: chosen)));
          AdService.analizBitti();
        }
      }
    } finally {
      _acik = false;
    }
    if (mounted && widget.active) _init();
  }

  Future<void> _shoot() async {
    final c = _cam;
    if (c == null || !c.value.isInitialized || c.value.isTakingPicture) return;
    setState(() => _busy = true);
    try {
      final x = await c.takePicture();
      if (mounted) setState(() => _busy = false);
      await _open(File(x.path));
    } on CameraException catch (e) {
      if (mounted) toast(context, 'Fotoğraf çekilemedi: ${e.description ?? e.code}', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _gallery() async {
    // Galeri açıkken kamera boşuna bellek tutmasın (düşük bellekte sistem uygulamayı
    // öldürüp seçilen fotoğraf kayboluyordu); seçim iptal edilirse yeniden açılır.
    _acik = true;
    await _close();
    File? f;
    try {
      if (!mounted) return;
      f = await pickPhoto(context, ImageSource.gallery);
    } finally {
      _acik = false;
    }
    if (f != null) {
      await _open(f);
    } else if (mounted && widget.active) {
      _init();
    }
  }

  Future<void> _flip() async {
    if ((_cams?.length ?? 0) < 2) return;
    _camIdx++;
    await _close();
    await _init();
  }

  Future<void> _toggleFlash() async {
    setState(() => _flash = !_flash);
    try {
      await _cam?.setFlashMode(_flash ? FlashMode.always : FlashMode.off);
    } on CameraException catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = _cam;
    final ready = c != null && c.value.isInitialized && c.value.previewSize != null;
    return TaramaView(
      galeri: _sonFoto == null ? null : FileImage(_sonFoto!),
      preview: ready
          ? FittedBox(fit: BoxFit.cover, child: SizedBox(width: c.value.previewSize!.height, height: c.value.previewSize!.width, child: CameraPreview(c)))
          : Container(color: const Color(0xFF0F1A15), alignment: Alignment.center, child: _error == null && widget.active ? const CircularProgressIndicator(color: Colors.white54, strokeWidth: 2.4) : null),
      mode: _mode,
      flashOn: _flash,
      busy: _busy,
      message: _error,
      onMode: (m) => setState(() => _mode = m),
      onBack: () => widget.goTab(0),
      onFlash: _toggleFlash,
      onShutter: _shoot,
      onGallery: _gallery,
      onFlip: _flip,
      onSettings: _denied ? () => openAppSettings() : null,
    );
  }
}

class RecognitionFlowPage extends StatefulWidget {
  const RecognitionFlowPage({super.key, required this.file});
  final File file;

  @override
  State<RecognitionFlowPage> createState() => _RecognitionFlowPageState();
}

class _RecognitionFlowPageState extends State<RecognitionFlowPage> with _ProgressMixin {
  RecognitionOutcome? _result;
  Object? _error;
  bool? _fb;
  String? _fbFix;
  bool _yineGoster = false;

  Future<void> _feedback(RecognitionOutcome r, bool correct) async {
    String? actual;
    if (!correct) {
      actual = await _pickCorrection(context, 'Bu bitki aslında ne?', [for (final a in r.alternatives) a.$1]);
      if (actual == null || !mounted) return;
    }
    setState(() {
      _fb = correct;
      _fbFix = actual;
    });
    try {
      await FeedbackService.save(
        model: 'recognition',
        predicted: r.plant.plantName,
        confidence: r.confidence,
        correct: correct,
        actual: actual,
        photoB64: await photoBase64(widget.file.path, max: 512),
      );
    } catch (e) {
      if (mounted) toast(context, 'Geri bildirim kaydedilemedi', error: true);
    }
  }

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _result = null;
      _yineGoster = false;
      progress = 0.08;
    });
    startProgress();
    try {
      final r = await PlantService.recognize(widget.file.path);
      final key = photoKeyFor(r.plant.plantName, r.plant.latinName) ?? 'pothos';
      AnalysisHistory.recent.insert(0, (r.plant.plantName, '%${r.confidence.round()}', key));
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      stopProgress();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return BaglantiView(
        server: _serverHost,
        error: _errorText(_error!),
        file: widget.file,
        onBack: () => Navigator.pop(context),
        onRetry: _run,
        onSettings: () => editServerUrl(context, onSaved: _run),
      );
    }
    final r = _result;
    if (r == null) {
      return IncelemeView(
        soz: 'Bitkine bakıyorum,',
        sozDevam: ' türünü bulacağım…',
        file: widget.file,
        progress: progress,
        steps: stepsFor(const ['Görsel alındı', 'Fotoğraf yönü düzeltildi', 'Tür belirleniyor · YOLOv8', 'Bakım bilgileri hazırlanıyor']),
        onCancel: () => Navigator.pop(context),
      );
    }
    // Model emin değilse (güven %50'nin altında) tek isim yerine ilk 3 olasılığı göster;
    // kullanıcı doğru olanı seçebilir. Testte doğru bitki çoğu zaman ilk 3-5 içindeydi.
    if (r.confidence < 50 && !_yineGoster && r.adaylar.length > 1) {
      return EminDegilView(
        confidence: r.confidence.round(),
        secenekler: [for (final a in r.adaylar.take(3)) (a.$1.plantName, a.$1.latinName, a.$2.round())],
        file: widget.file,
        onBack: () => Navigator.pop(context),
        onRetake: () => Navigator.pop(context),
        onShowAnyway: () => setState(() => _yineGoster = true),
        ilkIpucu: 'Bitkinin tamamını çek',
        onPick: (i) => setState(() {
          _result = r.secimle(i);
          _yineGoster = true;
        }),
      );
    }
    final p = r.plant;
    final key = photoKeyFor(p.plantName, p.latinName);
    return TanimaSonucView(
      ad: p.plantName,
      latin: p.latinName,
      guven: r.confidence.round(),
      file: widget.file,
      bilgiler: [('Işık', p.sunRequirement), ('Sulama', p.wateringFrequency), ('Toprak', p.soilType), ('Boy', p.averageHeight)],
      hakkinda: p.generalInfo.isNotEmpty ? p.generalInfo : p.growingConditions,
      olasiliklar: [for (final a in r.alternatives.take(3)) (a.$1, a.$2, a.$3.round())],
      onBack: () => Navigator.pop(context),
      onAsk: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FilizChatPage(subject: (p.plantName, p.latinName), photo: key == null ? widget.file : null))),
      feedback: _fb,
      correction: _fbFix,
      onFeedbackYes: () => _feedback(r, true),
      onFeedbackNo: () => _feedback(r, false),
      onAdd: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => AddPlantPage(name: p.plantName, latin: p.latinName, image: key == null ? widget.file : null))),
    );
  }
}

// ─────────────────────────── 06 · Hastalık sekmesi ───────────────────────────
class DiseaseTab extends StatefulWidget {
  const DiseaseTab({super.key, required this.goTab});
  final GoTab goTab;

  @override
  State<DiseaseTab> createState() => _DiseaseTabState();
}

class _DiseaseTabState extends State<DiseaseTab> {
  Future<void> _pick(ImageSource src) async {
    final f = await pickPhoto(context, src, screenTitle: 'Hastalık Analizi');
    if (f == null || !mounted) return;
    final chosen = await Navigator.push<File>(context, MaterialPageRoute(builder: (_) => CropPage(file: f)));
    if (chosen == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => DiseaseFlowPage(file: chosen)));
    AdService.analizBitti();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return DiseaseStartView(
      onCamera: () => _pick(ImageSource.camera),
      onGallery: () => _pick(ImageSource.gallery),
      onNav: widget.goTab,
    );
  }
}

// ─────────────────────────── 06b · Kırpma ───────────────────────────
class CropPage extends StatefulWidget {
  const CropPage({super.key, required this.file});
  final File file;

  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage> {
  static const _areaW = kKirpW, _areaH = kKirpH;
  img.Image? _decoded;
  Rect _imgRect = const Rect.fromLTWH(0, 0, _areaW, _areaH);
  Rect _sel = const Rect.fromLTWH(100, 150, 150, 130);
  Offset? _start;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final bytes = await widget.file.readAsBytes();
    final d = img.decodeImage(bytes);
    if (d == null || !mounted) return;
    final baked = img.bakeOrientation(d);
    final s = math.min(_areaW / baked.width, _areaH / baked.height);
    final w = baked.width * s, h = baked.height * s;
    final r = Rect.fromLTWH((_areaW - w) / 2, (_areaH - h) / 2, w, h);
    setState(() {
      _decoded = baked;
      _imgRect = r;
      _sel = Rect.fromCenter(center: r.center, width: r.width * 0.5, height: r.height * 0.4);
    });
  }

  Offset _clamp(Offset p) => Offset(p.dx.clamp(_imgRect.left, _imgRect.right), p.dy.clamp(_imgRect.top, _imgRect.bottom));

  Future<void> _crop() async {
    final d = _decoded;
    if (d == null) return;
    final s = d.width / _imgRect.width;
    final x = ((_sel.left - _imgRect.left) * s).round(), y = ((_sel.top - _imgRect.top) * s).round();
    final w = (_sel.width * s).round(), h = (_sel.height * s).round();
    if (w < 32 || h < 32) {
      toast(context, 'Seçilen bölge çok küçük', error: true);
      return;
    }
    setState(() => _busy = true);
    final out = img.copyCrop(d, x: x, y: y, width: w, height: h);
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/kirpma_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await f.writeAsBytes(img.encodeJpg(out, quality: 92));
    if (mounted) Navigator.pop(context, f);
  }

  @override
  Widget build(BuildContext context) {
    // Seçim, görsel alanının (390×600 tasarım) koordinatlarında.
    return KirpmaView(
      selection: _sel,
      file: widget.file,
      onBack: () => Navigator.pop(context),
      onUseAll: () => Navigator.pop(context, widget.file),
      onAnalyze: _busy ? null : _crop,
      onPanStart: (d) => _start = _clamp(d.localPosition),
      onPanUpdate: (d) {
        if (_start == null) return;
        setState(() => _sel = Rect.fromPoints(_start!, _clamp(d.localPosition)));
      },
    );
  }
}

// ─────────────────────────── 07 · Hastalık analizi akışı ───────────────────────────
class DiseaseFlowPage extends StatefulWidget {
  const DiseaseFlowPage({super.key, required this.file, this.controlPlantId});
  final File file;

  /// Tedavi takibindeki kontrol fotoğrafı: sonuç bu bitkiye kaydedilip geri dönülür.
  final String? controlPlantId;

  @override
  State<DiseaseFlowPage> createState() => _DiseaseFlowPageState();
}

class _DiseaseFlowPageState extends State<DiseaseFlowPage> with _ProgressMixin {
  DiseaseAnalysisResult? _result;
  Object? _error;
  bool _showAnyway = false;
  bool _saved = false;
  bool? _fb;
  String? _fbFix;

  Future<void> _feedback(DiseaseAnalysisResult r, bool correct) async {
    String? actual;
    if (!correct) {
      actual = await _pickCorrection(context, 'Doğru teşhis hangisi?', [for (final c in AIService.diseaseClasses) c.$2]);
      if (actual == null || !mounted) return;
    }
    setState(() {
      _fb = correct;
      _fbFix = actual;
    });
    try {
      await FeedbackService.save(
        model: 'disease',
        predicted: r.rawClass,
        confidence: r.confidence * 100,
        correct: correct,
        actual: actual == null ? null : (AIService.diseaseClasses.where((c) => c.$2 == actual).firstOrNull?.$1 ?? actual),
        photoB64: await photoBase64(widget.file.path, max: 512),
        extra: {'resnet': r.resnetConfidence, 'efficientnet': r.efficientnetConfidence},
      );
    } catch (e) {
      if (mounted) toast(context, 'Geri bildirim kaydedilemedi', error: true);
    }
  }
  final _when = DateTime.now();

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _error = null;
      _result = null;
      progress = 0.08;
    });
    startProgress();
    try {
      final r = await AIService.analyzeDiseaseFromImage(widget.file.path);
      AnalysisHistory.lastDisease = ('Son analiz · ${DateFormat('d MMM', 'tr').format(_when)}', r.diseaseName.replaceAll(' - ', ' – '), '%${(r.confidence * 100).round()} güven');
      if (widget.controlPlantId != null) {
        await _saveControl(r);
        if (mounted) Navigator.pop(context, true);
        return;
      }
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      stopProgress();
    }
  }

  DiseaseRecord _record(DiseaseAnalysisResult r, String? photo, {double? tracked}) => DiseaseRecord(
        id: '${_when.millisecondsSinceEpoch}',
        date: _when,
        diseaseName: r.diseaseName,
        description: r.description,
        treatment: r.treatment,
        imagePath: photo,
        confidence: r.confidence * 100,
        rawClass: r.rawClass,
        trackedScore: tracked,
      );

  /// Tedavi kontrolü: takip edilen hastalığın yeni fotoğraftaki olasılığıyla kaydeder.
  Future<void> _saveControl(DiseaseAnalysisResult r) async {
    final provider = context.read<PlantProvider>();
    final plant = provider.plants.where((p) => p.id == widget.controlPlantId).firstOrNull;
    final t = plant?.treatment;
    if (plant == null || t == null) return;
    final photo = await persistPhoto(widget.file, '${_when.millisecondsSinceEpoch}');
    final score = trackedScoreFrom(trackedName: t.diseaseName, resultName: r.diseaseName, resultConfidence: r.confidence * 100, top5: r.top5);
    await provider.addDiseaseRecord(plant.id, _record(r, photo, tracked: score));
  }

  /// Sonucu bir bitkiye kaydeder; hastalık varsa 7 günlük tedavi takibi başlatır.
  Future<void> _saveToPlant(DiseaseAnalysisResult r) async {
    final provider = context.read<PlantProvider>();
    final plants = provider.plants;
    if (plants.isEmpty) {
      await _save(r);
      return;
    }
    final parts = r.diseaseName.split(' - ');
    final match = _matchPlant(parts.length == 2 ? parts[0] : r.diseaseName);
    final ordered = [...plants]..sort((a, b) => (a.id == match ? 0 : 1).compareTo(b.id == match ? 0 : 1));
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: Text('Hangi bitkin?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          for (final p in ordered.take(6))
            ListTile(
              title: Text(p.name),
              subtitle: Text(p.id == match ? 'Teşhisle eşleşiyor' : sensorLabel(p)),
              trailing: p.treatment?.active ?? false ? const Text('takipte') : null,
              onTap: () => Navigator.pop(ctx, p.id),
            ),
        ]),
      ),
    );
    if (chosen == null || !mounted) return;
    final plant = plants.firstWhere((p) => p.id == chosen);
    final sick = !r.rawClass.toLowerCase().contains('healthy');
    final active = plant.treatment?.active ?? false;
    final photo = await persistPhoto(widget.file, '${_when.millisecondsSinceEpoch}');
    double? tracked;
    if (active) {
      tracked = trackedScoreFrom(trackedName: plant.treatment!.diseaseName, resultName: r.diseaseName, resultConfidence: r.confidence * 100, top5: r.top5);
    }
    await provider.addDiseaseRecord(plant.id, _record(r, photo, tracked: tracked), startTreatment: sick);
    unawaited(_save(r, quiet: true));
    if (!mounted) return;
    if (sick && !active) {
      for (final d in const [3, 7]) {
        await ReminderService.schedule(days: d, title: '${plant.name} · tedavi kontrolü', body: '${parts.length == 2 ? parts[1] : r.diseaseName} takibi: yaprağın yeni fotoğrafını çek.');
      }
    }
    if (!mounted) return;
    if (sick || active) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => TreatmentPage(plantId: plant.id)));
    } else {
      toast(context, '${plant.name} için sonuç kaydedildi');
    }
  }

  /// Teşhisteki tür adıyla eşleşen kullanıcı bitkisi (Çiko'ya bağlam olarak).
  String? _matchPlant(String species) {
    final key = photoKeyFor(species);
    for (final p in context.read<PlantProvider>().plants) {
      if (key != null && photoKeyFor(p.name, p.latinName) == key) return p.id;
      if (p.name.toLowerCase().contains(species.toLowerCase())) return p.id;
    }
    return null;
  }

  Future<void> _save(DiseaseAnalysisResult r, {bool quiet = false}) async {
    if (_saved) {
      if (!quiet) toast(context, 'Bu sonuç zaten kaydedildi');
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).collection('diseases').add({
        'date': _when.toIso8601String(),
        'class': r.rawClass,
        'name': r.diseaseName,
        'confidence': r.confidence,
        'resnet': r.resnetConfidence,
        'efficientnet': r.efficientnetConfidence,
        'treatment': r.treatment,
      });
      _saved = true;
      if (mounted && !quiet) toast(context, 'Sonuç hastalık geçmişine kaydedildi');
    } catch (e) {
      if (mounted) toast(context, 'Kaydedilemedi: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return BaglantiView(
        server: _serverHost,
        error: _errorText(_error!),
        file: widget.file,
        onBack: () => Navigator.pop(context),
        onRetry: _run,
        onSettings: () => editServerUrl(context, onSaved: _run),
      );
    }
    final r = _result;
    if (r == null) {
      return IncelemeView(
        file: widget.file,
        progress: progress,
        steps: stepsFor(const ['Görsel alındı', 'Bölge hazırlandı', 'Sınıflandırılıyor · YOLOv8', 'Bakım önerileri hazırlanıyor']),
        onCancel: () => Navigator.pop(context),
      );
    }
    final pct = (r.confidence * 100).round();
    if (pct < 50 && !_showAnyway) {
      String kisa(String ad) => ad.contains(' - ') ? ad.split(' - ')[1] : ad;
      String bitki(String ad) => ad.contains(' - ') ? ad.split(' - ')[0] : '';
      return EminDegilView(
        confidence: pct,
        secenekler: r.top5.isEmpty
            ? [(kisa(r.diseaseName), bitki(r.diseaseName), pct)]
            : [for (final t in r.top5.take(3)) (kisa(t.$1), bitki(t.$1), t.$2.round())],
        file: widget.file,
        onBack: () => Navigator.pop(context),
        onRetake: () => Navigator.pop(context),
        onShowAnyway: () => setState(() => _showAnyway = true),
        onPick: (i) => setState(() {
          _result = AIService.secimle(r, i);
          _showAnyway = true;
        }),
      );
    }
    final parts = r.diseaseName.split(' - ');
    final saglikli = r.rawClass.toLowerCase().contains('healthy');
    final tur = hastalikTuru(r.rawClass, r.diseaseName);
    final cozum = r.preventionTips.where((e) => e.trim().isNotEmpty).take(4).toList();
    return AnalizSonucView(
      isiHaritasi: r.isiHaritasi,
      baslik: saglikli ? 'Sağlıklı' : (parts.length == 2 ? parts[1] : r.diseaseName),
      tur: saglikli ? (parts.length == 2 ? parts[0] : 'Bitki') : tur,
      mantar: tur.startsWith('Fungal'),
      saglikli: saglikli,
      olasilik: pct,
      aciklama: [r.description, r.cause].where((e) => e.trim().isNotEmpty).join(' '),
      cozumler: cozum.isNotEmpty ? cozum : r.treatment.split(RegExp(r'(?<=[.!])\s+')).where((e) => e.trim().length > 3).take(4).toList(),
      file: widget.file,
      dugme: saglikli ? 'Bitkime kaydet' : 'Bakım Planı Oluştur',
      onBack: () => Navigator.pop(context),
      feedback: _fb,
      correction: _fbFix,
      onFeedbackYes: () => _feedback(r, true),
      onFeedbackNo: () => _feedback(r, false),
      onSave: () => _saveToPlant(r),
      onAsk: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FilizChatPage(
            plantId: _matchPlant(parts.length == 2 ? parts[0] : r.diseaseName),
            photo: widget.file,
            diagnosis: FilizDiagnosis(
              name: parts.length == 2 ? parts[1] : r.diseaseName,
              confidence: r.confidence * 100,
              date: _when,
              description: r.description,
              cause: r.cause,
              treatment: r.treatment,
            ),
          ),
        ),
      ),
    );
  }
}

/// Sunucu hatası ekranını bağımsız açmak için (ör. ayarlardan).
class ServerErrorPage extends StatelessWidget {
  const ServerErrorPage({super.key, required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) => BaglantiView(server: _serverHost, error: _errorText(error), onBack: () => Navigator.pop(context), onRetry: () => Navigator.pop(context));
}

/// Hastalık sınıfından tür etiketi: "Fungal (Mantar)", "Bakteriyel", "Viral", "Zararlı".
String hastalikTuru(String rawClass, String name) {
  final s = '$rawClass $name'.toLowerCase();
  if (s.contains('bacter') || s.contains('bakter')) return 'Bakteriyel';
  if (s.contains('virus') || s.contains('mosaic') || s.contains('curl') || s.contains('virüs') || s.contains('mozaik')) return 'Viral';
  if (s.contains('mite') || s.contains('akar') || s.contains('insect') || s.contains('böcek') || s.contains('dactylopius') || s.contains('koşnil') || s.contains('cochineal')) return 'Zararlı (böcek)';
  if (s.contains('toxicity') || s.contains('toksisite')) return 'Besin dengesizliği';
  if (s.contains('sunburn') || s.contains('güneş yanığı')) return 'Çevresel (güneş)';
  if (s.contains('withering') || s.contains('solgunluğu') || s.contains('tip_necrosis') || s.contains('ucu nekrozu')) return 'Bakım kaynaklı';
  return 'Fungal (Mantar)';
}
