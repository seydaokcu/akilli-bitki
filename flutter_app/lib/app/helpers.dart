import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/plant_models.dart';
import '../services/plant_provider.dart';
import '../ui/ak/ak_kit.dart';
import '../ui/leafy/akis_view.dart' show KameraIzniView;

/// Bitki adına göre uygulamadaki dekupe fotoğraf (yoksa null).
String? photoKeyFor(String? name, [String? latin]) {
  final s = '${name ?? ''} ${latin ?? ''}'.toLowerCase();
  if (s.contains('aloe')) return 'aloe';
  if (s.contains('pothos') || s.contains('epipremnum') || s.contains('para bitkisi')) return 'pothos';
  if (s.contains('asplenium') || s.contains('kuş yuvası') || s.contains('birds nest')) return 'fern';
  if (s.contains('monstera') || s.contains('deve tabanı')) return 'monstera';
  return null;
}

const _unluler = 'aeıioöuüAEIİOÖUÜ';

/// Ekin uyacağı okunuş: "bitki2" → "iki", "Aloe 10" → "on"; rakamla bitmiyorsa kelimenin kendisi.
String _okunus(String w) {
  final m = RegExp(r'(\d+)$').firstMatch(w);
  if (m == null) return w;
  final n = m.group(1)!;
  const birler = ['sıfır', 'bir', 'iki', 'üç', 'dört', 'beş', 'altı', 'yedi', 'sekiz', 'dokuz'];
  const onlar = ['', 'on', 'yirmi', 'otuz', 'kırk', 'elli', 'altmış', 'yetmiş', 'seksen', 'doksan'];
  if (n.length == 1 || !n.endsWith('0')) return birler[int.parse(n[n.length - 1])];
  if (n.endsWith('000')) return 'bin';
  if (n.endsWith('00')) return 'yüz';
  return onlar[int.parse(n[n.length - 2])];
}

/// Son ünlüye göre dar ek ünlüsü (ı, i, u, ü) ve kelimenin ünlüyle bitip bitmediği.
(String, bool) _ekUnlusu(String word) {
  final w = _okunus(word);
  String? last;
  for (var i = w.length - 1; i >= 0; i--) {
    if (_unluler.contains(w[i])) {
      last = w[i].toLowerCase();
      break;
    }
  }
  final u = switch (last) {
    'a' || 'ı' => 'ı',
    'o' || 'u' => 'u',
    'ö' || 'ü' => 'ü',
    _ => 'i',
  };
  return (u, _unluler.contains(w[w.length - 1]));
}

/// Türkçe belirtme hâli eki: "Pothos'u", "Aloe Vera'yı", "Monstera'yı", "bitki2'yi".
String accusative(String word) {
  final w = word.trim();
  if (w.isEmpty) return w;
  final (u, sonUnlu) = _ekUnlusu(w);
  return "$w'${sonUnlu ? 'y' : ''}$u";
}

/// Türkçe ilgi hâli eki: "Pothos'un", "Monstera'nın", "bitki2'nin".
String genitive(String word) {
  final w = word.trim();
  if (w.isEmpty) return w;
  final (u, sonUnlu) = _ekUnlusu(w);
  return "$w'${sonUnlu ? 'n' : ''}${u}n";
}

/// "Aloe Vera" → "Aloe\nVera" (Figma'daki iki satırlık başlık için).
String twoLines(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length < 2) return name;
  final mid = (parts.length / 2).ceil();
  return '${parts.take(mid).join(' ')}\n${parts.skip(mid).join(' ')}';
}

String daysAgo(DateTime? d) {
  if (d == null) return '—';
  final n = DateTime.now().difference(d).inDays;
  return n <= 0 ? 'Bugün' : '$n gün';
}

/// Bitkinin kart/sensör özetleri.
String plantValue(Plant p) {
  if (p.iotEnabled && p.currentMoisture != null) return '%${p.currentMoisture!.round()}';
  return daysAgo(p.lastWatered);
}

String sensorLabel(Plant p) => p.iotEnabled && p.sensorIndex != null ? 'Sensör ${p.sensorIndex! + 1}' : 'Sensörsüz';

void toast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message, style: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white, letterSpacing: 0)),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 110),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: error ? AkC.red : AkC.ink,
    ));
}

/// Kameradan/galeriden fotoğraf seçer. Kamera izni reddedilirse izin ekranını açar.
Future<File?> pickPhoto(BuildContext context, ImageSource source, {String screenTitle = 'Bitki Tanıma'}) async {
  try {
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 90);
    return x == null ? null : File(x.path);
  } on PlatformException catch (e) {
    if (!context.mounted) return null;
    if (source == ImageSource.camera && e.code.contains('denied')) {
      return Navigator.of(context).push<File?>(MaterialPageRoute(builder: (_) => PermissionPage(screenTitle: screenTitle)));
    }
    toast(context, 'Fotoğraf alınamadı: ${e.message ?? e.code}', error: true);
    return null;
  }
}

/// 16 · Kamera izni ekranı. Galeriden seçilen dosyayı geri döndürür.
class PermissionPage extends StatelessWidget {
  const PermissionPage({super.key, required this.screenTitle});
  final String screenTitle;

  @override
  Widget build(BuildContext context) {
    return KameraIzniView(
      onBack: () => Navigator.pop(context),
      onSettings: () => openAppSettings(),
      onGallery: () async {
        final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 90);
        if (context.mounted) Navigator.pop(context, x == null ? null : File(x.path));
      },
    );
  }
}

/// Türkçe yönelme hâli eki: "Aloe Vera'ya", "Pothos'a", "Sensör 1'e", "Sensör 2'ye".
String dative(String word) {
  final w = word.trim();
  if (w.isEmpty) return w;
  // Rakamla bitiyorsa okunuşuna göre: bir'e, iki'ye, üç'e, dört'e, beş'e, altı'ya, yedi'ye, sekiz'e, dokuz'a, sıfır'a
  const digit = {'0': "'a", '1': "'e", '2': "'ye", '3': "'e", '4': "'e", '5': "'e", '6': "'ya", '7': "'ye", '8': "'e", '9': "'a"};
  final lastCh = w[w.length - 1];
  if (digit.containsKey(lastCh)) return '$w${digit[lastCh]}';
  const vowels = 'aeıioöuüAEIİOÖUÜ';
  var back = false;
  for (var i = w.length - 1; i >= 0; i--) {
    if (vowels.contains(w[i])) {
      back = 'aıouAIOU'.contains(w[i]);
      break;
    }
  }
  final endsWithVowel = vowels.contains(lastCh);
  return "$w'${endsWithVowel ? 'y' : ''}${back ? 'a' : 'e'}";
}

/// "Aloe Vera", "Pothos" → "Aloe Vera ve Pothos"; üç ve fazlası virgüllü.
String joinNames(List<String> names) {
  if (names.length <= 1) return names.join();
  return '${names.take(names.length - 1).join(', ')} ve ${names.last}';
}

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Sulanması gereken bitkiler: plan süresi dolanlar + sensörlü olup nemi eşiğin altında olanlar.
List<Plant> plantsToWater(PlantProvider provider) {
  final list = [...provider.plantsNeedingWater];
  for (final p in provider.plants) {
    if (p.iotEnabled && p.currentMoisture != null && p.currentMoisture! < 40 && !list.contains(p)) list.add(p);
  }
  return list;
}

/// 0 iyi, 1 bugün sulanacak, 2 susadı (gecikti ya da nem eşiğin altında).
int plantState(Plant p, List<Plant> needing) {
  if (!needing.contains(p)) return 0;
  if (p.iotEnabled && p.currentMoisture != null && p.currentMoisture! < 40) return 2;
  if (p.lastWatered == null) return 2;
  final interval = p.wateringPlan?.intervalDays ?? 3;
  return DateTime.now().difference(p.lastWatered!).inDays > interval ? 2 : 1;
}

/// Sulama planına göre [day] bu bitkinin sulama günü mü.
bool isWateringDay(Plant p, DateTime day) {
  final interval = p.wateringPlan?.intervalDays ?? 3;
  final last = p.lastWatered;
  if (last == null) return DateUtils.isSameDay(day, DateTime.now());
  final base = DateTime(last.year, last.month, last.day);
  final diff = day.difference(base).inDays;
  return diff > 0 && diff % interval == 0;
}

/// Geçici dosyadaki (kamera, kırpma) fotoğrafı uygulama klasörüne kopyalar;
/// tedavi takibindeki önce/sonra fotoğrafları silinmesin diye.
Future<String?> persistPhoto(File? file, String id) async {
  if (file == null || !file.existsSync()) return null;
  try {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/analizler');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final ext = file.path.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
    return (await file.copy('${dir.path}/$id.$ext')).path;
  } catch (_) {
    return file.path;
  }
}

/// Fotoğrafı arka planda küçültüp JPEG/base64 döner (sohbet ve geri bildirim için).
Future<String> photoBase64(String path, {int max = 1024}) => compute(_shrinkToBase64, (path, max));

String _shrinkToBase64((String, int) a) {
  final (path, max) = a;
  final bytes = File(path).readAsBytesSync();
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return base64Encode(bytes);
  var im = img.bakeOrientation(decoded);
  if (im.width > max || im.height > max) {
    im = im.width >= im.height ? img.copyResize(im, width: max) : img.copyResize(im, height: max);
  }
  return base64Encode(img.encodeJpg(im, quality: 85));
}
