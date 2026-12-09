import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:http/http.dart' as http;
import '../models/plant_models.dart';

/// Sulama cihazıyla (ESP32) haberleşme.
///
/// Cihaz eşleştirildiyse veri ve komutlar Firebase Realtime Database
/// üzerinden gider; kullanıcı evden uzaktayken de çalışır. Eşleştirilmemişse
/// aynı Wi-Fi ağındaki ESP32'ye doğrudan HTTP ile bağlanılır.
/// Bağlantı yokken sahte değer üretilmez; son gerçek ölçüm zamanıyla saklanır.
class IoTService {
  // ESP32 IP adresi - yerel ağda değişebilir
  static String esp32BaseUrl = 'http://192.168.1.100';
  static Timer? _pollingTimer;

  static const _dbUrl = 'https://akilli-bitki-default-rtdb.europe-west1.firebasedatabase.app';
  static FirebaseDatabase get _db => FirebaseDatabase.instanceFor(app: Firebase.app(), databaseURL: _dbUrl);

  /// Cihaz 15 sn'de bir ölçüm yazar; bundan eski ölçüm "bağlı değil" sayılır.
  static const canliSure = Duration(seconds: 60);

  /// Son okuma şu an çalışan cihazdan mı geldi?
  static bool lastConnected = false;

  /// Son ölçümün cihazda alındığı zaman (uygulamanın sorduğu zaman değil).
  static DateTime? lastReadAt;

  /// Eşleştirilmiş cihazın kimliği (MAC, iki nokta olmadan).
  static String? deviceId;
  static String? _yukluUid;

  /// Eşleştirilmiş cihazı kullanıcının Firestore belgesinden yükler.
  static Future<void> ensureLoaded() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid == _yukluUid) return;
    _yukluUid = uid;
    try {
      final d = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      deviceId = d.data()?['iotDeviceId'] as String?;
    } catch (_) {}
  }

  /// Cihazı kimlik ve eşleşme koduyla bu kullanıcıya bağlar.
  /// Kod yanlışsa ya da cihaz başkasınınsa veritabanı kuralları reddeder.
  static Future<String?> pair(String id, String code) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 'Önce giriş yapmalısın.';
    final kimlik = id.toUpperCase().replaceAll(RegExp(r'[^0-9A-F]'), '');
    final kod = code.toUpperCase().replaceAll(RegExp(r'\s'), '');
    if (kimlik.length != 12) return 'Cihaz kimliği 12 karakter olmalı (örnek: 246F28A1B2C3).';
    if (kod.length != 8) return 'Eşleşme kodu 8 karakter olmalı.';
    final ref = _db.ref('devices/$kimlik');
    try {
      // Cihaz zaten bu kullanıcınınsa yeniden yazmaya gerek yok.
      if ((await ref.child('owner').get()).value == uid) {
        await _kaydet(uid, kimlik);
        return null;
      }
    } on FirebaseException catch (_) {
      // Başkasının ya da sahipsiz cihaz okunamaz; sahiplenmeyi dene.
    }
    try {
      await ref.update({'owner': uid, 'claimCode': kod});
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return 'Kod yanlış ya da cihaz başka bir hesaba bağlı.';
      return 'Bağlanılamadı: ${e.message ?? e.code}';
    }
    await _kaydet(uid, kimlik);
    return null;
  }

  static Future<void> _kaydet(String uid, String? id) async {
    deviceId = id;
    _yukluUid = uid;
    await FirebaseFirestore.instance.collection('users').doc(uid).set({'iotDeviceId': id ?? FieldValue.delete()}, SetOptions(merge: true));
  }

  /// Cihazı bu hesaptan ayırır; cihaz aynı kodla yeniden eşleştirilebilir.
  static Future<void> unpair() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final id = deviceId;
    if (uid == null || id == null) return;
    try {
      await _db.ref('devices/$id').update({'owner': null, 'claimCode': null});
    } on FirebaseException catch (_) {}
    await _kaydet(uid, null);
    lastConnected = false;
    lastReadAt = null;
  }

  static Future<List<IoTSensorData>> fetchSensorData() async {
    await ensureLoaded();
    if (deviceId != null) return _buluttanOku();
    try {
      final response = await http
          .get(Uri.parse('$esp32BaseUrl/sensors'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        lastConnected = true;
        lastReadAt = DateTime.now();
        return [
          for (final s in [1, 2])
            IoTSensorData(
              sensorId: s,
              moisture: (data['sensor$s']['moisture'] as num).toDouble(),
              timestamp: lastReadAt!,
              isWatering: data['sensor$s']['valve'] == 'open',
              threshold: (data['sensor$s']['threshold'] as num?)?.toDouble() ?? 40.0,
            ),
        ];
      }
    } catch (e) {
      // ESP32'ye bağlanamadı
    }
    lastConnected = false;
    return [];
  }

  /// devices/{id}/latest: {s1: {nem, vana, esik}, s2: {...}, rssi, uptime, ts}
  static Future<List<IoTSensorData>> _buluttanOku() async {
    try {
      final snap = await _db.ref('devices/$deviceId/latest').get();
      final v = snap.value;
      if (v is! Map) {
        lastConnected = false;
        return [];
      }
      final ts = v['ts'];
      final zaman = ts is num ? DateTime.fromMillisecondsSinceEpoch(ts.toInt()) : null;
      lastReadAt = zaman;
      lastConnected = zaman != null && DateTime.now().difference(zaman) < canliSure;
      return [
        for (final s in [1, 2])
          if (v['s$s'] is Map)
            IoTSensorData(
              sensorId: s,
              moisture: ((v['s$s'] as Map)['nem'] as num?)?.toDouble() ?? 0,
              timestamp: zaman ?? DateTime.now(),
              isWatering: (v['s$s'] as Map)['vana'] == true,
              threshold: ((v['s$s'] as Map)['esik'] as num?)?.toDouble() ?? 40.0,
            ),
      ];
    } catch (_) {
      lastConnected = false;
      return [];
    }
  }

  /// Kartın son yazdığı durum (devices/{id}/latest); kart yazdıkça yeni değer gelir.
  /// Cihaz eşleştirilmemişse tek bir null verir.
  static Stream<CihazDurumu?> durumAkisi() async* {
    await ensureLoaded();
    final id = deviceId;
    if (id == null) {
      yield null;
      return;
    }
    yield* _db.ref('devices/$id/latest').onValue.map((e) => _durum(e.snapshot.value));
  }

  /// Durumu sunucudan bir kez okur.
  static Future<CihazDurumu?> durumOku() async {
    await ensureLoaded();
    if (deviceId == null) return null;
    try {
      return _durum((await _db.ref('devices/$deviceId/latest').get()).value);
    } catch (_) {
      return null;
    }
  }

  static CihazDurumu? _durum(Object? v) {
    if (v is! Map) return null;
    final ts = v['ts'];
    final d = CihazDurumu(
      pompa: v['pompa'] as bool?,
      kalanSn: (v['kalanSn'] as num?)?.toInt() ?? 0,
      rssi: (v['rssi'] as num?)?.toInt(),
      uptime: (v['uptime'] as num?)?.toInt(),
      zaman: ts is num ? DateTime.fromMillisecondsSinceEpoch(ts.toInt()) : null,
    );
    lastReadAt = d.zaman;
    lastConnected = d.canli;
    return d;
  }

  /// Pompayı açar ya da kapatır. Kart 2 sn'de bir komutlara bakar; açınca en fazla 60 sn açık tutar.
  static Future<bool> pompa(bool ac) async {
    await ensureLoaded();
    if (deviceId == null) return false;
    return _komut({'type': 'pump', 'action': ac ? 'on' : 'off'});
  }

  /// Komut biçimi: commands/{anahtar} = {type, sensor, action, value, at}.
  /// Cihaz 3 sn'de bir okur, uygular ve siler; 2 dk'dan eski komutları atlar.
  static Future<bool> _komut(Map<String, Object?> k) async {
    try {
      await _db.ref('devices/$deviceId/commands').push().set({...k, 'at': ServerValue.timestamp});
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> triggerWatering(int sensorId) async {
    await ensureLoaded();
    if (deviceId != null) return _komut({'type': 'water', 'sensor': sensorId, 'action': 'open'});
    try {
      final response = await http
          .post(
            Uri.parse('$esp32BaseUrl/water'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'sensor': sensorId, 'action': 'open'}),
          )
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> stopWatering(int sensorId) async {
    await ensureLoaded();
    if (deviceId != null) return _komut({'type': 'water', 'sensor': sensorId, 'action': 'close'});
    try {
      final response = await http
          .post(
            Uri.parse('$esp32BaseUrl/water'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'sensor': sensorId, 'action': 'close'}),
          )
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> setThreshold(int sensorId, double threshold) async {
    await ensureLoaded();
    if (deviceId != null) return _komut({'type': 'threshold', 'sensor': sensorId, 'value': threshold});
    try {
      final response = await http
          .post(
            Uri.parse('$esp32BaseUrl/threshold'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'sensor': sensorId, 'threshold': threshold}),
          )
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Akıllı sulama algoritması
  static WateringDecision evaluateWatering(
      IoTSensorData sensor1, IoTSensorData sensor2) {
    final bool plant1Needs = sensor1.needsWatering;
    final bool plant2Needs = sensor2.needsWatering;

    if (!plant1Needs && !plant2Needs) {
      return WateringDecision(
        action: WateringAction.noWatering,
        message: 'Her iki bitki de yeterli nem seviyesinde.',
        priority: [],
      );
    }

    if (plant1Needs && !plant2Needs) {
      return WateringDecision(
        action: WateringAction.waterPlant1,
        message: 'Bitki 1 sulanıyor (nem: %${sensor1.moisture.toStringAsFixed(0)})',
        priority: [1],
      );
    }

    if (!plant1Needs && plant2Needs) {
      return WateringDecision(
        action: WateringAction.waterPlant2,
        message: 'Bitki 2 sulanıyor (nem: %${sensor2.moisture.toStringAsFixed(0)})',
        priority: [2],
      );
    }

    // Her ikisi de ihtiyaç duyuyor - en düşük nem öncelikli
    final priority = sensor1.moisture <= sensor2.moisture ? [1, 2] : [2, 1];
    return WateringDecision(
      action: WateringAction.waterBoth,
      message:
          'Her iki bitki sulanacak. Önce Bitki ${priority[0]} (daha düşük nem).',
      priority: priority,
    );
  }

  static void startPolling(Function(List<IoTSensorData>) onData,
      {Duration interval = const Duration(seconds: 10)}) {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(interval, (_) async {
      final data = await fetchSensorData();
      onData(data);
    });
  }

  static void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }
}

/// Kartın buluttaki son durumu.
class CihazDurumu {
  const CihazDurumu({this.pompa, this.kalanSn = 0, this.rssi, this.uptime, this.zaman});

  /// Kart pompa bilgisini göndermiyorsa null.
  final bool? pompa;
  final int kalanSn;

  /// Wi-Fi sinyali (dBm) ve kartın açık kaldığı süre (sn).
  final int? rssi, uptime;

  /// Ölçümün buluta yazıldığı zaman (Firebase sunucu saati).
  final DateTime? zaman;

  bool get canli => zaman != null && DateTime.now().difference(zaman!) < IoTService.canliSure;
}

enum WateringAction {
  noWatering,
  waterPlant1,
  waterPlant2,
  waterBoth,
}

class WateringDecision {
  final WateringAction action;
  final String message;
  final List<int> priority;

  WateringDecision({
    required this.action,
    required this.message,
    required this.priority,
  });
}
