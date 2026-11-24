// Cihaz akışının son üç ekranı (Figma yerine HTML taslakta seçildi):
// 3B · Bağlandı: canlı kontrol listesi. 4A · Pompa: büyük yuvarlak düğme.
// 5B · Cihazım: kart çizimi ve üç sayı. Hepsi 390 birimlik tuvalde çizilir.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_kit.dart';
import 'leafy_yuz.dart' show kLeafyNavy;

const _yazi2 = Color(0xFF4A4F66);
const _yesil = Color(0xFF4FAE4A);
const _su = Color(0xFF3E8FD8);
const _kirmizi = Color(0xFFD9443A);

Widget _ust(BuildContext context, String baslik, VoidCallback? onBack) => Column(children: [
      SizedBox(height: MediaQuery.of(context).padding.top + 8),
      SizedBox(
        height: 44,
        child: Stack(children: [
          Center(child: Text(baslik, style: lTs(19, FontWeight.w800, kLeafyNavy))),
          if (onBack != null)
            Positioned(left: 10, top: 0, child: lDokun(onBack, const SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.chevron_left_rounded, size: 34, color: kLeafyNavy))), radius: 22, etiket: 'Geri')),
        ]),
      ),
    ]);

Widget _altBosluk(BuildContext context) => SizedBox(height: MediaQuery.of(context).padding.bottom + 10);

/// Kartın kimlik satırı: çip simgesi, ad, kimlik ve bağlantı rozeti.
Widget cihazKarti(String ad, String kimlik, {required bool bagli, bool bekliyor = false}) {
  final (zemin, renk, yazi) = bekliyor
      ? (const Color(0xFFFFEBDD), const Color(0xFFA04E14), 'Bekleniyor')
      : bagli
          ? (const Color(0xFFE9F6D6), const Color(0xFF2F7A2B), 'Bağlı')
          : (const Color(0xFFECEDF1), _yazi2, 'Bağlantı yok');
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x0F3F3319), blurRadius: 12, offset: Offset(0, 3))]),
    child: Row(children: [
      Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFF1E2B45), borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: SvgPicture.string(_cipSvg, width: 26, height: 26)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ad, style: lTs(15.5, FontWeight.w800, kLeafyNavy)),
          const SizedBox(height: 2),
          Text(kimlik, style: lTs(12, FontWeight.w500, kGri, aile: kMono)),
        ]),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: renk, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(yazi, style: lTs(12, FontWeight.w800, renk)),
        ]),
      ),
    ]),
  );
}

Widget _bilgiKutusu(Color zemin, Color renk, String baslik, String metin) => Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
      decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(baslik, style: lTs(14, FontWeight.w800, renk)),
        const SizedBox(height: 2),
        Text(metin, style: lTs(13.5, FontWeight.w600, renk, h: 1.45)),
      ]),
    );

// ─────────────── 3B · Kontrol listesi ───────────────

enum KontrolDurumu { bos, bekliyor, tamam, hata }

class KontrolMaddesi {
  const KontrolMaddesi(this.baslik, this.durum, [this.sag = '']);
  final String baslik, sag;
  final KontrolDurumu durum;
}

class CihazKontrolView extends StatelessWidget {
  const CihazKontrolView({super.key, required this.maddeler, required this.onBack, this.onDevam, this.onTekrar});
  final List<KontrolMaddesi> maddeler;
  final VoidCallback onBack;

  /// Hepsi tamamsa "Pompayı dene".
  final VoidCallback? onDevam;

  /// Bir madde takıldıysa "Tekrar dene".
  final VoidCallback? onTekrar;

  @override
  Widget build(BuildContext context) {
    final hata = maddeler.any((m) => m.durum == KontrolDurumu.hata);
    final bitti = maddeler.every((m) => m.durum == KontrolDurumu.tamam);
    return LTuval(cocuk: (h) => Column(children: [
          _ust(context, 'Cihaz ekle', onBack),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(hata ? 'Bir şey eksik' : bitti ? 'Her şey yolunda' : 'Kart kontrol ediliyor', style: lTs(26, FontWeight.w800, kLeafyNavy, h: 1.2)),
                const SizedBox(height: 8),
                Text(bitti ? 'Kart buluta bağlı ve senin hesabında.' : 'Kart 15 saniyede bir haber verir; bu en fazla yarım dakika sürer.', style: lTs(15, FontWeight.w500, _yazi2, h: 1.5)),
                const SizedBox(height: 20),
                for (final m in maddeler) _madde(m),
                if (hata) ...[
                  const SizedBox(height: 6),
                  _bilgiKutusu(const Color(0xFFFFEBDD), const Color(0xFF7A3C10), 'Kart buluta yazmıyor',
                      'Kart açık mı? Serial Monitor’de “Cihaz buluta kaydedildi.” yazıyor mu? “Firebase giris hatasi” yazıyorsa evin Wi-Fi’ı internete çıkmıyor olabilir.'),
                ],
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: hata
                ? lNavy('Tekrar dene', onTekrar)
                : bitti
                    ? lLime('Pompayı dene', onDevam)
                    : _solukDugme('Pompayı dene'),
          ),
          _altBosluk(context),
        ]));
  }

  Widget _madde(KontrolMaddesi m) {
    final Widget ikon = switch (m.durum) {
      KontrolDurumu.tamam => Container(width: 28, height: 28, decoration: const BoxDecoration(color: Color(0xFF8DBE16), shape: BoxShape.circle), child: const Icon(Icons.check_rounded, size: 19, color: Colors.white)),
      KontrolDurumu.bekliyor => const SizedBox(width: 28, height: 28, child: Padding(padding: EdgeInsets.all(3), child: CircularProgressIndicator(strokeWidth: 3, color: kLeafyNavy, backgroundColor: Color(0xFFE2DDCC)))),
      KontrolDurumu.hata => Container(width: 28, height: 28, decoration: const BoxDecoration(color: _kirmizi, shape: BoxShape.circle), alignment: Alignment.center, child: Text('!', style: lTs(16, FontWeight.w800, Colors.white))),
      KontrolDurumu.bos => Container(width: 28, height: 28, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFCFD3DD), width: 2))),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        ikon,
        const SizedBox(width: 12),
        Expanded(child: Text(m.baslik, style: lTs(15.5, FontWeight.w700, m.durum == KontrolDurumu.bos ? kGri : kLeafyNavy))),
        if (m.sag.isNotEmpty) Text(m.sag, style: lTs(13, FontWeight.w600, m.durum == KontrolDurumu.hata ? _kirmizi : kGri)),
      ]),
    );
  }
}

Widget _solukDugme(String yazi) => Container(
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: const Color(0xFFE4E6EC), borderRadius: BorderRadius.circular(30)),
      child: Text(yazi, style: lTs(16.5, FontWeight.w800, const Color(0xFF9A9EAE))),
    );

// ─────────────── 4A · Pompa ───────────────

enum PompaHali { kapali, gonderildi, acik, kapaniyor, yok }

class PompaView extends StatelessWidget {
  const PompaView({super.key, required this.ad, required this.kimlik, required this.hal, required this.durumYazisi, this.kalanSn = 0, this.onDokun, required this.onBack, this.onTekrar});
  final String ad, kimlik, durumYazisi;
  final PompaHali hal;
  final int kalanSn;
  final VoidCallback? onDokun, onTekrar;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final (zemin, halka, renk, baslik, alt) = switch (hal) {
      PompaHali.kapali => (Colors.white, const Color(0xFFE9F6D6), kLeafyNavy, 'Pompayı aç', 'Dokun'),
      PompaHali.gonderildi => (const Color(0xFFFFEBDD), const Color(0xFFFFD7B8), const Color(0xFF7A3C10), 'Gönderildi', 'kart bekleniyor…'),
      PompaHali.acik => (_su, const Color(0xFFE1EFFB), Colors.white, 'Çalışıyor', 'Durdurmak için dokun'),
      PompaHali.kapaniyor => (const Color(0xFFFFEBDD), const Color(0xFFFFD7B8), const Color(0xFF7A3C10), 'Kapatılıyor', 'kart bekleniyor…'),
      PompaHali.yok => (const Color(0xFFECEDF1), const Color(0xFFECEDF1), kGri, 'Ulaşılamıyor', 'kart çevrimdışı'),
    };
    final dk = (kalanSn ~/ 60).toString();
    final sn = (kalanSn % 60).toString().padLeft(2, '0');
    return LTuval(cocuk: (h) => Column(children: [
          _ust(context, 'Pompa', onBack),
          Padding(padding: const EdgeInsets.fromLTRB(22, 12, 22, 0), child: cihazKarti(ad, kimlik, bagli: hal != PompaHali.yok)),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              lDokun(
                onDokun,
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    color: zemin,
                    shape: BoxShape.circle,
                    border: Border.all(color: halka, width: 14),
                    boxShadow: [BoxShadow(color: hal == PompaHali.acik ? const Color(0x593E8FD8) : const Color(0x1F15203A), blurRadius: 30, offset: const Offset(0, 10))],
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(hal == PompaHali.acik ? Icons.water_drop_rounded : Icons.water_drop_outlined, size: 40, color: renk),
                    const SizedBox(height: 8),
                    Text(baslik, style: lTs(23, FontWeight.w800, renk)),
                    const SizedBox(height: 4),
                    Text(alt, style: lTs(13.5, FontWeight.w700, renk.withValues(alpha: .8))),
                    if (hal == PompaHali.acik && kalanSn > 0) ...[
                      const SizedBox(height: 6),
                      Text('$dk:$sn', style: lTs(26, FontWeight.w800, renk)),
                    ],
                  ]),
                ),
                radius: 115,
                etiket: baslik,
              ),
              const SizedBox(height: 22),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 30), child: Text(durumYazisi, textAlign: TextAlign.center, style: lTs(14.5, FontWeight.w600, _yazi2, h: 1.5))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: hal == PompaHali.yok && onTekrar != null
                ? lCerceve('Tekrar dene', onTekrar)
                : Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      const Icon(Icons.shield_outlined, size: 20, color: _yesil),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Pompa en fazla 60 sn açık kalır, sonra kart onu kendiliğinden kapatır.', style: lTs(13, FontWeight.w600, kGri, h: 1.4))),
                    ]),
                  ),
          ),
          _altBosluk(context),
        ]));
  }
}

// ─────────────── 5B · Cihazım ───────────────

class CihazimView extends StatelessWidget {
  const CihazimView({
    super.key,
    required this.ad,
    required this.kimlik,
    required this.bagli,
    required this.sinyal,
    required this.sinyalAlt,
    required this.sonHaber,
    required this.calisma,
    required this.onBack,
    required this.onPompa,
    required this.onKaldir,
    required this.onYenile,
  });
  final String ad, kimlik, sinyal, sinyalAlt, sonHaber, calisma;
  final bool bagli;
  final VoidCallback onBack, onPompa, onKaldir, onYenile;

  @override
  Widget build(BuildContext context) {
    Widget kutu(String deger, String alt) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Text(deger, style: lTs(20, FontWeight.w800, kLeafyNavy)),
              const SizedBox(height: 3),
              Text(alt, textAlign: TextAlign.center, style: lTs(11.5, FontWeight.w700, kGri)),
            ]),
          ),
        );
    return LTuval(cocuk: (h) => Column(children: [
          _ust(context, ad, onBack),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                  child: AspectRatio(aspectRatio: 240 / 110, child: SvgPicture.string(bagli ? _kartBagli : _kartKopuk)),
                ),
                const SizedBox(height: 12),
                Row(children: [kutu(sinyal, sinyalAlt), const SizedBox(width: 8), kutu(sonHaber, 'son haber'), const SizedBox(width: 8), kutu(calisma, 'çalışma')]),
                const SizedBox(height: 12),
                cihazKarti(ad, kimlik, bagli: bagli),
                if (!bagli) ...[
                  const SizedBox(height: 12),
                  _bilgiKutusu(const Color(0xFFFFEBDD), const Color(0xFF7A3C10), 'Kart şu an sessiz',
                      'Kartın elektriği ve evin interneti yerinde mi? Otomatik sulama kartın içinde çalışmaya devam eder.'),
                ],
              ]),
            ),
          ),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 22), child: bagli ? lLime('Pompaya git', onPompa) : lCerceve('Tekrar kontrol et', onYenile)),
          SizedBox(height: 46, child: lDuz('Cihazı kaldır', onKaldir, renk: _kirmizi)),
          _altBosluk(context),
        ]));
  }
}

const _cipSvg = '<svg viewBox="0 0 28 28" fill="none" xmlns="http://www.w3.org/2000/svg" stroke="#B6E61F" stroke-width="2.1" stroke-linecap="round"><rect x="7" y="7" width="14" height="14" rx="3.5"/><path d="M11 3.6V7M17 3.6V7M11 21v3.4M17 21v3.4M3.6 11H7M3.6 17H7M21 11h3.4M21 17h3.4"/></svg>';

const _kartBagli = '<svg viewBox="0 0 240 110" xmlns="http://www.w3.org/2000/svg">'
    '<rect x="20" y="16" width="200" height="80" rx="12" fill="#1E2B45"/><rect x="34" y="28" width="66" height="56" rx="4" fill="#C9CED8"/>'
    '<g fill="#D8B45A"><circle cx="120" cy="22" r="3"/><circle cx="134" cy="22" r="3"/><circle cx="148" cy="22" r="3"/><circle cx="120" cy="90" r="3"/><circle cx="134" cy="90" r="3"/><circle cx="148" cy="90" r="3"/></g>'
    '<circle cx="186" cy="40" r="6" fill="#4FAE4A"/><circle cx="186" cy="40" r="12" fill="none" stroke="#4FAE4A" stroke-width="2" opacity=".5"/>'
    '<path d="M178 66a12 12 0 0 1 16 0M182 70a6 6 0 0 1 8 0" stroke="#B6E61F" stroke-width="2.4" fill="none" stroke-linecap="round"/></svg>';

const _kartKopuk = '<svg viewBox="0 0 240 110" xmlns="http://www.w3.org/2000/svg">'
    '<rect x="20" y="16" width="200" height="80" rx="12" fill="#1E2B45" opacity=".55"/><rect x="34" y="28" width="66" height="56" rx="4" fill="#C9CED8" opacity=".55"/>'
    '<circle cx="186" cy="40" r="6" fill="#9A9EAE"/><path d="M176 64l20 14M196 64l-20 14" stroke="#D9443A" stroke-width="3" stroke-linecap="round"/></svg>';
