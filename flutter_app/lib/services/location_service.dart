import 'dart:async';

import 'package:flutter/foundation.dart' show TargetPlatform, debugPrint, defaultTargetPlatform;
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Konum isteğinin sonucu: konum ya da neden alınamadığı.
sealed class KonumSonucu {
  const KonumSonucu();
}

class KonumBulundu extends KonumSonucu {
  const KonumBulundu(this.lat, this.lon, this.ad);
  final double lat, lon;

  /// "İlçe, İl"; çözülemezse null.
  final String? ad;
}

class KonumIzniYok extends KonumSonucu {
  const KonumIzniYok({required this.kalici});

  /// Kullanıcı "bir daha sorma" dedi; yalnız ayarlardan açılabilir.
  final bool kalici;
}

class KonumServisiKapali extends KonumSonucu {
  const KonumServisiKapali();
}

class KonumAlinamadi extends KonumSonucu {
  const KonumAlinamadi();
}

/// Cihaz konumu (yaklaşık doğruluk yeterli) ve ters coğrafi kodlama.
class LocationService {
  static bool get _android => defaultTargetPlatform == TargetPlatform.android;

  /// Android'de Google'ın "Konum doğruluğu" penceresini her istekte açmamak için Play Services
  /// yerine sistemin LocationManager'ı kullanılır. Düşük güç kipi GPS'i hiç açmadığından
  /// (Wi-Fi/baz konumu kapalıysa sonuç gelmez) önce orta, olmazsa yüksek doğrulukla tek ölçüm alınır.
  static LocationSettings _ayar(LocationAccuracy a, int sn) => _android
      ? AndroidSettings(accuracy: a, forceLocationManager: true, timeLimit: Duration(seconds: sn))
      : LocationSettings(accuracy: a, timeLimit: Duration(seconds: sn));

  static Future<Position?> _olc() async {
    final son = await Geolocator.getLastKnownPosition(forceAndroidLocationManager: _android);
    if (son != null && DateTime.now().difference(son.timestamp) < const Duration(minutes: 30)) return son;
    for (final (a, sn) in [(LocationAccuracy.medium, 8), (LocationAccuracy.high, 20)]) {
      try {
        return await Geolocator.getCurrentPosition(locationSettings: _ayar(a, sn));
      } on TimeoutException {
        continue;
      }
    }
    return son;
  }

  /// İzin yoksa ister ([izinIste] true ise); hiçbir durumda hata fırlatmaz.
  static Future<KonumSonucu> konumAl({bool izinIste = true, bool adCoz = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return const KonumServisiKapali();
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied && izinIste) izin = await _izinIste();
      if (izin == LocationPermission.deniedForever) return const KonumIzniYok(kalici: true);
      if (izin == LocationPermission.denied || izin == LocationPermission.unableToDetermine) return const KonumIzniYok(kalici: false);

      final p = await _olc();
      if (p == null) return const KonumAlinamadi();
      return KonumBulundu(p.latitude, p.longitude, adCoz ? await yerAdi(p.latitude, p.longitude) : null);
    } catch (e) {
      debugPrint('Konum alınamadı: $e');
      return const KonumAlinamadi();
    }
  }

  /// Açılışta başka bir izin penceresi (ör. bildirim) açıksa Android yeni isteği reddeder;
  /// o pencere kapanana kadar bekleyip yeniden dener.
  static Future<LocationPermission> _izinIste() async {
    for (var i = 0;; i++) {
      try {
        return await Geolocator.requestPermission();
      } on PermissionRequestInProgressException {
        if (i >= 30) rethrow;
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
  }

  /// "Seyhan, Adana" gibi ilçe + il adı; bulunamazsa null.
  static Future<String?> yerAdi(double lat, double lon) async {
    try {
      final list = await Geocoding(locale: const Locale('tr', 'TR')).placemarkFromCoordinates(lat, lon).timeout(const Duration(seconds: 8));
      if (list.isEmpty) return null;
      final p = list.first;
      final il = _bos(p.administrativeArea);
      final ilce = _bos(p.subAdministrativeArea) ?? _bos(p.locality) ?? _bos(p.subLocality);
      if (ilce != null && il != null && ilce != il) return '$ilce, $il';
      return il ?? ilce;
    } catch (_) {
      return null;
    }
  }

  static String? _bos(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

  static Future<bool> ayarlariAc() => Geolocator.openAppSettings();
  static Future<bool> konumAyarlariniAc() => Geolocator.openLocationSettings();
}
