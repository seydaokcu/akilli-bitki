import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'iot_service.dart';

/// Tatil modu: kullanıcı yokken sensörlerin sulama eşiklerini [boost] puan
/// yükseltir (bitkiler daha erken, daha sık sulanır); kapatınca eski eşikleri
/// geri yükler. Eski eşikler cihazda saklanır.
class VacationService {
  static const boost = 5.0;
  static const _key = 'tatil_modu';

  static Future<(bool, DateTime?)> state() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return (false, null);
    final j = jsonDecode(raw) as Map<String, dynamic>;
    return (true, DateTime.tryParse(j['start']?.toString() ?? ''));
  }

  /// [thresholds]: sensör no → şu anki eşik. Başarısız olursa false (ESP32 bağlı değil).
  static Future<bool> enable(Map<int, double> thresholds) async {
    for (final e in thresholds.entries) {
      if (!await IoTService.setThreshold(e.key, (e.value + boost).clamp(10, 90).toDouble())) return false;
    }
    await (await SharedPreferences.getInstance()).setString(_key, jsonEncode({
      'start': DateTime.now().toIso8601String(),
      'original': {for (final e in thresholds.entries) '${e.key}': e.value},
    }));
    return true;
  }

  static Future<bool> disable() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return true;
    final original = Map<String, dynamic>.from((jsonDecode(raw) as Map)['original'] as Map);
    for (final e in original.entries) {
      if (!await IoTService.setThreshold(int.parse(e.key), (e.value as num).toDouble())) return false;
    }
    await prefs.remove(_key);
    return true;
  }
}
