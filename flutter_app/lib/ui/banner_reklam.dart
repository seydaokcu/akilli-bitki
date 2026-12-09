import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_service.dart';

/// Alt menünün üstündeki standart (320×50) banner reklam. Reklam yüklenene kadar ya da
/// yüklenemezse hiç yer kaplamaz; [gizli] true iken de boş kalır ama yüklü reklamı tutar.
/// Kapladığı yükseklik değişince (gizliyken 0) [onYukseklik] çağrılır.
class BannerReklam extends StatefulWidget {
  const BannerReklam({super.key, this.gizli = false, this.zemin = const Color(0xFFFBF6EA), this.onYukseklik});
  final bool gizli;
  final Color zemin;
  final ValueChanged<double>? onYukseklik;

  @override
  State<BannerReklam> createState() => _BannerReklamState();
}

class _BannerReklamState extends State<BannerReklam> {
  BannerAd? _ad;
  bool _yuklendi = false;
  int? _genislik;
  double? _bildirilen;
  // Aynı anda başlayan yüklemelerden yalnızca sonuncusu reklamı yerleştirir.
  int _istek = 0;

  void _bildir(double v) {
    if (_bildirilen == v || widget.onYukseklik == null) return;
    _bildirilen = v;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onYukseklik!(v);
    });
  }

  @override
  void initState() {
    super.initState();
    AdService.hazir.addListener(_yukle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final w = MediaQuery.sizeOf(context).width.truncate();
    if (w != _genislik) {
      _genislik = w;
      _yukle(yeniden: true);
    }
  }

  Future<void> _yukle({bool yeniden = false}) async {
    if (!AdService.hazir.value || _genislik == null) return;
    if (_ad != null && !yeniden) return;
    final no = ++_istek;
    // Standart banner (320×50): büyük uyarlanabilir banner ekranda fazla yer kaplıyordu.
    const boyut = AdSize.banner;
    if (!mounted || no != _istek) return;
    final eski = _ad;
    final ad = BannerAd(
      adUnitId: AdService.bannerId,
      size: boyut,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _yuklendi = true);
        },
        onAdFailedToLoad: (a, _) {
          a.dispose();
          if (mounted && identical(_ad, a)) setState(() => _ad = null);
        },
      ),
    );
    setState(() {
      _ad = ad;
      _yuklendi = false;
    });
    // Eski reklam, onu gösteren AdWidget ağaçtan çıktıktan sonra kapatılır.
    if (eski != null) WidgetsBinding.instance.addPostFrameCallback((_) => eski.dispose());
    await ad.load();
  }

  @override
  void dispose() {
    AdService.hazir.removeListener(_yukle);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    final gorunur = !widget.gizli && ad != null && _yuklendi;
    _bildir(gorunur ? ad.size.height.toDouble() : 0);
    if (ad == null) return const SizedBox.shrink();
    // Gizliyken de AdWidget ağaçta kalır (yalnızca çizilmez). Ağaçtan çıkıp yeniden girmesi
    // eklentide "This AdWidget is already in the Widget tree" hatasına yol açıyordu.
    return Offstage(offstage: !gorunur, child: Container(
      width: double.infinity,
      height: ad.size.height.toDouble(),
      color: widget.zemin,
      alignment: Alignment.center,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(key: ObjectKey(ad), ad: ad),
      ),
    ));
  }
}
