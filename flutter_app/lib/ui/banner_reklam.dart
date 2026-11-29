import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_service.dart';

/// Ekran genişliğine uyan (anchored adaptive) banner reklam. Reklam yüklenene kadar ya da
/// yüklenemezse hiç yer kaplamaz; [gizli] true iken de boş kalır ama yüklü reklamı tutar.
/// Altta sistem çubuğu boşluğunu kendisi bırakır; görünürlüğü değişince [onGorunur] çağrılır.
class BannerReklam extends StatefulWidget {
  const BannerReklam({super.key, this.gizli = false, this.zemin = const Color(0xFFFBF6EA), this.onGorunur});
  final bool gizli;
  final Color zemin;
  final ValueChanged<bool>? onGorunur;

  @override
  State<BannerReklam> createState() => _BannerReklamState();
}

class _BannerReklamState extends State<BannerReklam> {
  BannerAd? _ad;
  bool _yuklendi = false;
  int? _genislik;
  bool? _bildirilen;

  void _bildir(bool v) {
    if (_bildirilen == v || widget.onGorunur == null) return;
    _bildirilen = v;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onGorunur!(v);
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
    final boyut = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(_genislik!);
    if (!mounted || boyut == null) return;
    _ad?.dispose();
    _yuklendi = false;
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
    setState(() => _ad = ad);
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
    _bildir(gorunur);
    if (!gorunur) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: widget.zemin,
      alignment: Alignment.topCenter,
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: ad.size.width.toDouble(),
          height: ad.size.height.toDouble(),
          child: AdWidget(ad: ad),
        ),
      ),
    );
  }
}
