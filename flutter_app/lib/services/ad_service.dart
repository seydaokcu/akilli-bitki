import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob kurulumu: önce kullanıcı onayı (UMP, KVKK/GDPR), sonra SDK başlatılır.
/// Gerçek reklam birimi kimlikleri AdMob panelinden alınıp [_bannerAndroid]/[_bannerIos] yerine yazılmalı;
/// uygulama kimliği de AndroidManifest.xml ve Info.plist'te değiştirilmeli. Şimdilik Google'ın test kimlikleri var.
class AdService {
  AdService._();

  // Google'ın resmî test banner kimlikleri (gerçek tıklama/gösterim sayılmaz).
  static const _bannerAndroid = 'ca-app-pub-3940256099942544/9214589741';
  static const _bannerIos = 'ca-app-pub-3940256099942544/2435281174';

  static String get bannerId => Platform.isIOS ? _bannerIos : _bannerAndroid;

  /// Reklam istenebilir mi (onay alındı ve SDK başlatıldı). Banner'lar bunu dinler.
  static final ValueNotifier<bool> hazir = ValueNotifier(false);

  static bool _basladi = false;

  /// Uygulama açılışında bir kez çağrılır; beklemeden döner, sonuç [hazir] ile gelir.
  static void baslat() {
    if (_basladi || !(Platform.isAndroid || Platform.isIOS)) return;
    _basladi = true;
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) => _sdkBaslat()),
      (_) => _sdkBaslat(), // onay bilgisi alınamazsa (ör. çevrimdışı) daha önceki onaya göre devam
    );
  }

  static Future<void> _sdkBaslat() async {
    if (hazir.value) return;
    if (!await ConsentInformation.instance.canRequestAds()) return;
    await MobileAds.instance.initialize();
    hazir.value = true;
  }
}
