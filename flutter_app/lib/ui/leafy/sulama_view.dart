// Tasarım5 · sulama ekranları (web prototipi kalan.html): akıllı sulama paneli, canlı sulama, eşik ayarı
// ve ESP32'ye bağlanılamadığında. Veri sınıfları eski ekranlarla aynı (WSensor, WInsight).
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ak/watering_screens.dart' show WInsight, WSensor;
import 'akis_view.dart' show KopukFis;
import 'ana_sayfa_view.dart' show LeafyMenu;
import 'leafy_kit.dart';
import 'leafy_yuz.dart' show kLeafyNavy;

Widget _kutu(Color zemin, IconData ikon, Color renk) => Container(width: 42, height: 42, decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(14)), child: Icon(ikon, color: renk, size: 22));

Widget _kartSatir({required Widget ikon, required String baslik, String? alt, Widget? sag, Color zemin = kKartRenk, VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Material(
        color: zemin,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(children: [
              ikon,
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(baslik, style: lTs(15, FontWeight.w800, kLeafyNavy)),
                if (alt != null && alt.isNotEmpty) ...[const SizedBox(height: 2), Text(alt, style: lTs(12, FontWeight.w600, kGri, h: 1.35))],
              ])),
              if (sag != null) ...[const SizedBox(width: 8), sag],
            ]),
          ),
        ),
      ),
    );

/// Canlı göstergesi: yanıp sönen yeşil nokta + yazı.
class _Canli extends StatefulWidget {
  const _Canli(this.yazi);
  final String yazi;
  @override
  State<_Canli> createState() => _CanliState();
}

class _CanliState extends State<_Canli> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: const Color(0xFFE6F4C3), borderRadius: BorderRadius.circular(11)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          FadeTransition(opacity: Tween(begin: .3, end: 1.0).animate(_c), child: Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF4CB040), shape: BoxShape.circle))),
          const SizedBox(width: 6),
          Text(widget.yazi, style: lTs(11.5, FontWeight.w800, const Color(0xFF2F6B2A))),
        ]),
      );
}

Widget _sensorFoto(String? photo, File? file) => file != null
    ? ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.file(file, width: 84, height: 84, fit: BoxFit.cover))
    : Image.asset('assets/images/${photo ?? 'pothos'}.png', width: 92, height: 92, fit: BoxFit.contain);

/// 6 · Akıllı sulama paneli: Leafy'nin kararı, otomatik sulama, tatil modu, su özeti, sensör kartları.
class SulamaPaneliView extends StatelessWidget {
  const SulamaPaneliView({super.key, required this.host, required this.sensors, required this.decisionTitle, required this.decisionText, this.onNav, this.onBack, this.onAuto, this.insights = const [], this.vacation, this.vacationSub, this.onVacation, this.water});
  final String host, decisionTitle, decisionText;
  final List<WSensor> sensors;
  final List<WInsight> insights;
  final bool? vacation;
  final String? vacationSub;
  final VoidCallback? onVacation, onBack, onAuto;
  final (String, String)? water;
  final ValueChanged<int>? onNav;

  @override
  Widget build(BuildContext context) {
    final sulanacak = !decisionTitle.contains('gerekmiyor');
    final govde = LKaydir(cocuklar: [
      const SizedBox(height: 54),
      lBaslik('Akıllı Sulama', onBack),
      const SizedBox(height: 8),
      Center(child: _Canli('ESP32 bağlı · $host')),
      const SizedBox(height: 14),
      _kartSatir(
        ikon: _kutu(const Color(0xFFE3F4FB), Icons.water_drop_rounded, const Color(0xFF3DB2E0)),
        baslik: 'Otomatik sulama',
        alt: 'Nem eşiğin altına inince kendiliğinden sular',
        sag: Switch(value: true, onChanged: onAuto == null ? null : (_) => onAuto!(), activeTrackColor: const Color(0xFF4CB040), activeThumbColor: Colors.white),
      ),
      if (vacation != null) ...[
        const SizedBox(height: 10),
        _kartSatir(
          zemin: vacation! ? const Color(0xFFFFF1DE) : kKartRenk,
          ikon: _kutu(const Color(0xFFFFF1C9), Icons.beach_access_rounded, const Color(0xFF8A6400)),
          baslik: vacation! ? 'Tatil modu açık' : 'Tatil modu',
          alt: vacationSub ?? 'Evde yokken eşikleri yükseltir, bitkiler susamaz',
          sag: Switch(value: vacation!, onChanged: onVacation == null ? null : (_) => onVacation!(), activeTrackColor: const Color(0xFF4CB040), activeThumbColor: Colors.white),
        ),
      ],
      const SizedBox(height: 10),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          decoration: BoxDecoration(color: sulanacak ? const Color(0xFFFFF1DE) : const Color(0xFFEAF5DD), borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            ClipOval(child: Image.asset(sulanacak ? 'assets/takvim/uykulu.webp' : 'assets/takvim/gulen.webp', width: 46, height: 46, fit: BoxFit.cover)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(decisionTitle.replaceFirst('Sistem kararı: ', ''), style: lTs(14.5, FontWeight.w800, kLeafyNavy)),
              const SizedBox(height: 2),
              Text(decisionText, style: lTs(12, FontWeight.w600, sulanacak ? const Color(0xFF8A5A1E) : const Color(0xFF3D5A1E))),
            ])),
          ]),
        ),
      ),
      if (water != null) ...[
        const SizedBox(height: 10),
        _kartSatir(ikon: _kutu(const Color(0xFFE3F4FB), Icons.opacity_rounded, const Color(0xFF1F7FA8)), baslik: water!.$1, alt: water!.$2),
      ],
      for (final s in sensors) ...[const SizedBox(height: 12), _sensor(s)],
      for (final i in insights) ...[const SizedBox(height: 10), _icgoru(i)],
      const SizedBox(height: 12),
      Center(child: Text('10 saniyede bir yenileniyor', style: lTs(12, FontWeight.w700, kGri))),
      SizedBox(height: onNav != null ? 120 : 24),
    ]);
    if (onNav == null) return govde;
    return Stack(children: [govde, Positioned(left: 0, right: 0, bottom: 0, height: 105, child: LeafyMenu(aktif: 3, onNav: onNav!))]);
  }

  Widget _sensor(WSensor s) {
    final dusuk = s.moisture < s.threshold;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(color: kKartRenk, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x0F3F3319), blurRadius: 14, offset: Offset(0, 4))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('SENSÖR ${s.index}', style: lTs(11.5, FontWeight.w800, kGri)),
              Text(s.plant, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(19, FontWeight.w800, kLeafyNavy)),
              const SizedBox(height: 4),
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Text('%${s.moisture.round()}', style: lTs(42, FontWeight.w800, dusuk ? const Color(0xFFE2661F) : const Color(0xFF1F7FA8))),
                const SizedBox(width: 10),
                lDurumPil(s.warn ? 2 : 0),
              ]),
            ])),
            _sensorFoto(s.photo, s.file),
          ]),
          const SizedBox(height: 8),
          lNemCubugu(s.moisture, s.threshold),
          Padding(padding: const EdgeInsets.only(top: 4), child: Text('eşik %${s.threshold.round()}', style: lTs(11, FontWeight.w700, kGri))),
          const SizedBox(height: 8),
          Text(s.valve, style: lTs(12, FontWeight.w600, kGri)),
          const SizedBox(height: 10),
          Row(children: [
            lDokun(s.onWater, Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: const Color(0xFF1E2747), borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.water_drop_rounded, color: Colors.white, size: 18), const SizedBox(width: 6), Text('Manuel sula', style: lTs(13, FontWeight.w700, Colors.white))]),
            ), radius: 20, etiket: '${s.plant} manuel sula'),
            const SizedBox(width: 8),
            lDokun(s.onThreshold, Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: const Color(0xFFFFFDF5), borderRadius: BorderRadius.circular(20), border: Border.all(color: kLime, width: 2)),
              child: Text('Eşik ayarla', style: lTs(13, FontWeight.w700, kLeafyNavy)),
            ), radius: 20, etiket: '${s.plant} eşik ayarla'),
          ]),
        ]),
      ),
    );
  }

  Widget _icgoru(WInsight i) => _kartSatir(
        zemin: [const Color(0xFFE3F4FB), const Color(0xFFFFF1C9), const Color(0xFFFDE8E1)][i.severity.clamp(0, 2)],
        ikon: ClipOval(child: Image.asset(['assets/takvim/sakin.webp', 'assets/takvim/uykulu.webp', 'assets/takvim/kizgin.webp'][i.severity.clamp(0, 2)], width: 40, height: 40, fit: BoxFit.cover)),
        baslik: '${i.plant} · ${i.title}',
        alt: i.text,
        onTap: i.onAsk,
      );
}

/// Daire içinde dalgalanan su; yükseklik [oran] (0-1), [hedef] kesik çizgi.
class _SuDairesi extends StatefulWidget {
  const _SuDairesi({required this.oran, required this.hedef, required this.bitki});
  final double oran, hedef;
  final Widget bitki;
  @override
  State<_SuDairesi> createState() => _SuDairesiState();
}

class _SuDairesiState extends State<_SuDairesi> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        width: 280,
        height: 280,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x2E285A8C), blurRadius: 34, offset: Offset(0, 14))]),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: widget.oran.clamp(0, 1)),
            duration: const Duration(milliseconds: 900),
            builder: (_, o, __) => AnimatedBuilder(animation: _c, builder: (_, __) => CustomPaint(size: const Size(280, 280), painter: _Dalga(o, _c.value))),
          ),
          Positioned(left: 65, right: 65, bottom: 26, height: 190, child: widget.bitki),
          Positioned(left: 0, right: 0, bottom: 280 * widget.hedef.clamp(0, 1), child: Row(children: [
            Expanded(child: CustomPaint(size: const Size(double.infinity, 2), painter: _KesikCizgi())),
            Container(
              margin: const EdgeInsets.only(right: 44),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), borderRadius: BorderRadius.circular(6)),
              child: Text('hedef %${(widget.hedef * 100).round()}', style: lTs(11, FontWeight.w800, kLeafyNavy)),
            ),
          ])),
        ]),
      );
}

class _Dalga extends CustomPainter {
  _Dalga(this.oran, this.faz);
  final double oran, faz;

  @override
  void paint(Canvas canvas, Size s) {
    final y0 = s.height * (1 - oran);
    final p = Path()..moveTo(0, s.height);
    for (double x = 0; x <= s.width; x += 4) {
      p.lineTo(x, y0 + 5 * math.sin((x / 40 + faz) * 2 * math.pi));
    }
    p
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(p, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xD97CD3F2), Color(0xE63DB2E0)]).createShader(Offset.zero & s));
  }

  @override
  bool shouldRepaint(_Dalga old) => old.oran != oran || old.faz != faz;
}

class _KesikCizgi extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x660F1438)
      ..strokeWidth = 2;
    for (double x = 0; x < size.width; x += 9) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 5, size.width), 0), p);
    }
  }

  @override
  bool shouldRepaint(_KesikCizgi old) => false;
}

/// Dairenin üstünden düşen damlalar.
class _Damlalar extends StatefulWidget {
  const _Damlalar();
  @override
  State<_Damlalar> createState() => _DamlalarState();
}

class _DamlalarState extends State<_Damlalar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(children: [
          for (var i = 0; i < 5; i++)
            () {
              final t = (_c.value + i * .19) % 1;
              return Positioned(left: 14.0 + i * 22, top: 70 * t, child: Opacity(opacity: t < .2 ? t * 5 : 1 - t, child: Container(width: 7, height: 12, decoration: BoxDecoration(color: const Color(0xFF3DB2E0), borderRadius: BorderRadius.circular(6)))));
            }(),
        ]),
      );
}

/// 7 · Canlı sulama: bitki su dairesinin içinde, su hedefe doğru dalgalanarak yükselir.
class CanliSulamaView extends StatelessWidget {
  const CanliSulamaView({super.key, required this.plant, required this.sensorId, required this.start, required this.current, required this.target, required this.elapsed, required this.started, this.photo, this.file, this.onBack, this.onStop});
  final String plant, elapsed;
  final int sensorId;
  final double start, current, target;
  final bool started;
  final String? photo;
  final File? file;
  final VoidCallback? onBack, onStop;

  @override
  Widget build(BuildContext context) {
    Widget kutu(String a, String b, Color zemin, Color renk) => Expanded(child: Container(
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 12),
          decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a, style: lTs(11.5, FontWeight.w700, kGri)),
            const SizedBox(height: 3),
            Text(b, maxLines: 1, style: lTs(17, FontWeight.w800, renk)),
          ]),
        ));
    return LTuval(cocuk: (h) => Stack(clipBehavior: Clip.none, children: [
          Positioned(left: 0, right: 0, top: 54, child: SizedBox(height: 44, child: Stack(children: [
            lBaslik(started ? 'Sulanıyor' : 'Vana açılıyor', onBack),
            Positioned(right: 14, top: 9, child: _Canli('CANLI · Sensör $sensorId')),
          ]))),
          if (started) const Positioned(left: 135, top: 118, width: 120, height: 70, child: IgnorePointer(child: _Damlalar())),
          Positioned(left: 55, top: 160, child: _SuDairesi(
            oran: current / 100,
            hedef: target / 100,
            bitki: file != null ? ClipOval(child: Image.file(file!, fit: BoxFit.cover)) : Image.asset('assets/images/${photo ?? 'pothos'}.png', fit: BoxFit.contain),
          )),
          Positioned(left: 0, right: 0, top: 462, child: Column(children: [
            Text('%${current.round()}', style: lTs(56, FontWeight.w800, kLeafyNavy, h: 1)),
            const SizedBox(height: 8),
            Text('$plant · başlangıç %${start.round()} → hedef %${target.round()}', textAlign: TextAlign.center, style: lTs(14, FontWeight.w600, kGri)),
          ])),
          Positioned(left: 15, right: 15, top: 562, child: Row(children: [
            kutu('Vana $sensorId', started ? 'Açık' : 'Açılıyor', const Color(0xFFE3F4FB), const Color(0xFF1F7FA8)),
            const SizedBox(width: 8),
            kutu('Pompa', started ? 'Çalışıyor' : 'Bekliyor', const Color(0xFFE6F4C3), const Color(0xFF2F6B2A)),
            const SizedBox(width: 8),
            kutu('Süre', elapsed, kKartRenk, kLeafyNavy),
          ])),
          Positioned(left: 24, right: 24, top: 650, child: Text('Hedefe ulaşınca ya da süre dolunca kendiliğinden durur.', textAlign: TextAlign.center, style: lTs(12.5, FontWeight.w600, kGri))),
          Positioned(left: 15, right: 15, bottom: 26, child: lNavy('Sulamayı durdur', onStop, ikon: Container(width: 14, height: 14, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3))))),
        ]));
  }
}

/// Renkli ray üstünde sürüklenen eşik kaydırıcısı (%10-90).
class _EsikKaydirici extends StatelessWidget {
  const _EsikKaydirici({required this.deger, required this.onChanged});
  final double deger;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, k) {
        final w = k.maxWidth;
        void ayarla(double x) => onChanged((10 + 80 * (x / w).clamp(0, 1)).roundToDouble());
        final x = w * (deger - 10) / 80;
        return Semantics(
          slider: true,
          value: '%${deger.round()}',
          label: 'Nem eşiği',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => ayarla(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => ayarla(d.localPosition.dx),
            child: SizedBox(height: 44, child: Stack(clipBehavior: Clip.none, children: [
              Positioned(left: 0, right: 0, top: 17, height: 10, child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(5), gradient: const LinearGradient(colors: [Color(0xFFF5B82E), Color(0xFFB6E61F), Color(0xFF3DB2E0)], stops: [0, .45, 1])))),
              Positioned(left: x - 16, top: 6, child: Container(width: 32, height: 32, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: kLeafyNavy, width: 4), boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 3))]))),
            ])),
          ),
        );
      });
}

/// 8 · Eşik ayarı: büyük yüzde, renkli kaydırıcı, türe göre hazır ayarlar ve Leafy'nin önerisi.
class EsikView extends StatelessWidget {
  const EsikView({super.key, required this.sensor, required this.plant, required this.value, required this.onChanged, this.onCancel, this.onSave, this.saving = false});
  final int sensor;
  final String plant;
  final double value;
  final bool saving;
  final ValueChanged<double> onChanged;
  final VoidCallback? onCancel, onSave;

  static const _hazir = [('Kaktüs', 20.0), ('Sukulent', 30.0), ('Tropikal', 45.0), ('Eğrelti', 60.0)];

  String get _oneri {
    final v = value.round();
    if (v < 30) return 'Bu eşik kuru toprağı seven kaktüs ve sukulentler için uygun. Çoğu salon bitkisi için düşük kalır.';
    if (v <= 50) return 'Çoğu salon bitkisi için iyi bir aralık. Hedef nem eşiğin yaklaşık 20 puan üstüdür.';
    return 'Bu yüksek bir eşik; eğrelti gibi nemli toprak sevenler için uygun. Sukulentlerde kök çürümesine yol açabilir.';
  }

  @override
  Widget build(BuildContext context) => LKaydir(cocuklar: [
        const SizedBox(height: 54),
        lBaslik('Eşik Ayarı', onCancel),
        const SizedBox(height: 14),
        lKart(kKartRenk, [
          Text('SENSÖR $sensor', style: lTs(11.5, FontWeight.w800, kGri)),
          Text(plant, style: lTs(21, FontWeight.w800, kLeafyNavy)),
          const SizedBox(height: 22),
          Center(child: Text('%${value.round()}', style: lTs(54, FontWeight.w800, kLeafyNavy, h: 1))),
          const SizedBox(height: 6),
          Center(child: Text('Nem bu değerin altına düşünce sularım', style: lTs(13, FontWeight.w600, kGri))),
          const SizedBox(height: 14),
          _EsikKaydirici(deger: value, onChanged: onChanged),
          const SizedBox(height: 4),
          Row(children: [
            Expanded(child: Text('%10 · kuru sever', style: lTs(11.5, FontWeight.w700, kGri))),
            Text('%90 · nemli sever', style: lTs(11.5, FontWeight.w700, kGri)),
          ]),
        ]),
        const SizedBox(height: 10),
        lKart(kYesilKart, [
          lKartBaslik('Hazır ayarlar'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final h in _hazir)
              lDokun(() => onChanged(h.$2), Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: value.round() == h.$2.round() ? kLime : Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: value.round() == h.$2.round() ? kLime : const Color(0xFFE7E0CD), width: 1.5)),
                child: Text('${h.$1} · %${h.$2.round()}', style: lTs(12.5, FontWeight.w700, kLeafyNavy)),
              ), radius: 15),
          ]),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 34, height: 34, fit: BoxFit.cover)),
            const SizedBox(width: 10),
            Expanded(child: Text(_oneri, style: lTs(13, FontWeight.w600, const Color(0xFF3D5A1E), h: 1.5))),
          ]),
        ]),
        const SizedBox(height: 18),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: saving
            ? Container(height: 62, decoration: BoxDecoration(color: const Color(0xFF1E2747), borderRadius: BorderRadius.circular(31)), alignment: Alignment.center, child: const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white)))
            : lNavy('Kaydet', onSave)),
        Center(child: lDuz('Vazgeç', onCancel)),
        const SizedBox(height: 10),
      ]);
}

/// 9 · ESP32'ye bağlanılamadı: mavi kopuk fiş, adres alanı, yeniden bağlan, son bilinen değerler.
class CihazYokView extends StatelessWidget {
  const CihazYokView({super.key, required this.ip, required this.reconnecting, required this.demo, this.onNav, this.onBack, this.onReconnect});
  final TextEditingController ip;
  final bool reconnecting;
  final List<(String, String)> demo;
  final ValueChanged<int>? onNav;
  final VoidCallback? onBack, onReconnect;

  @override
  Widget build(BuildContext context) {
    final govde = LKaydir(cocuklar: [
      const SizedBox(height: 54),
      lBaslik('Akıllı Sulama', onBack),
      const SizedBox(height: 150, child: KopukFis(mavi: true)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(children: [
          Text('Sulama cihazına bağlanamadım', textAlign: TextAlign.center, style: lTs(23, FontWeight.w800, kLeafyNavy, h: 1.2)),
          const SizedBox(height: 6),
          Text('Telefon ile ESP32 aynı Wi-Fi ağında olmalı. Bağlanana kadar manuel sulama ve eşik ayarı kapalı.', textAlign: TextAlign.center, style: lTs(13.5, FontWeight.w600, kGri, h: 1.45)),
        ]),
      ),
      const SizedBox(height: 16),
      Padding(padding: const EdgeInsets.fromLTRB(19, 0, 19, 6), child: Text('ESP32 adresi', style: lTs(13, FontWeight.w700, kGri))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFEEE6D2), width: 1.5)),
          child: Row(children: [
            Text('http://', style: lTs(14, FontWeight.w600, kGri, aile: kMono)),
            Expanded(child: TextField(
              controller: ip,
              keyboardType: TextInputType.url,
              style: lTs(15, FontWeight.w600, kLeafyNavy, aile: kMono),
              decoration: const InputDecoration(isCollapsed: true, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false),
            )),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: reconnecting
          ? Container(height: 62, decoration: BoxDecoration(color: const Color(0xFF1E2747), borderRadius: BorderRadius.circular(31)), alignment: Alignment.center, child: const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white)))
          : lNavy('Yeniden bağlan', onReconnect, ikon: const Icon(Icons.wifi_rounded, color: Colors.white))),
      if (demo.isNotEmpty) ...[
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.fromLTRB(19, 0, 19, 6),
          child: Row(children: [
            Text('Son bilinen değerler', style: lTs(13, FontWeight.w700, kGri)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Opacity(opacity: .6, child: Row(children: [
            for (var i = 0; i < demo.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: Container(
                padding: const EdgeInsets.fromLTRB(12, 11, 10, 12),
                decoration: BoxDecoration(color: kKartRenk, borderRadius: BorderRadius.circular(18)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(demo[i].$1, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(11.5, FontWeight.w700, kGri)),
                  const SizedBox(height: 3),
                  Text(demo[i].$2, style: lTs(21, FontWeight.w800, kLeafyNavy)),
                ]),
              )),
            ],
          ])),
        ),
      ],
      SizedBox(height: onNav != null ? 120 : 24),
    ]);
    if (onNav == null) return govde;
    return Stack(children: [govde, Positioned(left: 0, right: 0, bottom: 0, height: 105, child: LeafyMenu(aktif: 3, onNav: onNav!))]);
  }
}
