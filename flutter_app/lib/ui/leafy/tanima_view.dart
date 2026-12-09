// Tasarım5 · Bitki tanıma sonucu: Analiz Sonucu ekranının (Figma 276:558) dili. Leafy'nin üstünden baktığı
// yeşil kartta tür ve eşleşme, altında bakım bilgileri, genel bilgi, diğer olasılıklar ve "Bitkilerime Ekle".
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_yuz.dart' show kLeafyFont, kLeafyNavy;
import '../genis_fit.dart';

const _cream = Color(0xFFFBF6EA);
TextStyle _ts(double size, FontWeight w, Color c, {double? h, FontStyle? stil}) => TextStyle(fontFamily: kLeafyFont, fontSize: size, fontWeight: w, color: c, height: h, fontStyle: stil);

class TanimaSonucView extends StatelessWidget {
  const TanimaSonucView({
    super.key,
    required this.ad,
    required this.latin,
    required this.guven,
    required this.bilgiler,
    required this.hakkinda,
    this.olasiliklar = const [],
    this.file,
    this.asset,
    this.onBack,
    this.onAdd,
    this.onAsk,
    this.feedback,
    this.correction,
    this.onFeedbackYes,
    this.onFeedbackNo,
  });

  final String ad, latin;

  /// Eşleşme yüzdesi (0-100).
  final int guven;

  /// (başlık, değer): Işık, Sulama, Toprak, Boy.
  final List<(String, String)> bilgiler;
  final String hakkinda;

  /// (ad, latince, yüzde)
  final List<(String, String, int)> olasiliklar;
  final File? file;
  final String? asset;
  final VoidCallback? onBack, onAdd, onAsk, onFeedbackYes, onFeedbackNo;

  /// Tanıma geri bildirimi: null sorulmadı, true doğru, false yanlış.
  final bool? feedback;
  final String? correction;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _cream,
        body: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: mq.padding.bottom + 12),
          child: GenisFit(
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
            child: SizedBox(width: 390, child: _icerik()),
          ),
        ),
      ),
    );
  }

  String get _kesinlik => guven >= 80 ? 'büyük olasılıkla' : (guven >= 60 ? 'muhtemelen' : 'belki');

  static String _kucuk(String s) => s.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

  Widget _icerik() {
    const vurgu = Color(0xFF2F7A2C);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(height: 402, child: Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, top: 60, width: 390, height: 342, child: Image.asset('assets/ana/analiz_kart_saglikli.webp', fit: BoxFit.fill)),
        Positioned(left: 10, top: 54, child: _dokun(onBack, const SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.chevron_left_rounded, size: 34, color: kLeafyNavy))), radius: 22, etiket: 'Geri')),
        Positioned(left: 60, right: 60, top: 64, child: Text('Bitki Tanıma', textAlign: TextAlign.center, style: _ts(21, FontWeight.w800, kLeafyNavy))),
        Positioned(left: 31, top: 210, width: 102, height: 118, child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: ColoredBox(color: const Color(0x33FFFFFF), child: file != null
              ? Image.file(file!, fit: BoxFit.cover)
              : (asset != null ? Image.asset(asset!, fit: BoxFit.cover) : const SizedBox())),
        )),
        Positioned(left: 150, top: 210, width: 139, height: 28, child: Center(child: Text('%$guven Eşleşme', maxLines: 1, style: _ts(12.5, FontWeight.w700, vurgu)))),
        Positioned(left: 151, top: 250, width: 225, child: Text(ad, maxLines: 2, overflow: TextOverflow.ellipsis, style: _ts(ad.length > 16 ? 21 : 25, FontWeight.w800, Colors.white, h: 1.1))),
        Positioned(left: 151, top: ad.length > 18 ? 300 : 284, width: 220, child: Text(latin, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(16, FontWeight.w400, Colors.white.withValues(alpha: .95), stil: FontStyle.italic))),
        Positioned(left: 37, top: 342, width: 320, child: Text.rich(
          TextSpan(children: [
            TextSpan(text: 'Bu bitki $_kesinlik '),
            TextSpan(text: '${_kucuk(ad)}.', style: const TextStyle(fontWeight: FontWeight.w800)),
            if (guven < 60) const TextSpan(text: ' Daha net bir fotoğraf dene.'),
          ]),
          maxLines: 2,
          style: _ts(14.5, FontWeight.w500, Colors.white, h: 23 / 14.5),
        )),
      ])),
      const SizedBox(height: 20),
      _kart(const Color(0xFFFFFCF4), [
        Text('Bakım Bilgileri', style: _ts(16.5, FontWeight.w800, kLeafyNavy)),
        const SizedBox(height: 12),
        for (var i = 0; i < bilgiler.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _bilgi(bilgiler[i])),
              const SizedBox(width: 10),
              Expanded(child: i + 1 < bilgiler.length ? _bilgi(bilgiler[i + 1]) : const SizedBox()),
            ]),
          ),
      ]),
      const SizedBox(height: 10),
      if (hakkinda.isNotEmpty) ...[
        _kart(const Color(0xFFE9F3DE), [
          Text('Genel Bilgi', style: _ts(16.5, FontWeight.w800, kLeafyNavy)),
          const SizedBox(height: 8),
          Text(hakkinda, style: _ts(14.5, FontWeight.w400, const Color(0xFF2C3045), h: 21 / 14.5)),
        ]),
        const SizedBox(height: 10),
      ],
      if (olasiliklar.isNotEmpty) ...[
        _kart(const Color(0xFFFFFCF4), [
          Text('Diğer Olasılıklar', style: _ts(16.5, FontWeight.w800, kLeafyNavy)),
          const SizedBox(height: 6),
          for (final o in olasiliklar) _olasilik(o),
        ]),
        const SizedBox(height: 9),
      ],
      const SizedBox(height: 10),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: _dokun(onAdd, Container(
          height: 66,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(33),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1F2A4A), Color(0xFF121A33)]),
            boxShadow: const [BoxShadow(color: Color(0x40141932), blurRadius: 14, offset: Offset(0, 6))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(width: 30, height: 30, decoration: const BoxDecoration(color: Color(0xFFB6E61F), shape: BoxShape.circle), child: const Icon(Icons.add_rounded, color: kLeafyNavy, size: 22)),
            const SizedBox(width: 14),
            Text('Bitkilerime Ekle', style: _ts(17, FontWeight.w700, Colors.white)),
          ]),
        ), radius: 33, etiket: 'Bitkilerime ekle'),
      ),
      const SizedBox(height: 18),
      _geriBildirim(),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: _dokun(onAsk, Container(
          height: 54,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(27), border: Border.all(color: const Color(0xFFB6E61F), width: 2), color: const Color(0xFFFFFDF5)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 28, height: 28, fit: BoxFit.cover)),
            const SizedBox(width: 10),
            Text("Çiko'ya sor", style: _ts(16, FontWeight.w700, kLeafyNavy)),
          ]),
        ), radius: 27, etiket: "Çiko'ya sor"),
      ),
      const SizedBox(height: 20),
    ]);
  }

  Widget _bilgi((String, String) b) {
    final (zemin, ikon) = switch (b.$1) {
      'Işık' => (const Color(0xFFFFF1C9), _gunes),
      'Sulama' => (const Color(0xFFE3F4FB), _damla),
      'Toprak' => (const Color(0xFFF3E7DA), _saksi),
      _ => (const Color(0xFFE6F4C3), _boy),
    };
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(12)), alignment: Alignment.center, child: SvgPicture.string(ikon, width: 22, height: 22)),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(b.$1, style: _ts(12, FontWeight.w600, const Color(0xFF7A7F93))),
        const SizedBox(height: 2),
        Text(b.$2.isEmpty ? '—' : b.$2, style: _ts(13.5, FontWeight.w700, kLeafyNavy, h: 1.3)),
      ])),
    ]);
  }

  Widget _olasilik((String, String, int) o) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(o.$1, style: _ts(14.5, FontWeight.w700, kLeafyNavy)),
            if (o.$2.isNotEmpty) Text(o.$2, style: _ts(12, FontWeight.w400, const Color(0xFF7A7F93), stil: FontStyle.italic)),
          ])),
          const SizedBox(width: 10),
          SizedBox(width: 64, child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(value: (o.$3 / 100).clamp(0.02, 1), minHeight: 6, backgroundColor: const Color(0xFFEEE8D8), color: const Color(0xFF8BC34A)),
          )),
          const SizedBox(width: 10),
          SizedBox(width: 36, child: Text('%${o.$3}', textAlign: TextAlign.right, style: _ts(13.5, FontWeight.w700, kLeafyNavy))),
        ]),
      );

  Widget _geriBildirim() {
    final String soru;
    if (feedback == null) {
      soru = 'Doğru tanıdım mı?';
    } else if (feedback!) {
      soru = 'Teşekkürler, kaydettik 🌱';
    } else {
      soru = correction == null ? 'Teşekkürler, düzeltmeni kaydettik' : 'Düzeltme: $correction';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(children: [
        Expanded(child: Text(soru, style: _ts(14, FontWeight.w600, const Color(0xFF5E6478)))),
        if (feedback == null) ...[
          _secim('👍 Evet', onFeedbackYes),
          const SizedBox(width: 8),
          _secim('👎 Hayır', onFeedbackNo),
        ],
      ]),
    );
  }

  Widget _secim(String s, VoidCallback? onTap) => _dokun(onTap, Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE6DFCC))),
        child: Text(s, style: _ts(13.5, FontWeight.w600, kLeafyNavy)),
      ), radius: 18);

  Widget _kart(Color renk, List<Widget> cocuklar) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 18, 20, 20),
          decoration: BoxDecoration(color: renk, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x0F3F3319), blurRadius: 14, offset: Offset(0, 4))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: cocuklar),
        ),
      );

  static Widget _dokun(VoidCallback? onTap, Widget child, {double radius = 12, String? etiket}) {
    final w = Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(radius), child: child));
    return etiket == null ? w : Semantics(button: true, label: etiket, child: w);
  }
}

const _gunes = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="11" cy="11" r="4" fill="#F5B82E"/><path d="M11 2.5v2.2M11 17.3v2.2M2.5 11h2.2M17.3 11h2.2M5 5l1.6 1.6M15.4 15.4 17 17M17 5l-1.6 1.6M6.6 15.4 5 17" stroke="#F5B82E" stroke-width="1.8" stroke-linecap="round"/></svg>';
const _damla = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M11 3s-5.2 5.6-5.2 9.2a5.2 5.2 0 0 0 10.4 0C16.2 8.6 11 3 11 3Z" fill="#3DB2E0"/></svg>';
const _saksi = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4.5 10h13l-1.6 8.2a1.6 1.6 0 0 1-1.6 1.3H7.7a1.6 1.6 0 0 1-1.6-1.3L4.5 10Z" fill="#B9773D"/><path d="M11 10V5.5" stroke="#4FAE4A" stroke-width="1.8" stroke-linecap="round"/><path d="M11 7c0-2 1.3-3.2 3.6-3.2 0 2-1.3 3.2-3.6 3.2Z" fill="#4FAE4A"/></svg>';
const _boy = '<svg width="22" height="22" viewBox="0 0 22 22" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M7 3.5h8M7 18.5h8M11 3.5v15M9 6l2-2.5L13 6M9 16l2 2.5 2-2.5" stroke="#2F6B2A" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/></svg>';
