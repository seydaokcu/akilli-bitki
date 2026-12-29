import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'household_service.dart';

/// Firebase Authentication işlemleri: e-posta/şifre ve Google ile giriş.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _google = GoogleSignIn(scopes: ['email']);

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithEmail(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _saveUserProfile(cred.user!);
    return cred;
  }

  Future<UserCredential> registerWithEmail(
    String name,
    String email,
    String password,
  ) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user!.updateDisplayName(name.trim());
    await _saveUserProfile(cred.user!, name: name.trim(), isNew: true);
    return cred;
  }

  /// Kullanıcı Google penceresini kapatırsa null döner.
  Future<UserCredential?> signInWithGoogle() async {
    final account = await _google.signIn();
    if (account == null) return null;

    final auth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: auth.idToken,
      accessToken: auth.accessToken,
    );
    final cred = await _auth.signInWithCredential(credential);
    await _saveUserProfile(
      cred.user!,
      isNew: cred.additionalUserInfo?.isNewUser ?? false,
    );
    return cred;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
  }

  /// Hesabı ve Firestore'daki kişisel verileri kalıcı olarak siler (Play Store hesap silme kuralı).
  /// Ortak bir evin üyesiyse önce evden ayrılır; ev ve içindeki bitkiler diğer üyelerde kalır.
  /// Firebase, son giriş eskiyse hesabı silmez ve 'requires-recent-login' hatası verir:
  /// bu durumda veriler silinmiş olur, kullanıcı yeniden giriş yapıp işlemi tekrarlamalıdır.
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final db = FirebaseFirestore.instance;
    final ref = db.collection('users').doc(user.uid);
    try {
      await HouseholdService.leave();
    } catch (_) {
      // Ev yoksa ya da ev silinmişse devam edilir.
    }
    for (final name in const ['plants', 'diseases', 'chats', 'feedback']) {
      final snap = await ref.collection(name).get();
      var batch = db.batch();
      var n = 0;
      for (final d in snap.docs) {
        batch.delete(d.reference);
        if (++n == 400) {
          await batch.commit();
          batch = db.batch();
          n = 0;
        }
      }
      if (n > 0) await batch.commit();
    }
    await ref.delete();
    await user.delete();
    await _google.signOut();
  }

  Future<void> _saveUserProfile(
    User user, {
    String? name,
    bool isNew = false,
  }) async {
    final data = <String, dynamic>{
      'name': name ?? user.displayName,
      'email': user.email,
      'photoUrl': user.photoURL,
      'lastLoginAt': FieldValue.serverTimestamp(),
    };
    if (isNew) data['createdAt'] = FieldValue.serverTimestamp();
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(data, SetOptions(merge: true));
  }

  /// Firebase hata kodlarını kullanıcıya gösterilecek Türkçe mesaja çevirir.
  static String messageFor(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'E-posta adresi geçersiz.';
        case 'user-disabled':
          return 'Bu hesap devre dışı bırakılmış.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'E-posta ya da şifre hatalı.';
        case 'email-already-in-use':
          return 'Bu e-posta ile zaten bir hesap var.';
        case 'weak-password':
          return 'Şifre en az 6 karakter olmalı.';
        case 'too-many-requests':
          return 'Çok fazla deneme yapıldı. Biraz sonra tekrar dene.';
        case 'network-request-failed':
          return 'İnternet bağlantısı yok.';
        case 'operation-not-allowed':
          return 'Bu giriş yöntemi Firebase\'de henüz açılmamış.';
        case 'account-exists-with-different-credential':
          return 'Bu e-posta başka bir giriş yöntemiyle kayıtlı.';
      }
      return error.message ?? 'Giriş yapılamadı.';
    }
    return 'Beklenmeyen bir hata oluştu.';
  }
}
