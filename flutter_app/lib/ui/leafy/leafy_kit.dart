// Tasarım5 ortak parçaları: krem tuval, Analiz Sonucu'ndaki lacivert/limon/çerçeve düğmeler, kartlar, balon.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_yuz.dart' show kLeafyFont, kLeafyNavy;
import '../genis_fit.dart';

const kKrem = Color(0xFFFBF6EA);
const kKartRenk = Color(0xFFFFFCF4);
const kYesilKart = Color(0xFFE9F3DE);
const kLime = Color(0xFFB6E61F);
const kGri = Color(0xFF7A7F93);
const kKoyuZemin = Color(0xFF0E1310);
const kMono = 'monospace';

TextStyle lTs(double size, FontWeight w, Color c, {double? h, String? aile}) => TextStyle(fontFamily: aile ?? kLeafyFont, fontSize: size, fontWeight: w, color: c, height: h);

Widget lDokun(VoidCallback? onTap, Widget child, {double radius = 12, String? etiket}) {
  final w = Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(radius), child: child));
  return etiket == null ? w : Semantics(button: true, label: etiket, child: w);
}

Widget lFoto(File? file, String? asset, {BoxFit fit = BoxFit.cover}) => file != null
    ? Image.file(file, fit: fit)
    : (asset != null ? Image.asset(asset, fit: fit) : const ColoredBox(color: Color(0xFF2A3A2E)));

/// 390 genişliğinde tasarım tuvali; yükseklik ekrana göre uzar, böylece alttaki düğmeler hep ekranın altında durur.
class LTuval extends StatelessWidget {
  const LTuval({super.key, required this.cocuk, this.zemin = kKrem, this.koyu = false});
  final Widget Function(double h) cocuk;
  final Color zemin;
  final bool koyu;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (koyu ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: zemin,
          body: LayoutBuilder(builder: (context, k) {
            final h = k.maxHeight / (k.maxWidth / 390);
            return GenisFit(fit: BoxFit.fitWidth, alignment: Alignment.topCenter, child: SizedBox(width: 390, height: h, child: cocuk(h)));
          }),
        ),
      );
}

/// Kaydırılan ekranlar için: içerik 390 genişlikte çizilip ekrana ölçeklenir.
class LKaydir extends StatelessWidget {
  const LKaydir({super.key, required this.cocuklar});
  final List<Widget> cocuklar;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: kKrem,
          body: SingleChildScrollView(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 12),
            child: GenisFit(
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              child: SizedBox(width: 390, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cocuklar)),
            ),
          ),
        ),
      );
}

Widget lBaslik(String yazi, VoidCallback? onBack, {Color renk = kLeafyNavy, VoidCallback? onMenu}) => SizedBox(
      height: 44,
      child: Stack(children: [
        Center(child: Text(yazi, style: lTs(21, FontWeight.w800, renk))),
        if (onBack != null) Positioned(left: 10, top: 0, child: lDokun(onBack, SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.chevron_left_rounded, size: 34, color: renk))), radius: 22, etiket: 'Geri')),
        if (onMenu != null) Positioned(right: 10, top: 0, child: lDokun(onMenu, SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.more_horiz_rounded, size: 28, color: renk))), radius: 22, etiket: 'Menü')),
      ]),
    );

Widget lNavy(String yazi, VoidCallback? onTap, {Widget? ikon, bool sagOk = false}) => lDokun(onTap, Container(
      height: 62,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(31),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1F2A4A), Color(0xFF121A33)]),
        boxShadow: const [BoxShadow(color: Color(0x40141932), blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (ikon != null) ...[ikon, const SizedBox(width: 12)],
        Text(yazi, style: lTs(16.5, FontWeight.w700, Colors.white)),
        if (sagOk) ...[const SizedBox(width: 14), const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 24)],
      ]),
    ), radius: 31, etiket: yazi);

Widget lLime(String yazi, VoidCallback? onTap, {Widget? ikon}) => lDokun(onTap, Container(
      height: 60,
      decoration: BoxDecoration(color: onTap == null ? const Color(0xFFDDE9B5) : kLime, borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(color: Color(0x4D78A00A), blurRadius: 16, offset: Offset(0, 6))]),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (onTap == null)
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: kLeafyNavy))
        else ...[
          if (ikon != null) ...[ikon, const SizedBox(width: 10)],
          Text(yazi, style: lTs(16.5, FontWeight.w800, kLeafyNavy)),
        ],
      ]),
    ), radius: 30, etiket: yazi);

Widget lCerceve(String yazi, VoidCallback? onTap, {Widget? ikon}) => lDokun(onTap, Container(
      height: 54,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(27), border: Border.all(color: kLime, width: 2), color: const Color(0xFFFFFDF5)),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (ikon != null) ...[ikon, const SizedBox(width: 10)],
        Text(yazi, style: lTs(15.5, FontWeight.w700, kLeafyNavy)),
      ]),
    ), radius: 27, etiket: yazi);

Widget lCam(String yazi, VoidCallback? onTap, {Widget? ikon}) => lDokun(onTap, Container(
      height: 58,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(29), border: Border.all(color: Colors.white.withValues(alpha: .38), width: 1.5), color: Colors.white.withValues(alpha: .1)),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (ikon != null) ...[ikon, const SizedBox(width: 10)],
        Text(yazi, style: lTs(15, FontWeight.w700, Colors.white)),
      ]),
    ), radius: 29, etiket: yazi);

Widget lDuz(String yazi, VoidCallback? onTap, {Color renk = kGri, double boy = 14.5}) => lDokun(onTap, Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Text(yazi, textAlign: TextAlign.center, style: lTs(boy, FontWeight.w700, renk)),
    ), radius: 16, etiket: yazi);

Widget lKart(Color renk, List<Widget> cocuklar) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x0F3F3319), blurRadius: 14, offset: Offset(0, 4))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: cocuklar),
      ),
    );

Widget lKartBaslik(String s) => Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(s, style: lTs(16.5, FontWeight.w800, kLeafyNavy)));

/// Krem konuşma balonu (Tarama ekranındaki gibi).
Widget lBalon(InlineSpan metin, {BorderRadius? kose}) => Container(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
      decoration: BoxDecoration(color: const Color(0xFFFFF6E3), borderRadius: kose ?? BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 16, offset: Offset(0, 6))]),
      child: Text.rich(metin, style: lTs(14, FontWeight.w500, kLeafyNavy, h: 1.4)),
    );

String lHex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
Widget lKamera(Color c, {double s = 22}) => SvgPicture.string(kKameraSvg.replaceAll('#000', lHex(c)), width: s, height: s);
Widget lGaleri(Color c, {double s = 22}) => SvgPicture.string(kGaleriSvg.replaceAll('#000', lHex(c)), width: s, height: s);

/// Kadraj köşeleri (Tarama ekranındaki gibi).
class LKoseler extends StatelessWidget {
  const LKoseler({super.key, this.renk = Colors.white, this.boy = 34});
  final Color renk;
  final double boy;

  @override
  Widget build(BuildContext context) {
    final b = BorderSide(color: renk, width: 4);
    Widget k(Alignment a, Border border, BorderRadius r) => Align(alignment: a, child: Container(width: boy, height: boy, decoration: BoxDecoration(border: border, borderRadius: r)));
    const r = Radius.circular(12);
    return IgnorePointer(child: Stack(children: [
      k(Alignment.topLeft, Border(top: b, left: b), const BorderRadius.only(topLeft: r)),
      k(Alignment.topRight, Border(top: b, right: b), const BorderRadius.only(topRight: r)),
      k(Alignment.bottomLeft, Border(bottom: b, left: b), const BorderRadius.only(bottomLeft: r)),
      k(Alignment.bottomRight, Border(bottom: b, right: b), const BorderRadius.only(bottomRight: r)),
    ]));
  }
}


/// Analiz Sonucu'nun turuncu kart başlığı (Figma 276:558 ölçüleri).
Widget lAnalizKart({required String baslik, required String chip, required String ad, required String alt, required InlineSpan cumle, File? file, String? asset, VoidCallback? onBack, VoidCallback? onMenu, Widget? sag, bool yesil = false, Color? chipRenk}) {
  return SizedBox(height: 402, child: Stack(clipBehavior: Clip.none, children: [
    Positioned(left: 0, top: 60, width: 390, height: 342, child: Image.asset(yesil ? 'assets/ana/analiz_kart_saglikli.webp' : 'assets/ana/analiz_kart.webp', fit: BoxFit.fill)),
    Positioned(left: 0, right: 0, top: 54, child: lBaslik(baslik, onBack, onMenu: onMenu)),
    Positioned(left: 31, top: 210, width: 102, height: 118, child: ClipRRect(borderRadius: BorderRadius.circular(22), child: ColoredBox(color: const Color(0x33FFFFFF), child: lFoto(file, asset)))),
    Positioned(left: 150, top: 210, width: 139, height: 28, child: Center(child: Text(chip, maxLines: 1, style: lTs(12, FontWeight.w700, chipRenk ?? (yesil ? const Color(0xFF2F7A2C) : const Color(0xFFE2553A)))))),
    Positioned(left: 151, top: 250, width: 225, child: Text(ad, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(ad.length > 16 ? 21 : 24, FontWeight.w800, Colors.white, h: 1.1))),
    Positioned(left: 151, top: 286, width: 140, child: Text(alt, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(15.5, FontWeight.w400, Colors.white.withValues(alpha: .95)))),
    Positioned(left: 37, top: 338, width: 250, child: Text.rich(cumle, maxLines: 3, overflow: TextOverflow.ellipsis, style: lTs(13.5, FontWeight.w500, Colors.white, h: 1.42))),
    if (sag != null) Positioned(left: 286, top: 312, width: 84, height: 84, child: sag),
  ]));
}


/// Bitki görseli: dosya varsa o, yoksa assets/images altındaki anahtar ("aloe", "monstera"…).
Widget lBitkiFoto(String? anahtar, File? file, {BoxFit fit = BoxFit.cover}) =>
    file != null ? Image.file(file, fit: fit) : Image.asset('assets/images/${anahtar ?? 'pothos'}.png', fit: fit);

/// Takvim yüzleriyle durum etiketi: 0 iyi, 1 bugün, 2 sulanmalı, 3 tedavide.
Widget lDurumPil(int durum, {String? yazi}) {
  final (zemin, renk, yuz, metin) = switch (durum) {
    2 => (const Color(0xFFFFE9DA), const Color(0xFFC2561A), 'uykulu', 'Sulanmalı'),
    1 => (const Color(0xFFFFF1C9), const Color(0xFF8A6400), 'sakin', 'Bugün sulanacak'),
    3 => (const Color(0xFFFDE8E1), const Color(0xFFC24A26), 'kizgin', 'Tedavide'),
    _ => (const Color(0xFFE6F4C3), const Color(0xFF2F6B2A), 'gulen', 'İyi durumda'),
  };
  return Container(
    padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
    decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(11)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      ClipOval(child: Image.asset('assets/takvim/$yuz.webp', width: 18, height: 18, fit: BoxFit.cover)),
      const SizedBox(width: 5),
      Text(yazi ?? metin, style: lTs(11.5, FontWeight.w800, renk)),
    ]),
  );
}

/// Durumun takvim yüzü dosyası.
String lYuz(int durum) => switch (durum) { 2 => 'assets/takvim/uykulu.webp', 1 => 'assets/takvim/sakin.webp', 3 => 'assets/takvim/kizgin.webp', _ => 'assets/takvim/gulen.webp' };

/// Eşik çizgili nem çubuğu.
Widget lNemCubugu(double nem, double esik, {double h = 10}) => LayoutBuilder(builder: (context, k) {
      final w = k.maxWidth;
      return SizedBox(height: h + 10, child: Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, right: 0, top: 5, height: h, child: Container(decoration: BoxDecoration(color: const Color(0xFFEEE8D8), borderRadius: BorderRadius.circular(h / 2)))),
        Positioned(left: 0, top: 5, height: h, width: w * (nem / 100).clamp(0, 1), child: Container(decoration: BoxDecoration(color: nem < esik ? const Color(0xFFF47B2A) : const Color(0xFF3DB2E0), borderRadius: BorderRadius.circular(h / 2)))),
        Positioned(left: w * (esik / 100).clamp(0, 1) - 1.5, top: 0, width: 3, height: h + 10, child: Container(decoration: BoxDecoration(color: kLeafyNavy, borderRadius: BorderRadius.circular(2)))),
      ]));
    });

/// Ana düğmenin altında sabit duran alt şerit (krem geçişli).
Widget lAltSerit(Widget cocuk) => Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 22),
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00FBF6EA), kKrem], stops: [0, .35])),
      child: cocuk,
    );

const kKameraSvg = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><rect x="3" y="6" width="18" height="14" rx="4" stroke="#000" stroke-width="2"/><circle cx="12" cy="13" r="3.6" stroke="#000" stroke-width="2"/><path d="M8.5 6 10 3.8h4L15.5 6" stroke="#000" stroke-width="2" stroke-linejoin="round"/></svg>';
const kGaleriSvg = '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><rect x="3.5" y="4" width="17" height="16" rx="4" stroke="#000" stroke-width="2"/><circle cx="9" cy="9.5" r="1.8" fill="#000"/><path d="m4.5 17.5 4.8-4.8 3.4 3.4 2.6-2.6 4.2 4.2" stroke="#000" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/></svg>';
