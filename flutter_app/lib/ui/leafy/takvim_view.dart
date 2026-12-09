// Tasarım5 · 05 Bitki Takvimim (referans "image 1", 5. ekran): gökyüzü zemininde ay seçici, her günün bakım
// durumunu gösteren yüzler ve altta Leafy'nin konuştuğu çayır. Yüzler ve çayır referanstan 4× büyütülerek
// kesildi (tasarim_tasarim5/takvim, araclar/takvim_yuz_kes.py); yazılar düzenlenebilir.
// Tasarım 390 birim genişlikte. "Sığdır" görünümünde ızgara ekran yüksekliğine göre küçülür ve takvim, çayır ve
// alt menü tek ekrana sığar; "Geniş" görünüm referansın ölçüleridir (satır arttıkça aşağı uzar).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ana_sayfa_view.dart' show LeafyMenu;
import 'leafy_yuz.dart' show kLeafyFont, kLeafyNavy;
import '../genis_fit.dart';

const _gunRenk = Color(0xFF3A4060);
const _tarihRenk = Color(0xFF2A2F45);
const _yesil = Color(0xFF1F7A3C);
const _turuncu = Color(0xFFF2762E);

/// Takvimden açılan alt sayfaların krem zemini.
const kTakvimSayfaRenk = Color(0xFFFEF7E8);

TextStyle _ts(double size, FontWeight w, Color c, {double? h}) => TextStyle(fontFamily: kLeafyFont, fontSize: size, fontWeight: w, color: c, height: h);

/// Bir günün yüzü (assets/takvim/<ad>.webp).
enum GunYuzu {
  elma('Tüm bakımlar yapıldı'),
  gulen('Bugünün görevleri bekliyor'),
  mavi('Sulandı'),
  papatya('Gübre verildi'),
  bulut('Budama ya da saksı değişimi'),
  gunes('Fotoğraf eklendi'),
  yaprak('Not ya da kendi görevin yapıldı'),
  sakin('Sakin gün, iş yoktu'),
  pembe('Tedavi sürüyor'),
  uykulu('Görev geç yapıldı'),
  kizgin('Görev yapılmadı'),
  bos('Henüz gelmedi');

  const GunYuzu(this.anlam);
  final String anlam;

  String? get asset => this == bos ? null : 'assets/takvim/$name.webp';
}

class TakvimView extends StatelessWidget {
  const TakvimView({
    super.key,
    required this.ayEtiketi,
    required this.ilkGun,
    required this.gunSayisi,
    required this.yuzler,
    required this.balon,
    this.bugun = 0,
    this.gecmisAy = false,
    this.leafyKizgin = false,
    this.sigdir = true,
    this.noktalar = const {},
    this.onNav,
    this.onBack,
    this.onMenu,
    this.onPrev,
    this.onNext,
    this.onGun,
  });

  /// "2026.02"
  final String ayEtiketi;

  /// Ayın ilk gününün haftadaki yeri (1 Pzt … 7 Paz).
  final int ilkGun;
  final int gunSayisi;

  /// Gün → yüz; olmayan gün boş daire.
  final Map<int, GunYuzu> yuzler;

  /// Leafy'nin balonu, en fazla iki satır ("Harika gidiyorsun!\nBu ay 18 gün bakım yaptın!").
  final String balon;

  /// Bu ay içindeyse bugünün günü, değilse 0.
  final int bugun;

  /// Gösterilen ay geçmişte mi (bütün tarihler koyu yazılır).
  final bool gecmisAy;

  /// Dünden kalan görev var: Leafy kızgın, balon kırmızı.
  final bool leafyKizgin;

  /// true: tek ekrana sığan sıkı düzen, false: referans ölçüleri.
  final bool sigdir;

  /// Kullanıcının eklediği görevi olan günler (yüzün köşesinde turuncu nokta).
  final Set<int> noktalar;

  /// Alt menü sekmesi olarak açıldıysa (null değilse) altta Leafy menüsü çizilir.
  final ValueChanged<int>? onNav;

  /// null ise geri düğmesi gizlenir (sekme hâli).
  final VoidCallback? onBack, onMenu, onPrev, onNext;
  final ValueChanged<int>? onGun;

  static const _gunler = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  static const _kenar = 11.0, _sutun = (390 - 2 * _kenar) / 7;
  static const _sahneH = 268.0; // assets/takvim/cayir.webp (üstteki boş gökyüzü kırpılmış)

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: const Color(0xFFA2D7FE),
        body: LayoutBuilder(builder: (context, c) {
          final s = c.maxWidth / 390;
          final menuH = onNav == null ? 0.0 : 97 + mq.padding.bottom / s; // tasarım birimi
          final gorunen = c.maxHeight / s - menuH;
          final o = _Olcu.hesapla(sigdir: sigdir, satirlar: ((ilkGun - 1 + gunSayisi) / 7).ceil(), gorunen: gorunen);
          final liste = SingleChildScrollView(
            padding: EdgeInsets.only(bottom: menuH * s),
            child: SizedBox(
              width: c.maxWidth,
              height: o.h * s,
              child: GenisFit(
                fit: BoxFit.fitWidth,
                alignment: Alignment.topCenter,
                child: SizedBox(width: 390, height: o.h, child: _icerik(o)),
              ),
            ),
          );
          if (onNav == null) return liste;
          return Stack(children: [
            Positioned.fill(child: liste),
            Positioned(left: 0, right: 0, bottom: 0, height: (menuH + 8) * s, child: GenisFit(
              fit: BoxFit.fitWidth,
              alignment: Alignment.bottomCenter,
              child: SizedBox(width: 390, height: menuH + 8, child: LeafyMenu(aktif: 3, onNav: onNav!)),
            )),
          ]);
        }),
      ),
    );
  }

  Widget _icerik(_Olcu o) {
    final sahneY = o.h - _sahneH;
    final k = o.sigdir;
    double st(double y) => (y / o.h).clamp(0, 1);
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Color(0xFF77B4FF), Color(0xFF8DC6FB), Color(0xFF98D6FF), Color(0xFFA2D7FE), Color(0xFFA2D7FE)],
        stops: [0, st(k ? 170 : 190), st(k ? 340 : 380), st(k ? 560 : 615), 1],
      )))),
      Positioned(left: 0, top: sahneY, width: 390, height: _sahneH, child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        child: Image.asset(
          leafyKizgin ? 'assets/takvim/cayir_kizgin.webp' : 'assets/takvim/cayir.webp',
          key: ValueKey(leafyKizgin),
          width: 390,
          height: _sahneH,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
        ),
      )),
      // üst çubuk
      if (onBack != null)
        Positioned(left: k ? 16 : 22, top: k ? 44 : 61, child: _dokun(onBack, Container(
          width: k ? 40 : 45,
          height: k ? 40 : 45,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .35), borderRadius: BorderRadius.circular(13)),
          child: Icon(Icons.arrow_back_ios_new_rounded, size: k ? 17 : 19, color: kLeafyNavy),
        ), radius: 13, etiket: 'Geri')),
      Positioned(left: 80, right: 80, top: k ? 52 : 69, child: Text('Bitki Takvimim', textAlign: TextAlign.center, style: _ts(k ? 21 : 22, FontWeight.w800, kLeafyNavy))),
      Positioned(left: 327, top: k ? 44 : 62, child: _dokun(onMenu, SizedBox(width: 44, height: 44, child: Center(child: _Noktalar(k ? 6 : 6.4))), radius: 22, etiket: 'Menü')),
      // ay seçici
      Positioned(
        left: k ? 92 : 82,
        top: k ? 94 : 125,
        width: k ? 206 : 226,
        height: k ? 40 : 46,
        child: Container(
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .33), borderRadius: BorderRadius.circular(23)),
          child: Row(children: [
            _dokun(onPrev, SizedBox(width: 44, height: 46, child: Icon(Icons.chevron_left_rounded, size: k ? 22 : 24, color: const Color(0xFF3B4A80))), radius: 23, etiket: 'Önceki ay'),
            Expanded(child: Text(ayEtiketi, textAlign: TextAlign.center, style: _ts(k ? 22 : 25, FontWeight.w800, kLeafyNavy))),
            _dokun(onNext, SizedBox(width: 44, height: 46, child: Icon(Icons.chevron_right_rounded, size: k ? 22 : 24, color: const Color(0xFF3B4A80))), radius: 23, etiket: 'Sonraki ay'),
          ]),
        ),
      ),
      for (var i = 0; i < 7; i++)
        Positioned(left: _kenar + i * _sutun, top: k ? 146 : 194, width: _sutun, child: Text(_gunler[i], textAlign: TextAlign.center, style: _ts(k ? 13 : 14, FontWeight.w500, _gunRenk))),
      for (var d = 1; d <= gunSayisi; d++) ..._gun(d, o),
      // Leafy'nin balonu: balon zemini çayır görselinde, yazı burada.
      Positioned(left: 44, top: sahneY + (k ? 79 : 78), width: 182, height: 44, child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: Text(balon, maxLines: 2, style: leafyKizgin
            ? _ts(k ? 15.5 : 16, FontWeight.w700, const Color(0xFFB3261E), h: 21 / 15.5)
            : _ts(k ? 15.5 : 16, FontWeight.w500, const Color(0xFF1C2036), h: 21 / 15.5)),
      )),
      Positioned(left: 46, top: sahneY + (k ? 125 : 127), width: 16, height: 18, child: Image.asset('assets/takvim/filiz.webp', fit: BoxFit.contain)),
    ]);
  }

  List<Widget> _gun(int d, _Olcu o) {
    final i = ilkGun - 1 + d - 1;
    final cx = _kenar + (i % 7 + .5) * _sutun;
    final cy = o.ilkMerkez + (i ~/ 7) * o.satir;
    final cap = o.cap, kutu = cap * 200 / 131; // kesimler 200 px, gövde çapı 131 px
    final yuz = yuzler[d] ?? GunYuzu.bos;
    final soluk = !gecmisAy && (bugun == 0 || d > bugun);
    final tarihY = cy + cap / 2 + (o.sigdir ? 3 : 13);
    final pilW = o.sigdir ? 34.0 : 38.0, pilH = o.sigdir ? 16.0 : 18.0;
    return [
      Positioned(left: cx - kutu / 2, top: cy - kutu / 2, width: kutu, height: kutu, child: IgnorePointer(child: yuz.asset == null
          ? Center(child: Container(width: cap, height: cap, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .32))))
          : Image.asset(yuz.asset!, fit: BoxFit.fill, filterQuality: FilterQuality.medium))),
      if (noktalar.contains(d))
        Positioned(left: cx + cap / 2 - 7, top: cy - cap / 2 - 1, child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: _turuncu, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
        )),
      Positioned(left: cx - 22, top: tarihY, width: 44, height: pilH, child: Center(child: d == bugun
          ? Container(
              width: pilW,
              height: pilH,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _yesil, borderRadius: BorderRadius.circular(pilH / 2)),
              child: Text('$d', style: _ts(o.sigdir ? 12 : 12.5, FontWeight.w800, Colors.white, h: 1)),
            )
          : Text('$d', style: _ts(o.sigdir ? 12 : 12.5, FontWeight.w600, soluk ? const Color(0xFF7F8AA6) : _tarihRenk, h: 1)))),
      Positioned(left: cx - _sutun / 2, top: cy - cap / 2 - 6, width: _sutun, height: o.satir, child: Semantics(
        button: true,
        label: '$d. gün, ${yuz.anlam}${noktalar.contains(d) ? ', senin görevin var' : ''}',
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onGun == null ? null : () => onGun!(d)),
      )),
    ];
  }

  static Widget _dokun(VoidCallback? onTap, Widget child, {double radius = 12, String? etiket}) {
    final w = Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(radius), child: child));
    return etiket == null ? w : Semantics(button: true, label: etiket, child: w);
  }
}

/// Izgara ölçüleri: sıkı düzende satır ve yüz boyu ekrana göre hesaplanır.
class _Olcu {
  const _Olcu({required this.sigdir, required this.satir, required this.cap, required this.ilkMerkez, required this.h});
  final bool sigdir;
  final double satir, cap, ilkMerkez, h;

  static const _izgara = 166.0, _ortusme = 34.0, _sahneH = TakvimView._sahneH;

  static _Olcu hesapla({required bool sigdir, required int satirlar, required double gorunen}) {
    if (sigdir) {
      final satir = ((gorunen - _izgara - (_sahneH - _ortusme)) / satirlar).clamp(62.0, 102.0);
      final cap = math.min(48.0, satir - 24);
      final h = math.max(gorunen, _izgara + satirlar * satir - _ortusme + _sahneH);
      return _Olcu(sigdir: true, satir: satir, cap: cap, ilkMerkez: _izgara + cap / 2 + 2, h: h);
    }
    // Referans ölçüleri: ilk satır merkezi 258, satır aralığı 102, çayır en erken 626'da başlar (kırpılmış görselde +50).
    final sahne = math.max(626.0, 258 + (satirlar - 1) * 102.0 + 62);
    return _Olcu(sigdir: false, satir: 102, cap: 48, ilkMerkez: 258, h: math.max(gorunen, sahne + 318));
  }
}

class _Noktalar extends StatelessWidget {
  const _Noktalar(this.cap);
  final double cap;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 4.5),
          Container(width: cap, height: cap, decoration: const BoxDecoration(color: kLeafyNavy, shape: BoxShape.circle)),
        ],
      ]);
}

/// Gün sayfasındaki bir görevin durumu.
enum IsDurumu { yapildi, bekliyor, kacirildi, planli }

/// Gün sayfasında bir görev satırı.
class TakvimIs {
  const TakvimIs({required this.baslik, required this.alt, required this.durum, this.tur = 'water', this.onTik, this.onSil});
  final String baslik, alt;
  final IsDurumu durum;

  /// water | fertilize | prune | repot | leaf | other | check: simge ve rengi belirler.
  final String tur;

  /// Bekleyen görevi tikler ya da kaçırılanı "Aslında yaptım" diye işaretler.
  final VoidCallback? onTik;

  /// Planlı kullanıcı görevini siler.
  final VoidCallback? onSil;
}

/// Güne dokununca açılan alt sayfa: günün yüzü, anlamı, görevler ve "+ Görev ekle".
class TakvimGunSayfasi extends StatelessWidget {
  const TakvimGunSayfasi({super.key, required this.baslik, required this.yuz, required this.isler, this.ipucu, this.onEkle});
  final String baslik;
  final GunYuzu yuz;
  final List<TakvimIs> isler;

  /// Listenin altındaki kısa açıklama (ör. "Yapılmayan görevler ertesi güne taşınır.").
  final String? ipucu;

  /// null değilse "+ Görev ekle" düğmesi gösterilir (bugün ve sonrası).
  final VoidCallback? onEkle;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            SizedBox(width: 56, height: 56, child: _yuzResmi(yuz, 36)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(baslik, style: _ts(18, FontWeight.w800, kLeafyNavy)),
              const SizedBox(height: 2),
              Text(yuz.anlam, style: _ts(13.5, FontWeight.w500, const Color(0xFF6B7088))),
            ])),
          ]),
          const SizedBox(height: 14),
          if (isler.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Text('Bu gün için görev yok', textAlign: TextAlign.center, style: _ts(14, FontWeight.w600, const Color(0xFF6B7088))),
            ),
          for (final g in isler) Padding(padding: const EdgeInsets.only(bottom: 8), child: isSatiri(g)),
          if (onEkle != null)
            Material(
              color: const Color(0xFFF6FAF0),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFC9D9B8), width: 2)),
              child: InkWell(
                onTap: onEkle,
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Text('+ Görev ekle', textAlign: TextAlign.center, style: _ts(14.5, FontWeight.w700, const Color(0xFF2F6B2A))),
                ),
              ),
            ),
          if (ipucu != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(ipucu!, style: _ts(12.5, FontWeight.w500, const Color(0xFF8A8FA3))),
            ),
        ]),
      ),
    );
  }
}

/// Görev satırı (gün sayfası ve form önizlemesi).
Widget isSatiri(TakvimIs g) {
  final (renk, zemin, simge) = switch (g.tur) {
    'water' => (const Color(0xFF3E8EDB), const Color(0xFFE3EFFB), Icons.water_drop_rounded),
    'fertilize' || 'prune' => (const Color(0xFF4E9A2E), const Color(0xFFE6F1DF), Icons.eco_rounded),
    'check' => (const Color(0xFFD9542E), const Color(0xFFFDE8E1), Icons.healing_rounded),
    _ => (const Color(0xFFE07B24), const Color(0xFFFFF0DD), Icons.event_note_rounded),
  };
  final Widget sag = switch (g.durum) {
    IsDurumu.yapildi => Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: _yesil, borderRadius: BorderRadius.circular(9)),
        child: const Icon(Icons.check_rounded, color: Colors.white, size: 20),
      ),
    IsDurumu.bekliyor => Semantics(
        button: true,
        label: 'Yapıldı olarak işaretle',
        child: InkWell(
          onTap: g.onTik,
          borderRadius: BorderRadius.circular(9),
          child: Container(width: 30, height: 30, decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: const Color(0xFFB9BDCB), width: 2))),
        ),
      ),
    IsDurumu.kacirildi => TextButton(
        onPressed: g.onTik,
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFFEFF5E6),
          foregroundColor: _yesil,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: const Size(0, 34),
          shape: const StadiumBorder(),
        ),
        child: Text('Aslında yaptım', style: _ts(13, FontWeight.w700, _yesil)),
      ),
    IsDurumu.planli => g.onSil != null
        ? IconButton(onPressed: g.onSil, tooltip: 'Görevi sil', icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFA6ABBC)))
        : Text('Planlı', style: _ts(13, FontWeight.w600, const Color(0xFF8A8FA3))),
  };
  final gecikti = g.durum != IsDurumu.yapildi && (g.durum == IsDurumu.kacirildi || g.alt.contains('taşındı'));
  return Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
    child: Row(children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(color: zemin, shape: BoxShape.circle), child: Icon(simge, color: renk, size: 20)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(g.baslik, style: _ts(14.5, FontWeight.w700, g.durum == IsDurumu.yapildi ? const Color(0xFF8C92A6) : kLeafyNavy).copyWith(
          decoration: g.durum == IsDurumu.yapildi ? TextDecoration.lineThrough : null,
          decorationColor: const Color(0xFF9AA0B4),
        )),
        Text(g.alt, style: _ts(12.5, FontWeight.w500, gecikti ? const Color(0xFFD9822B) : const Color(0xFF7A7F93))),
      ])),
      const SizedBox(width: 8),
      sag,
    ]),
  );
}

/// Eklenebilir görev türleri: (kod, düğme adı).
const kGorevTurleri = [('water', 'Sula'), ('fertilize', 'Gübrele'), ('prune', 'Buda'), ('repot', 'Saksı değiştir'), ('leaf', 'Yaprak sil'), ('other', 'Diğer')];
const kGorevTekrar = [('bir', 'Bir kez'), ('hafta', 'Her hafta'), ('ay', 'Her ay')];

/// Görev ekleme formu: bitki, görev türü (Diğer'de metin) ve tekrar seçilir.
class TakvimGorevFormu extends StatefulWidget {
  const TakvimGorevFormu({super.key, required this.gunEtiketi, required this.bitkiler, required this.adlandir, required this.onEkle, this.onVazgec});

  /// "Bugün", "19 Ekim Pazartesi"
  final String gunEtiketi;

  /// (bitki kimliği, adı)
  final List<(String, String)> bitkiler;

  /// Görev adı: (bitki kimliği, tür, metin) → "Monstera'nın yapraklarını sil".
  final String Function(String bitki, String tur, String metin) adlandir;
  final void Function(String bitki, String tur, String metin, String tekrar) onEkle;
  final VoidCallback? onVazgec;

  @override
  State<TakvimGorevFormu> createState() => _TakvimGorevFormuState();
}

class _TakvimGorevFormuState extends State<TakvimGorevFormu> {
  late String _bitki = widget.bitkiler.first.$1;
  String _tur = 'water', _tekrar = 'bir';
  final _metin = TextEditingController();

  @override
  void dispose() {
    _metin.dispose();
    super.dispose();
  }

  Widget _cipler(List<(String, String)> secenekler, String secili, ValueChanged<String> sec) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (k, ad) in secenekler)
          Semantics(
            selected: k == secili,
            button: true,
            child: Material(
              color: k == secili ? const Color(0xFF1F2A4A) : Colors.white,
              shape: StadiumBorder(side: BorderSide(color: k == secili ? const Color(0xFF1F2A4A) : const Color(0xFFE2DBC8), width: 1.5)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => sec(k),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Text(ad, style: _ts(14, FontWeight.w600, k == secili ? Colors.white : kLeafyNavy)),
                ),
              ),
            ),
          ),
      ]);

  Widget _baslik(String s) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 8),
        child: Text(s, style: _ts(12, FontWeight.w700, const Color(0xFF6B7088)).copyWith(letterSpacing: .7)),
      );

  @override
  Widget build(BuildContext context) {
    final metin = _metin.text.trim();
    final hazir = _tur != 'other' || metin.isNotEmpty;
    final onizleme = hazir ? widget.adlandir(_bitki, _tur, metin) : 'Görevi yaz';
    final tekrarAd = const {'bir': '', 'hafta': ' · her hafta', 'ay': ' · her ay'}[_tekrar]!;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 18 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Text('Görev ekle', style: _ts(18, FontWeight.w800, kLeafyNavy)),
          Text(widget.gunEtiketi, style: _ts(13.5, FontWeight.w500, const Color(0xFF6B7088))),
          _baslik('BİTKİ'),
          _cipler(widget.bitkiler, _bitki, (v) => setState(() => _bitki = v)),
          _baslik('GÖREV'),
          _cipler(kGorevTurleri, _tur, (v) => setState(() => _tur = v)),
          if (_tur == 'other')
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: TextField(
                controller: _metin,
                autofocus: true,
                maxLength: 40,
                onChanged: (_) => setState(() {}),
                style: _ts(15, FontWeight.w500, kLeafyNavy),
                decoration: InputDecoration(
                  hintText: 'Örn. Yapraklarını nemlendir',
                  counterText: '',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2DBC8), width: 1.5)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2DBC8), width: 1.5)),
                ),
              ),
            ),
          _baslik('TEKRAR'),
          _cipler(kGorevTekrar, _tekrar, (v) => setState(() => _tekrar = v)),
          const SizedBox(height: 16),
          isSatiri(TakvimIs(baslik: onizleme, alt: 'Önizleme$tekrarAd', durum: IsDurumu.bekliyor, tur: _tur)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: widget.onVazgec ?? () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50), shape: const StadiumBorder(), side: const BorderSide(color: Color(0xFFD8D1BE), width: 1.5)),
              child: Text('Vazgeç', style: _ts(15, FontWeight.w700, kLeafyNavy)),
            )),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(
              onPressed: hazir ? () => widget.onEkle(_bitki, _tur, metin, _tekrar) : null,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 50), shape: const StadiumBorder(), backgroundColor: const Color(0xFF1A2342)),
              child: Text('Ekle', style: _ts(15, FontWeight.w700, Colors.white)),
            )),
          ]),
        ]),
      ),
    );
  }
}

/// ••• menüsü: bugüne görev ekle, yüzlerin anlamı, görünüm (Sığdır / Geniş).
class TakvimMenu extends StatelessWidget {
  const TakvimMenu({super.key, required this.sigdir, this.onGorevEkle, this.onYuzler, this.onGorunum});
  final bool sigdir;
  final VoidCallback? onGorevEkle, onYuzler;
  final ValueChanged<bool>? onGorunum;

  Widget _satir(Widget simge, String ad, VoidCallback? onTap, {Widget? sag}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                SizedBox(width: 30, height: 30, child: Center(child: simge)),
                const SizedBox(width: 12),
                Expanded(child: Text(ad, style: _ts(15, FontWeight.w700, kLeafyNavy))),
                if (sag != null) sag,
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _satir(const Icon(Icons.add_rounded, color: Color(0xFF2F6B2A), size: 26), 'Bugüne görev ekle', onGorevEkle),
          _satir(Image.asset('assets/takvim/gulen.webp'), 'Günlerin yüzleri ne anlatıyor?', onYuzler),
          _satir(
            const Icon(Icons.fit_screen_rounded, color: Color(0xFF3B4A80)),
            'Görünüm',
            null,
            sag: SegmentedButton<bool>(
              segments: const [ButtonSegment(value: true, label: Text('Sığdır')), ButtonSegment(value: false, label: Text('Geniş'))],
              selected: {sigdir},
              showSelectedIcon: false,
              onSelectionChanged: (v) => onGorunum?.call(v.first),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Menüden açılan yüz açıklamaları.
class TakvimAciklama extends StatelessWidget {
  const TakvimAciklama({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Günlerin yüzleri', style: _ts(18, FontWeight.w800, kLeafyNavy)),
          const SizedBox(height: 4),
          Text('Görev yapılmayan gün kızar, görev ertesi güne taşınır.', style: _ts(13, FontWeight.w500, const Color(0xFF6B7088))),
          const SizedBox(height: 12),
          Wrap(runSpacing: 4, children: [
            for (final y in GunYuzu.values)
              FractionallySizedBox(
                widthFactor: .5,
                child: Row(children: [
                  SizedBox(width: 46, height: 46, child: _yuzResmi(y, 28)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(y.anlam, style: _ts(13, FontWeight.w600, _tarihRenk))),
                ]),
              ),
          ]),
        ]),
      ),
    );
  }
}

Widget _yuzResmi(GunYuzu y, double bos) => y.asset == null
    ? Center(child: Container(width: bos, height: bos, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFDCEAF8))))
    : Image.asset(y.asset!, fit: BoxFit.contain);
