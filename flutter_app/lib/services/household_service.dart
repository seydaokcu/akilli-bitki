import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Ortak ev (aile paylaşımı).
///
/// * `households/{hid}`: ad, üyeler (uid listesi), üye adları, davet kodu
/// * `households/{hid}/plants`: evin ortak bitkileri
/// * `invites/{kod}`: koddan eve ulaşmak için (giriş yapmış herkes okuyabilir)
/// * `users/{uid}.householdId`: kullanıcının bağlı olduğu ev
class Household {
  const Household({required this.id, required this.name, required this.code, required this.members});
  final String id, name, code;

  /// uid → görünen ad
  final Map<String, String> members;
}

class HouseholdService {
  static final _db = FirebaseFirestore.instance;
  static User get _user => FirebaseAuth.instance.currentUser!;
  static String get _me => (_user.displayName?.trim().isNotEmpty ?? false) ? _user.displayName!.trim() : (_user.email ?? 'Üye').split('@').first;

  static Future<String?> currentId() async => (await _db.collection('users').doc(_user.uid).get()).data()?['householdId'] as String?;

  static Future<Household?> current() async {
    final id = await currentId();
    if (id == null) return null;
    final d = (await _db.collection('households').doc(id).get()).data();
    if (d == null) return null;
    return Household(id: id, name: d['name']?.toString() ?? 'Evimiz', code: d['code']?.toString() ?? '', members: Map<String, String>.from(d['memberNames'] as Map? ?? {}));
  }

  static String _newCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  /// Yeni ev kurar; kullanıcının mevcut bitkileri eve kopyalanır.
  static Future<Household> create(String name) async {
    final uid = _user.uid;
    final ref = _db.collection('households').doc();
    final code = _newCode();
    await ref.set({'name': name, 'owner': uid, 'members': [uid], 'memberNames': {uid: _me}, 'code': code, 'created': DateTime.now().toIso8601String()});
    await _db.collection('invites').doc(code).set({'hid': ref.id});
    final personal = await _db.collection('users').doc(uid).collection('plants').get();
    final batch = _db.batch();
    for (final d in personal.docs) {
      batch.set(ref.collection('plants').doc(d.id), d.data());
    }
    batch.set(_db.collection('users').doc(uid), {'householdId': ref.id}, SetOptions(merge: true));
    await batch.commit();
    return Household(id: ref.id, name: name, code: code, members: {uid: _me});
  }

  /// Davet koduyla eve katılır. Kod yoksa null.
  static Future<Household?> join(String code) async {
    final inv = await _db.collection('invites').doc(code.trim().toUpperCase()).get();
    final hid = inv.data()?['hid'] as String?;
    if (hid == null) return null;
    final uid = _user.uid;
    await _db.collection('households').doc(hid).update({
      'members': FieldValue.arrayUnion([uid]),
      'memberNames.$uid': _me,
    });
    await _db.collection('users').doc(uid).set({'householdId': hid}, SetOptions(merge: true));
    return current();
  }

  /// Evden ayrılır; kullanıcı kendi (kişisel) bitkilerine döner.
  static Future<void> leave() async {
    final id = await currentId();
    final uid = _user.uid;
    if (id != null) {
      await _db.collection('households').doc(id).update({
        'members': FieldValue.arrayRemove([uid]),
        'memberNames.$uid': FieldValue.delete(),
      });
    }
    await _db.collection('users').doc(uid).set({'householdId': FieldValue.delete()}, SetOptions(merge: true));
  }
}
