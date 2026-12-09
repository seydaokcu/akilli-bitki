// Tasarım5 · bitki ekranları (web prototipi kalan.html): bitki detayı, Tümünü Gör, bitki ekleme,
// "bitki eklendi" ve hiç bitki yokken çıkan boş raf. Veri sınıfları eski ekranlarla aynı.
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ak/detail_screen.dart' show DetailAnalysis, DetailBar, DetailEvent;
import '../ak/profile_screen.dart' show PlantListItem;
import '../ak/watering_screens.dart' show WInsight;
import 'ana_sayfa_view.dart' show LeafyMenu;
import 'leafy_kit.dart';
import 'leafy_yuz.dart' show kLeafyNavy;
import '../genis_fit.dart';

/// Kaydırılan içerik + altta sabit düğme şeridi (390 genişliğe ölçeklenir).
class _AltliKaydir extends StatelessWidget {
  const _AltliKaydir({required this.cocuklar, required this.alt});
  final List<Widget> cocuklar;
  final Widget alt;
  static const altBoy = 100.0;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: kKrem,
          body: LayoutBuilder(builder: (context, k) {
            final s = k.maxWidth / 390;
            final alt0 = MediaQuery.of(context).padding.bottom;
            return Stack(children: [
              SingleChildScrollView(
                padding: EdgeInsets.only(bottom: altBoy * s + alt0),
                child: GenisFit(fit: BoxFit.fitWidth, alignment: Alignment.topCenter, child: SizedBox(width: 390, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cocuklar))),
              ),
              Positioned(left: 0, right: 0, bottom: alt0, child: GenisFit(fit: BoxFit.fitWidth, alignment: Alignment.bottomCenter, child: SizedBox(width: 390, child: lAltSerit(alt)))),
            ]);
          }),
        ),
      );
}

Widget _satir({required Widget ikon, required String baslik, String? alt, Widget? sag, Color zemin = kKartRenk, VoidCallback? onTap}) => Padding(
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

Widget _ikonKutu(Color zemin, IconData ikon, Color renk) => Container(width: 42, height: 42, decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(14)), child: Icon(ikon, color: renk, size: 22));

Widget _ucKutu(List<(String, String, Color, Color)> k) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Row(children: [
        for (var i = 0; i < k.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 10, 12),
            decoration: BoxDecoration(color: k[i].$3, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k[i].$1, maxLines: 1, style: lTs(11.5, FontWeight.w700, kGri)),
              const SizedBox(height: 3),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(k[i].$2, maxLines: 1, style: lTs(19, FontWeight.w800, k[i].$4))),
            ]),
          )),
        ],
      ]),
    );

/// Sağlık puanı halkası (0 iyi, 1 orta, 2 kötü).
Widget lSaglikHalkasi(int puan, int seviye, {double boy = 54}) {
  final renk = [const Color(0xFF4CB040), const Color(0xFFF5B82E), const Color(0xFFF47B2A)][seviye.clamp(0, 2)];
  return SizedBox(width: boy, height: boy, child: Stack(alignment: Alignment.center, children: [
    SizedBox(width: boy, height: boy, child: CircularProgressIndicator(value: puan / 100, strokeWidth: boy / 9, backgroundColor: const Color(0xFFEEE8D8), color: renk, strokeCap: StrokeCap.round)),
    Text('$puan', style: lTs(boy * .28, FontWeight.w800, kLeafyNavy)),
  ]));
}

/// 1 · Bitki detayı: yeşil analiz kartı başlık, nem kutuları, 7 günlük nem, plan, gübre, analiz, günlük, geçmiş.
class BitkiDetayView extends StatelessWidget {
  const BitkiDetayView({
    super.key,
    required this.name,
    required this.subtitle,
    required this.state,
    required this.status,
    required this.moisture,
    required this.thresholdTarget,
    required this.lastWater,
    required this.bars,
    required this.threshold,
    required this.planTitle,
    required this.planSub,
    required this.notify,
    required this.fertTitle,
    required this.fertSub,
    required this.history,
    required this.waterLabel,
    this.photo,
    this.file,
    this.analysis,
    this.onBack,
    this.onMenu,
    this.onToggleNotify,
    this.onFertilize,
    this.onAsk,
    this.onWater,
    this.onSulama,
    this.insights = const [],
    this.health,
    this.onHealth,
    this.journal,
    this.onAddPhoto,
    this.onOpenJournal,
    this.sensor,
  });

  final String name, subtitle, status, moisture, thresholdTarget, lastWater;

  /// Bağlı nem sensörünün numarası (1 ya da 2); sensöre bağlı değilse null.
  final int? sensor;

  /// 0 iyi, 1 bugün, 2 sulanmalı
  final int state;
  final String? photo;
  final File? file;
  final List<DetailBar> bars;
  final int threshold;
  final String planTitle, planSub, fertTitle, fertSub, waterLabel;
  final bool notify;
  final DetailAnalysis? analysis;
  final List<DetailEvent> history;
  final VoidCallback? onBack, onMenu, onToggleNotify, onFertilize, onAsk, onWater, onSulama, onAddPhoto, onHealth;
  final List<WInsight> insights;
  final (int, int)? health;
  final List<(File, String)>? journal;
  final ValueChanged<int>? onOpenJournal;

  @override
  Widget build(BuildContext context) {
    final olcum = RegExp(r'\d').hasMatch(moisture);
    const kalin = TextStyle(fontWeight: FontWeight.w800);
    final cumle = !olcum
        ? TextSpan(text: switch (state) {
            2 => 'Sulama zamanı geldi; bugün sularsan çok sevinir.',
            1 => 'Bugün sulama günü.',
            _ => 'Keyfi yerinde. Son sulama: ${lastWater.toLowerCase()}.',
          })
        : switch (state) {
            2 => TextSpan(children: [const TextSpan(text: 'Toprağı '), TextSpan(text: moisture, style: kalin), const TextSpan(text: ', eşiğin altında. Bugün sularsan çok sevinir.')]),
            1 => TextSpan(children: [const TextSpan(text: 'Bugün sulama günü; toprağı '), TextSpan(text: moisture, style: kalin), const TextSpan(text: '.')]),
            _ => TextSpan(children: [const TextSpan(text: 'Keyfi yerinde; toprağı '), TextSpan(text: moisture, style: kalin), const TextSpan(text: '.')]),
          };
    return _AltliKaydir(
      alt: Row(children: [
        SizedBox(width: 62, child: lDokun(onFertilize, Container(
          height: 62,
          decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFFFFFDF5), border: Border.all(color: kLime, width: 2)),
          child: const Icon(Icons.science_outlined, color: kLeafyNavy),
        ), radius: 31, etiket: 'Gübre kaydet')),
        const SizedBox(width: 10),
        Expanded(child: lNavy(waterLabel, onWater, ikon: const Icon(Icons.water_drop_rounded, color: Colors.white, size: 22))),
      ]),
      cocuklar: [
        lAnalizKart(
          baslik: 'Bitki Detayı',
          chip: olcum ? '$status · $moisture' : status,
          ad: name,
          alt: subtitle,
          cumle: cumle,
          file: file,
          asset: file == null ? 'assets/images/${photo ?? 'pothos'}.png' : null,
          onBack: onBack,
          onMenu: onMenu,
          yesil: true,
          chipRenk: state == 2 ? const Color(0xFFC2561A) : null,
        ),
        const SizedBox(height: 20),
        _ucKutu([
          ('Toprak nemi', moisture, const Color(0xFFE3F4FB), const Color(0xFF1F7FA8)),
          ('Eşik / hedef', thresholdTarget, const Color(0xFFFFE9DA), const Color(0xFFC2561A)),
          ('Son sulama', lastWater, const Color(0xFFE6F4C3), const Color(0xFF2F6B2A)),
        ]),
        const SizedBox(height: 10),
        _satir(
          ikon: _ikonKutu(
            sensor != null ? const Color(0xFFE6F4C3) : const Color(0xFFECEAF2),
            sensor != null ? Icons.sensors_rounded : Icons.sensors_off_rounded,
            sensor != null ? const Color(0xFF2F6B2A) : const Color(0xFF8A8FA6),
          ),
          baslik: sensor != null ? "Sensör $sensor${sensor == 2 ? "'ye" : "'e"} bağlı" : "Sensöre bağlı değil",
          alt: sensor != null ? 'Nemi kart ölçüyor, eşiğin altında kendiliğinden sular' : 'Nemi ölçülmüyor; sulamayı hatırlatmayla takip ediyorsun',
          sag: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: sensor != null ? const Color(0xFFE6F4C3) : const Color(0xFFF1EFF5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(sensor != null ? 'Sensör $sensor' : 'Sensörsüz',
                style: lTs(12, FontWeight.w800, sensor != null ? const Color(0xFF2F6B2A) : const Color(0xFF6B7088))),
          ),
        ),
        if (health != null) ...[
          const SizedBox(height: 10),
          _satir(
            ikon: lSaglikHalkasi(health!.$1, health!.$2, boy: 46),
            baslik: 'Sağlık puanı · ${health!.$1}',
            alt: const ['Bakımı yolunda', 'Biraz ilgi bekliyor', 'Yakından bakmak lazım'][health!.$2.clamp(0, 2)],
            sag: const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA0B4)),
            onTap: onHealth,
          ),
        ],
        for (final i in insights) ...[const SizedBox(height: 10), _icgoru(i)],
        if (bars.isNotEmpty) ...[
          const SizedBox(height: 10),
          lKart(kKartRenk, [
            Row(children: [
              Expanded(child: Text('Son 7 gün nem', style: lTs(16.5, FontWeight.w800, kLeafyNavy))),
              Text('- - eşik %$threshold', style: lTs(12, FontWeight.w700, const Color(0xFFE2661F))),
            ]),
            const SizedBox(height: 8),
            _cubuklar(),
          ]),
        ],
        const SizedBox(height: 10),
        _satir(
          ikon: _ikonKutu(const Color(0xFFE3F4FB), Icons.water_drop_rounded, const Color(0xFF3DB2E0)),
          baslik: planTitle.replaceAll(RegExp(r'\s*›$'), ''),
          alt: planSub,
          sag: Row(mainAxisSize: MainAxisSize.min, children: [
            Switch(value: notify, onChanged: onToggleNotify == null ? null : (_) => onToggleNotify!(), activeTrackColor: const Color(0xFF4CB040), activeThumbColor: Colors.white),
            if (onSulama != null) const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA0B4)),
          ]),
          onTap: onSulama,
        ),
        const SizedBox(height: 10),
        _satir(
          ikon: _ikonKutu(const Color(0xFFE6F4C3), Icons.science_outlined, const Color(0xFF2F6B2A)),
          baslik: fertTitle,
          alt: fertSub,
          sag: onFertilize == null ? null : Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: kLime, width: 1.5)), child: Text('+ Kaydet', style: lTs(12.5, FontWeight.w700, kLeafyNavy))),
          onTap: onFertilize,
        ),
        if (analysis != null) ...[
          const SizedBox(height: 10),
          _satir(
            zemin: const Color(0xFFFFF1DE),
            ikon: ClipRRect(borderRadius: BorderRadius.circular(14), child: SizedBox(width: 48, height: 48, child: analysis!.file != null ? Image.file(analysis!.file!, fit: BoxFit.cover) : Image.asset('assets/images/${analysis!.photo ?? 'aloe_lekeli'}.png', fit: BoxFit.cover))),
            baslik: analysis!.title,
            alt: 'Son analiz · ${analysis!.date}',
            sag: const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA0B4)),
            onTap: analysis!.onTap,
          ),
        ],
        if (journal != null) ...[const SizedBox(height: 10), _gunluk()],
        if (history.isNotEmpty) ...[
          const SizedBox(height: 10),
          lKart(kKartRenk, [lKartBaslik('Bakım geçmişi'), _gecmis()]),
        ],
        if (onAsk != null) ...[
          const SizedBox(height: 14),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: lCerceve("Çiko'ya sor", onAsk, ikon: ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 28, height: 28, fit: BoxFit.cover)))),
        ],
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _icgoru(WInsight i) {
    final yuz = ['assets/takvim/sakin.webp', 'assets/takvim/uykulu.webp', 'assets/takvim/kizgin.webp'][i.severity.clamp(0, 2)];
    final zemin = [const Color(0xFFE3F4FB), const Color(0xFFFFF1C9), const Color(0xFFFDE8E1)][i.severity.clamp(0, 2)];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(20)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipOval(child: Image.asset(yuz, width: 40, height: 40, fit: BoxFit.cover)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(i.title, style: lTs(14, FontWeight.w800, kLeafyNavy)),
            const SizedBox(height: 2),
            Text(i.text, style: lTs(12.5, FontWeight.w500, const Color(0xFF3D4258), h: 1.4)),
            if (i.onAsk != null) Padding(padding: const EdgeInsets.only(top: 6), child: lDokun(i.onAsk, Text("Çiko'ya sor ›", style: lTs(12.5, FontWeight.w800, const Color(0xFF2F7A1F))), radius: 8)),
          ])),
        ]),
      ),
    );
  }

  Widget _cubuklar() {
    final maks = math.max(100, bars.fold<int>(0, (a, b) => math.max(a, b.value)));
    const h = 96.0;
    return SizedBox(height: h + 22, child: Stack(clipBehavior: Clip.none, children: [
      Positioned(left: 0, right: 0, bottom: 20 + h * threshold / maks, child: CustomPaint(size: const Size(double.infinity, 2), painter: _Kesik())),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final b in bars)
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('${b.value}', style: lTs(10.5, FontWeight.w800, kLeafyNavy)),
              const SizedBox(height: 2),
              Container(
                height: math.max(6, h * b.value / maks),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: b.today ? const Color(0xFFF47B2A) : (b.value < threshold ? const Color(0xFFFFD9BF) : const Color(0xFFD9EEF7)),
                ),
              ),
              const SizedBox(height: 5),
              Text(b.label, maxLines: 1, style: lTs(10.5, FontWeight.w700, b.today ? kLeafyNavy : kGri)),
            ]),
          )),
      ]),
    ]));
  }

  Widget _gunluk() => lKart(kKartRenk, [
        Row(children: [
          Expanded(child: Text('Fotoğraf günlüğü', style: lTs(16.5, FontWeight.w800, kLeafyNavy))),
          if (onAddPhoto != null) lDokun(onAddPhoto, Padding(padding: const EdgeInsets.all(4), child: Text('+ Fotoğraf', style: lTs(13, FontWeight.w800, const Color(0xFF2F7A1F)))), radius: 8),
        ]),
        const SizedBox(height: 10),
        if (journal!.isEmpty)
          Text('Henüz fotoğraf yok. Haftada bir çekersen büyümesini birlikte izleriz.', style: lTs(13, FontWeight.w500, kGri, h: 1.45))
        else
          SizedBox(height: 96, child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: journal!.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => lDokun(onOpenJournal == null ? null : () => onOpenJournal!(i), Column(children: [
              ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(journal![i].$1, width: 74, height: 74, fit: BoxFit.cover)),
              const SizedBox(height: 4),
              SizedBox(width: 74, child: Text(journal![i].$2, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: lTs(11, FontWeight.w700, kGri))),
            ]), radius: 16),
          )),
      ]);

  Widget _gecmis() => Column(children: [
        for (var i = 0; i < history.length; i++)
          IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(width: 22, child: Stack(alignment: Alignment.topCenter, children: [
              if (i < history.length - 1) Positioned(top: 10, bottom: 0, child: Container(width: 2, color: const Color(0xFFE6DECA))),
              Container(margin: const EdgeInsets.only(top: 3), width: 14, height: 14, decoration: BoxDecoration(color: history[i].color, shape: BoxShape.circle, border: Border.all(color: kKartRenk, width: 2.5))),
            ])),
            const SizedBox(width: 10),
            Expanded(child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(history[i].title, style: lTs(14, FontWeight.w700, kLeafyNavy)),
                Text(history[i].sub, style: lTs(12, FontWeight.w600, kGri)),
              ]),
            )),
          ])),
      ]);
}

class _Kesik extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFE2661F)
      ..strokeWidth = 1.5;
    for (double x = 0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(math.min(x + 4, size.width), 0), p);
    }
  }

  @override
  bool shouldRepaint(_Kesik old) => false;
}

/// 2 · Tümünü Gör: arama, durum filtreleri, köşede takvim yüzü ve eşik çizgili nem çubuğuyla kartlar.
class BitkiListeView extends StatefulWidget {
  const BitkiListeView({super.key, required this.items, required this.query, required this.onBack, required this.onAdd});
  final List<PlantListItem> items;
  final TextEditingController query;
  final VoidCallback onBack, onAdd;

  @override
  State<BitkiListeView> createState() => _BitkiListeViewState();
}

class _BitkiListeViewState extends State<BitkiListeView> {
  int _filtre = -1; // -1 hepsi, yoksa durum

  @override
  Widget build(BuildContext context) {
    final it = widget.items;
    final gorunen = _filtre < 0 ? it : it.where((e) => e.state == _filtre).toList();
    final filtreler = [(-1, 'Hepsi', it.length), (2, 'Sulanmalı', it.where((e) => e.state == 2).length), (1, 'Bugün', it.where((e) => e.state == 1).length), (0, 'İyi durumda', it.where((e) => e.state == 0).length)];
    return LKaydir(cocuklar: [
      const SizedBox(height: 54),
      SizedBox(height: 44, child: Stack(children: [
        lBaslik('Bitkilerim', widget.onBack),
        Positioned(right: 12, top: 1, child: lDokun(widget.onAdd, Container(width: 42, height: 42, decoration: BoxDecoration(color: kLime, borderRadius: BorderRadius.circular(15)), child: const Icon(Icons.add_rounded, color: kLeafyNavy, size: 26)), radius: 15, etiket: 'Bitki ekle')),
      ])),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFEEE6D2), width: 1.5)),
          child: Row(children: [
            const Icon(Icons.search_rounded, color: kGri),
            const SizedBox(width: 8),
            Expanded(child: TextField(
              controller: widget.query,
              style: lTs(15, FontWeight.w600, kLeafyNavy),
              decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, hintText: 'Bitki ara', hintStyle: lTs(15, FontWeight.w600, const Color(0xFFA4A8B6))),
            )),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(height: 38, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 15), children: [
        for (final f in filtreler)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: lDokun(() => setState(() => _filtre = f.$1), Container(
              padding: const EdgeInsets.symmetric(horizontal: 13),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _filtre == f.$1 ? kLime : Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: _filtre == f.$1 ? kLime : const Color(0xFFE7E0CD), width: 1.5)),
              child: Text('${f.$2} · ${f.$3}', style: lTs(13, FontWeight.w700, _filtre == f.$1 ? kLeafyNavy : kGri)),
            ), radius: 17),
          ),
      ])),
      const SizedBox(height: 14),
      if (gorunen.isEmpty)
        Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 0), child: Text(it.isEmpty ? 'Henüz bitki yok.' : 'Bu filtrede bitki yok.', textAlign: TextAlign.center, style: lTs(14, FontWeight.w600, kGri)))
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Wrap(spacing: 12, runSpacing: 12, children: [for (final e in gorunen) SizedBox(width: 174, child: _kart(e))]),
        ),
      const SizedBox(height: 24),
    ]);
  }

  Widget _kart(PlantListItem e) => Material(
        color: kKartRenk,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: e.onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(height: 124, child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(17), child: ColoredBox(color: const Color(0xFFF3F1E8), child: lBitkiFoto(e.photo, e.file)))),
                Positioned(right: -4, top: -4, child: Container(
                  decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: kKartRenk, spreadRadius: 3)]),
                  child: ClipOval(child: Image.asset(lYuz(e.state), width: 34, height: 34, fit: BoxFit.cover)),
                )),
              ])),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(15, FontWeight.w800, kLeafyNavy)),
                  const SizedBox(height: 2),
                  Text(e.sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: lTs(11.5, FontWeight.w600, kGri, h: 1.3)),
                  const SizedBox(height: 6),
                  if (e.nem != null) lNemCubugu(e.nem!, e.esik ?? 0, h: 7) else lDurumPil(e.state),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// Gökyüzü + takvimdeki çayır; Leafy'nin balonuna iki satır yazı.
Widget _cayirSahne({required String soz, required String alt, double ust = 112}) => SizedBox(height: ust + 268, child: Stack(children: [
      Positioned(left: 0, right: 0, top: 0, height: ust + 40, child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF77B4FF), Color(0xFFA2D7FE)])))),
      Positioned(left: 0, top: ust, width: 390, height: 268, child: Image.asset('assets/takvim/cayir.webp', fit: BoxFit.fill)),
      Positioned(left: 44, top: ust + 74, width: 182, height: 50, child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: Text.rich(TextSpan(children: [TextSpan(text: '$soz\n', style: lTs(16, FontWeight.w800, kLeafyNavy)), TextSpan(text: alt, style: lTs(13, FontWeight.w600, kGri))]), maxLines: 2),
      )),
    ]));

/// Yukarıdan düşen renkli konfeti.
class _Konfeti extends StatefulWidget {
  const _Konfeti();
  @override
  State<_Konfeti> createState() => _KonfetiState();
}

class _KonfetiState extends State<_Konfeti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();
  static const _renk = [Color(0xFFB6E61F), Color(0xFFF47B2A), Color(0xFF3DB2E0), Color(0xFFF5B82E), Color(0xFFC3B1F0)];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Stack(children: [
          for (var i = 0; i < 16; i++)
            () {
              final t = (_c.value * (1 + (i % 4) * .15) + i * .137) % 1;
              return Positioned(
                left: 390 * (.06 + i * .058),
                top: -20 + 440 * t,
                child: Transform.rotate(angle: t * 9.4 + i, child: Container(width: 8, height: 12, decoration: BoxDecoration(color: _renk[i % 5], borderRadius: BorderRadius.circular(2)))),
              );
            }(),
        ]),
      ));
}

/// 4 · Bitki eklendi: çayırda konfeti, yuvarlak çerçevede bitki, ilk sulama bilgisi.
class BitkiEklendiView extends StatelessWidget {
  const BitkiEklendiView({super.key, required this.title, required this.body, this.photo, this.file, this.onOpen, this.onAddAnother});
  final String title, body;
  final String? photo;
  final File? file;
  final VoidCallback? onOpen, onAddAnother;

  @override
  Widget build(BuildContext context) => LTuval(cocuk: (h) => Stack(clipBehavior: Clip.none, children: [
        Positioned(left: 0, right: 0, top: 0, child: _cayirSahne(soz: 'Hoş geldin!', alt: 'Ona çok iyi bakacağız.')),
        const Positioned.fill(child: _Konfeti()),
        Positioned(left: 110, top: 300, width: 170, height: 170, child: Container(
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: kKrem, spreadRadius: 7), BoxShadow(color: Color(0x2E283214), blurRadius: 28, offset: Offset(0, 12))]),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: EdgeInsets.all(file != null ? 0 : 14), child: lBitkiFoto(photo, file, fit: file != null ? BoxFit.cover : BoxFit.contain)),
        )),
        Positioned(left: 239, top: 438, child: Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: Color(0xFF1F7A3A), shape: BoxShape.circle, boxShadow: [BoxShadow(color: kKrem, spreadRadius: 4)]),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 26),
        )),
        Positioned(left: 24, right: 24, top: 500, child: Column(children: [
          Text(title, textAlign: TextAlign.center, maxLines: 2, style: lTs(25, FontWeight.w800, kLeafyNavy, h: 1.2)),
          const SizedBox(height: 8),
          Text(body, textAlign: TextAlign.center, style: lTs(14, FontWeight.w600, kGri, h: 1.5)),
        ])),
        Positioned(left: 15, right: 15, bottom: 26, child: Column(mainAxisSize: MainAxisSize.min, children: [
          lNavy('Bitkiye git', onOpen, sagOk: true),
          const SizedBox(height: 10),
          lCerceve('Başka bitki ekle', onAddAnother, ikon: lKamera(kLeafyNavy)),
        ])),
      ]));
}

/// 5 · Boş raf: hiç bitki yokken ana sayfa. Çayırda Leafy, üç adım ve "Bitkimi tanı".
class BosRafView extends StatelessWidget {
  const BosRafView({super.key, required this.dateLabel, required this.greeting, required this.onRecognize, required this.onAdd, required this.onNav});
  final String dateLabel, greeting;
  final VoidCallback onRecognize, onAdd;
  final ValueChanged<int> onNav;

  @override
  Widget build(BuildContext context) {
    Widget adim(Color zemin, IconData ikon, Color renk, String yazi) => Expanded(child: Column(children: [
          Container(width: 44, height: 44, decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(14)), child: Icon(ikon, color: renk, size: 22)),
          const SizedBox(height: 6),
          Text(yazi, textAlign: TextAlign.center, style: lTs(12, FontWeight.w700, kLeafyNavy, h: 1.3)),
        ]));
    // Ekran kısaysa (ör. banner reklam açıkken) öğeler üst üste binmesin: içerik en az bu
    // yükseklikte çizilir ve kaydırılır. Alt menü kaydırılan alanın dışında sabit kalır.
    const enAz = 860.0;
    return LTuval(cocuk: (h) => Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(child: SingleChildScrollView(child: SizedBox(height: h < enAz ? enAz : h, child: Stack(clipBehavior: Clip.none, children: [
          Positioned(left: 0, right: 0, top: 0, child: _cayirSahne(soz: 'Rafın henüz boş!', alt: 'İlk bitkini birlikte ekleyelim.')),
          Positioned(left: 22, top: 52, right: 22, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(dateLabel, style: lTs(13, FontWeight.w600, const Color(0xFF2B4A7A))),
            Text(greeting, style: lTs(24, FontWeight.w800, kLeafyNavy)),
          ])),
          Positioned(left: 24, right: 24, top: 398, child: Column(children: [
            Text('İlk bitkini tanıyalım', textAlign: TextAlign.center, style: lTs(24, FontWeight.w800, kLeafyNavy)),
            const SizedBox(height: 6),
            Text('Fotoğrafını çek; türünü bulurum, bakım planını ve sulama günlerini ben hazırlarım.', textAlign: TextAlign.center, style: lTs(13.5, FontWeight.w600, kGri, h: 1.5)),
          ])),
          Positioned(left: 0, right: 0, top: 494, child: lKart(kKartRenk, [
            Row(children: [
              adim(const Color(0xFFE6F4C3), Icons.photo_camera_outlined, const Color(0xFF2F6B2A), '1. Fotoğraf çek'),
              adim(const Color(0xFFFFF1C9), Icons.eco_outlined, const Color(0xFF8A6400), '2. Türünü bulurum'),
              adim(const Color(0xFFE3F4FB), Icons.calendar_month_outlined, const Color(0xFF1F7FA8), '3. Takvime eklerim'),
            ]),
          ])),
          Positioned(left: 15, right: 15, bottom: 116, child: Column(mainAxisSize: MainAxisSize.min, children: [
            lLime('Bitkimi tanı', onRecognize, ikon: lKamera(kLeafyNavy)),
            lDuz('Elle ekle', onAdd),
          ])),
      ])))),
      Positioned(left: 0, right: 0, bottom: 0, height: 105, child: LeafyMenu(aktif: 0, onNav: onNav)),
    ]));
  }
}

Widget _etiket(String s) => Padding(padding: const EdgeInsets.fromLTRB(19, 4, 19, 6), child: Text(s, style: lTs(13, FontWeight.w700, kGri)));

Widget _alan(TextEditingController c, {String? ipucu, bool italik = false, Widget? sag}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFEEE6D2), width: 1.5)),
        child: Row(children: [
          Expanded(child: TextField(
            controller: c,
            style: lTs(15, italik ? FontWeight.w500 : FontWeight.w600, kLeafyNavy).copyWith(fontStyle: italik ? FontStyle.italic : null),
            decoration: InputDecoration(isCollapsed: true, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false, hintText: ipucu, hintStyle: lTs(15, FontWeight.w500, const Color(0xFFA4A8B6))),
          )),
          if (sag != null) sag,
        ]),
      ),
    );

/// Lacivert seçili segmentli seçim.
Widget _segment(List<String> secenekler, int secili, ValueChanged<int>? onSec, {Set<int> kapali = const {}}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: const Color(0xFFF1EADA), borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          for (var i = 0; i < secenekler.length; i++)
            Expanded(child: lDokun(kapali.contains(i) || onSec == null ? null : () => onSec(i), AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: i == secili ? const Color(0xFF1E2747) : Colors.transparent, borderRadius: BorderRadius.circular(14)),
              child: Text(secenekler[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(13.5, FontWeight.w700, i == secili ? Colors.white : (kapali.contains(i) ? const Color(0xFFBBB6A8) : kGri))),
            ), radius: 14)),
        ]),
      ),
    );

/// 3 · Bitki ekleme: yuvarlak fotoğraf, ad (tanımadan geldiyse etiketli), konum, sensör, sulama planı.
class BitkiEkleView extends StatelessWidget {
  const BitkiEkleView({
    super.key,
    required this.name,
    required this.latin,
    required this.location,
    required this.iotEnabled,
    required this.interval,
    required this.time,
    required this.loading,
    this.photo,
    this.file,
    this.fromRecognition = false,
    this.sensor1Busy,
    this.sensor2Busy,
    this.selectedSensor,
    this.onBack,
    this.onPhoto,
    this.onLocation,
    this.onToggleIot,
    this.onSelectSensor,
    this.onInterval,
    this.onTime,
    this.onSubmit,
  });

  final TextEditingController name, latin;
  final String location, time;
  final bool iotEnabled, loading, fromRecognition;
  final int interval;
  final String? photo, sensor1Busy, sensor2Busy;
  final File? file;
  final int? selectedSensor;
  final VoidCallback? onBack, onPhoto, onToggleIot, onTime, onSubmit;
  final ValueChanged<String>? onLocation;
  final ValueChanged<int>? onSelectSensor, onInterval;

  static const _konumlar = ['Ev', 'Balkon', 'Bahçe'];

  Widget _kucuk(IconData i, VoidCallback? f, String etiket) => lDokun(f, Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFF1EADA), borderRadius: BorderRadius.circular(12)), child: Icon(i, color: kLeafyNavy, size: 20)), radius: 12, etiket: etiket);

  Widget _foto() => Center(child: SizedBox(width: 176, height: 176, child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(child: Container(
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0xFFE6F4C3), spreadRadius: 6), BoxShadow(color: Color(0x26283214), blurRadius: 26, offset: Offset(0, 10))]),
          clipBehavior: Clip.antiAlias,
          child: file == null && photo == null
              ? const Icon(Icons.local_florist_outlined, size: 64, color: Color(0xFFB5C9A3))
              : Padding(padding: EdgeInsets.all(file != null ? 0 : 14), child: lBitkiFoto(photo, file, fit: file != null ? BoxFit.cover : BoxFit.contain)),
        )),
        Positioned(right: 0, bottom: 6, child: lDokun(onPhoto, Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(color: Color(0xFF1E2747), shape: BoxShape.circle, boxShadow: [BoxShadow(color: kKrem, spreadRadius: 4)]),
          alignment: Alignment.center,
          child: lKamera(kLime),
        ), radius: 24, etiket: 'Fotoğraf seç')),
      ])));

  @override
  Widget build(BuildContext context) => _AltliKaydir(
        alt: loading
            ? Container(height: 62, decoration: BoxDecoration(color: const Color(0xFF1E2747), borderRadius: BorderRadius.circular(31)), alignment: Alignment.center, child: const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white)))
            : lNavy('Bitkimi ekle', onSubmit, ikon: const Icon(Icons.add_rounded, color: Colors.white)),
        cocuklar: [
          const SizedBox(height: 54),
          lBaslik('Yeni Bitki', onBack),
          const SizedBox(height: 18),
          _foto(),
          const SizedBox(height: 18),
          _etiket('Bitki adı'),
          _alan(name, ipucu: 'Örn. Deve Tabanı', sag: fromRecognition ? Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFE6F4C3), borderRadius: BorderRadius.circular(9)), child: Text('Tanımadan geldi', style: lTs(11, FontWeight.w800, const Color(0xFF2F6B2A)))) : null),
          const SizedBox(height: 8),
          _etiket('Latince ad'),
          _alan(latin, ipucu: 'İsteğe bağlı', italik: true),
          const SizedBox(height: 8),
          _etiket('Konum'),
          _segment(_konumlar, _konumlar.indexOf(location), onLocation == null ? null : (i) => onLocation!(_konumlar[i])),
          const SizedBox(height: 14),
          _satir(
            ikon: _ikonKutu(const Color(0xFFECEAF2), Icons.sensors_rounded, const Color(0xFF4B4F6B)),
            baslik: 'Nem sensörü bağla',
            alt: 'Nemi ölçer, gerekince kendiliğinden sular',
            sag: Switch(value: iotEnabled, onChanged: onToggleIot == null ? null : (_) => onToggleIot!(), activeTrackColor: const Color(0xFF4CB040), activeThumbColor: Colors.white),
            onTap: onToggleIot,
          ),
          if (iotEnabled) ...[
            const SizedBox(height: 10),
            _segment(
              [sensor1Busy != null ? 'Sensör 1 · dolu' : 'Sensör 1', sensor2Busy != null ? 'Sensör 2 · dolu' : 'Sensör 2'],
              (selectedSensor ?? 0) - 1,
              onSelectSensor == null ? null : (i) => onSelectSensor!(i + 1),
              kapali: {if (sensor1Busy != null) 0, if (sensor2Busy != null) 1},
            ),
          ],
          const SizedBox(height: 8),
          _etiket('Sulama planı'),
          _satir(
            ikon: _ikonKutu(const Color(0xFFE3F4FB), Icons.water_drop_rounded, const Color(0xFF3DB2E0)),
            baslik: '$interval günde bir',
            alt: 'Saat $time · hatırlatırım',
            sag: Row(mainAxisSize: MainAxisSize.min, children: [
              _kucuk(Icons.remove_rounded, onInterval == null ? null : () => onInterval!(-1), 'Azalt'),
              const SizedBox(width: 6),
              _kucuk(Icons.add_rounded, onInterval == null ? null : () => onInterval!(1), 'Artır'),
              const SizedBox(width: 6),
              _kucuk(Icons.schedule_rounded, onTime, 'Saati değiştir'),
            ]),
          ),
          const SizedBox(height: 10),
        ],
      );
}
