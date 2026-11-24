import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_config.dart';

/// Çiko'nun önerdiği tek dokunuşluk eylem (eşik değiştir, hatırlat).
class ChatAction {
  const ChatAction({required this.type, required this.label, this.sensor, this.value, this.days});
  final String type; // set_threshold | remind
  final String label;
  final int? sensor, value, days;

  factory ChatAction.fromJson(Map<String, dynamic> j) => ChatAction(
        type: j['type']?.toString() ?? '',
        label: j['label']?.toString() ?? '',
        sensor: (j['sensor'] as num?)?.toInt(),
        value: (j['value'] as num?)?.toInt(),
        days: (j['days'] as num?)?.toInt(),
      );
}

class ChatReply {
  const ChatReply({required this.reply, this.steps = const [], this.tip, this.actions = const [], this.analysisClass, this.analysisConfidence});
  final String reply;
  final List<String> steps;
  final String? tip;
  final List<ChatAction> actions;

  /// Fotoğraf gönderildiyse hastalık modelinin sonucu (ham sınıf, yüzde).
  final String? analysisClass;
  final double? analysisConfidence;

  factory ChatReply.fromJson(Map<String, dynamic> j) => ChatReply(
        reply: j['reply']?.toString() ?? '',
        steps: [for (final s in (j['steps'] as List? ?? const [])) s.toString()],
        tip: (j['tip'] as String?)?.trim().isEmpty ?? true ? null : j['tip'] as String,
        actions: [for (final a in (j['actions'] as List? ?? const [])) ChatAction.fromJson(Map<String, dynamic>.from(a as Map))],
        analysisClass: (j['analysis'] as Map?)?['cls']?.toString(),
        analysisConfidence: ((j['analysis'] as Map?)?['confidence'] as num?)?.toDouble(),
      );
}

/// Sohbet geçmişindeki bir tur (sunucuya bağlam olarak gider).
class ChatTurn {
  const ChatTurn(this.fromUser, this.text);
  final bool fromUser;
  final String text;

  Map<String, dynamic> toJson() => {'role': fromUser ? 'user' : 'assistant', 'content': text};
}

/// Sunucuya giden bağlam: konuşulan bitki, son teşhis, diğer bitkiler.
class FilizContext {
  const FilizContext({this.userName, this.plant, this.diagnosis, this.plants = const []});
  final String? userName;
  final Map<String, dynamic>? plant;
  final Map<String, dynamic>? diagnosis;
  final List<Map<String, dynamic>> plants;

  Map<String, dynamic> toJson() => {
        if (userName != null) 'user_name': userName,
        if (plant != null) 'plant': plant,
        if (diagnosis != null) 'diagnosis': diagnosis,
        'plants': plants,
      };
}

class ChatException implements Exception {
  ChatException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Çiko sohbet asistanı (ai_backend /chat · LangGraph + Gemini).
/// API anahtarı uygulamada değil, sunucudaki .env dosyasındadır.
class ChatService {
  /// [imageB64]: sohbete eklenen fotoğraf (küçültülmüş JPEG, base64).
  static Future<ChatReply> send({required String message, required List<ChatTurn> history, required FilizContext context, String? imageB64}) async {
    final http.Response res;
    try {
      res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/chat'),
            headers: {'Content-Type': 'application/json; charset=utf-8', ...ApiConfig.ekBasliklar},
            body: jsonEncode({
              'message': message,
              'history': [for (final t in history) t.toJson()],
              'context': context.toJson(),
              if (imageB64 != null) 'image_b64': imageB64,
            }),
          )
          .timeout(const Duration(seconds: 100));
    } on TimeoutException {
      throw ChatException('Çiko geç kaldı, tekrar dener misin?');
    } catch (_) {
      throw ChatException('Sunucuya ulaşılamadı (${ApiConfig.baseUrl.replaceFirst(RegExp(r'^https?://'), '')})');
    }
    if (res.statusCode != 200) {
      String detail = '';
      try {
        detail = (jsonDecode(utf8.decode(res.bodyBytes)) as Map)['detail']?.toString() ?? '';
      } catch (_) {}
      throw ChatException(detail.isNotEmpty ? detail : 'Sunucu hatası (${res.statusCode})');
    }
    return ChatReply.fromJson(jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>);
  }
}
