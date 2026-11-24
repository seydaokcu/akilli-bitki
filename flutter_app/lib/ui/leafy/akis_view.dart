// Tasarım5 · analiz akışı ekranları (web prototipi akis.html): İnceleniyor (1A), Kırpma (2), Düşük güven (3A),
// Sunucuya ulaşılamadı (4A düzeni, kopuk fiş görseli), Kamera izni (5A) ve Tedavi takibi (6A).
// Hepsi Analiz Sonucu ekranının dilinde: krem zemin, Leafy, lacivert ana düğme, limon çerçeveli ikincil düğme.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_kit.dart';
import 'leafy_yuz.dart' show kLeafyNavy;

/// Fotoğrafın üstünde aşağı yukarı gezen limon tarama çizgisi.
class _TaramaCizgisi extends StatefulWidget {
  const _TaramaCizgisi();
  @override
  State<_TaramaCizgisi> createState() => _TaramaCizgisiState();
}

class _TaramaCizgisiState extends State<_TaramaCizgisi> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(children: [
          Positioned(
            left: 24,
            right: 24,
            top: k.maxHeight * (.1 + .78 * Curves.easeInOut.transform(_c.value)),
            child: Container(height: 3, decoration: const BoxDecoration(color: kLime, boxShadow: [BoxShadow(color: Color(0xA6B6E61F), blurRadius: 16, spreadRadius: 4)])),
          ),
        ]),
      ));
}

/// 1A · İnceleniyor: fotoğraf kartında tarama çizgisi, Leafy kenardan bakar, altında yüzde ve adımlar.
class IncelemeView extends StatelessWidget {
  const IncelemeView({super.key, required this.progress, required this.steps, this.title = 'İnceleniyor', this.soz = 'Lekelere bakıyorum,', this.sozDevam = ' biraz sabır…', this.file, this.asset, this.onCancel});

  final double progress;

  /// (durum, ad): durum 'done' | 'now' | 'todo'.
  final List<(String, String)> steps;
  final String title, soz, sozDevam;
  final File? file;
  final String? asset;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final yuzde = (progress * 100).round().clamp(0, 100);
    return LTuval(cocuk: (h) => Stack(clipBehavior: Clip.none, children: [
          Positioned(left: 0, right: 0, top: 54, child: lBaslik(title, null)),
          Positioned(left: 30, top: 168, width: 330, height: 300, child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(color: Color(0x33283214), blurRadius: 28, offset: Offset(0, 12))]),
            child: ClipRRect(borderRadius: BorderRadius.circular(30), child: Stack(fit: StackFit.expand, children: [
              lFoto(file, asset),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.6, 1], colors: [Color(0x00000000), Color(0x59000000)]))),
              const Padding(padding: EdgeInsets.all(18), child: LKoseler()),
              const _TaramaCizgisi(),
              Positioned(left: 64, bottom: 14, child: Text('%$yuzde', style: lTs(34, FontWeight.w800, Colors.white))),
            ])),
          )),
          Positioned(right: 8, top: 92, width: 118, child: Image.asset('assets/ana/tarama_leafy.webp')),
          Positioned(left: 26, top: 112, child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 210),
            child: lBalon(TextSpan(children: [TextSpan(text: soz, style: const TextStyle(fontWeight: FontWeight.w800)), TextSpan(text: sozDevam)]), kose: const BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18), bottomLeft: Radius.circular(18), bottomRight: Radius.circular(4))),
          )),
          Positioned(left: 30, right: 30, top: 486, child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress.clamp(0, 1)),
              duration: const Duration(milliseconds: 300),
              builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: 10, backgroundColor: const Color(0xFFEDE6D3), color: kLime),
            ),
          )),
          Positioned(left: 34, right: 34, top: 520, child: Column(children: [
            for (final s in steps) Padding(padding: const EdgeInsets.only(bottom: 12), child: _adim(s.$1, s.$2)),
          ])),
          if (onCancel != null) Positioned(left: 0, right: 0, bottom: 26, child: Center(child: lDuz('Vazgeç', onCancel))),
        ]));
  }

  Widget _adim(String durum, String ad) {
    final Widget isaret = switch (durum) {
      'done' => Container(width: 26, height: 26, decoration: const BoxDecoration(color: Color(0xFF1F7A3A), shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: Colors.white, size: 18)),
      'now' => const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.8, color: Color(0xFF8DBE16))),
      _ => Container(width: 26, height: 26, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFDDD7C6), width: 2.5))),
    };
    final renk = durum == 'todo' ? const Color(0xFFB4B7C4) : kLeafyNavy;
    return Row(children: [
      isaret,
      const SizedBox(width: 12),
      Expanded(child: Text(ad, style: lTs(14.5, durum == 'now' ? FontWeight.w800 : FontWeight.w600, renk))),
    ]);
  }
}

/// Kırpma alanının tasarım ölçüsü (CropPage seçimi bu koordinatlarda tutar).
const double kKirpW = 390, kKirpH = 600;

/// 2 · Kırpma: Tarama ekranının karanlığında fotoğraf, limon köşeli seçim çerçevesi, Leafy ne yapacağını söyler.
class KirpmaView extends StatelessWidget {
  const KirpmaView({super.key, required this.selection, this.file, this.asset, this.onBack, this.onUseAll, this.onAnalyze, this.onPanStart, this.onPanUpdate});
  final Rect selection;
  final File? file;
  final String? asset;
  final VoidCallback? onBack, onUseAll, onAnalyze;
  final GestureDragStartCallback? onPanStart;
  final GestureDragUpdateCallback? onPanUpdate;

  @override
  Widget build(BuildContext context) {
    final s = selection;
    const dim = Color(0x9E050A08);
    const cizgi = Color(0x73FFFFFF);
    return LTuval(zemin: kKoyuZemin, koyu: true, cocuk: (h) => Stack(clipBehavior: Clip.none, children: [
          Positioned(left: 0, top: 110, width: kKirpW, height: kKirpH, child: GestureDetector(
            onPanStart: onPanStart,
            onPanUpdate: onPanUpdate,
            child: Stack(clipBehavior: Clip.hardEdge, children: [
              Positioned.fill(child: lFoto(file, asset, fit: BoxFit.contain)),
              Positioned(left: 0, top: 0, width: kKirpW, height: s.top, child: const ColoredBox(color: dim)),
              Positioned(left: 0, top: s.bottom, width: kKirpW, height: math.max(0, kKirpH - s.bottom), child: const ColoredBox(color: dim)),
              Positioned(left: 0, top: s.top, width: s.left, height: s.height, child: const ColoredBox(color: dim)),
              Positioned(left: s.right, top: s.top, width: math.max(0, kKirpW - s.right), height: s.height, child: const ColoredBox(color: dim)),
              Positioned.fromRect(rect: s, child: IgnorePointer(child: Stack(children: [
                for (final f in [1 / 3, 2 / 3]) ...[
                  Positioned(left: s.width * f, top: 0, bottom: 0, child: Container(width: 1, color: cizgi)),
                  Positioned(top: s.height * f, left: 0, right: 0, child: Container(height: 1, color: cizgi)),
                ],
                Positioned.fill(child: LKoseler(renk: kLime, boy: math.min(30, math.min(s.width, s.height) / 2.4))),
              ]))),
            ]),
          )),
          Positioned(left: 0, right: 0, top: 54, child: lBaslik('Lekeli Bölgeyi Seç', onBack, renk: Colors.white)),
          Positioned(left: 6, top: 100, width: 104, child: IgnorePointer(child: Image.asset('assets/ana/tarama_leafy.webp'))),
          Positioned(left: 114, right: 20, top: 108, child: IgnorePointer(child: lBalon(
            const TextSpan(children: [TextSpan(text: 'Lekeli kısmın', style: TextStyle(fontWeight: FontWeight.w800)), TextSpan(text: ' etrafını parmağınla çiz, daha doğru bakarım!')]),
            kose: const BorderRadius.only(topLeft: Radius.circular(18), topRight: Radius.circular(18), bottomRight: Radius.circular(18), bottomLeft: Radius.circular(4)),
          ))),
          Positioned(left: 15, right: 15, bottom: 26, child: Row(children: [
            Expanded(flex: 10, child: lCam('Tamamı', onUseAll)),
            const SizedBox(width: 10),
            Expanded(flex: 14, child: lLime('Analiz et', onAnalyze)),
          ])),
        ]));
  }
}

/// Kartın sağ altında sallanan soru işareti.
class _SallananSoru extends StatefulWidget {
  const _SallananSoru();
  @override
  State<_SallananSoru> createState() => _SallananSoruState();
}

class _SallananSoruState extends State<_SallananSoru> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, c) => Transform.rotate(angle: (-8 + 16 * Curves.easeInOut.transform(_c.value)) * math.pi / 180, child: c),
        child: Center(child: Container(
          width: 74,
          height: 74,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .22)),
          alignment: Alignment.center,
          child: Text('?', style: lTs(44, FontWeight.w800, Colors.white)),
        )),
      );
}

/// 3A · Düşük güven: turuncu kartta "Emin olamadım", olası sonuçlar (birini seçebilirsin), çekim ipuçları.
class EminDegilView extends StatelessWidget {
  const EminDegilView({super.key, required this.confidence, required this.secenekler, this.file, this.asset, this.onBack, this.onRetake, this.onShowAnyway, this.onPick, this.onAsk, this.ilkIpucu = 'Lekeye yaklaş'});

  final int confidence;

  /// İlk çekim ipucu: hastalıkta "Lekeye yaklaş", bitki tanımada "Bitkinin tamamını çek".
  final String ilkIpucu;

  /// (ad, alt bilgi, yüzde), en olasıdan başlayarak.
  final List<(String, String, int)> secenekler;
  final File? file;
  final String? asset;
  final VoidCallback? onBack, onRetake, onShowAnyway, onAsk;
  final ValueChanged<int>? onPick;

  @override
  Widget build(BuildContext context) {
    final maks = secenekler.isEmpty ? 1 : secenekler.map((e) => e.$3).reduce(math.max).clamp(1, 100);
    return LKaydir(cocuklar: [
      lAnalizKart(
        baslik: 'Analiz Sonucu',
        chip: 'Düşük Olasılık %$confidence',
        ad: 'Emin olamadım',
        alt: secenekler.length > 1 ? '${secenekler.length} olasılık var' : 'Fotoğraf yetmedi',
        cumle: const TextSpan(children: [TextSpan(text: 'Bu fotoğrafta '), TextSpan(text: 'kesin karar veremedim.', style: TextStyle(fontWeight: FontWeight.w800)), TextSpan(text: ' Sana en yakın olanı seç.')]),
        file: file,
        asset: asset,
        onBack: onBack,
        sag: const _SallananSoru(),
      ),
      const SizedBox(height: 20),
      if (secenekler.isNotEmpty) ...[
        lKart(kKartRenk, [
          lKartBaslik('Olası sonuçlar'),
          for (var i = 0; i < secenekler.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: lDokun(onPick == null ? null : () => onPick!(i), Container(
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFEEE6D2), width: 1.5)),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(secenekler[i].$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(14.5, FontWeight.w700, kLeafyNavy)),
                    if (secenekler[i].$2.isNotEmpty) Text(secenekler[i].$2, style: lTs(11.5, FontWeight.w500, kGri)),
                  ])),
                  const SizedBox(width: 10),
                  SizedBox(width: 64, child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(value: secenekler[i].$3 / maks, minHeight: 6, backgroundColor: const Color(0xFFEEE8D8), color: const Color(0xFFE2553A)),
                  )),
                  SizedBox(width: 44, child: Text('%${secenekler[i].$3}', textAlign: TextAlign.right, style: lTs(13.5, FontWeight.w700, kLeafyNavy))),
                ]),
              ), radius: 16, etiket: secenekler[i].$1),
            ),
        ]),
        const SizedBox(height: 10),
      ],
      lKart(kYesilKart, [
        lKartBaslik('Daha net sonuç için'),
        Row(children: [
          Expanded(child: _ipucu(_ipYakin, ilkIpucu)),
          Expanded(child: _ipucu(_ipGunes, 'Gün ışığında çek')),
          Expanded(child: _ipucu(_ipOdak, 'Sabit tut, odakla')),
        ]),
      ]),
      const SizedBox(height: 18),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: lNavy('Yeniden Çek', onRetake, ikon: lKamera(Colors.white))),
      if (onAsk != null) ...[
        const SizedBox(height: 10),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: lCerceve("Çiko'ya sor", onAsk, ikon: ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 28, height: 28, fit: BoxFit.cover)))),
      ],
      if (onShowAnyway != null) ...[
        const SizedBox(height: 6),
        Center(child: lDuz('Yine de en olası sonucu göster', onShowAnyway)),
      ],
      const SizedBox(height: 14),
    ]);
  }

  Widget _ipucu(String svg, String yazi) => Column(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: SvgPicture.string(svg, width: 26, height: 26)),
        const SizedBox(height: 6),
        Text(yazi, textAlign: TextAlign.center, style: lTs(12, FontWeight.w700, kLeafyNavy, h: 1.3)),
      ]);
}

/// Kopmuş kablo: iki fiş hafifçe titrer, aradaki kıvılcım yanıp söner.
class KopukFis extends StatefulWidget {
  const KopukFis({super.key, this.mavi = false});

  /// Sağdaki fiş mavi (sulama cihazı) ya da turuncu (sunucu).
  final bool mavi;
  @override
  State<KopukFis> createState() => _KopukFisState();
}

class _KopukFisState extends State<KopukFis> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final v = Curves.easeInOut.transform(_c.value);
          return Stack(children: [
            Positioned.fill(child: SvgPicture.string(_kablolar)),
            Positioned.fill(child: Transform.translate(offset: Offset(-5 * v, 0), child: SvgPicture.string(_solFis))),
            Positioned.fill(child: Transform.translate(offset: Offset(5 * v, 0), child: SvgPicture.string(widget.mavi ? _sagFis.replaceAll('#E58A5C', '#3DB2E0') : _sagFis))),
            Positioned.fill(child: Opacity(opacity: _c.value > .5 ? 1 : 0, child: SvgPicture.string(_kivilcim))),
          ]);
        },
      );
}

/// 4 · Sunucuya ulaşılamadı: 4A düzeni (kontrol listesi, hata etiketi) ve kopuk fiş görseli.
class BaglantiView extends StatelessWidget {
  const BaglantiView({super.key, required this.server, this.error, this.file, this.asset, this.onBack, this.onRetry, this.onSettings});
  final String server;
  final String? error;
  final File? file;
  final String? asset;
  final VoidCallback? onBack, onRetry, onSettings;

  String get _kisa {
    final e = (error ?? '').split('\n').first.replaceAll('Exception: ', '').trim();
    final s = e.isEmpty ? 'bağlantı kurulamadı' : e;
    return s.length > 46 ? '${s.substring(0, 45)}…' : s;
  }

  @override
  Widget build(BuildContext context) {
    Widget madde(int n, InlineSpan s) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 24, height: 24, decoration: const BoxDecoration(color: Color(0xFFE6F4C3), shape: BoxShape.circle), alignment: Alignment.center, child: Text('$n', style: lTs(12, FontWeight.w800, const Color(0xFF2F6B2A)))),
            const SizedBox(width: 12),
            Expanded(child: Padding(padding: const EdgeInsets.only(top: 2), child: Text.rich(s, style: lTs(14, FontWeight.w600, kLeafyNavy, h: 1.4)))),
          ]),
        );
    final kod = lTs(12.5, FontWeight.w600, kLeafyNavy, aile: kMono).copyWith(backgroundColor: const Color(0xFFF1EADA));
    return LTuval(cocuk: (h) => Stack(clipBehavior: Clip.none, children: [
          Positioned(left: 0, right: 0, top: 54, child: lBaslik('', onBack)),
          const Positioned(left: 0, right: 0, top: 112, height: 170, child: KopukFis()),
          Positioned(left: 24, right: 24, top: 290, child: Column(children: [
            Text('Sunucuya ulaşamadım', textAlign: TextAlign.center, style: lTs(23, FontWeight.w800, kLeafyNavy)),
            const SizedBox(height: 6),
            Text('Yapay zekâ bilgisayarında çalışıyor, ona bağlanamadım.', textAlign: TextAlign.center, style: lTs(13.5, FontWeight.w600, kGri, h: 1.45)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: const Color(0xFFFDE8E1), borderRadius: BorderRadius.circular(10)),
              child: Text('$server · $_kisa', maxLines: 2, textAlign: TextAlign.center, style: lTs(12, FontWeight.w600, const Color(0xFFC24A26), aile: kMono)),
            ),
          ])),
          Positioned(left: 0, right: 0, top: 432, child: lKart(kKartRenk, [
            madde(1, const TextSpan(text: 'Bilgisayarda sunucu açık mı?')),
            madde(2, TextSpan(children: [const TextSpan(text: 'USB ile bağlıysan '), TextSpan(text: ' adb reverse ', style: kod), const TextSpan(text: ' çalıştı mı?')])),
            madde(3, const TextSpan(text: "Wi-Fi'daysan telefon ile bilgisayar aynı ağda mı?")),
            if (file != null || asset != null)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
                decoration: BoxDecoration(color: const Color(0xFFF4FADF), borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 36, height: 36, child: lFoto(file, asset))),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Fotoğrafın duruyor; bağlanınca aynı fotoğrafa bakarım.', style: lTs(12.5, FontWeight.w600, const Color(0xFF3D5A1E), h: 1.35))),
                ]),
              ),
          ])),
          Positioned(left: 15, right: 15, bottom: 22, child: Column(mainAxisSize: MainAxisSize.min, children: [
            lNavy('Tekrar dene', onRetry, sagOk: true),
            if (onSettings != null) lDuz('Sunucu adresini değiştir', onSettings),
          ])),
        ]));
  }
}

/// Kamera lensi; içinde yaprak belirip kaybolur.
class _Lens extends StatefulWidget {
  const _Lens();
  @override
  State<_Lens> createState() => _LensState();
}

class _LensState extends State<_Lens> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        width: 220,
        height: 220,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [Color(0xFF1B2A44), Color(0xFF1B2A44), Color(0xFF2E4A6E), Color(0xFF2E4A6E), Color(0xFF0F1A2C), Color(0xFF0F1A2C), Color(0xFF3A4C66), Color(0xFF3A4C66), Color(0xFF1E2735)], stops: [0, .26, .27, .34, .35, .52, .53, .58, .59]),
          boxShadow: [BoxShadow(color: Color(0xFF26303F), spreadRadius: 10), BoxShadow(color: Color(0xFF3A4555), spreadRadius: 22), BoxShadow(color: Color(0x80000000), blurRadius: 50, offset: Offset(0, 20), spreadRadius: 22)],
        ),
        child: Stack(alignment: Alignment.center, children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, c) {
              final t = _c.value;
              final o = t < .3 ? 0.0 : (t < .6 ? (t - .3) / .3 : (t < .9 ? 1.0 : (1 - t) / .1));
              return Opacity(opacity: o * .9, child: Transform.scale(scale: .8 + .2 * math.min(1, o), child: c));
            },
            child: ClipOval(child: Image.asset('assets/ana/pothos.webp', width: 92, height: 92, fit: BoxFit.cover)),
          ),
          Positioned(left: 58, top: 52, child: Transform.rotate(angle: -.5, child: Container(width: 38, height: 22, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .5), borderRadius: BorderRadius.circular(20))))),
        ]),
      );
}

/// 5A · Kamera izni: Tarama ekranının karanlığında büyük lens, Leafy kenarından bakar.
class KameraIzniView extends StatelessWidget {
  const KameraIzniView({super.key, this.onBack, this.onSettings, this.onGallery});
  final VoidCallback? onBack, onSettings, onGallery;

  @override
  Widget build(BuildContext context) => LTuval(zemin: kKoyuZemin, koyu: true, cocuk: (h) => Stack(clipBehavior: Clip.none, children: [
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.4), radius: 1.1, colors: [Color(0xFF2A3B2E), kKoyuZemin], stops: [0, .7])))),
        Positioned(left: 0, right: 0, top: 54, child: lBaslik('', onBack, renk: Colors.white)),
        const Positioned(left: 85, top: 196, child: _Lens()),
        Positioned(left: 236, top: 118, width: 128, child: Transform.flip(flipX: true, child: Image.asset('assets/ana/tarama_leafy.webp'))),
        Positioned(left: 24, right: 24, top: 478, child: Column(children: [
          Text('Yaprağını görmem için kameraya ihtiyacım var', textAlign: TextAlign.center, style: lTs(23, FontWeight.w800, Colors.white, h: 1.25)),
          const SizedBox(height: 8),
          Text('Kamera izni kapalı. Ayarlar\'dan açabilir ya da galeriden bir fotoğraf seçebilirsin.', textAlign: TextAlign.center, style: lTs(14, FontWeight.w500, const Color(0xFFC9D3C9), h: 1.5)),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.lock_outline_rounded, size: 16, color: Color(0xFFA9B6AA)),
            const SizedBox(width: 6),
            Text('Fotoğrafların telefonunda kalır', style: lTs(12.5, FontWeight.w600, const Color(0xFFA9B6AA))),
          ]),
        ])),
        Positioned(left: 15, right: 15, bottom: 26, child: Column(mainAxisSize: MainAxisSize.min, children: [
          lLime("Ayarlar'dan izin ver", onSettings, ikon: lKamera(kLeafyNavy)),
          const SizedBox(height: 10),
          lCam('Galeriden seç', onGallery, ikon: lGaleri(Colors.white)),
        ])),
      ]));
}

/// Günleri birleştiren kesik çizgili kıvrımlı yol.
class _YolCizgisi extends CustomPainter {
  _YolCizgisi(this.noktalar);
  final List<Offset> noktalar;

  @override
  void paint(Canvas canvas, Size size) {
    if (noktalar.length < 2) return;
    final p = Path()..moveTo(noktalar.first.dx, noktalar.first.dy);
    for (var i = 1; i < noktalar.length; i++) {
      final a = noktalar[i - 1], b = noktalar[i], mx = (a.dx + b.dx) / 2;
      p.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final kalem = Paint()
      ..color = const Color(0xFFD9CFB6)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final m in p.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 2), kalem);
      }
    }
  }

  @override
  bool shouldRepaint(_YolCizgisi old) => old.noktalar != noktalar;
}

/// Bugünü gösteren, atan halka.
class _Atan extends StatefulWidget {
  const _Atan({required this.child});
  final Widget child;
  @override
  State<_Atan> createState() => _AtanState();
}

class _AtanState extends State<_Atan> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, c) => Container(
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: kLime.withValues(alpha: .7 * (1 - _c.value)), spreadRadius: 12 * _c.value)]),
          child: c,
        ),
        child: widget.child,
      );
}

/// Önce / şimdi karşılaştırması: ayracı parmağınla kaydır.
class _Kiyas extends StatefulWidget {
  const _Kiyas({required this.once, required this.sonra, required this.onceEtiket, required this.sonraEtiket});
  final Widget once, sonra;
  final String onceEtiket, sonraEtiket;
  @override
  State<_Kiyas> createState() => _KiyasState();
}

class _KiyasState extends State<_Kiyas> {
  double _x = .5;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        final w = k.maxWidth;
        void kay(double dx) => setState(() => _x = (dx / w).clamp(.05, .95));
        Widget etiket(String s) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), borderRadius: BorderRadius.circular(9)), child: Text(s, style: lTs(11.5, FontWeight.w800, kLeafyNavy)));
        return GestureDetector(
          onHorizontalDragUpdate: (d) => kay(d.localPosition.dx),
          onTapDown: (d) => kay(d.localPosition.dx),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(height: 210, child: Stack(fit: StackFit.expand, children: [
              widget.once,
              ClipRect(clipper: _SagKirp(_x), child: widget.sonra),
              Positioned(left: w * _x - 1.5, top: 0, bottom: 0, child: Container(width: 3, color: Colors.white)),
              Positioned(left: w * _x - 18, top: 87, child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 8)]),
                child: const Icon(Icons.compare_arrows_rounded, size: 20, color: kLeafyNavy),
              )),
              Positioned(left: 10, top: 10, child: etiket(widget.onceEtiket)),
              Positioned(right: 10, top: 10, child: etiket(widget.sonraEtiket)),
            ])),
          ),
        );
      });
}

class _SagKirp extends CustomClipper<Rect> {
  _SagKirp(this.x);
  final double x;
  @override
  Rect getClip(Size s) => Rect.fromLTRB(s.width * x, 0, s.width, s.height);
  @override
  bool shouldReclip(_SagKirp old) => old.x != x;
}

/// Tedavi fotoğrafı: etiket ("Başlangıç · 8 Eki"), hastalık olasılığı (0-100) ve görsel.
class TedaviFoto {
  const TedaviFoto({required this.etiket, required this.skor, this.file, this.asset});
  final String etiket;
  final double skor;
  final File? file;
  final String? asset;
}

/// 6A · Tedavi takibi: turuncu kart, günlerin kıvrılan yolu (bugün atar), önce/şimdi karşılaştırması.
class TedaviView extends StatelessWidget {
  const TedaviView({
    super.key,
    required this.plant,
    required this.disease,
    required this.day,
    required this.days,
    required this.checkedDays,
    required this.before,
    required this.verdict,
    required this.verdictText,
    required this.care,
    required this.active,
    this.after,
    this.endedLabel,
    this.onBack,
    this.onMenu,
    this.onCheck,
    this.onAsk,
    this.onFinish,
  });

  final String plant, disease, verdictText, care;
  final int day, days;

  /// 0 başladı, 1 iyileşti, 2 iyileşiyor, 3 değişmedi, 4 kötüleşti
  final int verdict;
  final Set<int> checkedDays;
  final TedaviFoto before;
  final TedaviFoto? after;
  final bool active;
  final String? endedLabel;
  final VoidCallback? onBack, onMenu, onCheck, onAsk, onFinish;

  @override
  Widget build(BuildContext context) {
    final iyi = verdict == 1 || verdict == 2;
    final son = after ?? before;
    return LKaydir(cocuklar: [
      lAnalizKart(
        baslik: 'Tedavi Takibi',
        chip: active ? 'Gün $day / $days' : (endedLabel ?? 'Tedavi bitti'),
        ad: disease,
        alt: plant,
        cumle: TextSpan(text: verdictText),
        file: son.file,
        asset: son.asset,
        onBack: onBack,
        onMenu: onMenu,
        yesil: verdict == 1,
        sag: verdict == 1 ? null : Image.asset('assets/ana/analiz_mantar.webp', fit: BoxFit.contain),
      ),
      const SizedBox(height: 20),
      lKart(kKartRenk, [lKartBaslik('$days günlük yol'), _yol()]),
      if (after != null) ...[
        const SizedBox(height: 10),
        lKart(kYesilKart, [
          lKartBaslik('Önce / şimdi'),
          _Kiyas(once: lFoto(before.file, before.asset), sonra: lFoto(after!.file, after!.asset), onceEtiket: before.etiket, sonraEtiket: after!.etiket),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Text('Hastalık olasılığı', style: lTs(13, FontWeight.w700, kGri))),
            Text('%${before.skor.round()} → %${after!.skor.round()}', style: lTs(15, FontWeight.w800, iyi ? const Color(0xFF1F7A3A) : const Color(0xFFC24A26))),
          ]),
        ]),
      ],
      if (care.trim().isNotEmpty) ...[
        const SizedBox(height: 10),
        lKart(kKartRenk, [lKartBaslik('Tedavi'), Text(care, style: lTs(14.5, FontWeight.w400, const Color(0xFF2C3045), h: 21 / 14.5))]),
      ],
      const SizedBox(height: 18),
      if (active && onCheck != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: lNavy(checkedDays.contains(day) ? 'Yeni fotoğraf çek' : 'Bugünün fotoğrafını çek', onCheck, ikon: lKamera(Colors.white))),
      if (onAsk != null) ...[
        const SizedBox(height: 10),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: lCerceve("Çiko'ya sor", onAsk, ikon: ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 28, height: 28, fit: BoxFit.cover)))),
      ],
      if (active && onFinish != null) Center(child: lDuz('Tedaviyi bitir', onFinish)),
      const SizedBox(height: 14),
    ]);
  }

  Widget _yol() {
    const w = 310.0, h = 128.0;
    final n = math.max(1, days);
    final noktalar = [for (var i = 0; i < n; i++) Offset(n == 1 ? w / 2 : 20 + (w - 40) * i / (n - 1), 56 + 26 * math.sin(i * 1.1))];
    final kucuk = n > 9;
    return SizedBox(width: w, height: h, child: Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(child: CustomPaint(painter: _YolCizgisi(noktalar))),
      for (var i = 0; i < n; i++) _gun(i + 1, noktalar[i], kucuk),
    ]));
  }

  Widget _gun(int g, Offset p, bool kucuk) {
    final bugun = active && g == day;
    final gecti = g < day || !active;
    final yapildi = checkedDays.contains(g);
    final boy = bugun ? 52.0 : (kucuk ? 26.0 : 36.0);
    Widget yuz;
    String yazi;
    if (bugun) {
      yuz = _Atan(child: lDokun(onCheck, Container(
        width: boy,
        height: boy,
        decoration: BoxDecoration(shape: BoxShape.circle, color: kLeafyNavy, border: yapildi ? Border.all(color: kLime, width: 3) : null),
        alignment: Alignment.center,
        child: yapildi ? const Icon(Icons.check_rounded, color: kLime, size: 26) : lKamera(kLime),
      ), radius: boy / 2, etiket: 'Bugünün fotoğrafı'));
      yazi = 'Bugün';
    } else if (gecti) {
      yuz = ClipOval(child: Image.asset(yapildi ? 'assets/takvim/gulen.webp' : 'assets/takvim/uykulu.webp', width: boy, height: boy, fit: BoxFit.cover));
      yazi = kucuk ? '$g' : '$g. gün';
    } else {
      yuz = Container(width: kucuk ? 20 : 28, height: kucuk ? 20 : 28, decoration: const BoxDecoration(color: Color(0xFFEEE8D8), shape: BoxShape.circle));
      yazi = '$g';
    }
    return Positioned(
      left: p.dx - 30,
      top: p.dy - boy / 2,
      width: 60,
      child: Column(children: [
        yuz,
        const SizedBox(height: 3),
        Text(yazi, style: lTs(11, FontWeight.w800, bugun ? kLeafyNavy : kGri)),
      ]),
    );
  }
}

const _ipYakin = '<svg width="26" height="26" viewBox="0 0 26 26" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4 9V4h5M22 9V4h-5M4 17v5h5M22 17v5h-5" stroke="#2F6B2A" stroke-width="2.4" stroke-linecap="round"/><circle cx="13" cy="13" r="3" fill="#C2561A"/></svg>';
const _ipGunes = '<svg width="26" height="26" viewBox="0 0 26 26" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="13" cy="13" r="5.5" fill="#F5B82E"/><path d="M13 2.5v3M13 20.5v3M2.5 13h3M20.5 13h3M5.6 5.6l2 2M18.4 18.4l2 2M20.4 5.6l-2 2M7.6 18.4l-2 2" stroke="#F5B82E" stroke-width="2.2" stroke-linecap="round"/></svg>';
const _ipOdak = '<svg width="26" height="26" viewBox="0 0 26 26" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="13" cy="13" r="8.5" stroke="#1E2747" stroke-width="2.4"/><circle cx="13" cy="13" r="3" fill="#1E2747"/></svg>';
const _kablolar = '<svg width="390" height="170" viewBox="0 0 390 170" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M-10 112C60 112 80 92 120 92" stroke="#1E2747" stroke-width="7" stroke-linecap="round"/><path d="M400 112C330 112 310 92 270 92" stroke="#1E2747" stroke-width="7" stroke-linecap="round"/></svg>';
const _solFis = '<svg width="390" height="170" viewBox="0 0 390 170" fill="none" xmlns="http://www.w3.org/2000/svg"><rect x="116" y="76" width="46" height="32" rx="9" fill="#B6E61F"/><rect x="160" y="82" width="16" height="5" rx="2" fill="#7A7F93"/><rect x="160" y="97" width="16" height="5" rx="2" fill="#7A7F93"/></svg>';
const _sagFis = '<svg width="390" height="170" viewBox="0 0 390 170" fill="none" xmlns="http://www.w3.org/2000/svg"><rect x="228" y="74" width="46" height="36" rx="10" fill="#E58A5C"/><rect x="226" y="83" width="6" height="6" rx="2" fill="#1E2747"/><rect x="226" y="96" width="6" height="6" rx="2" fill="#1E2747"/></svg>';
const _kivilcim = '<svg width="390" height="170" viewBox="0 0 390 170" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M196 70L202 58M204 92H218M196 114L202 126" stroke="#F5B82E" stroke-width="3" stroke-linecap="round"/></svg>';
