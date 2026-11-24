import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Model sonuçlarına kullanıcı geri bildirimi.
///
/// `users/{uid}/feedback` altına yazılır: tahmin, güven, kullanıcının doğrulaması
/// ve küçültülmüş fotoğraf (512 px JPEG, base64). Bu kayıtlar ileride modelin
/// yeniden eğitimi için etiketli veri olarak dışa aktarılabilir.
class FeedbackService {
  static Future<void> save({
    required String model, // disease | recognition
    required String predicted,
    required double confidence,
    required bool correct,
    String? actual,
    String? photoB64,
    Map<String, dynamic> extra = const {},
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance.collection('users').doc(uid).collection('feedback').add({
      'date': DateTime.now().toIso8601String(),
      'model': model,
      'predicted': predicted,
      'confidence': confidence,
      'correct': correct,
      if (actual != null) 'actual': actual,
      if (photoB64 != null) 'photo_jpeg_b64': photoB64,
      ...extra,
    });
  }
}
