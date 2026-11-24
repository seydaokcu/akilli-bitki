import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Saklanan sohbet mesajı (fotoğrafın kendisi saklanmaz, yalnız işareti).
class StoredMessage {
  const StoredMessage({required this.fromUser, required this.text, required this.at, this.steps = const [], this.tip, this.hadPhoto = false, this.badge});
  final bool fromUser, hadPhoto;
  final String text;
  final List<String> steps;
  final String? tip, badge;
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'u': fromUser,
        't': text,
        if (steps.isNotEmpty) 's': steps,
        if (tip != null) 'tip': tip,
        if (badge != null) 'b': badge,
        if (hadPhoto) 'img': true,
        'at': at.toIso8601String(),
      };

  factory StoredMessage.fromJson(Map<String, dynamic> j) => StoredMessage(
        fromUser: j['u'] == true,
        text: j['t']?.toString() ?? '',
        steps: [for (final s in (j['s'] as List? ?? const [])) s.toString()],
        tip: j['tip'] as String?,
        badge: j['b'] as String?,
        hadPhoto: j['img'] == true,
        at: DateTime.tryParse(j['at']?.toString() ?? '') ?? DateTime.now(),
      );
}

/// Çiko'nun hafızası: her bitki (ya da genel sohbet) için son 40 mesaj
/// `users/{uid}/chats/{anahtar}` belgesinde tutulur.
class ChatMemory {
  static const max = 40;

  static DocumentReference<Map<String, dynamic>>? _doc(String key) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid).collection('chats').doc(key);
  }

  static Future<List<StoredMessage>> load(String key) async {
    try {
      final snap = await _doc(key)?.get();
      final list = (snap?.data()?['messages'] as List?) ?? const [];
      return [for (final m in list) StoredMessage.fromJson(Map<String, dynamic>.from(m as Map))];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> save(String key, List<StoredMessage> messages) async {
    final keep = messages.length > max ? messages.sublist(messages.length - max) : messages;
    await _doc(key)?.set({'updated': DateTime.now().toIso8601String(), 'messages': [for (final m in keep) m.toJson()]});
  }

  static Future<void> clear(String key) async => _doc(key)?.delete();
}
