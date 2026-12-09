import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../ui/leafy/leafy_yuz.dart' show kLeafyFont;

/// Cihazım ekranındaki bitki kartlarının altındaki eylem düğmeleri:
/// [SulaDugmesi] (birincil, yumuşak adaçayı) ve [EsikDugmesi] (ikincil, krem).
/// İkisi de 42 yüksekliğinde hap biçimindedir; [BitkiEylemleri] onları alt alta dizer.

TextStyle _yazi(double boy, Color renk) =>
    TextStyle(fontFamily: kLeafyFont, fontSize: boy, fontWeight: FontWeight.w700, color: renk, height: 1, letterSpacing: -.1);

const double _boy = 42;

/// İki tonlu sulama kabı çizimi.
class SulamaKabiIkon extends StatelessWidget {
  const SulamaKabiIkon({super.key, this.genislik = 26});
  final double genislik;

  static const _svg = '''
<svg viewBox="0 0 30 22" xmlns="http://www.w3.org/2000/svg">
<path d="M3 6.5l7.5 5" stroke="#6f9a45" stroke-width="2.4" stroke-linecap="round" fill="none"/>
<path d="M1.6 4.6l3-1.2.9 2.6-3 1.2z" fill="#8fb862" stroke="#6f9a45" stroke-width="1.1" stroke-linejoin="round"/>
<path d="M14 4.5a5 5 0 0110 0" fill="none" stroke="#6f9a45" stroke-width="2.2" stroke-linecap="round"/>
<path d="M10 7.5h17l-1.6 11.2a2.4 2.4 0 01-2.4 2H14a2.4 2.4 0 01-2.4-2z" fill="#b9d394" stroke="#6f9a45" stroke-width="1.6" stroke-linejoin="round"/>
<path d="M11 12.5h15.3l-.9 6.2a2.4 2.4 0 01-2.4 2H14a2.4 2.4 0 01-2.4-2z" fill="#93bb67"/>
<path d="M14 9.5v3" stroke="#e9f3d8" stroke-width="1.6" stroke-linecap="round"/>
</svg>''';

  @override
  Widget build(BuildContext context) => SvgPicture.string(_svg, width: genislik, height: genislik * 22 / 30);
}

/// Ortak hap iskeleti: zemin, çerçeve, gölge ve dokunma.
class _Hap extends StatelessWidget {
  const _Hap({required this.etiket, required this.onTap, required this.zemin, required this.cerceve, required this.golge, required this.child});
  final String etiket;
  final VoidCallback? onTap;
  final Gradient zemin;
  final Color cerceve, golge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: etiket,
      child: Container(
        height: _boy,
        decoration: BoxDecoration(
          gradient: zemin,
          borderRadius: BorderRadius.circular(_boy / 2),
          border: Border.all(color: cerceve),
          boxShadow: [BoxShadow(color: golge, blurRadius: 10, offset: const Offset(0, 4), spreadRadius: -7)],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(_boy / 2),
            onTap: onTap,
            child: ClipRRect(borderRadius: BorderRadius.circular(_boy / 2), child: child),
          ),
        ),
      ),
    );
  }
}

/// Manuel Sula; sulama sürerken "Sulanıyor" + durdur düğmesi ve akan ilerleme çizgisi.
class SulaDugmesi extends StatefulWidget {
  const SulaDugmesi({super.key, required this.bitki, required this.sulaniyor, required this.bekliyor, required this.onTap});
  final int bitki;
  final bool sulaniyor, bekliyor;
  final VoidCallback onTap;

  @override
  State<SulaDugmesi> createState() => _SulaDugmesiState();
}

class _SulaDugmesiState extends State<SulaDugmesi> with SingleTickerProviderStateMixin {
  late final _akis = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  static const _yesilYazi = Color(0xFF2F4D1F);

  @override
  void initState() {
    super.initState();
    _ayarla();
  }

  @override
  void didUpdateWidget(SulaDugmesi old) {
    super.didUpdateWidget(old);
    _ayarla();
  }

  void _ayarla() {
    if (widget.sulaniyor && !_akis.isAnimating) _akis.repeat();
    if (!widget.sulaniyor && _akis.isAnimating) _akis.stop();
  }

  @override
  void dispose() {
    _akis.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sulaniyor;
    final ic = s
        ? Padding(
            padding: const EdgeInsets.only(left: 12, right: 7),
            child: Row(children: [
              const SulamaKabiIkon(),
              const SizedBox(width: 6),
              Text('Sulanıyor', style: _yazi(13, _yesilYazi)),
              const Spacer(),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(color: const Color(0xFFFFFDF7), shape: BoxShape.circle, border: Border.all(color: const Color(0xFFCBD9AC))),
                alignment: Alignment.center,
                child: Container(width: 10, height: 10, decoration: BoxDecoration(color: const Color(0xFFA3402F), borderRadius: BorderRadius.circular(2.5))),
              ),
            ]),
          )
        : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const SulamaKabiIkon(),
            const SizedBox(width: 8),
            Text('Manuel Sula', style: _yazi(13, _yesilYazi)),
          ]);

    return Opacity(
      opacity: widget.bekliyor ? .6 : 1,
      child: _Hap(
        etiket: s ? 'Bitki ${widget.bitki} sulamasını durdur' : 'Bitki ${widget.bitki} manuel sula',
        onTap: widget.bekliyor ? null : widget.onTap,
        zemin: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: s ? const [Color(0xFFF6F9EE), Color(0xFFEAF1DC)] : const [Color(0xFFE9F0D6), Color(0xFFDBE6C2)],
        ),
        cerceve: const Color(0xFFCBD9AC),
        golge: const Color(0x664A6B2A),
        child: Stack(children: [
          Positioned.fill(child: ic),
          if (s)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 3,
              child: LayoutBuilder(
                builder: (_, k) => AnimatedBuilder(
                  animation: _akis,
                  builder: (_, __) {
                    final w = k.maxWidth * .4;
                    return Stack(children: [
                      Positioned(
                        left: -w + (k.maxWidth + w) * Curves.easeInOut.transform(_akis.value),
                        width: w,
                        top: 0,
                        bottom: 0,
                        child: DecoratedBox(decoration: BoxDecoration(color: const Color(0xFF7AA64E), borderRadius: BorderRadius.circular(2))),
                      ),
                    ]);
                  },
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Eşik Ayarla; sağda değer kutucuğu (dikey ve sağ boşluk eşit: 8).
class EsikDugmesi extends StatelessWidget {
  const EsikDugmesi({super.key, required this.bitki, required this.deger, required this.onTap});
  final int bitki, deger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Hap(
      etiket: 'Bitki $bitki eşik ayarla, şu an yüzde $deger',
      onTap: onTap,
      zemin: const LinearGradient(colors: [Color(0xFFFFFCF4), Color(0xFFFFFCF4)]),
      cerceve: const Color(0xFFE7DCC4),
      golge: const Color(0x556B4A2A),
      child: Padding(
        padding: const EdgeInsets.only(left: 12, right: 6),
        child: Row(children: [
          // Dar kartta yazı kesilmesin: sığmazsa tamamı görünecek kadar küçülür.
          Expanded(child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('Eşik Ayarla', maxLines: 1, softWrap: false, style: _yazi(13, const Color(0xFF2B2A22))),
          )),
          const SizedBox(width: 4),
          Container(
            height: 26,
            constraints: const BoxConstraints(minWidth: 38),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(color: const Color(0xFFEFE7D2), borderRadius: BorderRadius.circular(13)),
            alignment: Alignment.center,
            child: Text('%$deger', style: _yazi(12, const Color(0xFF3F3C2E)).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ]),
      ),
    );
  }
}

/// Bir bitki kartının altındaki iki düğme, alt alta.
class BitkiEylemleri extends StatelessWidget {
  const BitkiEylemleri({
    super.key,
    required this.bitki,
    required this.sulaniyor,
    required this.bekliyor,
    required this.esik,
    required this.onSula,
    required this.onEsik,
  });
  final int bitki, esik;
  final bool sulaniyor, bekliyor;
  final VoidCallback onSula, onEsik;

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        SulaDugmesi(bitki: bitki, sulaniyor: sulaniyor, bekliyor: bekliyor, onTap: onSula),
        const SizedBox(height: 8),
        EsikDugmesi(bitki: bitki, deger: esik, onTap: onEsik),
      ]);
}

/// Alttan açılan eşik sayfası: %5–%95, 5'er adım; Kaydet ile [onKaydet] çağrılır.
/// [onerilen]: sensöre bağlı bitkinin türü için kaynaklı eşik (bkz. PlantDatabase.sulamaEsikleri);
/// verilirse tek dokunuşla uygulanabilen bir öneri satırı gösterilir. [bitkiAdi] o satırda yazar.
Future<void> esikSayfasiAc(BuildContext context,
    {required int bitki, required int deger, required ValueChanged<int> onKaydet, int? onerilen, String? bitkiAdi}) {
  var v = deger.toDouble();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFFFFFAF0),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (c) => StatefulBuilder(
      builder: (c, yenile) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: const Color(0xFFD9D0BD), borderRadius: BorderRadius.circular(3)))),
            const SizedBox(height: 14),
            Text('Bitki $bitki · sulama eşiği', style: _yazi(18, const Color(0xFF031440)).copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Toprak nemi bu değerin altına inince kart otomatik sular.',
                style: _yazi(13, const Color(0xFF6B7183)).copyWith(fontWeight: FontWeight.w500, height: 1.35)),
            if (onerilen != null) ...[
              const SizedBox(height: 14),
              _OneriSatiri(
                bitkiAdi: bitkiAdi,
                onerilen: onerilen,
                uygulandi: v.round() == onerilen && deger == onerilen,
                onUygula: () {
                  Navigator.pop(c);
                  onKaydet(onerilen);
                },
              ),
            ],
            const SizedBox(height: 14),
            Row(children: [
              Text('Eşik', style: _yazi(14, const Color(0xFF031440))),
              const Spacer(),
              Text('%${v.round()}', style: _yazi(14, const Color(0xFF031440))),
            ]),
            Slider(
              value: v,
              min: 5,
              max: 95,
              divisions: 18,
              activeColor: const Color(0xFF7FB21C),
              label: '%${v.round()}',
              onChanged: (x) => yenile(() => v = x),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF9FD12A),
                  foregroundColor: const Color(0xFF031440),
                  shape: const StadiumBorder(),
                  textStyle: _yazi(15, const Color(0xFF031440)).copyWith(fontWeight: FontWeight.w800),
                ),
                onPressed: () {
                  Navigator.pop(c);
                  onKaydet(v.round());
                },
                child: const Text('Kaydet'),
              ),
            ),
          ]),
        ),
      ),
    ),
  );
}

/// Eşik sayfasındaki "türe göre önerilen eşik" satırı.
class _OneriSatiri extends StatelessWidget {
  const _OneriSatiri({required this.onerilen, required this.uygulandi, required this.onUygula, this.bitkiAdi});
  final int onerilen;
  final bool uygulandi;
  final VoidCallback onUygula;
  final String? bitkiAdi;

  @override
  Widget build(BuildContext context) {
    final ad = (bitkiAdi ?? '').trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F7E4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCEBC0)),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ad.isEmpty ? 'Bu tür için önerilen: %$onerilen' : '$ad için önerilen: %$onerilen',
                style: _yazi(14, const Color(0xFF2F4A0E)).copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('Üniversite yayımları + FAO-56 · kaynaklı',
                style: _yazi(11.5, const Color(0xFF6B7A55)).copyWith(fontWeight: FontWeight.w500)),
          ]),
        ),
        const SizedBox(width: 8),
        uygulandi
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('Uygulandı', style: _yazi(13, const Color(0xFF5E8A12))),
              )
            : SizedBox(
                height: 36,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF3F6A0C),
                    side: const BorderSide(color: Color(0xFFCFE3A8)),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    textStyle: _yazi(13, const Color(0xFF3F6A0C)).copyWith(fontWeight: FontWeight.w800),
                  ),
                  onPressed: onUygula,
                  child: const Text('Uygula'),
                ),
              ),
      ]),
    );
  }
}
