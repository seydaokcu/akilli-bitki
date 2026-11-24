// Ana sayfa · 5 günlük hava durumu şeridi ("Mini Kartlar" tasarımı).
// Bitkilerim kartları ile haftalık takvim arasında durur; 390 birimlik tasarım ölçeğinde çizilir.
// Veri: WeatherService (Open-Meteo + cihaz konumu ya da elle seçilen şehir).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../services/location_service.dart';
import '../../services/weather_service.dart';
import 'leafy_yuz.dart' show kLeafyFont, kLeafyNavy;

const _card = Color(0xFFFFFDF8);
const _muted = Color(0xFF7A7F93);
const _ink = Color(0xFF3A4060);
const _blue = Color(0xFF3C86D6);
const _skeleton = Color(0xFFEFE8D8);

TextStyle _ts(double size, FontWeight w, Color c, {double? h}) => TextStyle(fontFamily: kLeafyFont, fontSize: size, fontWeight: w, color: c, height: h);

const _gunAdlari = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

/// Başlık + yatay kaydırılan 5 günlük hava kartları; konum yazısına dokununca konum seçici açılır.
class HavaSeridi extends StatefulWidget {
  const HavaSeridi({super.key});

  @override
  State<HavaSeridi> createState() => _HavaSeridiState();
}

class _HavaSeridiState extends State<HavaSeridi> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(WeatherService.refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Ayarlardan dönünce (izin/konum açılmış olabilir) ve uzun aradan sonra tazele.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) unawaited(WeatherService.refresh());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([WeatherService.durum, WeatherService.tahmin]),
      builder: (context, _) {
        final durum = WeatherService.durum.value;
        final f = WeatherService.tahmin.value;
        final gosterilecek = durum == HavaDurumu.hazir && f != null;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _baslik(durum == HavaDurumu.hazir || durum == HavaDurumu.yukleniyor ? f?.city : null),
          const SizedBox(height: 11),
          SizedBox(
            height: 140,
            child: f != null && (gosterilecek || durum == HavaDurumu.yukleniyor)
                ? _kartlar(f)
                : durum == HavaDurumu.yukleniyor
                    ? _iskelet()
                    : Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 16), child: _durumKarti(durum)),
          ),
        ]);
      },
    );
  }

  Widget _baslik(String? yer) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 12, 0),
      child: Row(children: [
        Text('Hava Durumu', style: _ts(16.5, FontWeight.w800, kLeafyNavy)),
        const SizedBox(width: 8),
        const Spacer(),
        // Uzun konum adı sığmazsa "…" ile kısalır; başlığı itmez.
        Flexible(
          flex: 100,
          child: Semantics(
          button: true,
          label: yer == null ? 'Konum seç' : 'Konum: $yer. Değiştir',
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => showHavaKonumSecici(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                SvgPicture.string(_pinSvg, width: 14, height: 14),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(yer ?? 'Konum seç', maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(13, FontWeight.w600, _muted)),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: _muted),
              ]),
            ),
          ),
        )),
      ]),
    );
  }

  Widget _kartlar(WeatherForecast f) {
    final n = DateTime.now();
    final bugun = DateTime(n.year, n.month, n.day);
    final gunler = f.days.where((d) => !d.date.isBefore(bugun)).take(WeatherService.gunSayisi).toList();
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      padding: const EdgeInsets.fromLTRB(17, 0, 17, 16),
      itemCount: gunler.length,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (_, i) {
        final d = gunler[i];
        final bugunMu = DateUtils.isSameDay(d.date, bugun);
        return _GunKarti(gun: d, ad: bugunMu ? 'Bugün' : _gunAdlari[d.date.weekday - 1], vurgulu: bugunMu);
      },
    );
  }

  Widget _iskelet() => ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(17, 0, 17, 16),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, __) => Semantics(
          label: 'Hava durumu yükleniyor',
          child: Container(width: 80, decoration: BoxDecoration(color: _skeleton, borderRadius: BorderRadius.circular(20))),
        ),
      );

  Widget _durumKarti(HavaDurumu durum) {
    final (String baslik, String metin, String dugme, VoidCallback onTap) = switch (durum) {
      HavaDurumu.izinYok when WeatherService.izinKalici => (
          'Konum izni kapalı',
          'Ayarlardan konum iznini aç ya da sağ üstten bir şehir seç.',
          'Ayarlar',
          () => LocationService.ayarlariAc(),
        ),
      HavaDurumu.izinYok => (
          'Konum izni verilmedi',
          'İzin verirsen bulunduğun yerin havasını gösteririm. Şehir de seçebilirsin.',
          'İzin ver',
          () => WeatherService.useCurrentLocation(),
        ),
      HavaDurumu.konumKapali => (
          'Konum servisi kapalı',
          'Cihazın konumunu aç ya da sağ üstten bir şehir seç.',
          'Konumu aç',
          () => LocationService.konumAyarlariniAc(),
        ),
      HavaDurumu.konumAlinamadi => (
          'Konumun bulunamadı',
          'Biraz sonra tekrar dene ya da sağ üstten bir şehir seç.',
          'Tekrar dene',
          () => WeatherService.refresh(force: true),
        ),
      _ => (
          'Hava durumu alınamadı',
          'İnternet bağlantını kontrol edip tekrar dene.',
          'Tekrar dene',
          () => WeatherService.refresh(force: true),
        ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x123F3319), blurRadius: 16, offset: Offset(0, 6))],
      ),
      child: Row(children: [
        SvgPicture.string(durum == HavaDurumu.hata ? _ikonlar[HavaTuru.bulutlu]! : _ikonlar[HavaTuru.parcali]!, width: 40, height: 40),
        const SizedBox(width: 11),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(baslik, style: _ts(13.5, FontWeight.w800, kLeafyNavy)),
            const SizedBox(height: 3),
            Text(metin, maxLines: 3, style: _ts(11.5, FontWeight.w500, _muted, h: 1.35)),
          ]),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: kLeafyNavy,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            minimumSize: const Size(0, 36),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: _ts(12, FontWeight.w700, Colors.white),
          ),
          child: Text(dugme),
        ),
      ]),
    );
  }
}

/// Tek günün kartı: gün adı, ikon, yağış olasılığı (%30+), en yüksek / en düşük.
class _GunKarti extends StatelessWidget {
  const _GunKarti({required this.gun, required this.ad, required this.vurgulu});
  final WeatherDay gun;
  final String ad;
  final bool vurgulu;

  @override
  Widget build(BuildContext context) {
    final hi = gun.max.round(), lo = gun.min.round();
    final yazi = vurgulu ? Colors.white : _ink;
    return Semantics(
      label: '$ad: ${havaTuruAdi[gun.tur]}, en yüksek $hi, en düşük $lo derece${gun.rainProb >= 30 ? ', yağış olasılığı yüzde ${gun.rainProb}' : ''}',
      excludeSemantics: true,
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        decoration: BoxDecoration(
          color: vurgulu ? null : _card,
          gradient: vurgulu ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6FB4F6), Color(0xFFA9D5FC)]) : null,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: vurgulu ? const Color(0x383A6EA8) : const Color(0x123F3319), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(ad, maxLines: 1, style: _ts(11.5, FontWeight.w700, yazi))),
          SvgPicture.string(_ikonlar[gun.tur]!, width: 38, height: 38),
          SizedBox(
            height: 13,
            child: gun.rainProb >= 30 ? Text('%${gun.rainProb}', style: _ts(10, FontWeight.w700, vurgulu ? Colors.white : _blue, h: 1.2)) : null,
          ),
          // Kışın "-12° -18°" gibi uzun değerler kartı taşırmasın diye sığmazsa küçülür.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('$hi°', style: _ts(13.5, FontWeight.w800, vurgulu ? Colors.white : kLeafyNavy)),
              const SizedBox(width: 5),
              Text('$lo°', style: _ts(13, FontWeight.w600, vurgulu ? Colors.white.withValues(alpha: .82) : _muted)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ── Konum seçici ──

/// Şehir/ilçe arama ve "Mevcut konumumu kullan" alt sayfası.
Future<void> showHavaKonumSecici(BuildContext context) async {
  final elle = await WeatherService.elleMi();
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: _card,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _KonumSecici(otomatikSecili: !elle),
  );
}

class _KonumSecici extends StatefulWidget {
  const _KonumSecici({required this.otomatikSecili});
  final bool otomatikSecili;

  @override
  State<_KonumSecici> createState() => _KonumSeciciState();
}

class _KonumSeciciState extends State<_KonumSecici> {
  final _q = TextEditingController();
  Timer? _bekle;
  List<CityResult> _sonuc = const [];
  bool _araniyor = false, _hata = false;
  int _istek = 0;

  @override
  void dispose() {
    _bekle?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _yazildi(String v) {
    _bekle?.cancel();
    final q = v.trim();
    if (q.length < 2) {
      _ayarla(const [], false, false);
      return;
    }
    setState(() => _araniyor = true);
    _bekle = Timer(const Duration(milliseconds: 400), () => _ara(q));
  }

  void _ayarla(List<CityResult> sonuc, bool araniyor, bool hata) => setState(() {
        _sonuc = sonuc;
        _araniyor = araniyor;
        _hata = hata;
      });

  Future<void> _ara(String q) async {
    final no = ++_istek;
    try {
      final r = await WeatherService.searchCity(q);
      if (!mounted || no != _istek) return;
      _ayarla(r, false, false);
    } catch (_) {
      if (!mounted || no != _istek) return;
      _ayarla(const [], false, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final q = _q.text.trim();
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: mq.size.height * .8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('Konum seç', style: _ts(18, FontWeight.w800, kLeafyNavy))),
              IconButton(
                tooltip: 'Kapat',
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(backgroundColor: const Color(0xFFF1ECDF)),
                icon: const Icon(Icons.close_rounded, color: kLeafyNavy, size: 20),
              ),
            ]),
            const SizedBox(height: 10),
            Material(
              color: const Color(0xFFEAF4FE),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.pop(context);
                  unawaited(WeatherService.useCurrentLocation());
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    const Icon(Icons.my_location_rounded, color: Color(0xFF2A5F9E), size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Mevcut konumumu kullan', style: _ts(14, FontWeight.w700, const Color(0xFF2A5F9E))),
                        Text('Cihaz konumuna göre otomatik', style: _ts(11.5, FontWeight.w500, const Color(0xFF5A7FAE))),
                      ]),
                    ),
                    if (widget.otomatikSecili) const Icon(Icons.check_circle_rounded, color: Color(0xFF2A5F9E), size: 20),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _q,
              onChanged: _yazildi,
              textInputAction: TextInputAction.search,
              style: _ts(14.5, FontWeight.w500, kLeafyNavy),
              decoration: InputDecoration(
                hintText: 'Şehir veya ilçe ara',
                hintStyle: _ts(14, FontWeight.w500, _muted),
                prefixIcon: const Icon(Icons.search_rounded, color: _muted),
                suffixIcon: _araniyor ? const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))) : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE6DECC), width: 1.5)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF8DC6FB), width: 1.5)),
              ),
            ),
            const SizedBox(height: 6),
            Flexible(
              child: _hata
                  ? _bilgi('Arama yapılamadı. İnternet bağlantını kontrol edip tekrar yaz.')
                  : q.length < 2
                      ? _bilgi('Şehir ya da ilçe adı yaz, ör. Kadıköy veya Ankara.')
                      : (_sonuc.isEmpty && !_araniyor)
                          ? _bilgi('“$q” bulunamadı. Başka bir yazım dene.')
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: _sonuc.length,
                              separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFFF0EADC)),
                              itemBuilder: (_, i) {
                                final c = _sonuc[i];
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                                  leading: const Icon(Icons.location_on_outlined, color: _muted),
                                  title: Text(c.name, style: _ts(14.5, FontWeight.w700, kLeafyNavy)),
                                  subtitle: c.region.isEmpty ? null : Text(c.region, style: _ts(12, FontWeight.w500, _muted)),
                                  onTap: () {
                                    Navigator.pop(context);
                                    unawaited(WeatherService.setCity(c));
                                  },
                                );
                              },
                            ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _bilgi(String s) => Padding(padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4), child: Text(s, style: _ts(13, FontWeight.w500, _muted)));
}

// ── İkonlar (inline SVG) ──

const _pinSvg = '<svg viewBox="0 0 16 16"><path d="M8 15s5-4.6 5-8.6A5 5 0 0 0 3 6.4C3 10.4 8 15 8 15z" fill="#7A7F93"/><circle cx="8" cy="6.5" r="1.9" fill="#fff"/></svg>';

const _gSun = '<radialGradient id="s" cx=".4" cy=".35" r=".7"><stop offset="0" stop-color="#FFE27A"/><stop offset="1" stop-color="#FFB524"/></radialGradient>';
const _gCloud = '<linearGradient id="c" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#E3EAF5"/></linearGradient>';
const _gGrey = '<linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E9EDF4"/><stop offset="1" stop-color="#BFC9D9"/></linearGradient>';
const _bulutUst = '<path d="M10 25h20a6.5 6.5 0 0 0 .6-13 9 9 0 0 0-17.2 2.5A5.3 5.3 0 0 0 10 25z" fill="url(#g)" stroke="#AEB9CB" stroke-width="1.2"/>';

const _ikonlar = <HavaTuru, String>{
  HavaTuru.gunesli: '<svg viewBox="0 0 40 40"><defs>$_gSun</defs><g stroke="#FFB524" stroke-width="2.6" stroke-linecap="round"><path d="M20 3v4M20 33v4M3 20h4M33 20h4M8 8l2.8 2.8M29.2 29.2L32 32M8 32l2.8-2.8M29.2 10.8L32 8"/></g><circle cx="20" cy="20" r="8.5" fill="url(#s)"/></svg>',
  HavaTuru.parcali: '<svg viewBox="0 0 40 40"><defs>$_gSun$_gCloud</defs><g stroke="#FFB524" stroke-width="2.4" stroke-linecap="round"><path d="M15 4v3.4M4 15h3.4M7.2 7.2l2.4 2.4M22.8 7.2l-2.4 2.4"/></g><circle cx="15" cy="15" r="7" fill="url(#s)"/><path d="M13 33h18a6.5 6.5 0 0 0 .6-13 8.5 8.5 0 0 0-16.2 2.4A5.4 5.4 0 0 0 13 33z" fill="url(#c)" stroke="#C9D5E6" stroke-width="1.2"/></svg>',
  HavaTuru.bulutlu: '<svg viewBox="0 0 40 40"><defs>$_gGrey</defs><path d="M10 31h20a7 7 0 0 0 .6-14 9.5 9.5 0 0 0-18 2.6A5.8 5.8 0 0 0 10 31z" fill="url(#g)" stroke="#AEB9CB" stroke-width="1.2"/></svg>',
  HavaTuru.sisli: '<svg viewBox="0 0 40 40"><defs>$_gGrey</defs>$_bulutUst<g stroke="#AEB9CB" stroke-width="2.4" stroke-linecap="round"><path d="M9 30h22M13 35h16"/></g></svg>',
  HavaTuru.yagmurlu: '<svg viewBox="0 0 40 40"><defs>$_gGrey</defs>$_bulutUst<g stroke="#4A9BE0" stroke-width="2.6" stroke-linecap="round"><path d="M14 29l-2 5M21 29l-2 5M28 29l-2 5"/></g></svg>',
  HavaTuru.karli: '<svg viewBox="0 0 40 40"><defs>$_gCloud</defs><path d="M10 25h20a6.5 6.5 0 0 0 .6-13 9 9 0 0 0-17.2 2.5A5.3 5.3 0 0 0 10 25z" fill="url(#c)" stroke="#C3CFE2" stroke-width="1.2"/><g fill="#8CC2F2"><circle cx="13" cy="31" r="2"/><circle cx="20" cy="34" r="2"/><circle cx="27" cy="31" r="2"/></g></svg>',
  HavaTuru.firtina: '<svg viewBox="0 0 40 40"><defs>$_gGrey</defs>$_bulutUst<path d="M21 25l-4 7h4l-2 6 7-9h-4.5l2.5-4z" fill="#FFC23A" stroke="#F2A20C" stroke-width="1" stroke-linejoin="round"/></svg>',
};
