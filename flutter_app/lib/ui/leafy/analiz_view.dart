// Tasarım5 · 04 Analiz Sonucu (Figma 276:558): Leafy'nin üstünden baktığı teşhis kartı (hastalıkta turuncu,
// sağlıklıda yeşil), açıklama, önerilen çözümler, "Bakım Planı Oluştur"; altında teşhis geri bildirimi ve Çiko.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_yuz.dart' show kLeafyFont, kLeafyNavy;
import '../genis_fit.dart';

const _cream = Color(0xFFFBF6EA);
TextStyle _ts(double size, FontWeight w, Color c, {double? h}) => TextStyle(fontFamily: kLeafyFont, fontSize: size, fontWeight: w, color: c, height: h);

class AnalizSonucView extends StatelessWidget {
  const AnalizSonucView({
    super.key,
    required this.baslik,
    required this.tur,
    required this.olasilik,
    required this.aciklama,
    required this.cozumler,
    this.saglikli = false,
    this.mantar = false,
    this.file,
    this.asset,
    this.dugme = 'Bakım Planı Oluştur',
    this.onBack,
    this.onSave,
    this.onAsk,
    this.feedback,
    this.correction,
    this.onFeedbackYes,
    this.onFeedbackNo,
    this.isiHaritasi,
  });

  /// "Yaprak lekesi", "Sağlıklı"
  final String baslik;

  /// "Fungal (Mantar)", "Bakteriyel"…
  final String tur;

  /// Güven yüzdesi (0-100).
  final int olasilik;
  final String aciklama;
  final List<String> cozumler;
  final bool saglikli, mantar;
  final File? file;
  final String? asset;
  final String dugme;
  final VoidCallback? onBack, onSave, onAsk, onFeedbackYes, onFeedbackNo;

  /// Teşhis geri bildirimi: null sorulmadı, true doğru, false yanlış.
  final bool? feedback;
  final String? correction;

  /// Grad-CAM++ ısı haritası (JPEG); varsa "Leafy nereye baktı?" kartı çıkar.
  final Uint8List? isiHaritasi;

  String get _duzey => olasilik >= 80 ? 'Yüksek' : (olasilik >= 60 ? 'Orta' : 'Düşük');

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _cream,
        body: LayoutBuilder(builder: (context, c) {
          return SingleChildScrollView(
            padding: EdgeInsets.only(bottom: mq.padding.bottom + 12),
            child: GenisFit(
              fit: BoxFit.fitWidth,
              alignment: Alignment.topCenter,
              child: SizedBox(width: 390, child: _icerik()),
            ),
          );
        }),
      ),
    );
  }

  Widget _icerik() {
    final vurgu = saglikli ? const Color(0xFF2F7A2C) : const Color(0xFFE2553A);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(height: 402, child: Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, top: 60, width: 390, height: 342, child: Image.asset(saglikli ? 'assets/ana/analiz_kart_saglikli.webp' : 'assets/ana/analiz_kart.webp', fit: BoxFit.fill)),
        Positioned(left: 10, top: 54, child: _dokun(onBack, const SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.chevron_left_rounded, size: 34, color: kLeafyNavy))), radius: 22, etiket: 'Geri')),
        Positioned(left: 60, right: 60, top: 64, child: Text('Analiz Sonucu', textAlign: TextAlign.center, style: _ts(21, FontWeight.w800, kLeafyNavy))),
        // fotoğraf
        Positioned(left: 31, top: 210, width: 102, height: 118, child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: ColoredBox(color: const Color(0x33FFFFFF), child: file != null
              ? Image.file(file!, fit: BoxFit.cover)
              : (asset != null ? Image.asset(asset!, fit: BoxFit.cover) : const SizedBox())),
        )),
        Positioned(left: 150, top: 210, width: 139, height: 28, child: Center(child: Text(
          saglikli ? 'Güven %$olasilik' : '$_duzey Olasılık %$olasilik',
          maxLines: 1,
          style: _ts(12, FontWeight.w600, vurgu),
        ))),
        Positioned(left: 151, top: 252, width: 225, child: Text(baslik, maxLines: 2, overflow: TextOverflow.ellipsis, style: _ts(baslik.length > 16 ? 21 : 25, FontWeight.w800, Colors.white, h: 1.1))),
        Positioned(left: 151, top: 296, width: 130, child: Text(tur, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(17, FontWeight.w400, Colors.white.withValues(alpha: .95)))),
        Positioned(left: 37, top: 342, width: mantar ? 240 : 320, child: Text.rich(
          saglikli
              ? const TextSpan(children: [TextSpan(text: 'Bitkin '), TextSpan(text: 'sağlıklı görünüyor', style: TextStyle(fontWeight: FontWeight.w800)), TextSpan(text: ', böyle devam!')])
              : TextSpan(children: [
                  const TextSpan(text: 'Bu bitkide '),
                  // "Pas Hastalığı" gibi adlarda "hastalığı" iki kez yazılmasın.
                  TextSpan(
                      text: baslik.toLowerCase().endsWith('hastalığı') ? baslik.toLowerCase() : '${baslik.toLowerCase()} hastalığı',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  const TextSpan(text: ' olma olasılığı '),
                  TextSpan(text: olasilik >= 80 ? 'yüksektir.' : (olasilik >= 60 ? 'orta düzeydedir.' : 'düşüktür.'), style: const TextStyle(fontWeight: FontWeight.w800)),
                ]),
          maxLines: 2,
          style: _ts(14.5, FontWeight.w500, Colors.white, h: 23 / 14.5),
        )),
        if (mantar && !saglikli) Positioned(left: 286, top: 316, width: 81, height: 78, child: Image.asset('assets/ana/analiz_mantar.webp', fit: BoxFit.fill)),
      ])),
      const SizedBox(height: 20),
      if (isiHaritasi != null) ...[
        _IsiHaritasi(harita: isiHaritasi!, file: file, asset: asset, saglikli: saglikli),
        const SizedBox(height: 10),
      ],
      _kart(const Color(0xFFFFFCF4), [
        Text('Açıklama', style: _ts(16.5, FontWeight.w800, kLeafyNavy)),
        const SizedBox(height: 8),
        Text(aciklama, style: _ts(14.5, FontWeight.w400, const Color(0xFF2C3045), h: 21 / 14.5)),
      ]),
      const SizedBox(height: 10),
      if (cozumler.isNotEmpty)
        _kart(const Color(0xFFE9F3DE), [
          Text('Önerilen Çözümler', style: _ts(16.5, FontWeight.w800, kLeafyNavy)),
          const SizedBox(height: 12),
          for (final c in cozumler)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SvgPicture.string(_tik, width: 26, height: 26),
                const SizedBox(width: 16),
                Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(c, style: _ts(14.5, FontWeight.w500, const Color(0xFF1A1F33), h: 1.35)))),
              ]),
            ),
        ]),
      const SizedBox(height: 19),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: _dokun(onSave, Container(
          height: 66,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(33),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1F2A4A), Color(0xFF121A33)]),
            boxShadow: const [BoxShadow(color: Color(0x40141932), blurRadius: 14, offset: Offset(0, 6))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(dugme, style: _ts(17, FontWeight.w700, Colors.white)),
            const SizedBox(width: 18),
            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 26),
          ]),
        ), radius: 33, etiket: dugme),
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

  Widget _geriBildirim() {
    final String soru;
    if (feedback == null) {
      soru = 'Teşhis doğru mu?';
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

const _tik = '<svg width="26" height="26" viewBox="0 0 26 26" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="13" cy="13" r="13" fill="#1F7A3A"/><path d="M7.5 13.4L11.2 17L18.5 9.6" stroke="white" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/></svg>';

/// "Leafy nereye baktı?": Grad-CAM++ ısı haritası ile fotoğraf arasında geçiş.
class _IsiHaritasi extends StatefulWidget {
  const _IsiHaritasi({required this.harita, required this.saglikli, this.file, this.asset});
  final Uint8List harita;
  final File? file;
  final String? asset;
  final bool saglikli;

  @override
  State<_IsiHaritasi> createState() => _IsiHaritasiState();
}

class _IsiHaritasiState extends State<_IsiHaritasi> {
  bool _harita = true;

  Widget _secim(String yazi, bool deger) => Expanded(child: AnalizSonucView._dokun(() => setState(() => _harita = deger), AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: _harita == deger ? const Color(0xFF1E2747) : Colors.transparent, borderRadius: BorderRadius.circular(13)),
        child: Text(yazi, style: _ts(13.5, FontWeight.w700, _harita == deger ? Colors.white : const Color(0xFF7A7F93))),
      ), radius: 13, etiket: yazi));

  @override
  Widget build(BuildContext context) {
    final foto = widget.file != null
        ? Image.file(widget.file!, fit: BoxFit.cover)
        : (widget.asset != null ? Image.asset(widget.asset!, fit: BoxFit.cover) : const SizedBox());
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(color: const Color(0xFFFFFCF4), borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x0F3F3319), blurRadius: 14, offset: Offset(0, 4))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 30, height: 30, fit: BoxFit.cover)),
            const SizedBox(width: 10),
            Expanded(child: Text('Leafy nereye baktı?', style: _ts(16.5, FontWeight.w800, kLeafyNavy))),
          ]),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: SizedBox.expand(key: ValueKey(_harita), child: _harita ? Image.memory(widget.harita, fit: BoxFit.cover, gaplessPlayback: true) : foto),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: const Color(0xFFF1EADA), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [_secim('Isı haritası', true), _secim('Fotoğraf', false)]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Text('az', style: _ts(11.5, FontWeight.w700, const Color(0xFF7A7F93))),
            const SizedBox(width: 8),
            Expanded(child: Container(height: 8, decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), gradient: const LinearGradient(colors: [Color(0x00F5DC1E), Color(0xFFF5C81E), Color(0xFFF5281E)])))),
            const SizedBox(width: 8),
            Text('çok etkili', style: _ts(11.5, FontWeight.w700, const Color(0xFF7A7F93))),
          ]),
          const SizedBox(height: 10),
          Text(
            widget.saglikli
                ? 'Model "sağlıklı" derken en çok bu bölgelere baktı.'
                : 'Kırmızı bölgeler kararı en çok etkileyen yerler. Lekelerin üstündeyse model doğru yere bakıyor; arka plandaysa daha yakından çekmeyi dene.',
            style: _ts(13, FontWeight.w500, const Color(0xFF2C3045), h: 1.45),
          ),
        ]),
      ),
    );
  }
}
