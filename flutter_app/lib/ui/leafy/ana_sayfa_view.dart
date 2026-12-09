// Tasarım5 · 02b Ana sayfa (Figma 342:671): selamlama, "Bugün sulama var mı?" kartı,
// canlı saksı durumlu bitki kartları (ESP32 nemi + ideal aralık), bugün yapılacaklar ve Leafy'li alt menü.
// Tasarım 390 birim genişlikte; ekran genişliğine ölçeklenir.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_yuz.dart' show kLeafyFont, kLeafyNavy;
import '../genis_fit.dart';

const _cream = Color(0xFFFBF6E9);
const _card = Color(0xFFFFFDF8);
const _muted = Color(0xFF7A7F93);
const _orange = Color(0xFFF2762E);
const _green = Color(0xFF3FAE3A);
const _blue = Color(0xFF4A9BE0);

TextStyle _ts(double size, FontWeight w, Color c, {double? h}) => TextStyle(fontFamily: kLeafyFont, fontSize: size, fontWeight: w, color: c, height: h);

/// Ana sayfadaki bir bitki kartı.
class AnaBitki {
  const AnaBitki({
    required this.ad,
    required this.durum,
    required this.foto,
    this.susadi = false,
    this.durumIkon = false,
    this.nem,
    this.ideal = (40, 70),
    this.onTap,
  });
  final String ad, durum;
  final ImageProvider foto;

  /// Sulama zamanı geldi: geniş kart, turuncu durum ve su rozeti.
  final bool susadi;

  /// Durumun önünde yeşil yaprak simgesi.
  final bool durumIkon;

  /// Sensörden son nem (%); null ise sensörsüz.
  final double? nem;
  final (double, double) ideal;
  final VoidCallback? onTap;
}

/// Haftalık takvim şeridinde bir gün: kısa ad, gün numarası, yüz görseli (null ise boş daire).
class AnaHaftaGunu {
  const AnaHaftaGunu({required this.kisa, required this.gun, this.yuz, this.bugun = false, this.anlam = ''});
  final String kisa;
  final int gun;
  final String? yuz;
  final bool bugun;
  final String anlam;
}

/// Bugün yapılacaklar satırı.
class AnaGorev {
  const AnaGorev({required this.baslik, required this.alt, this.su = true, this.onTap, this.onDone});
  final String baslik, alt;

  /// true: su damlası simgesi, false: bakım (budama) simgesi.
  final bool su;
  final VoidCallback? onTap, onDone;
}

class AnaSayfaView extends StatelessWidget {
  const AnaSayfaView({
    super.key,
    required this.ad,
    required this.kartAlt,
    required this.bitkiler,
    required this.gorevler,
    required this.onNav,
    this.avatar,
    this.bildirim = 0,
    this.canli,
    this.canliBagli = true,
    this.onBell,
    this.onLeafy,
    this.onKart,
    this.onTumBitkiler,
    this.onTumGorevler,
    this.hafta = const [],
    this.onTakvim,
    this.hava,
  });

  final String ad, kartAlt;
  final ImageProvider? avatar;
  final int bildirim;

  /// "Canlı · 2 dk önce"; null ise sensörlü bitki yok, rozet gizlenir.
  final String? canli;
  final bool canliBagli;
  final List<AnaBitki> bitkiler;
  final List<AnaGorev> gorevler;
  final ValueChanged<int> onNav;
  final VoidCallback? onBell, onLeafy, onKart, onTumBitkiler, onTumGorevler;

  /// Bu haftanın gün yüzleri (Pzt…Paz); boşsa şerit gizlenir. Dokununca [onTakvim].
  final List<AnaHaftaGunu> hafta;
  final VoidCallback? onTakvim;

  /// Bitkilerim ile haftalık takvim arasındaki hava durumu şeridi; null ise gösterilmez.
  final Widget? hava;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _cream,
        body: LayoutBuilder(builder: (context, c) {
          final s = c.maxWidth / 390;
          final navH = 97 * s + mq.padding.bottom;
          return Stack(children: [
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.only(bottom: navH + 12),
                child: GenisFit(fit: BoxFit.fitWidth, alignment: Alignment.topCenter, child: SizedBox(width: 390, child: _icerik())),
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, height: navH + 8 * s, child: GenisFit(
              fit: BoxFit.fitWidth,
              alignment: Alignment.bottomCenter,
              child: SizedBox(width: 390, height: 105 + mq.padding.bottom / s, child: LeafyMenu(aktif: 0, onNav: onNav)),
            )),
          ]);
        }),
      ),
    );
  }

  Widget _icerik() {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(height: 340, child: _ust()),
      const SizedBox(height: 13),
      _baslik('Bitkilerim', onTumBitkiler, ek: canli == null ? null : _canliRozet()),
      const SizedBox(height: 15),
      SizedBox(
        height: 215,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          padding: const EdgeInsets.fromLTRB(17, 0, 17, 16),
          itemCount: bitkiler.length,
          separatorBuilder: (_, __) => const SizedBox(width: 14),
          itemBuilder: (_, i) => _bitki(bitkiler[i]),
        ),
      ),
      const SizedBox(height: 4),
      if (hava != null) ...[hava!, const SizedBox(height: 4)],
      if (hafta.isNotEmpty) ...[_haftaSeridi(), const SizedBox(height: 16)],
      _baslik('Bugün Yapılacaklar', onTumGorevler, ek: gorevler.isEmpty ? null : _sayac(gorevler.length)),
      const SizedBox(height: 10),
      if (gorevler.isEmpty)
        _kutu(height: 72, child: Center(child: Text('Bugün iş yok, bitkilerin keyifli 🌱', style: _ts(14, FontWeight.w600, _muted)))),
      for (final g in gorevler) Padding(padding: const EdgeInsets.only(bottom: 6), child: _gorev(g)),
    ]);
  }

  // ── Üst bölüm: gökyüzü, krem bulut, selamlama, zil, Leafy, sulama kartı ──
  Widget _ust() {
    return Stack(clipBehavior: Clip.none, children: [
      const Positioned(left: 0, right: 0, top: 0, height: 240, child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7C9BF5), Color(0xFFA9BEF8), Color(0xFFE6E6EC), _cream],
        stops: [0, 0.49, 0.75, 1],
      )))),
      Positioned(left: 0, top: 134, width: 390, height: 120, child: SvgPicture.string(_bulut)),
      Positioned(left: 26, top: 60, child: _avatar()),
      Positioned(left: 94, top: 64, child: Text('Merhaba,', style: _ts(15.5, FontWeight.w400, const Color(0xFF2E3550)))),
      Positioned(left: 94, top: 86, child: Row(mainAxisSize: MainAxisSize.min, children: [
        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: Text(ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(20.5, FontWeight.w800, kLeafyNavy))),
        const SizedBox(width: 5),
        SvgPicture.string(_el, width: 24, height: 24),
      ])),
      Positioned(left: 261, top: 71, child: _zil()),
      Positioned(left: 314, top: 56, width: 50, height: 60, child: _dokun(
        onLeafy,
        ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.asset('assets/ana/leafy_avatar.webp', fit: BoxFit.cover)),
        radius: 18,
        etiket: "Çiko'ya sor",
      )),
      Positioned(left: 17, top: 143, width: 354, height: 187, child: _sulamaKarti()),
    ]);
  }

  Widget _avatar() {
    return SizedBox(width: 53, height: 53, child: Stack(clipBehavior: Clip.none, children: [
      Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFDDEFC2),
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: const [BoxShadow(color: Color(0x1A3F3319), blurRadius: 10, offset: Offset(0, 3))],
          image: avatar == null ? null : DecorationImage(image: avatar!, fit: BoxFit.cover),
        ),
        alignment: Alignment.center,
        child: avatar != null ? null : Text(ad.isEmpty ? '🌱' : ad.characters.first.toUpperCase(), style: _ts(22, FontWeight.w800, const Color(0xFF3E7A2E))),
      ),
      Positioned(left: 37, top: 37, child: SvgPicture.string(_cevrimici, width: 16, height: 16)),
    ]));
  }

  Widget _zil() {
    return _dokun(onBell, Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: const [BoxShadow(color: Color(0x143F3319), blurRadius: 10, offset: Offset(0, 3))]),
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 10, top: 10, child: SvgPicture.string(_zilSvg, width: 22, height: 22)),
        if (bildirim > 0)
          Positioned(left: 30, top: -5, child: Container(
            constraints: const BoxConstraints(minWidth: 17),
            height: 17,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: const Color(0xFFFF7A45), borderRadius: BorderRadius.circular(9), border: Border.all(color: Colors.white, width: 1.5)),
            alignment: Alignment.center,
            child: Text(bildirim > 9 ? '9+' : '$bildirim', style: _ts(9.5, FontWeight.w700, Colors.white, h: 1)),
          )),
      ]),
    ), radius: 15, etiket: 'Bildirimler');
  }

  Widget _sulamaKarti() {
    return _dokun(onKart, ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(children: [
        Positioned.fill(child: Image.asset('assets/ana/kart.webp', fit: BoxFit.fill)),
        Positioned(left: 171, top: 32, width: 178, child: Text('Bugün sulama\nvar mı?', style: _ts(23, FontWeight.w800, kLeafyNavy, h: 28 / 23))),
        Positioned(left: 171, top: 100, width: 170, child: Text(kartAlt, maxLines: 2, style: _ts(13.5, FontWeight.w500, const Color(0xFF33421F)))),
        Positioned(left: 294, top: 127, child: SvgPicture.string(_git, width: 40, height: 40)),
      ]),
    ), radius: 22, etiket: 'Sulama');
  }

  // ── Bölüm başlığı ──
  /// Bu haftanın gün yüzleri; takvimin küçük hâli.
  Widget _haftaSeridi() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: _dokun(onTakvim, Container(
          height: 92,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8DC6FB), Color(0xFFB4DCFD)]),
            boxShadow: const [BoxShadow(color: Color(0x1A3A6EA8), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: Row(children: [
            for (final g in hafta)
              Expanded(child: Semantics(
                label: '${g.gun}, ${g.anlam}',
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(g.kisa, style: _ts(11.5, FontWeight.w600, const Color(0xFF3A4060))),
                  const SizedBox(height: 2),
                  SizedBox(width: 44, height: 44, child: g.yuz == null
                      ? Center(child: Container(width: 29, height: 29, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .4))))
                      : Image.asset(g.yuz!, fit: BoxFit.contain)),
                  g.bugun
                      ? Container(
                          width: 28,
                          height: 15,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: const Color(0xFF1F7A3C), borderRadius: BorderRadius.circular(8)),
                          child: Text('${g.gun}', style: _ts(10.5, FontWeight.w800, Colors.white, h: 1)),
                        )
                      : SizedBox(height: 15, child: Text('${g.gun}', style: _ts(11, FontWeight.w600, const Color(0xFF2A2F45), h: 1.3))),
                ]),
              )),
          ]),
        ), radius: 20, etiket: 'Takvimi aç'),
      );

  Widget _baslik(String metin, VoidCallback? onTum, {Widget? ek}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 10, 0),
      child: Row(children: [
        Expanded(child: Row(children: [
          Flexible(child: Text(metin, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(16.5, FontWeight.w800, kLeafyNavy))),
          if (ek != null) ...[const SizedBox(width: 9), ek],
        ])),
        if (onTum != null)
          _dokun(onTum, Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('Tümünü Gör', style: _ts(13.5, FontWeight.w500, _muted)),
              const SizedBox(width: 4),
              SvgPicture.string(_ok, width: 16, height: 16),
            ]),
          ), radius: 10),
      ]),
    );
  }

  Widget _canliRozet() {
    final renk = canliBagli ? _green : const Color(0xFF9A9EAE);
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
      decoration: BoxDecoration(color: canliBagli ? const Color(0xFFE3F5D2) : const Color(0xFFEDEBE4), borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _Nabiz(renk: renk, calis: canliBagli),
        const SizedBox(width: 6),
        Text(canli!, style: _ts(11, FontWeight.w600, canliBagli ? const Color(0xFF2F7A2C) : const Color(0xFF6E7385))),
      ]),
    );
  }

  Widget _sayac(int n) => Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(color: Color(0xFFF26B5B), shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Text('$n', style: _ts(12, FontWeight.w700, Colors.white, h: 1)),
      );

  // ── Bitki kartı ──
  Widget _bitki(AnaBitki b) {
    final genis = b.susadi;
    final w = genis ? 134.0 : 120.0;
    final nem = b.nem;
    final (lo, hi) = b.ideal;
    final renk = nem == null ? _green : (nem < lo ? _orange : (nem > hi ? _blue : _green));
    return _dokun(b.onTap, Container(
      width: w,
      height: 199,
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x123F3319), blurRadius: 16, offset: Offset(0, 6))]),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        if (genis)
          Positioned(left: 0, top: 0, width: w, height: 112, child: Image(image: b.foto, fit: BoxFit.cover))
        else
          Positioned(left: 5, top: 5, width: w - 12, height: 107, child: ClipRRect(borderRadius: BorderRadius.circular(17), child: ColoredBox(color: const Color(0xFFEFE6D4), child: Image(image: b.foto, fit: BoxFit.cover)))),
        if (genis) Positioned(left: w - 38, top: 0, child: SvgPicture.string(_suRozeti, width: 38, height: 40)),
        if (nem != null)
          Positioned(left: 7, top: 83, child: Container(
            padding: const EdgeInsets.fromLTRB(7, 4, 8, 4),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), borderRadius: BorderRadius.circular(11), boxShadow: const [BoxShadow(color: Color(0x1F3F3319), blurRadius: 6, offset: Offset(0, 2))]),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SvgPicture.string(_damla(renk), width: 11, height: 13),
              const SizedBox(width: 4),
              Text('%${nem.round()}', style: _ts(11.5, FontWeight.w700, kLeafyNavy, h: 1.1)),
            ]),
          )),
        Positioned(left: 14, top: genis ? 124 : 125, width: w - 22, child: Text(
          genis ? _ikiSatir(b.ad) : b.ad,
          maxLines: genis ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          style: _ts(14.5, FontWeight.w700, kLeafyNavy, h: 17 / 14.5),
        )),
        Positioned(left: 13, top: genis ? 161 : 147, width: w - 20, child: Row(children: [
          if (b.susadi) ...[SvgPicture.string(_damla(_orange), width: 14, height: 14), const SizedBox(width: 4)]
          else if (b.durumIkon) ...[SvgPicture.string(_yaprak, width: 14, height: 14), const SizedBox(width: 4)],
          Flexible(child: Text(b.durum, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(12.5, b.susadi ? FontWeight.w600 : FontWeight.w500, b.susadi ? _orange : const Color(0xFF6E7385)))),
        ])),
        if (nem != null) Positioned(left: 14, top: 184, child: _nemCubugu(w - 28, nem, lo, hi, renk)),
      ]),
    ), radius: 22, etiket: b.ad);
  }

  static String _ikiSatir(String ad) {
    final p = ad.trim().split(RegExp(r'\s+'));
    if (p.length < 2) return ad;
    return '${p.first}\n${p.skip(1).join(' ')}';
  }

  Widget _nemCubugu(double w, double nem, double lo, double hi, Color renk) {
    return Container(
      width: w,
      height: 6,
      decoration: BoxDecoration(color: const Color(0xFFEFE6CF), borderRadius: BorderRadius.circular(3)),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        Positioned(left: w * lo / 100, top: 0, width: w * (hi - lo) / 100, height: 6, child: const ColoredBox(color: Color(0xFFCFEAB4))),
        Positioned(left: 0, top: 0, width: (w * nem / 100).clamp(6.0, w), height: 6, child: DecoratedBox(decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(3)))),
      ]),
    );
  }

  // ── Görev satırı ──
  Widget _gorev(AnaGorev g) {
    return _kutu(height: 72, onTap: g.onTap, child: Stack(children: [
      Positioned(left: 12, top: 10, width: 52, height: 52, child: ClipOval(child: Image.asset(g.su ? 'assets/ana/gorev_su.webp' : 'assets/ana/gorev_bakim.webp', fit: BoxFit.cover))),
      Positioned(left: 80, right: 54, top: 17, child: Text(g.baslik, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(14.5, FontWeight.w700, kLeafyNavy))),
      Positioned(left: 80, right: 54, top: 40, child: Text(g.alt, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(12.5, FontWeight.w400, _muted))),
      Positioned(right: 4, top: 11, child: Material(
        color: Colors.transparent,
        child: IconButton(
          onPressed: g.onDone,
          tooltip: 'Tamamlandı',
          icon: SvgPicture.string(_onay, width: 22, height: 22),
        ),
      )),
    ]));
  }

  Widget _kutu({required double height, required Widget child, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: _dokun(onTap, Container(
        height: height,
        decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x0D3F3319), blurRadius: 12, offset: Offset(0, 4))]),
        child: child,
      ), radius: 20),
    );
  }

  static Widget _dokun(VoidCallback? onTap, Widget child, {double radius = 12, String? etiket}) {
    final w = Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(radius), child: child));
    return etiket == null ? w : Semantics(button: onTap != null, label: etiket, child: w);
  }
}

/// Kabuk alt menüyü kendisi çiziyorsa (HomeShell) sayfaların içindeki menüler boş yer tutar.
class KabukMenusu extends InheritedWidget {
  const KabukMenusu({super.key, required super.child});

  static bool var_(BuildContext context) => context.dependOnInheritedWidgetOfExactType<KabukMenusu>() != null;

  @override
  bool updateShouldNotify(KabukMenusu oldWidget) => false;
}

/// Leafy alt menüsü (A · Kayan damla): Ana Sayfa, Bitki Analizi, ortada Leafy (Çiko sohbeti), ESP32 (sulama cihazı), Profil.
/// Seçili sekmenin arkasında açık limon bir damla yaylanarak kayar ve ezilip toparlanır, ikon zıplar.
/// Ortadaki Leafy'ye dokununca Leafy zıplar, sonra [onNav] 2 ile sohbet açılır. 390 birim genişlikte.
class LeafyMenu extends StatefulWidget {
  const LeafyMenu({super.key, required this.aktif, required this.onNav, this.kabuk = false});
  final int aktif;
  final ValueChanged<int> onNav;

  /// Kabuğun kendi menüsü mü; değilse ve kabuk menü çiziyorsa boş yer tutar.
  final bool kabuk;

  @override
  State<LeafyMenu> createState() => _LeafyMenuState();
}

class _LeafyMenuState extends State<LeafyMenu> with TickerProviderStateMixin {
  static const _x = {0: 35.0, 1: 111.0, 3: 278.0, 4: 356.0};
  late final _ezil = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final _zipla = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));

  @override
  void didUpdateWidget(LeafyMenu old) {
    super.didUpdateWidget(old);
    if (old.aktif != widget.aktif) _ezil.forward(from: 0);
  }

  @override
  void dispose() {
    _ezil.dispose();
    _zipla.dispose();
    super.dispose();
  }

  void _leafy() {
    if (_zipla.isAnimating) return;
    _zipla.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) widget.onNav(2);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.kabuk && KabukMenusu.var_(context)) return const SizedBox.expand();
    final aktif = _x.containsKey(widget.aktif) ? widget.aktif : 0;
    Widget sekme(int i, String ad, String svg) {
      final on = i == aktif;
      final renk = on ? '#15203A' : '#9A9EAE';
      // Seçili ikonun gövdesi hafifçe dolar.
      final ikon = SvgPicture.string(svg.replaceAll('#9A9EAE', renk).replaceAll('fill-opacity="0"', on ? 'fill-opacity="0.22"' : 'fill-opacity="0"'), width: 27, height: 27);
      return Positioned(left: _x[i]! - 40, top: 10, width: 80, height: 78, child: AnaSayfaView._dokun(() => widget.onNav(i), Column(children: [
        const SizedBox(height: 14),
        on
            ? TweenAnimationBuilder<double>(
                key: ValueKey('ikon$aktif'),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 450),
                builder: (_, t, c) {
                  final z = math.sin(t * math.pi) * (1 - t * .3);
                  return Transform.translate(offset: Offset(0, -6 * z), child: Transform.scale(scale: 1 + .12 * z, child: c));
                },
                child: ikon,
              )
            : ikon,
        const SizedBox(height: 6),
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 250),
          style: _ts(11.5, on ? FontWeight.w800 : FontWeight.w600, on ? kLeafyNavy : const Color(0xFF9A9EAE)),
          child: Text(ad),
        ),
      ]), radius: 18, etiket: ad));
    }

    return Stack(clipBehavior: Clip.none, children: [
      Positioned(left: 0, right: 0, top: 10, bottom: 0, child: Container(decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Color(0x174D4019), blurRadius: 18, offset: Offset(0, -4))],
      ))),
      // kayan yaprak: seçili ikonun arkasında limon bir yaprak
      AnimatedPositioned(
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeOutBack,
        left: _x[aktif]! - 25,
        top: 18.5,
        width: 50,
        height: 38,
        child: AnimatedBuilder(
          animation: _ezil,
          builder: (_, c) {
            final z = math.sin(_ezil.value * math.pi);
            return Transform.rotate(
              angle: (-6 + 14 * z) * math.pi / 180,
              child: Transform(alignment: Alignment.center, transform: Matrix4.diagonal3Values(1 + .18 * z, 1 - .12 * z, 1), child: c),
            );
          },
          child: Container(decoration: const BoxDecoration(
            color: Color(0xFFB6E61F),
            borderRadius: BorderRadius.only(topLeft: Radius.elliptical(37.5, 28.5), bottomRight: Radius.elliptical(37.5, 28.5)),
          )),
        ),
      ),
      sekme(0, 'Ana Sayfa', _navEv),
      sekme(1, 'Bitki Analizi', _navBitkiAnalizi),
      sekme(3, 'ESP32', _navEsp32),
      sekme(4, 'Profil', _navProfil),
      Positioned(left: 160, top: -14, width: 70, height: 70, child: AnimatedBuilder(
        animation: _zipla,
        builder: (_, c) {
          final t = _zipla.value;
          // yukarı zıpla, inerken ezil, toparlan
          final y = t < .45 ? -22 * Curves.easeOut.transform(t / .45) : -22 * (1 - Curves.easeIn.transform(((t - .45) / .3).clamp(0, 1)));
          final ez = t > .7 ? math.sin((t - .7) / .3 * math.pi) * .08 : 0.0;
          return Transform.translate(offset: Offset(0, y), child: Transform(alignment: Alignment.bottomCenter, transform: Matrix4.diagonal3Values(1 + ez, 1 - ez, 1), child: c));
        },
        child: AnaSayfaView._dokun(_leafy, Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x476E9A12), blurRadius: 16, offset: Offset(0, 6)), BoxShadow(color: Colors.white, spreadRadius: 5)],
          ),
          child: ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', fit: BoxFit.cover)),
        ), radius: 35, etiket: 'Çiko ile sohbet et'),
      )),
    ]);
  }
}

/// "Canlı" rozetindeki nabız gibi atan nokta.
class _Nabiz extends StatefulWidget {
  const _Nabiz({required this.renk, required this.calis});
  final Color renk;
  final bool calis;
  @override
  State<_Nabiz> createState() => _NabizState();
}

class _NabizState extends State<_Nabiz> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.calis) _c.repeat();
  }

  @override
  void didUpdateWidget(_Nabiz old) {
    super.didUpdateWidget(old);
    if (widget.calis && !_c.isAnimating) _c.repeat();
    if (!widget.calis) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 9, height: 9, child: AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
        if (widget.calis)
          Container(
            width: 7 + 10 * _c.value,
            height: 7 + 10 * _c.value,
            decoration: BoxDecoration(shape: BoxShape.circle, color: widget.renk.withValues(alpha: .35 * (1 - _c.value))),
          ),
        Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: widget.renk)),
      ]),
    ));
  }
}

String _damla(Color c) => '<svg xmlns="http://www.w3.org/2000/svg" width="12" height="14" viewBox="0 0 12 14"><path d="M6 0.8C6 0.8 1 6.3 1 9.2a5 5 0 0 0 10 0C11 6.3 6 0.8 6 0.8z" fill="#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}"/></svg>';

const _bulut = '<svg width="390" height="120" viewBox="0 0 390 120" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M0 40C10 20 34 14 50 26C56 7.99997 84 1.99997 100 18C112 5.99997 136 7.99997 144 26H390V120H0V40Z" fill="#FBF6E9"/></svg>';
const _el = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M8.5 21.0001C5 19.0001 3.5 15.5001 4 12.5001L5 9.00009C5.3 8.00009 6.8 8.20009 6.8 9.30009V11.0001L7.6 5.50009C7.8 4.40009 9.4 4.50009 9.4 5.60009L9.6 10.0001L10.6 4.00009C10.8 2.90009 12.4 3.00009 12.4 4.10009V10.0001L13.6 5.00009C13.9 3.90009 15.4 4.20009 15.3 5.30009L14.6 11.0001L16.3 8.40009C16.9 7.50009 18.4 8.00009 18 9.10009L16 15.0001C15 18.5001 12.5 21.4001 8.5 21.0001Z" fill="#FFC83D" stroke="#E29A1B"/><path d="M19.5 3C21 4 21.8 5.6 22 7.3M3.00002 3.5C2.00002 4.8 1.70002 6.3 2.00002 7.8" stroke="#F2A93B" stroke-width="1.4" stroke-linecap="round"/></svg>';
const _zilSvg = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M9.16667 18.7916C9.16667 19.2778 9.35982 19.7441 9.70364 20.0879C10.0475 20.4318 10.5138 20.6249 11 20.6249C11.4862 20.6249 11.9525 20.4318 12.2964 20.0879C12.6402 19.7441 12.8333 19.2778 12.8333 18.7916M5.5 14.6666V10.0833C5.5 8.62456 6.07946 7.22562 7.11091 6.19416C8.14236 5.16271 9.54131 4.58325 11 4.58325C12.4587 4.58325 13.8576 5.16271 14.8891 6.19416C15.9205 7.22562 16.5 8.62456 16.5 10.0833V14.6666L17.875 16.4999H4.125L5.5 14.6666Z" stroke="#15203A" stroke-width="1.74167" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const _ok = '<svg width="16" height="16" viewBox="0 0 16 16" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M6 3.5L10.5 8L6 12.5" stroke="#7A7F93" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const _suRozeti = '<svg width="38" height="40" viewBox="0 0 38 40" fill="none" xmlns="http://www.w3.org/2000/svg"><rect width="40" height="40" rx="19" fill="#F79A55"/><path d="M19 11.0833C15.6667 15.6666 13.5834 18.5833 13.5834 21.4999C13.5834 22.9365 14.1541 24.3143 15.1699 25.3301C16.1857 26.3459 17.5635 26.9166 19 26.9166C20.4366 26.9166 21.8144 26.3459 22.8302 25.3301C23.846 24.3143 24.4167 22.9365 24.4167 21.4999C24.4167 18.5833 22.3334 15.6666 19 11.0833Z" fill="white"/></svg>';
const _yaprak = '<svg width="14" height="14" viewBox="0 0 14 14" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M7.00004 13.4166C10.5439 13.4166 13.4167 10.5437 13.4167 6.99992C13.4167 3.45609 10.5439 0.583252 7.00004 0.583252C3.45621 0.583252 0.583374 3.45609 0.583374 6.99992C0.583374 10.5437 3.45621 13.4166 7.00004 13.4166Z" fill="#4FAE4A"/><path d="M7 9.91659V6.41659M7 6.99992C7 4.95825 8.16667 4.08325 9.91667 4.08325C9.91667 5.83325 8.75 6.99992 7 6.99992ZM7 7.58325C7 6.12492 6.125 5.24992 4.375 5.24992C4.375 6.70825 5.25 7.58325 7 7.58325Z" fill="white" stroke="white" stroke-width="0.583333"/></svg>';
const _onay = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M15.5 1.5H6.5C3.73858 1.5 1.5 3.73858 1.5 6.5V15.5C1.5 18.2614 3.73858 20.5 6.5 20.5H15.5C18.2614 20.5 20.5 18.2614 20.5 15.5V6.5C20.5 3.73858 18.2614 1.5 15.5 1.5Z" fill="white" stroke="#3A3F55" stroke-width="1.8"/></svg>';
const _cevrimici = '<svg width="16" height="16" viewBox="0 0 16 16" fill="none" xmlns="http://www.w3.org/2000/svg"><rect x="1" y="1" width="14" height="14" rx="7" fill="#E9F6D6"/><rect x="1" y="1" width="14" height="14" rx="7" stroke="white" stroke-width="2"/><path d="M8 11.7501V8.00008M8 8.41675C8 5.91675 9.66667 4.66675 12.1667 4.66675C12.1667 7.16675 10.5 8.41675 8 8.41675ZM8 9.25008C8 7.16675 6.75 5.91675 4.25 5.91675C4.25 8.00008 5.5 9.25008 8 9.25008Z" fill="#5FAE36" stroke="#5FAE36" stroke-width="0.625"/></svg>';
const _git = '<svg width="40" height="40" viewBox="0 0 40 40" fill="none" xmlns="http://www.w3.org/2000/svg"><rect width="40" height="40" rx="20" fill="#15203A"/><path d="M13.6364 20H26.3636M20.9091 25.4545L26.3636 20L20.9091 14.5454" stroke="white" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const _navEv = '<svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4.1 12.2 14 4.1l9.9 8.2v11.1c0 .6-.5 1.1-1.1 1.1h-5.9v-7h-5.8v7H5.2c-.6 0-1.1-.5-1.1-1.1V12.2Z" fill="#9A9EAE" fill-opacity="0" stroke="#9A9EAE" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const _navBitkiAnalizi = '<svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4 9.5V7a3 3 0 0 1 3-3h2.5M18.5 4H21a3 3 0 0 1 3 3v2.5M24 18.5V21a3 3 0 0 1-3 3h-2.5M9.5 24H7a3 3 0 0 1-3-3v-2.5" fill="none" stroke="#9A9EAE" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/><path d="M9 19c0-5.4 3-8.8 10-9.6.2 6-3.3 9.4-10 9.6Z" fill="#9A9EAE" fill-opacity="0" stroke="#9A9EAE" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/><path d="M9 19 14 14" fill="none" stroke="#9A9EAE" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/></svg>';
// Sulama cihazı (ESP32): Profil'deki satırla aynı Wi-Fi ikonu, menünün çizgi stilinde.
const _navEsp32 = '<svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M3.8 11.4a14.4 14.4 0 0 1 20.4 0M7.6 15.2a9 9 0 0 1 12.8 0M11.3 19a3.8 3.8 0 0 1 5.4 0" fill="none" stroke="#9A9EAE" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/><circle cx="14" cy="22.6" r="1.7" fill="#9A9EAE"/></svg>';
const _navProfil = '<svg width="28" height="28" viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="14" cy="9.3" r="4.7" fill="#9A9EAE" fill-opacity="0" stroke="#9A9EAE" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/><path d="M4.7 23.9C5.8 18.7 9.9 16.3 14 16.3s8.2 2.4 9.3 7.6" fill="none" stroke="#9A9EAE" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/></svg>';