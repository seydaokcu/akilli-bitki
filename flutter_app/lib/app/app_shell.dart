import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../services/ad_service.dart';
import '../services/plant_provider.dart';
import '../services/reminder_service.dart';
import '../services/weather_service.dart';
import '../ui/banner_reklam.dart';
import '../ui/leafy/ana_sayfa_view.dart' show KabukMenusu, LeafyMenu;

import 'analysis_pages.dart';
import 'calendar_page.dart';
import 'chat_page.dart';
import 'cihaz_pages.dart' show sulamaCihaziAc;
import 'plants_pages.dart';
import 'profile_page.dart';

/// Uygulamanın ana kabuğu: alt menüyle geçilen sekmeler (Ana Sayfa, Bitki Analizi, Profil), ortada
/// Çiko sohbetini açan Leafy ve sulama cihazı akışını açan ESP32. Takvim Profil'den ve Ana Sayfa'dan açılır. Alt menü (A · Kayan damla) kabukta bir kez çizilir; sekmeler onun altında
/// yönüne göre kayarak değişir, sohbet Leafy'nin üstünden büyüyen bir balonla açılır.
/// Akıllı sulama paneli bitki detayından, canlı bitki tanıma kamerası bitki listesinden açılır.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  int _tab = 0, _onceki = 0;
  bool _reklamVar = false; // alttaki banner görünüyor mu
  late final _gecis = AnimationController(vsync: this, duration: const Duration(milliseconds: 380))..value = 1;

  @override
  void initState() {
    super.initState();
    // Hava tahmini (şehir seçiliyse); gelince ekranlar yeniden çizilir.
    WeatherService.refresh().then((_) {
      if (mounted) setState(() {});
    });
    SharedPreferences.getInstance().then((p) => PlantProvider.pumpMlPerSecond = p.getDouble('pompa_debi') ?? 25);
    // Akşam bildirimine dokununca takvim, bugünün görev sayfasıyla açılır.
    ReminderService.onTakvim = () {
      if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarPage(bugunuAc: true)));
    };
    ReminderService.baslat();
    AdService.baslat();
  }

  @override
  void dispose() {
    _gecis.dispose();
    super.dispose();
  }

  void _go(int i) {
    if (i == 2) return _sohbetAc();
    // ESP32 sekmesi mevcut sulama cihazı akışını (Cihazım ya da kurulum rehberi) açar.
    if (i == 3) {
      sulamaCihaziAc(context);
      return;
    }
    if (i == _tab) return;
    setState(() {
      _onceki = _tab;
      _tab = i;
    });
    _gecis.forward(from: 0);
  }

  void _sohbetAc() {
    Navigator.push(context, PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 560),
      reverseTransitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, __, ___) => const FilizChatPage(),
      transitionsBuilder: (_, a, __, child) => BalonAcilisi(animasyon: a, child: child),
    ));
  }

  Widget _sekme(int i, Widget child) {
    final gorunur = i == _tab || (i == _onceki && _gecis.isAnimating);
    final c = TickerMode(enabled: i == _tab, child: child);
    if (!gorunur) return Offstage(child: c);
    final yon = _tab > _onceki ? 1.0 : -1.0;
    final egri = CurvedAnimation(parent: _gecis, curve: const Cubic(.3, .9, .3, 1));
    if (i == _tab) {
      return FadeTransition(
        opacity: egri,
        child: SlideTransition(position: Tween(begin: Offset(.16 * yon, 0), end: Offset.zero).animate(egri), child: c),
      );
    }
    return IgnorePointer(child: FadeTransition(
      opacity: ReverseAnimation(egri),
      child: SlideTransition(position: Tween(begin: Offset.zero, end: Offset(-.1 * yon, 0)).animate(egri), child: c),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Column(children: [
        // Banner görünürken alttaki sistem çubuğu boşluğunu banner bırakır; sekmeler ve menü onu görmez.
        Expanded(child: MediaQuery.removePadding(
          context: context,
          removeBottom: _reklamVar,
          child: Builder(builder: (context) => _govde(MediaQuery.of(context))),
        )),
        // Bitki Analizi (tam ekran kamera) açıkken banner gizlenir.
        BannerReklam(gizli: _tab == 1, onGorunur: (v) => setState(() => _reklamVar = v)),
      ]),
    );
  }

  Widget _govde(MediaQueryData mq) {
    final s = mq.size.width / 390;
    return Stack(children: [
        Positioned.fill(child: KabukMenusu(child: AnimatedBuilder(
          animation: _gecis,
          builder: (_, __) => Stack(fit: StackFit.expand, children: [
            _sekme(0, PlantsTab(goTab: _go)),
            // Bitki Analizi sekmesi Figma'daki Tarama ekranı (03 · Tarama): tam ekran kamera, alt menü gizlenir.
            _sekme(1, RecognitionTab(goTab: _go, active: _tab == 1)),
            _sekme(4, ProfileTab(goTab: _go)),
          ]),
        ))),
        Positioned(left: 0, right: 0, bottom: 0, height: (105 + 8) * s + mq.padding.bottom, child: FittedBox(
          fit: BoxFit.fitWidth,
          alignment: Alignment.bottomCenter,
          child: SizedBox(width: 390, height: 113 + mq.padding.bottom / s, child: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 105 + mq.padding.bottom / s,
              child: IgnorePointer(
                ignoring: _tab == 1,
                child: AnimatedSlide(
                  offset: _tab == 1 ? const Offset(0, 1.2) : Offset.zero,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  child: LeafyMenu(aktif: _tab, onNav: _go, kabuk: true),
                ),
              ),
            ),
          )),
        )),
      ]);
  }
}

/// "Leafy zıplar, balon büyür": sayfa, alt menüdeki Leafy'nin üstünden çıkan bir konuşma balonu olarak
/// başlar, önce geniş bir balona sonra tam ekrana büyür; kapanırken aynı yoldan Leafy'ye döner.
class BalonAcilisi extends StatelessWidget {
  const BalonAcilisi({super.key, required this.animasyon, required this.child});
  final Animation<double> animasyon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = mq.size.width, h = mq.size.height, s = w / 390;
    // Leafy'nin merkezi: menünün üstünden 21 birim yukarıda, ekranın ortasında.
    final cx = w / 2, cy = h - mq.padding.bottom - 105 * s + 21 * s;
    final r0 = Rect.fromCenter(center: Offset(cx, cy - 74 * s), width: 150 * s, height: 54 * s);
    final r1 = Rect.fromLTRB(30 * s, cy - 330 * s, w - 30 * s, cy - 60 * s);
    final r2 = Offset.zero & mq.size;
    return AnimatedBuilder(
      animation: animasyon,
      builder: (_, c) {
        final t = animasyon.value;
        final Rect r;
        final double yaricap;
        if (t < .5) {
          final u = Curves.easeOutCubic.transform(t / .5);
          r = Rect.lerp(r0, r1, u)!;
          yaricap = (26 + 4 * u) * s;
        } else {
          final u = Curves.easeOutBack.transform((t - .5) / .5).clamp(0.0, 1.05);
          r = Rect.lerp(r1, r2, u)!;
          yaricap = 30 * s * (1 - u).clamp(0, 1);
        }
        return ClipRRect(
          clipper: _DikdortgenKirp(r, yaricap),
          child: Opacity(opacity: (t * 2.2).clamp(0, 1), child: c),
        );
      },
      child: child,
    );
  }
}

class _DikdortgenKirp extends CustomClipper<RRect> {
  const _DikdortgenKirp(this.r, this.yaricap);
  final Rect r;
  final double yaricap;

  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(r, Radius.circular(yaricap));

  @override
  bool shouldReclip(_DikdortgenKirp old) => old.r != r || old.yaricap != yaricap;
}
