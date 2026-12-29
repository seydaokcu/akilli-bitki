import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../database/plant_database.dart';
import '../models/plant_models.dart';
import '../services/plant_provider.dart';
import '../services/yerel_cihaz_service.dart';
import '../ui/leafy/leafy_yuz.dart' show kLeafyFont;
import 'damla_depo.dart';
import 'esp/bitki_eylem.dart';
import 'esp_yerel_test_page.dart';
import '../ui/genis_fit.dart';

/// ESP32 sekmesinin "Cihazım" ekranı (eşleşmeden sonra açılır).
/// Tasarım 390 genişliğinde çizildi ve ekrana ölçeklenir: saksılı arka plan
/// görseldir; değerler (canlı şeridi, iki bitkinin nemi, depo) kartın canlı
/// verisinden gelir ve görselin üstüne yazılır. Su deposu "Damla" maskotudur.
/// Bitki kartları görselde [_kes] çizgisinin altına [_bant] kadar uzatılır;
/// uzayan kısımda Manuel Sula ve Eşik Ayarla düğmeleri durur.
class EspDurumPage extends StatefulWidget {
  const EspDurumPage({super.key});

  @override
  State<EspDurumPage> createState() => _EspDurumPageState();
}

class _EspDurumPageState extends State<EspDurumPage> {
  static const _lacivert = Color(0xFF031440);
  static const _zemin = Color(0xFFFAF3E3);

  /// Arka plan görselinin tasarım ölçüsündeki yüksekliği (1408×2575 px → 390 genişlik).
  static const _gorselBoy = 2575 * 390 / 1408;

  /// Görselin kesildiği çizgi (saksıların hemen altı).
  static const _kes = 366.0;

  /// Bitki kartları bölgesi (şeridin altından kart sonuna kadar) bu oranda orantılı büyütülür ve
  /// iki kart ekranda ortalanır. [_kartBas]: büyütmenin başladığı satır; [_kartAlt]: kartın
  /// büyütülmemiş alt kenarı; [_ciftOrta]: görseldeki iki kartın ortak merkezi.
  static const _olcek = 1.06, _kartBas = 150.0, _kartAlt = _kes + 120 - 6, _ciftOrta = 190.45;

  /// Kartların altına eklenen bandın yüksekliği: kartlar büyüdükçe alttaki bölümler aşağı kayar.
  static const _bant = 120.0 + (_olcek - 1) * (_kartAlt - _kartBas);

  /// Görseldeki bitki kartlarının sol kenarı ve genişliği; kartın üst kenarı.
  static const _kartSol = {1: 30.5, 2: 197.8}, _kartEn = 152.6, _kartUst = 161.5, _kartIc = 7.0;

  Timer? _yenile, _replikSayac;
  SensorDurumu? _durum;
  String? _hata;
  bool _ilk = true, _blinkGonderiliyor = false;
  int _replik = 0;

  /// Komutu gönderilmekte olan bitkiler (sula / durdur).
  final _bekleyen = <int>{};

  /// Komut başarılı olunca kartın durumu gelene kadar (4 sn) düğme bu yerel değere göre çizilir.
  int? _yerelSulanan;
  DateTime? _yerelZaman;

  /// Eşikler; kullanıcı son 6 sn içinde değiştirdiyse yerel değer kullanılır.
  final _esik = <int, int>{1: 40, 2: 40};
  final _esikDokunma = <int, DateTime>{};

  @override
  void initState() {
    super.initState();
    // Kaydedilmiş son depo ölçümü, kart bağlanmadan önce de görünsün.
    YerelCihazService.yukle().then((_) {
      if (mounted) setState(() {});
    });
    _oku();
    _yenile = Timer.periodic(const Duration(seconds: 2), (_) => _oku());
    _replikSayac = Timer.periodic(const Duration(seconds: 5), (_) => setState(() => _replik++));
  }

  @override
  void dispose() {
    _yenile?.cancel();
    _replikSayac?.cancel();
    super.dispose();
  }

  Future<void> _oku() async {
    final r = await YerelCihazService.durum();
    if (!mounted) return;
    setState(() {
      _ilk = false;
      _hata = r.hata;
      if (r.hata == null) _durum = r.durum;
    });
    final d = r.hata == null ? r.durum : null;
    if (d != null && d.guncel) {
      unawaited(YerelCihazService.esikleriEsitle(d));
      for (final (ad, v) in [('depo', d.depoDoluluk), ('nem1', d.bitki1Nem), ('nem2', d.bitki2Nem)]) {
        if (v != null) await YerelCihazService.olcumKaydet(ad, v);
      }
    }
  }

  Future<void> _blink() async {
    HapticFeedback.lightImpact();
    setState(() => _blinkGonderiliyor = true);
    final h = await YerelCihazService.blink();
    if (!mounted) return;
    setState(() => _blinkGonderiliyor = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(h ?? 'Kart LED’i 5 kez yakıp söndürdü ✓')));
  }

  Future<void> _kodDegistir() async {
    _yenile?.cancel();
    await Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const EspYerelTestPage()));
  }

  bool get _canli => _hata == null && _durum != null && _durum!.guncel;

  int get _sulanan {
    final t = _yerelZaman;
    if (t != null && DateTime.now().difference(t).inSeconds < 4) return _yerelSulanan ?? 0;
    return _canli ? _durum!.sulananBitki : 0;
  }

  /// Kullanıcının istediği eşik önce gelir (kart çevrimdışıyken kaybolan komut
  /// [YerelCihazService.esikleriEsitle] ile yeniden gönderilir); yoksa kartın eşiği.
  int _esikDegeri(int bitki) {
    final t = _esikDokunma[bitki];
    final istenen = YerelCihazService.istenenEsik[bitki];
    final kart = _durum?.esik(bitki);
    if (t == null || DateTime.now().difference(t).inSeconds >= 6) {
      final v = istenen ?? kart;
      if (v != null) _esik[bitki] = v.clamp(5, 95);
    }
    return _esik[bitki]!;
  }

  void _bildir(String yazi) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(yazi)));

  Future<void> _sula(int bitki) async {
    if (_bekleyen.contains(bitki)) return;
    HapticFeedback.lightImpact();
    final durdur = _sulanan == bitki;
    setState(() => _bekleyen.add(bitki));
    String? h, uyari;
    if (durdur) {
      final c = await YerelCihazService.durdur();
      h = c.hata;
      uyari = c.uyari;
    } else {
      h = await YerelCihazService.sula(bitki);
    }
    if (!mounted) return;
    setState(() {
      _bekleyen.remove(bitki);
      if (h == null) {
        _yerelSulanan = durdur ? 0 : bitki;
        _yerelZaman = DateTime.now();
      }
    });
    if (uyari != null) {
      _uyariGoster(uyari);
      return;
    }
    _bildir(h ?? (durdur ? 'Sulama durduruldu' : "Bitki $bitki sulanıyor. Durdur'a basınca ya da 60 sn dolunca kapanır."));
  }

  void _uyariGoster(String yazi) => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded, color: Color(0xFFD9822B), size: 32),
          title: const Text('Otomatik sulama durduruldu'),
          content: Text(yazi),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tamam'))],
        ),
      );

  void _esikAc(int bitki) {
    // Bu sensöre bağlı bitki ve türünün kaynaklı eşiği (öneri olarak gösterilir).
    final bagli = context.read<PlantProvider>().plants.where((p) => p.iotEnabled && p.sensorIndex == bitki - 1).firstOrNull;
    final onerilen = bagli == null ? null : PlantDatabase.sulamaEsigi(bagli.latinName) ?? PlantDatabase.sulamaEsigi(bagli.name);
    esikSayfasiAc(
        context,
        bitki: bitki,
        deger: _esikDegeri(bitki),
        onerilen: onerilen,
        bitkiAdi: bagli?.name,
        onKaydet: (v) async {
          setState(() {
            _esik[bitki] = v;
            _esikDokunma[bitki] = DateTime.now();
          });
          final c = await YerelCihazService.esik(bitki, v);
          if (!mounted) return;
          if (c.hata != null) {
            _bildir('${c.hata} Eşik kaydedildi; kart bağlanınca gönderilecek.');
          } else if (c.sulamaBasladi) {
            _bildir('Bitki $bitki eşiği %$v. Nem eşiğin altında olduğu için sulama başladı.');
            _oku();
          } else {
            _bildir('Bitki $bitki eşiği %$v olarak kaydedildi');
          }
        },
      );
  }

  /// Arka plan görselinin [kaynak] satırından başlayan [boy] yüksekliğindeki dilimi, [ust] konumunda.
  Widget _dilim(double ust, double boy, double kaynak) => Positioned(
        left: 0,
        top: ust,
        width: 390,
        height: boy,
        child: ClipRect(
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(left: 0, top: -kaynak, width: 390, height: _gorselBoy, child: Image.asset('assets/esp/cihazim_zemin.webp', fit: BoxFit.fill)),
          ]),
        ),
      );

  /// Bitki kartını düğmelerin altına kadar uzatan zemin ve üstüne görseldeki kartın kesiti.
  List<Widget> _kartUzantisi(int no) {
    final sol = _kartSol[no]!;
    return [
      Positioned(
        left: sol,
        top: _kartUst,
        width: _kartEn,
        height: _kartAlt - _kartUst,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFFFAF0),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFF1E8D4)),
            boxShadow: const [BoxShadow(color: Color(0x557A5A30), blurRadius: 22, offset: Offset(0, 10), spreadRadius: -16)],
          ),
        ),
      ),
      Positioned(left: sol - 6, top: 149.85, width: 164.53, height: 217.99, child: Image.asset('assets/esp/cihazim_kart$no.webp', fit: BoxFit.fill)),
    ];
  }

  Widget _eylemler(int no) => Positioned(
        left: _kartSol[no]! + _kartIc,
        top: _kes + 8,
        width: _kartEn - 2 * _kartIc,
        child: BitkiEylemleri(
          bitki: no,
          sulaniyor: _sulanan == no,
          bekliyor: _bekleyen.contains(no),
          esik: _esikDegeri(no),
          onSula: () => _sula(no),
          onEsik: () => _esikAc(no),
        ),
      );

  /// Son ölçüm zamanı: bugünse "bugün 22:15", değilse "9 Ara 22:15".
  String _zaman(DateTime t) {
    final n = DateTime.now();
    final bugun = t.year == n.year && t.month == n.month && t.day == n.day;
    return bugun ? 'bugün ${DateFormat('HH:mm').format(t)}' : DateFormat('d MMM HH:mm', 'tr').format(t);
  }

  /// Nem etiketi için kısa zaman: bugünse "22:15", değilse "9 Ara".
  String _kisaZaman(DateTime t) {
    final n = DateTime.now();
    final bugun = t.year == n.year && t.month == n.month && t.day == n.day;
    return bugun ? DateFormat('HH:mm').format(t) : DateFormat('d MMM', 'tr').format(t);
  }

  TextStyle _ts(double boy, FontWeight w, Color c, {double h = 1}) => TextStyle(fontFamily: kLeafyFont, fontSize: boy, fontWeight: w, color: c, height: h);

  /// Canlı şeridindeki yazı ve renk.
  (String, Color) get _serit {
    if (_ilk) return ('Bağlanıyor…', const Color(0xFF6B7183));
    if (_hata != null) {
      final h = _hata!.contains('kodu yanlış') ? 'Eşleşme kodu yanlış, kodu yeniden gir' : 'Karta ulaşılamıyor';
      return (h, const Color(0xFFB3261E));
    }
    final d = _durum;
    if (d == null) return ('Kart bağlı, ilk ölçüm bekleniyor…', const Color(0xFF8A6100));
    if (!d.guncel) return ('Karttan bir süredir veri gelmiyor', const Color(0xFF8A6100));
    return ('Canlı • kart ${YerelCihazService.kimlik ?? ''}', const Color(0xFF2E7D32));
  }

  @override
  Widget build(BuildContext context) {
    final d = _durum;
    final canli = _hata == null && d != null && d.guncel;
    // Canlı ölçüm yoksa (kart bağlı değil ya da sensör o an ölçemedi) son kaydedilen değer gösterilir.
    final canliDepo = canli ? d.depoDoluluk : null;
    final depo = canliDepo ?? YerelCihazService.sonDepo;
    final depoZamani = YerelCihazService.sonDepoZamani;
    final asama = DamlaAsama.of(depo);
    final (seritYazi, seritRenk) = _serit;
    final kizgin = canli && (asama.no == 4 || asama.no == 5);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: _zemin,
        body: LayoutBuilder(builder: (context, k) {
          final olcek = k.maxWidth / 390;
          final boy = (k.maxHeight / olcek).clamp(_gorselBoy + _bant, 2200.0);
          return SingleChildScrollView(
            child: SizedBox(
              width: k.maxWidth,
              height: boy * olcek,
              child: GenisFit(
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: 390,
                  height: boy,
                  child: Stack(clipBehavior: Clip.none, children: [
                    // Arka plan: üst kısım, kartların uzadığı bant (görselin krem kısmından) ve alt kısım
                    _dilim(0, _kes, 0),
                    // Band görselin krem kısmından 100'lük parçalarla doldurulur.
                    for (var b = 0.0; b < _bant; b += 100) _dilim(_kes + b, (_bant - b).clamp(0, 100).toDouble(), _kes + 4),
                    _dilim(_kes + _bant, _gorselBoy - _kes, _kes),
                    _kartlar(d, canli),

                    // Öfke/kızgın aşamada ekran kenarı kırmızı yanar
                    if (kizgin)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                radius: 1.05,
                                colors: [Colors.transparent, const Color(0xFFFF3B2F).withValues(alpha: asama.no == 5 ? .32 : .14)],
                                stops: const [.72, 1],
                              ),
                            ),
                          ),
                        ),
                      ),

                    _dokun(22.7, 57.6, 38.5, 38, 19, 'Geri', () => Navigator.pop(context)),

                    // Canlı şeridi
                    Positioned(left: 43.1, top: 123.9, child: Container(width: 8.3, height: 8.3, decoration: BoxDecoration(color: seritRenk, shape: BoxShape.circle))),
                    Positioned(left: 61.5, top: 121.56, width: 255, child: Text(seritYazi, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(12.76, FontWeight.w700, seritRenk))),


                    // Su deposu: Damla
                    Positioned(left: 8, top: 368 + _bant, width: 200, height: 244, child: Opacity(opacity: canli || d != null ? 1 : .6, child: DamlaDepo(seviye: depo))),
                    Positioned(
                      left: 212,
                      top: 392 + _bant,
                      width: 156,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Su deposu', style: _ts(15, FontWeight.w800, _lacivert, h: 1.3)),
                        Text(depo == null ? '–' : '%${depo.round()}', style: _ts(44, FontWeight.w800, asama.no >= 4 && asama.no <= 6 ? asama.renk : _lacivert, h: 1.05)),
                        Text(depo != null && depoZamani != null ? 'son ölçüm · ${_zaman(depoZamani)}' : 'henüz ölçülmedi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _ts(depoZamani != null ? 11.5 : 12.5, FontWeight.w600, const Color(0xFF6B7183), h: 1.4)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: asama.zemin, borderRadius: BorderRadius.circular(999)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Container(width: 7, height: 7, decoration: BoxDecoration(color: asama.renk, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Text(asama.ad, style: _ts(11.5, FontWeight.w800, asama.renk, h: 1.2)),
                          ]),
                        ),
                      ]),
                    ),
                    Positioned(left: 210, top: 520 + _bant, width: 158, child: _balon(asama)),

                    // LED Blink (düğme görselin içinde; dokunma alanı üstte)
                    _dokun(29.4, 622.2 + _bant, 320.8, 52, 26, 'LED Blink', _blinkGonderiliyor ? null : _blink),
                    if (_blinkGonderiliyor)
                      const Positioned(left: 29.4, top: 622.2 + _bant, width: 320.8, height: 52, child: IgnorePointer(child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: _lacivert))))),
                    _dokun(118, 680 + _bant, 152, 44, 12, 'Eşleşme kodunu değiştir', _kodDegistir),
                  ]),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// İki bitki kartı (zemin şeridi, kart, nem yazısı, düğmeler), görsel koordinatlarında çizilip
  /// [_olcek] oranında büyütülür; çiftin merkezi ekranın ortasına gelir.
  Widget _kartlar(SensorDurumu? d, bool canli) {
    final m = Matrix4.diagonal3Values(_olcek, _olcek, 1)
      ..setTranslationRaw(195 - _ciftOrta * _olcek, _kartBas - _kartBas * _olcek, 0);
    return Positioned.fill(
      child: Transform(
        transform: m,
        child: Stack(clipBehavior: Clip.none, children: [
          // Görseldeki kartlar ve maskotlar da aynı oranda büyüsün diye arka planın bu şeridi yeniden
          // çizilir; üst kenarı yumuşakça kaybolur, böylece büyütülmemiş gökyüzüyle dikiş görünmez.
          Positioned(
            left: 0,
            top: _kartBas,
            width: 390,
            height: _kes - _kartBas,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00000000), Color(0xFF000000)],
                stops: [0, .06],
              ).createShader(r),
              child: ClipRect(child: Stack(clipBehavior: Clip.none, children: [
                Positioned(left: 0, top: -_kartBas, width: 390, height: _gorselBoy, child: Image.asset('assets/esp/cihazim_zemin.webp', fit: BoxFit.fill)),
              ])),
            ),
          ),
          ..._kartUzantisi(1),
          ..._kartUzantisi(2),
          _baslik(1),
          _baslik(2),
          ..._bitki(106.6, 1, canli ? d?.bitki1Nem : null, canli),
          ..._bitki(274.4, 2, canli ? d?.bitki2Nem : null, canli),
          _eylemler(1),
          _eylemler(2),
        ]),
      ),
    );
  }

  /// Bu sensöre (1 ya da 2) bağlı bitki; yoksa null.
  Plant? _bagliBitki(int no) =>
      context.watch<PlantProvider>().plants.where((p) => p.iotEnabled && p.sensorIndex == no - 1).firstOrNull;

  /// Kart görselindeki "Bitki N" başlığının üstüne, sensöre bağlı bitkinin adı yazılır.
  /// Bağlı bitki yoksa görseldeki "Bitki N" olduğu gibi kalır.
  Widget _baslik(int no) {
    final bitki = _bagliBitki(no);
    if (bitki == null) return const SizedBox.shrink();
    // Kart görseli 594 px genişliğinde, 164.53 birime çiziliyor; başlık görselde x 140–560, y 100–165.
    const k = 164.53 / 594;
    final sol = _kartSol[no]! - 6;
    return Positioned(
      left: sol + 140 * k,
      top: 149.85 + 100 * k,
      width: 420 * k,
      height: 65 * k,
      child: Semantics(
        label: 'Bitki $no: ${bitki.name}',
        child: ColoredBox(
          color: const Color(0xFFFFFAEE),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(bitki.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _ts(15, FontWeight.w800, _lacivert)),
          ),
        ),
      ),
    );
  }

  /// Bir bitkinin yüzdesi ve saksının altındaki etiket (görseldeki "Kuru" etiketinin üstüne çizilir).
  /// Canlı ölçüm yoksa son kaydedilen nem gösterilir; etikette o ölçümün zamanı yazar.
  List<Widget> _bitki(double merkez, int no, double? canliNem, bool canli) {
    final son = YerelCihazService.sonOlcum['nem$no'];
    // Kart canlıyken nem gelmiyorsa sensör takılı değil (ham değer 0): eski değeri gösterme.
    final sensorYok = canli && canliNem == null;
    final eski = !sensorYok && canliNem == null && son != null;
    final nem = sensorYok ? null : canliNem ?? son?.deger;
    final g = nem?.round();
    final (etiket, renk, zemin) = sensorYok
        ? ('Sensör yok', const Color(0xFFB3261E), const Color(0xFFFBE3E0))
        : eski
        ? ('son ${_kisaZaman(son.zaman)}', const Color(0xFF6B7183), const Color(0xFFF1ECE2))
        : g == null
        ? ('Ölçüm yok', const Color(0xFF6B7183), const Color(0xFFF1ECE2))
        : g < 30
            ? ('Kuru', const Color(0xFFD9822B), const Color(0xFFFEE3D0))
            : g > 70
                ? ('Çok ıslak', const Color(0xFF2F7CC4), const Color(0xFFDCEAF8))
                : ('İyi', const Color(0xFF3F8A22), const Color(0xFFE2F0D2));
    return [
      Positioned(
        left: merkez - 60,
        top: 240.18,
        width: 120,
        child: Text(g == null ? '–' : '%$g', textAlign: TextAlign.center, style: _ts(24.18, FontWeight.w800, _lacivert.withValues(alpha: canli && !eski ? 1 : .55))),
      ),
      Positioned(
        left: merkez - 50,
        top: 322.7,
        width: 100,
        height: 22.2,
        child: Center(
          child: Container(
            constraints: const BoxConstraints(minWidth: 48.2),
            height: 22.2,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: zemin,
              borderRadius: BorderRadius.circular(11.1),
              boxShadow: const [BoxShadow(color: Color(0x2E783C14), blurRadius: 2, offset: Offset(0, 1))],
            ),
            // Genişlik yazı kadar (en az görseldeki etiket kadar); "Kuru" görseldekiyle birebir örtüşür.
            child: Center(widthFactor: 1, child: Text(etiket, style: _ts(12.4, FontWeight.w800, renk))),
          ),
        ),
      ),
    ];
  }

  Widget _balon(DamlaAsama asama) {
    final (zemin, renk) = switch (asama.no) {
      5 => (const Color(0xFFE5281C), Colors.white),
      4 => (const Color(0xFFFFE6E1), const Color(0xFF8E1E12)),
      6 => (const Color(0xFF4A5566), Colors.white),
      _ => (Colors.white, const Color(0xFF10233F)),
    };
    final yazi = asama.replikler[_replik % asama.replikler.length];
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(left: -7, top: 22, child: Transform.rotate(angle: .785, child: Container(width: 14, height: 14, decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(2))))),
      Container(
        width: 158,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: zemin,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Color(0x3310233F), blurRadius: 22, offset: Offset(0, 10), spreadRadius: -14)],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(yazi, key: ValueKey(yazi), style: _ts(12.5, FontWeight.w700, renk, h: 1.35)),
        ),
      ),
    ]);
  }

  Widget _dokun(double l, double t, double w, double h, double r, String etiket, VoidCallback? onTap) => Positioned(
        left: l,
        top: t,
        width: w,
        height: h,
        child: Semantics(
          button: true,
          label: etiket,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(r),
            child: InkWell(borderRadius: BorderRadius.circular(r), onTap: onTap),
          ),
        ),
      );
}
