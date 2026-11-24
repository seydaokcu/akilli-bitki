import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import 'api_config.dart';

/// Fotoğrafı sunucuya göndermeden önce küçültür ve gönderir.
/// Mobil veride (ngrok üzerinden) büyük yüklemeler yarıda kopabildiği için
/// fotoğraf en uzun kenarı [enFazla] piksel olacak şekilde küçültülür
/// (modeller zaten 224/300 piksel kullanır) ve bağlantı koparsa bir kez daha denenir.
class Yukleme {
  static const enFazla = 800;

  /// Küçültülmüş JPEG baytları; okunamazsa dosyanın kendisi.
  static Future<List<int>> _kucult(String yol) async {
    final ham = await File(yol).readAsBytes();
    // Çözme/küçültme ana iş parçacığını dondurmasın diye ayrı isolate'ta yapılır.
    return Isolate.run(() => _kucultBayt(ham));
  }

  static List<int> _kucultBayt(List<int> ham) {
    try {
      final g = img.decodeImage(ham is Uint8List ? ham : Uint8List.fromList(ham));
      if (g == null) return ham;
      final uzun = g.width > g.height ? g.width : g.height;
      final k = uzun > enFazla ? img.copyResize(g, width: g.width >= g.height ? enFazla : null, height: g.height > g.width ? enFazla : null) : g;
      final jpg = img.encodeJpg(k, quality: 85);
      return jpg.length < ham.length ? jpg : ham;
    } catch (_) {
      return ham;
    }
  }

  /// [yol] sunucudaki uç (ör. "/predict"); sunucunun cevabını döner.
  static Future<http.Response> fotografGonder(String yol, String dosya, {Duration zamanAsimi = const Duration(seconds: 60)}) async {
    final baytlar = await _kucult(dosya);
    Object? sonHata;
    for (var deneme = 0; deneme < 2; deneme++) {
      try {
        final istek = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}$yol'))
          ..headers.addAll(ApiConfig.ekBasliklar)
          ..files.add(http.MultipartFile.fromBytes('file', baytlar, filename: 'foto.jpg'));
        return await http.Response.fromStream(await istek.send().timeout(zamanAsimi)).timeout(zamanAsimi);
      } on TimeoutException {
        rethrow;
      } catch (e) {
        // Bağlantı koptu (SocketException / ClientException): bir kez daha dene.
        sonHata = e;
      }
    }
    throw sonHata!;
  }
}
