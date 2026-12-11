import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/plant_models.dart';
import '../services/ad_service.dart';
import '../services/ai_service.dart';
import '../services/chat_hakki.dart';
import '../services/chat_memory.dart';
import '../services/chat_service.dart';
import '../services/iot_service.dart';
import '../services/plant_provider.dart';
import '../services/reminder_service.dart';
import '../ui/ak/chat_screen.dart';
import 'helpers.dart';
import 'insights.dart';

/// Çiko'ya verilen teşhis bağlamı (hastalık sonucu ya da bitkinin son analizi).
class FilizDiagnosis {
  const FilizDiagnosis({required this.name, this.confidence, this.date, this.description, this.cause, this.treatment});
  final String name;
  final double? confidence; // yüzde
  final DateTime? date;
  final String? description, cause, treatment;

  Map<String, dynamic> toJson() => {
        'name': name,
        if (confidence != null) 'confidence': confidence,
        if (date != null) 'date': DateFormat('d MMMM y', 'tr').format(date!),
        if (description != null && description!.isNotEmpty) 'description': description,
        if (cause != null && cause!.isNotEmpty) 'cause': cause,
        if (treatment != null && treatment!.isNotEmpty) 'treatment': treatment,
      };
}

/// Çiko sohbet asistanı (Figma 104:26). Yanıtlar ai_backend /chat ucundan gelir.
class FilizChatPage extends StatefulWidget {
  const FilizChatPage({super.key, this.plantId, this.diagnosis, this.photo, this.subject, this.ask});

  /// Kullanıcının bitkilerinden konuşulan bitki.
  final String? plantId;
  final FilizDiagnosis? diagnosis;

  /// Bağlam kartındaki fotoğraf (ör. analiz edilen yaprak).
  final File? photo;

  /// Kullanıcının bitkisi olmayan konu (ör. tanıma sonucu): (ad, Latince ad).
  final (String, String)? subject;

  /// Açılınca hemen sorulacak soru (ör. bir uyarının "Çiko" düğmesi).
  final String? ask;

  @override
  State<FilizChatPage> createState() => _FilizChatPageState();
}

class _FilizChatPageState extends State<FilizChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <ChatMessage>[];
  final _turns = <ChatTurn>[];
  DateTime _opened = DateTime.now();
  bool _typing = false;

  // Sesli kullanım: konuşmayı yazıya çevirme ve yanıtları sesli okuma.
  final _stt = SpeechToText();
  final _tts = FlutterTts();
  bool _sttReady = false, _listening = false, _readAloud = false;
  bool? _ttsOk;

  /// Türkçe sesli okuma hazır mı? Bazı telefonlarda (ör. Samsung) varsayılan motorda
  /// Türkçe ses yüklü olmuyor; Google'ın motoru kuruluysa onu kullanır.
  Future<bool> _ttsReady() async {
    if (_ttsOk != null) return _ttsOk!;
    var ok = false;
    try {
      final engines = [for (final e in (await _tts.getEngines as List? ?? const [])) e.toString()];
      if (engines.contains('com.google.android.tts')) await _tts.setEngine('com.google.android.tts');
      ok = (await _tts.isLanguageAvailable('tr-TR')) == true;
      if (ok) {
        await _tts.setLanguage('tr-TR');
        await _tts.setSpeechRate(0.5);
      }
    } catch (_) {}
    _ttsOk = ok;
    if (!ok && mounted) toast(context, 'Türkçe sesli okuma için telefonda Türkçe ses paketi gerekli (Ayarlar › Metin okuma)', error: true);
    return ok;
  }

  /// Hafızaya yazılacak mesajlar (karşılama ve hata mesajları hariç).
  final _store = <StoredMessage>[];

  /// Sohbetin saklandığı anahtar: bitki sohbeti ya da genel sohbet. Teşhis/tanıma
  /// sonucundan açılan geçici sohbetler saklanmaz.
  String? get _memoryKey => widget.plantId ?? (widget.diagnosis == null && widget.subject == null ? 'genel' : null);

  String get _userName {
    final u = FirebaseAuth.instance.currentUser;
    final n = (u?.displayName ?? '').trim();
    return n.isEmpty ? '' : n.split(' ').first;
  }

  Plant? _plant(PlantProvider p) {
    if (widget.plantId == null) return null;
    for (final x in p.plants) {
      if (x.id == widget.plantId) return x;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _greet();
    _restore();
    _hakOku();
    SharedPreferences.getInstance().then((p) => _readAloud = p.getBool('filiz_sesli') ?? false);
  }

  Future<void> _mic() async {
    if (_listening) {
      await _stt.stop();
      setState(() => _listening = false);
      return;
    }
    if (!_sttReady) {
      _sttReady = await _stt.initialize(
        onStatus: (s) {
          if ((s == 'done' || s == 'notListening') && mounted) setState(() => _listening = false);
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
    }
    if (!_sttReady) {
      if (mounted) toast(context, 'Mikrofon kullanılamıyor; izin verdiğinden emin ol', error: true);
      return;
    }
    await _tts.stop();
    setState(() => _listening = true);
    await _stt.listen(
      listenOptions: SpeechListenOptions(partialResults: true, listenMode: ListenMode.dictation, localeId: 'tr_TR'),
      onResult: (r) {
        _input.text = r.recognizedWords;
        if (r.finalResult && mounted) {
          setState(() => _listening = false);
          if (r.recognizedWords.trim().isNotEmpty) _send();
        }
      },
    );
  }

  Future<void> _speak(ChatReply r) async {
    if (!_readAloud || !await _ttsReady()) return;
    await _tts.speak([r.reply, for (var i = 0; i < r.steps.length; i++) '${i + 1}. ${r.steps[i]}', if (r.tip != null) r.tip!].join(' '));
  }

  /// Hafızadaki önceki konuşmayı yükler; yoksa karşılama mesajı kalır.
  Future<void> _restore() async {
    final key = _memoryKey;
    final saved = key == null ? const <StoredMessage>[] : await ChatMemory.load(key);
    if (!mounted) return;
    if (saved.isNotEmpty) {
      setState(() {
        _messages.clear();
        _turns.clear();
        _store.addAll(saved);
        _opened = saved.first.at;
        for (final m in saved) {
          final text = m.hadPhoto ? '📷 ${m.text}' : m.text;
          _messages.add(ChatMessage(fromUser: m.fromUser, text: text, steps: m.steps, tip: m.tip, badge: m.badge));
          _turns.add(ChatTurn(m.fromUser, [text, ...m.steps.asMap().entries.map((e) => '${e.key + 1}. ${e.value}'), if (m.tip != null) m.tip!].join('\n')));
        }
        if (widget.diagnosis != null) _greet();
      });
      _toEnd();
    }
    if (widget.ask != null && mounted) _send(widget.ask);
  }

  void _remember() {
    final key = _memoryKey;
    if (key != null) ChatMemory.save(key, _store).catchError((_) {});
  }

  @override
  void dispose() {
    _stt.cancel();
    _tts.stop();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _greet() {
    final plant = _plant(context.read<PlantProvider>());
    final d = widget.diagnosis;
    final hi = _userName.isEmpty ? 'Merhaba.' : 'Merhaba $_userName.';
    final name = plant?.name ?? widget.subject?.$1;
    final String text;
    if (d != null) {
      final conf = d.confidence != null ? ' (%${d.confidence!.round()})' : '';
      text = '$hi ${name != null ? "${_genitive(name)} " : 'Bitkinde '}${d.name.toLowerCase()} olabilir$conf. Kesin teşhis değil ama birlikte bakalım. Ne sormak istersin?';
    } else if (name != null) {
      text = '$hi $name hakkında ne merak ediyorsun? Sulama, ışık, hastalık… hepsini konuşabiliriz.';
    } else {
      text = '$hi Ben Çiko, bitki asistanın. Bitkilerinle ilgili ne sormak istersin?';
    }
    _messages.add(ChatMessage(fromUser: false, text: text));
    _turns.add(ChatTurn(false, text));
  }

  /// "Aloe Vera" → "Aloe Vera'nda" yerine sade: "Aloe Vera'da" (bulunma hâli).
  static String _genitive(String w) {
    const back = 'aıou', front = 'eiöü';
    String? v;
    for (var i = w.length - 1; i >= 0; i--) {
      final c = w[i].toLowerCase();
      if (back.contains(c) || front.contains(c)) {
        v = c;
        break;
      }
    }
    final hard = 'fstkçşhp'.contains(w[w.length - 1].toLowerCase());
    final a = v != null && back.contains(v) ? 'a' : 'e';
    return "$w'${hard ? 't' : 'd'}$a";
  }

  List<String> get _quick => widget.diagnosis != null
      ? const ['Neden oldu?', 'Nasıl tedavi ederim?', 'Diğer bitkilerime bulaşır mı?']
      : const ['Ne sıklıkla sulamalıyım?', 'Yaprakları neden sararır?', 'Nasıl bir ışık sever?'];

  FilizContext _context(PlantProvider provider) {
    final plant = _plant(provider);
    Map<String, dynamic> plantMap(Plant p) => {
          'name': p.name,
          if (p.latinName != null) 'latin': p.latinName,
          if (p.location.isNotEmpty) 'location': p.location,
          if (p.iotEnabled && p.sensorIndex != null) 'sensor': p.sensorIndex! + 1,
          if (p.iotEnabled && p.currentMoisture != null) 'moisture': p.currentMoisture,
          if (p.iotEnabled) 'threshold': 40,
          if (p.lastWatered != null) 'last_watered': DateFormat('d MMMM', 'tr').format(p.lastWatered!),
          if (p.iotEnabled) 'insights': [for (final i in plantInsights(provider, p)) i.summary],
          if (p.treatment?.active ?? false) 'treatment': '${p.treatment!.diseaseName} tedavisi, ${p.treatment!.dayIndex}. gün',
        };
    return FilizContext(
      userName: _userName.isEmpty ? null : _userName,
      plant: plant != null ? plantMap(plant) : (widget.subject != null ? {'name': widget.subject!.$1, 'latin': widget.subject!.$2} : null),
      diagnosis: widget.diagnosis?.toJson(),
      plants: [for (final p in provider.plants.where((p) => p.id != plant?.id).take(8)) plantMap(p)],
    );
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  /// Kalan soru hakkı; null iken henüz okunmadı.
  int? _hak;

  Future<void> _hakOku() async {
    final k = await ChatHakki.kalan();
    if (mounted) setState(() => _hak = k);
  }

  /// Hak bitince sohbete reklam teklifi ekler.
  void _hakBittiMesaji() {
    setState(() {
      _messages.removeWhere((m) => m.error);
      _messages.add(ChatMessage(
        fromUser: false,
        error: true,
        text: 'Bugünkü ${ChatHakki.gunlukUcretsiz} ücretsiz soru hakkın bitti. Kısa bir reklam izlersen ${ChatHakki.reklamOdulu} soru hakkı daha kazanırsın; ücretsiz hakların yarın yenilenir.',
        buttons: [ChatButton('Reklam izle · +${ChatHakki.reklamOdulu} soru', primary: true, onTap: _reklamIzle)],
      ));
    });
    _toEnd();
  }

  Future<void> _reklamIzle() async {
    final m = ScaffoldMessenger.of(context);
    if (!AdService.odulluHazir.value) {
      AdService.odulluGoster(); // yüklenmeye başlasın
      m.showSnackBar(const SnackBar(content: Text('Reklam hazırlanıyor, birkaç saniye sonra tekrar dene.')));
      return;
    }
    final izledi = await AdService.odulluGoster();
    if (!mounted) return;
    if (!izledi) {
      m.showSnackBar(const SnackBar(content: Text('Reklam sonuna kadar izlenmediği için hak eklenmedi.')));
      return;
    }
    await ChatHakki.odulEkle();
    await _hakOku();
    if (!mounted) return;
    setState(() => _messages.removeWhere((m) => m.error));
    m.showSnackBar(const SnackBar(content: Text('+${ChatHakki.reklamOdulu} soru hakkı eklendi.')));
  }

  Future<void> _send([String? preset, File? image]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _typing) return;
    if (await ChatHakki.kalan() <= 0) {
      if (mounted) _hakBittiMesaji();
      return;
    }
    if (!mounted) return;
    if (preset == null || image != null) _input.clear();
    final history = List<ChatTurn>.from(_turns);
    setState(() {
      _messages.removeWhere((m) => m.error);
      _messages.add(ChatMessage(fromUser: true, text: text, image: image));
      _store.add(StoredMessage(fromUser: true, text: text, at: DateTime.now(), hadPhoto: image != null));
      _turns.add(ChatTurn(true, image != null ? '[fotoğraf] $text' : text));
      _typing = true;
    });
    _toEnd();
    try {
      final b64 = image == null ? null : await photoBase64(image.path);
      if (!mounted) return;
      final r = await ChatService.send(message: text, history: history, context: _context(context.read<PlantProvider>()), imageB64: b64);
      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(
          fromUser: false,
          badge: r.analysisClass == null ? null : 'Hastalık modeli · ${AIService.displayName(r.analysisClass!).split(' - ').last} %${(r.analysisConfidence ?? 0).round()}',
          text: r.reply,
          steps: r.steps,
          tip: r.tip,
          buttons: [for (var i = 0; i < r.actions.length; i++) ChatButton(r.actions[i].label, primary: i == 0, onTap: () => _act(r.actions[i]))],
        ));
        _turns.add(ChatTurn(false, [r.reply, ...r.steps.asMap().entries.map((e) => '${e.key + 1}. ${e.value}'), if (r.tip != null) r.tip!].join('\n')));
        _store.add(StoredMessage(fromUser: false, text: r.reply, steps: r.steps, tip: r.tip, at: DateTime.now(), badge: _messages.last.badge));
      });
      await ChatHakki.kullan();
      await _hakOku();
      _remember();
      _speak(r);
    } on ChatException catch (e) {
      if (!mounted) return;
      setState(() {
        _turns.removeLast();
        if (_store.isNotEmpty && _store.last.fromUser) _store.removeLast();
        _messages.add(ChatMessage(fromUser: false, error: true, text: e.message, buttons: [ChatButton('Tekrar dene', primary: true, onTap: () => _retry(text, image))]));
      });
    } finally {
      if (mounted) setState(() => _typing = false);
      _toEnd();
    }
  }

  void _retry(String text, [File? image]) {
    setState(() {
      _messages.removeWhere((m) => m.error);
      if (_messages.isNotEmpty && _messages.last.fromUser && _messages.last.text == text) _messages.removeLast();
    });
    _send(text, image);
  }

  /// Fotoğraf ekle: kamera/galeri; yazılmış metin varsa onunla, yoksa varsayılan soruyla gönderilir.
  Future<void> _photo() async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: FilizC.zemin,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(iconColor: FilizC.lacivert, leading: const Icon(Icons.photo_camera_outlined), title: const Text('Fotoğraf çek'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(iconColor: FilizC.lacivert, leading: const Icon(Icons.photo_library_outlined), title: const Text('Galeriden seç'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (src == null || !mounted) return;
    final f = await pickPhoto(context, src, screenTitle: 'Çiko');
    if (f == null || !mounted) return;
    final typed = _input.text.trim();
    _send(typed.isEmpty ? 'Bu fotoğrafa bakar mısın, bitkimde bir sorun var mı?' : typed, f);
  }

  Future<void> _act(ChatAction a) async {
    if (a.type == 'set_threshold' && a.sensor != null && a.value != null) {
      final ok = await IoTService.setThreshold(a.sensor!, a.value!.toDouble());
      if (mounted) toast(context, ok ? 'Sensör ${a.sensor} eşiği %${a.value} yapıldı' : 'Eşik gönderilemedi. ESP32 bağlantısını kontrol et.', error: !ok);
    } else if (a.type == 'remind' && a.days != null) {
      final plant = _plant(context.read<PlantProvider>());
      final name = plant?.name ?? widget.subject?.$1 ?? 'Bitkin';
      final ok = await ReminderService.schedule(
        days: a.days!,
        title: '$name kontrolü',
        body: widget.diagnosis != null ? '${widget.diagnosis!.name} takibi: yaprağın yeni fotoğrafını çek.' : 'Çiko hatırlatıyor: bitkine göz atma zamanı.',
      );
      if (mounted) toast(context, ok ? '${a.days} gün sonra 09:00\'da hatırlatacağım' : 'Bildirim izni verilmedi', error: !ok);
    }
  }

  Future<void> _menu() async {
    final clear = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: FilizC.zemin,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => FilizMenuSayfasi(
        sesli: _readAloud,
        onSesli: (v) async {
          setState(() => _readAloud = v);
          (await SharedPreferences.getInstance()).setBool('filiz_sesli', v);
          if (!v) _tts.stop();
          if (v) _ttsReady();
        },
        onTemizle: () => Navigator.pop(ctx, true),
      ),
    );
    if (clear != true || !mounted) return;
    setState(() {
      _messages.clear();
      _turns.clear();
      _store.clear();
      _opened = DateTime.now();
      _greet();
    });
    final key = _memoryKey;
    if (key != null) ChatMemory.clear(key).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlantProvider>();
    final plant = _plant(provider);
    final d = widget.diagnosis;
    final name = plant?.name ?? widget.subject?.$1;
    String? sub;
    if (d != null) {
      sub = [
        if (d.confidence != null) '%${d.confidence!.round()} güven',
        if (d.date != null) '${DateFormat('d MMMM', 'tr').format(d.date!)} analizi',
        if (plant != null && plant.iotEnabled && plant.currentMoisture != null) 'Sensör ${plant.sensorIndex! + 1} nem %${plant.currentMoisture!.round()}',
      ].join(' · ');
    } else if (plant != null) {
      sub = [capitalize(plant.location.isEmpty ? 'ev' : plant.location), sensorLabel(plant), if (plant.iotEnabled && plant.currentMoisture != null) 'nem %${plant.currentMoisture!.round()}'].join(' · ');
    } else if (widget.subject != null) {
      sub = widget.subject!.$2;
    }
    final key = photoKeyFor(name, plant?.latinName ?? widget.subject?.$2);
    final file = widget.photo ?? (key == null && plant?.imagePath != null && File(plant!.imagePath!).existsSync() ? File(plant.imagePath!) : null);
    return FilizChatView(
      messages: _messages,
      input: _input,
      typing: _typing,
      timeLabel: [
        DateUtils.isSameDay(_opened, DateTime.now()) ? 'Bugün ${DateFormat('HH:mm').format(_opened)}' : DateFormat('d MMMM HH:mm', 'tr').format(_opened),
      ].join(' · '),
      quick: _quick,
      contextTitle: name == null && d == null ? null : [if (name != null) name, if (d != null) d.name].join(' · '),
      contextSub: sub,
      contextPhoto: key,
      contextFile: file,
      scroll: _scroll,
      onSend: _send,
      onQuick: _send,
      onBack: () => Navigator.pop(context),
      onMenu: _menu,
      onPhoto: _photo,
      onMic: _mic,
      listening: _listening,
      hak: _hak,
      hakToplam: ChatHakki.gunlukUcretsiz,
      hakOdul: ChatHakki.reklamOdulu,
      onReklam: _reklamIzle,
    );
  }
}
