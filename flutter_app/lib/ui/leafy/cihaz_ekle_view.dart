// Cihaz ekle · 1. adım (C · Kart üzerinde göster): yana kaydırılan dört sayfa.
// Kartı elektriğe bağla, kartın Wi-Fi ağına bağlan, kimlik ve kodu bul, özet.
// 2. adım (C): kimlik ve kod formu, Serial Monitor ekranına benzer.
// 390 birimlik tuvalde çizilir; çizimlerdeki yazılar Flutter metni olarak üstüne konur.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_kit.dart';
import 'leafy_yuz.dart' show kLeafyNavy;

class CihazRehberView extends StatefulWidget {
  const CihazRehberView({super.key, required this.onBack, required this.onKodGir});
  final VoidCallback onBack;

  /// Son sayfadaki "Kodu gir" ve üstteki "Atla".
  final VoidCallback onKodGir;

  @override
  State<CihazRehberView> createState() => _CihazRehberViewState();
}

class _CihazRehberViewState extends State<CihazRehberView> {
  final _sayfa = PageController();
  int _i = 0;

  @override
  void dispose() {
    _sayfa.dispose();
    super.dispose();
  }

  void _git(int i) => _sayfa.animateToPage(i, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final alt = MediaQuery.of(context).padding.bottom;
    return LTuval(cocuk: (h) => Column(children: [
          SizedBox(height: MediaQuery.of(context).padding.top + 8),
          SizedBox(
            height: 44,
            child: Stack(children: [
              Center(child: Text('Cihaz ekle', style: lTs(19, FontWeight.w800, kLeafyNavy))),
              Positioned(left: 10, top: 0, child: lDokun(widget.onBack, const SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.chevron_left_rounded, size: 34, color: kLeafyNavy))), radius: 22, etiket: 'Geri')),
              if (_i < 3) Positioned(right: 8, top: 2, child: lDuz('Atla', widget.onKodGir)),
            ]),
          ),
          Expanded(
            child: PageView(
              controller: _sayfa,
              onPageChanged: (i) => setState(() => _i = i),
              children: const [
                _Sayfa(
                  cizim: _Cizim(svg: _elektrikSvg, etiketler: [_Etiket(184, 14, 'ışık yanmalı', Color(0xFFD9443A)), _Etiket(220, 140, 'USB buraya', kLeafyNavy)]),
                  baslik: 'Kartı elektriğe bağla',
                  metin: 'USB kabloyu kartın ucundaki girişe tak; diğer ucu bilgisayara ya da bir şarj adaptörüne.',
                  ipucu: 'Kırmızı ışık yanmıyorsa kablo yalnız şarj ediyor olabilir; başka kablo dene.',
                ),
                _Sayfa(
                  cizim: _Cizim(svg: _wifiSvg, etiketler: [_Etiket(53, 61, 'AkilliBitki', kLeafyNavy, boy: 7), _Etiket(199, 112, 'kart kendi ağını açar', kLeafyNavy), _Etiket(53, 144, 'sen bağlanırsın', kLeafyNavy)]),
                  baslik: 'Kartın ağına bağlan',
                  metin: 'Telefonunun Wi-Fi listesinde AkilliBitki-XXXX ağına bağlan. Açılan sayfada evinin Wi-Fi’ını seç, şifresini gir.',
                  ipucu: 'Sayfa açılmazsa tarayıcıya 192.168.4.1 yaz.',
                ),
                _Sayfa(
                  cizim: _SeriMonitor(),
                  baslik: 'Kimliği ve kodu bul',
                  metin: 'Kart bilgisayara bağlıyken Arduino IDE’de Serial Monitor’ü aç. Yeşil işaretli iki satır gerekiyor.',
                  ipucu: 'Bir kâğıda yazıp kartın altına yapıştırırsan bir daha aramazsın.',
                ),
                _Ozet(),
              ],
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < 4; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _i ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(color: i == _i ? kLeafyNavy : const Color(0xFFD9D4C3), borderRadius: BorderRadius.circular(4)),
              ),
          ]),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _i < 3 ? lNavy('İleri', () => _git(_i + 1)) : lLime('Kodu gir', widget.onKodGir),
          ),
          SizedBox(height: 44, child: _i == 3 ? lDuz('Bir adım geri', () => _git(2)) : null),
          SizedBox(height: alt + 6),
        ]));
  }
}

class _Sayfa extends StatelessWidget {
  const _Sayfa({required this.cizim, required this.baslik, required this.metin, required this.ipucu});
  final Widget cizim;
  final String baslik, metin, ipucu;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          cizim,
          const SizedBox(height: 22),
          Text(baslik, style: lTs(24, FontWeight.w800, kLeafyNavy, h: 1.2)),
          const SizedBox(height: 10),
          Text(metin, style: lTs(15.5, FontWeight.w500, const Color(0xFF4A4F66), h: 1.5)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
            decoration: BoxDecoration(color: const Color(0xFFE1EFFB), borderRadius: BorderRadius.circular(14)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline_rounded, size: 19, color: Color(0xFF1F4E7A)),
              const SizedBox(width: 9),
              Expanded(child: Text(ipucu, style: lTs(13.5, FontWeight.w600, const Color(0xFF1F4E7A), h: 1.45))),
            ]),
          ),
        ]),
      );
}

/// Çizimin üstüne konan yazı; x, y çizim birimiyle yazının ortası.
class _Etiket {
  const _Etiket(this.x, this.y, this.yazi, this.renk, {this.boy = 10});
  final double x, y, boy;
  final String yazi;
  final Color renk;
}

/// 260 × 150 birimlik SVG çizim ve üstüne yerleştirilen etiketler.
class _Cizim extends StatelessWidget {
  const _Cizim({required this.svg, this.etiketler = const []});
  final String svg;
  final List<_Etiket> etiketler;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x0F3F3319), blurRadius: 14, offset: Offset(0, 4))]),
        child: AspectRatio(
          aspectRatio: 260 / 150,
          child: LayoutBuilder(builder: (context, k) {
            final s = k.maxWidth / 260;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned.fill(child: SvgPicture.string(svg)),
              for (final e in etiketler)
                Positioned(
                  left: e.x * s - 80,
                  top: (e.y - e.boy * .65) * s,
                  width: 160,
                  child: Text(e.yazi, textAlign: TextAlign.center, style: lTs(e.boy * s, FontWeight.w800, e.renk, h: 1.3)),
                ),
            ]);
          }),
        ),
      );
}

/// Serial Monitor ekranı: kimlik ve kod satırları yeşil işaretli.
class _SeriMonitor extends StatelessWidget {
  const _SeriMonitor();

  @override
  Widget build(BuildContext context) {
    Widget satir(String sol, String sag) => Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(color: kLime.withValues(alpha: .18), borderRadius: BorderRadius.circular(6)),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: sol, style: lTs(13, FontWeight.w500, Colors.white, aile: kMono)),
            TextSpan(text: sag, style: lTs(13, FontWeight.w700, kLime, aile: kMono)),
          ])),
        );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: const Color(0xFF0F1626), borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: const Color(0xFF1E2840),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text('Serial Monitor · 115200 baud', style: lTs(11.5, FontWeight.w500, const Color(0xFF9AA3B8), aile: kMono)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('========================', style: lTs(12, FontWeight.w500, const Color(0xFF6E7894), aile: kMono)),
            const SizedBox(height: 8),
            satir('Cihaz kimligi : ', '246F28A1B2C3'),
            satir('Eslesme kodu  : ', 'K7QM4XRP'),
            const SizedBox(height: 2),
            Text('Cihaz buluta kaydedildi.', style: lTs(12, FontWeight.w500, const Color(0xFF6E7894), aile: kMono)),
          ]),
        ),
      ]),
    );
  }
}

class _Ozet extends StatelessWidget {
  const _Ozet();

  @override
  Widget build(BuildContext context) {
    Widget madde(String s) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Container(
              width: 26,
              height: 26,
              decoration: const BoxDecoration(color: Color(0xFF8DBE16), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Text(s, style: lTs(15, FontWeight.w700, kLeafyNavy)),
          ]),
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 10),
      child: Column(children: [
        const SizedBox(height: 10),
        Image.asset('assets/ana/leafy_tam.webp', width: 150),
        const SizedBox(height: 14),
        Text('Her şey hazır', style: lTs(24, FontWeight.w800, kLeafyNavy)),
        const SizedBox(height: 6),
        Text('Şimdi kartın kimliğini ve kodunu gir.', style: lTs(15, FontWeight.w500, const Color(0xFF4A4F66))),
        const SizedBox(height: 22),
        madde('Kart elektrikte'),
        madde('Kart evin Wi-Fi’ında'),
        madde('Kimlik ve kod elinde'),
      ]),
    );
  }
}

// ─────────────── 2. adım (C · Serial Monitor'ün aynısı) ───────────────

/// Eşleşme kodunun karakterleri; karışan 0/O ve 1/I yok (ESP32 yazılımıyla aynı).
const kKodHarfleri = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// ESP32 yazılımı 7 karakterlik eşleşme kodu üretir (tamkod.ino → kodOlustur).
const kKodUzunlugu = 7;

/// Kimlik ve kod girişi: form, Arduino IDE'deki Serial Monitor ekranına benzer.
/// [onEslestir] hata metni döndürür; null ise eşleştirme başarılıdır ve [onTamam] çağrılır.
class CihazKodView extends StatefulWidget {
  const CihazKodView({super.key, required this.onBack, required this.onEslestir, required this.onTamam, this.onIp});
  final VoidCallback onBack, onTamam;
  final Future<String?> Function(String kimlik, String kod) onEslestir;

  /// Aynı Wi-Fi'daki karta IP adresiyle bağlanma (eski yol).
  final VoidCallback? onIp;

  @override
  State<CihazKodView> createState() => _CihazKodViewState();
}

class _CihazKodViewState extends State<CihazKodView> {
  final _kimlik = TextEditingController(), _kod = TextEditingController();
  final _kimlikOdak = FocusNode(), _kodOdak = FocusNode();
  bool _bekliyor = false;
  String? _hata;

  bool get _kimlikTamam => RegExp(r'^[0-9A-F]{12}$').hasMatch(_kimlik.text);
  bool get _kodTamam => _kod.text.length == kKodUzunlugu && _kod.text.split('').every(kKodHarfleri.contains);

  /// Kodda olmayan karakter yazıldıysa uyarı.
  bool get _kodYabanci => _kod.text.split('').any((c) => !kKodHarfleri.contains(c));

  @override
  void initState() {
    super.initState();
    for (final n in [_kimlikOdak, _kodOdak]) {
      n.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _kimlik.dispose();
    _kod.dispose();
    _kimlikOdak.dispose();
    _kodOdak.dispose();
    super.dispose();
  }

  Future<void> _eslestir() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _bekliyor = true;
      _hata = null;
    });
    final h = await widget.onEslestir(_kimlik.text, _kod.text);
    if (!mounted) return;
    if (h == null) return widget.onTamam();
    setState(() {
      _bekliyor = false;
      _hata = h;
    });
  }

  Widget _satir(String etiket, TextEditingController c, FocusNode odak, String ornek, int uzunluk, bool tamam, {required bool hatali, required List<TextInputFormatter> filtre, VoidCallback? sonra}) {
    final aktif = odak.hasFocus;
    final dolu = c.text.isNotEmpty;
    final cerceve = hatali ? const Color(0xFFFF8A80) : aktif ? kLime : tamam ? kLime.withValues(alpha: .5) : Colors.white.withValues(alpha: .14);
    final zemin = hatali ? const Color(0x24D9443A) : tamam && !aktif ? kLime.withValues(alpha: .12) : Colors.white.withValues(alpha: .06);
    final yazi = hatali ? const Color(0xFFFF8A80) : tamam ? kLime : Colors.white;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(etiket, style: lTs(14, FontWeight.w500, const Color(0xFFC9D1E0), aile: kMono)),
      const SizedBox(height: 7),
      GestureDetector(
        onTap: odak.requestFocus,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(12), border: Border.all(color: cerceve, width: aktif || hatali ? 2 : 1.5)),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: c,
                focusNode: odak,
                enabled: !_bekliyor,
                cursorColor: kLime,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                keyboardType: TextInputType.visiblePassword,
                inputFormatters: [...filtre, LengthLimitingTextInputFormatter(uzunluk)],
                textInputAction: sonra == null ? TextInputAction.done : TextInputAction.next,
                onSubmitted: (_) => sonra?.call(),
                onChanged: (_) => setState(() => _hata = null),
                style: lTs(19, FontWeight.w700, yazi, aile: kMono).copyWith(letterSpacing: 1.2),
                // Uygulama temasındaki beyaz dolgu ve çerçeve burada istenmiyor.
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  hintText: ornek,
                  hintStyle: lTs(19, FontWeight.w700, const Color(0xFF4F5A73), aile: kMono).copyWith(letterSpacing: 1.2),
                ),
              ),
            ),
            if (hatali)
              Text('✕', style: lTs(15, FontWeight.w800, const Color(0xFFFF8A80)))
            else if (tamam)
              Text('✓', style: lTs(15, FontWeight.w800, kLime))
            else if (dolu)
              Text('${c.text.length}/$uzunluk', style: lTs(12, FontWeight.w700, const Color(0xFF7D879C))),
          ]),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final hazir = _kimlikTamam && _kodTamam && !_bekliyor;
    final kodHatasi = _hata != null;
    return LTuval(cocuk: (h) => Column(children: [
          SizedBox(height: mq.padding.top + 8),
          SizedBox(
            height: 44,
            child: Stack(children: [
              Center(child: Text('Cihaz ekle', style: lTs(19, FontWeight.w800, kLeafyNavy))),
              Positioned(left: 10, top: 0, child: lDokun(widget.onBack, const SizedBox(width: 44, height: 44, child: Center(child: Icon(Icons.chevron_left_rounded, size: 34, color: kLeafyNavy))), radius: 22, etiket: 'Geri')),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Ekranda gördüğünü yaz', style: lTs(24, FontWeight.w800, kLeafyNavy, h: 1.2)),
                const SizedBox(height: 8),
                Text('Serial Monitor’deki iki yeşil satırı aynı yerlere yaz.', style: lTs(15, FontWeight.w500, const Color(0xFF4A4F66), h: 1.5)),
                const SizedBox(height: 18),
                Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: const Color(0xFF0F1626), borderRadius: BorderRadius.circular(22)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Container(
                      color: const Color(0xFF1E2840),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Text('Serial Monitor · 115200 baud', style: lTs(12, FontWeight.w500, const Color(0xFF9AA3B8), aile: kMono)),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('========================', style: lTs(13, FontWeight.w500, const Color(0xFF6E7894), aile: kMono)),
                        const SizedBox(height: 12),
                        _satir('Cihaz kimligi :', _kimlik, _kimlikOdak, '246F28A1B2C3', 12, _kimlikTamam,
                            hatali: false,
                            filtre: [FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Fa-f]')), _BuyukHarf()],
                            sonra: _kodOdak.requestFocus),
                        const SizedBox(height: 14),
                        _satir('Eslesme kodu  :', _kod, _kodOdak, 'K7QM4XR', kKodUzunlugu, _kodTamam,
                            hatali: kodHatasi || _kodYabanci,
                            filtre: [FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Za-z]')), _BuyukHarf()],
                            sonra: hazir ? _eslestir : null),
                        if (_kimlikTamam && _kodTamam && !kodHatasi) ...[
                          const SizedBox(height: 12),
                          Text('Sunucuya baglandi.', style: lTs(13, FontWeight.w500, const Color(0xFF6E7894), aile: kMono)),
                        ],
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                if (_hata != null)
                  _not(const Color(0xFFFDE6E3), const Color(0xFF7A231C), 'Kod bu kartla eşleşmedi', _hata!)
                else if (_kodYabanci)
                  _not(const Color(0xFFFDE6E3), const Color(0xFF7A231C), 'Bu karakter kodda yok', 'Kodda 0, O, 1 ve I harfleri hiç kullanılmaz. Serial Monitor’deki satıra harf harf tekrar bak.')
                else
                  _not(const Color(0xFFE1EFFB), const Color(0xFF1F4E7A), null, 'Kimlik yalnız 0–9 ve A–F içerir. Harfler kendiliğinden büyük yazılır.'),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: _bekliyor
                ? lLime('Bağlanıyor', null)
                : _hata != null
                    ? lNavy('Tekrar dene', hazir ? _eslestir : null)
                    : hazir
                        ? lLime('Eşleştir', _eslestir)
                        : Container(
                            height: 60,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: const Color(0xFFE4E6EC), borderRadius: BorderRadius.circular(30)),
                            child: Text('Eşleştir', style: lTs(16.5, FontWeight.w800, const Color(0xFF9A9EAE))),
                          ),
          ),
          SizedBox(height: 44, child: widget.onIp == null ? null : lDuz('Yerel ağ testi (LED blink)', widget.onIp, boy: 13)),
          SizedBox(height: mq.viewInsets.bottom > 0 ? 6 : mq.padding.bottom + 6),
        ]));
  }

  Widget _not(Color zemin, Color renk, String? baslik, String metin) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
        decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (baslik != null) Text(baslik, style: lTs(14, FontWeight.w800, renk)),
          Text(metin, style: lTs(13.5, FontWeight.w600, renk, h: 1.45)),
        ]),
      );
}

class _BuyukHarf extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue eski, TextEditingValue yeni) => yeni.copyWith(text: yeni.text.toUpperCase());
}

const _elektrikSvg ='<svg viewBox="0 0 260 150" xmlns="http://www.w3.org/2000/svg">'
    '<rect x="16" y="24" width="200" height="100" rx="12" fill="#1E2B45"/>'
    '<rect x="30" y="36" width="84" height="76" rx="4" fill="#C9CED8"/><rect x="40" y="46" width="64" height="56" rx="3" fill="#E4E7EE"/>'
    '<g fill="#D8B45A"><circle cx="134" cy="32" r="3"/><circle cx="148" cy="32" r="3"/><circle cx="162" cy="32" r="3"/><circle cx="134" cy="116" r="3"/><circle cx="148" cy="116" r="3"/><circle cx="162" cy="116" r="3"/></g>'
    '<circle cx="184" cy="48" r="5" fill="#FF5A4E"/><circle cx="184" cy="48" r="11" fill="none" stroke="#FF5A4E" stroke-width="2" opacity=".5"/>'
    '<rect x="200" y="58" width="40" height="32" rx="5" fill="#B9BFCB"/><rect x="208" y="67" width="24" height="14" rx="3" fill="#6E7588"/>'
    '<path d="M240 74h18" stroke="#4A4F66" stroke-width="6" stroke-linecap="round"/>'
    '<circle cx="220" cy="74" r="26" fill="none" stroke="#B6E61F" stroke-width="3" stroke-dasharray="5 4"/>'
    '</svg>';

const _wifiSvg = '<svg viewBox="0 0 260 150" xmlns="http://www.w3.org/2000/svg">'
    '<rect x="18" y="12" width="70" height="122" rx="12" fill="#15203A"/><rect x="23" y="22" width="60" height="102" rx="7" fill="#FBF6E9"/>'
    '<rect x="28" y="36" width="50" height="14" rx="4" fill="#ffffff"/><rect x="28" y="54" width="50" height="14" rx="4" fill="#B6E61F"/><rect x="28" y="72" width="50" height="14" rx="4" fill="#ffffff"/>'
    '<path d="M96 62C120 56 140 58 160 64" stroke="#3E8FD8" stroke-width="2.5" stroke-dasharray="5 4" fill="none"/>'
    '<rect x="164" y="50" width="70" height="44" rx="9" fill="#1E2B45"/><rect x="172" y="58" width="26" height="26" rx="3" fill="#C9CED8"/>'
    '<path d="M210 36a16 16 0 0 1 22 0M214 41a9 9 0 0 1 14 0" stroke="#3E8FD8" stroke-width="2.4" fill="none" stroke-linecap="round"/>'
    '</svg>';
