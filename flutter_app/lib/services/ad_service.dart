import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob kurulumu: önce kullanıcı onayı (UMP, KVKK/GDPR), sonra SDK başlatılır.
/// Android: AdMob'daki "Akıllı Bitki" uygulamasının birimleri ("Ana banner", "Gecis reklami", "Odullu reklam");
/// uygulama kimliği AndroidManifest.xml'de.
/// Hata ayıklama (debug) derlemelerinde Google'ın test kimliği kullanılır: geliştirirken gerçek reklama
/// tıklanırsa AdMob hesabı kapatılabilir. iOS için AdMob'da uygulama yok; şimdilik test kimlikleri duruyor.
class AdService {
  AdService._();

  static const _bannerAndroid = 'ca-app-pub-9726576085418737/2830597217';
  static const _gecisAndroid = 'ca-app-pub-9726576085418737/3228559170';
  static const _odulluAndroid = 'ca-app-pub-9726576085418737/3015651237';

  // Google'ın resmî test kimlikleri (gerçek tıklama/gösterim sayılmaz).
  static const _testBannerAndroid = 'ca-app-pub-3940256099942544/9214589741';
  static const _testBannerIos = 'ca-app-pub-3940256099942544/2435281174';
  static const _testGecisAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const _testGecisIos = 'ca-app-pub-3940256099942544/4411468910';
  static const _testOdulluAndroid = 'ca-app-pub-3940256099942544/5224354917';
  static const _testOdulluIos = 'ca-app-pub-3940256099942544/1712485313';

  static String _sec(String gercek, String testAndroid, String testIos) {
    if (Platform.isIOS) return testIos;
    return kReleaseMode ? gercek : testAndroid;
  }

  static String get bannerId => _sec(_bannerAndroid, _testBannerAndroid, _testBannerIos);
  static String get gecisId => _sec(_gecisAndroid, _testGecisAndroid, _testGecisIos);
  static String get odulluId => _sec(_odulluAndroid, _testOdulluAndroid, _testOdulluIos);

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
    _gecisYukle();
    _odulluYukle();
  }

  // ---------- Geçiş reklamı ----------
  // Analiz sonucundan çıkınca, alt menüde sekme değişince ve açılan bir sayfadan geri
  // dönülünce gösterilir: her 2 analizde, her 4 sekme geçişinde ya da her 5 sayfa dönüşünde bir.
  // İki gösterim arasında en az 120 sn olur (AdMob sık geçiş kuralı + kullanıcıyı yormamak için).

  static InterstitialAd? _gecis;
  static bool _gecisYukleniyor = false;
  static int _analizSayaci = 0;
  static int _sayfaSayaci = 0;
  static int _donusSayaci = 0;
  static DateTime? _sonGecis;
  static const _gecisAraligi = Duration(seconds: 120);
  static const _gecisHerAnaliz = 2;
  static const _gecisHerSayfa = 4;
  static const _gecisHerDonus = 5;

  static void _gecisYukle() {
    if (!hazir.value || _gecis != null || _gecisYukleniyor) return;
    _gecisYukleniyor = true;
    InterstitialAd.load(
      adUnitId: gecisId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _gecisYukleniyor = false;
          _gecis = ad;
        },
        onAdFailedToLoad: (_) => _gecisYukleniyor = false,
      ),
    );
  }

  /// Bir analiz (tanıma ya da hastalık) bitip kullanıcı sonuçtan döndüğünde çağrılır.
  /// Sıklık sınırı uygunsa ve reklam yüklüyse geçiş reklamını gösterir.
  static void analizBitti() {
    _analizSayaci++;
    if (_analizSayaci % _gecisHerAnaliz == 0) _gecisGoster();
  }

  /// Alt menüden başka bir sayfaya geçildiğinde çağrılır.
  static void sayfaGecisi() {
    _sayfaSayaci++;
    if (_sayfaSayaci % _gecisHerSayfa == 0) _gecisGoster();
  }

  /// Açılan bir sayfadan (bitki detayı, Cihazım, ayarlar…) geri dönüldüğünde çağrılır.
  static void sayfaKapandi() {
    _donusSayaci++;
    if (_donusSayaci % _gecisHerDonus == 0) _gecisGoster();
  }

  static void _gecisGoster() {
    final ad = _gecis;
    if (ad == null) {
      _gecisYukle();
      return;
    }
    final son = _sonGecis;
    // Aralık dolmadıysa sayaç bir sonraki geçişte yeniden denesin diye geri alınır.
    if (son != null && DateTime.now().difference(son) < _gecisAraligi) {
      _analizSayaci = _sayfaSayaci = _donusSayaci = -1;
      return;
    }
    _gecis = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        // Bekleme süresi reklam kapanınca başlar: uzun bir reklamın hemen ardından yenisi gelmesin.
        _sonGecis = DateTime.now();
        _gecisYukle();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _gecisYukle();
      },
    );
    _sonGecis = DateTime.now();
    ad.show();
  }

  // ---------- Ödüllü reklam ----------

  static RewardedAd? _odullu;
  static bool _odulluYukleniyor = false;

  /// Ödüllü reklam gösterilmeye hazır mı. Düğmeler bunu dinler.
  static final ValueNotifier<bool> odulluHazir = ValueNotifier(false);

  static void _odulluYukle() {
    if (!hazir.value || _odullu != null || _odulluYukleniyor) return;
    _odulluYukleniyor = true;
    RewardedAd.load(
      adUnitId: odulluId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _odulluYukleniyor = false;
          _odullu = ad;
          odulluHazir.value = true;
        },
        onAdFailedToLoad: (_) => _odulluYukleniyor = false,
      ),
    );
  }

  /// Ödüllü reklamı gösterir. Kullanıcı reklamı sonuna kadar izlerse true döner.
  /// Reklam hazır değilse hemen false döner (yenisi yüklenmeye başlar).
  static Future<bool> odulluGoster() {
    final ad = _odullu;
    if (ad == null) {
      _odulluYukle();
      return Future.value(false);
    }
    _odullu = null;
    odulluHazir.value = false;
    final sonuc = Completer<bool>();
    var kazandi = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!sonuc.isCompleted) sonuc.complete(kazandi);
        _odulluYukle();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!sonuc.isCompleted) sonuc.complete(false);
        _odulluYukle();
      },
    );
    ad.show(onUserEarnedReward: (_, __) => kazandi = true);
    return sonuc.future;
  }
}

/// Tam ekran sayfalardan geri dönüşleri [AdService.sayfaKapandi]'ya bildirir.
/// Alttan açılan sayfalar, diyaloglar ve reklamın kendisi sayılmaz.
class ReklamGozlemcisi extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && route is! PopupRoute) AdService.sayfaKapandi();
  }
}
