// Tasarım5 · profil, fotoğraf günlüğü ve haftalık rapor (web prototipi kalan.html).
// Veri sınıfları eski ekranlarla aynı (ProfileRow, ReportStat, ReportPlant).
import 'dart:io';

import 'package:flutter/material.dart';

import '../ak/profile_screen.dart' show ProfileRow;
import '../ak/report_screen.dart' show ReportPlant, ReportStat;
import 'ana_sayfa_view.dart' show LeafyMenu;
import 'bitki_view.dart' show lSaglikHalkasi;
import 'leafy_kit.dart';
import 'leafy_yuz.dart' show kLeafyNavy;

/// Ayar satırının ikonu ve rengi, başlığa göre.
(IconData, Color, Color) _ayarIkonu(String baslik) {
  final b = baslik.toLowerCase();
  if (b.contains('bildirim')) return (Icons.notifications_none_rounded, const Color(0xFFFFF1C9), const Color(0xFF8A6400));
  if (b.contains('aile')) return (Icons.group_outlined, const Color(0xFFFDE8E1), const Color(0xFFC24A26));
  if (b.contains('rapor')) return (Icons.insights_rounded, const Color(0xFFE6F4C3), const Color(0xFF2F6B2A));
  if (b.contains('takvim')) return (Icons.calendar_month_rounded, const Color(0xFFE6F4C3), const Color(0xFF2F6B2A));
  if (b.contains('hava')) return (Icons.wb_sunny_outlined, const Color(0xFFFFF1C9), const Color(0xFFB7791F));
  if (b.contains('sunucu')) return (Icons.dns_outlined, const Color(0xFFECEAF2), const Color(0xFF4B4F6B));
  if (b.contains('pompa')) return (Icons.opacity_rounded, const Color(0xFFE3F4FB), const Color(0xFF1F7FA8));
  if (b.contains('esp32') || b.contains('cihaz')) return (Icons.wifi_rounded, const Color(0xFFE3F4FB), const Color(0xFF1F7FA8));
  if (b.contains('çiko')) return (Icons.chat_bubble_outline_rounded, const Color(0xFFE6F4C3), const Color(0xFF2F6B2A));
  if (b.contains('gizlilik')) return (Icons.lock_outline_rounded, const Color(0xFFF1EADA), const Color(0xFF5F6676));
  return (Icons.info_outline_rounded, const Color(0xFFF1EADA), const Color(0xFF5F6676));
}

/// 10 · Profil: avatar, sayılar, renkli ikonlu ayar listesi, çıkış.
class ProfilView extends StatelessWidget {
  const ProfilView({super.key, required this.name, required this.email, required this.stats, required this.rows, required this.onSignOut, required this.onNav});
  final String name, email;
  final List<(String, String)> stats;
  final List<ProfileRow> rows;
  final VoidCallback onSignOut;
  final ValueChanged<int> onNav;

  String get _bas {
    final p = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (p.isEmpty) return '?';
    return (p.first[0] + (p.length > 1 ? p.last[0] : '')).toUpperCase();
  }

  Widget _satir(ProfileRow r, bool son) {
    final (ikon, zemin, renk) = _ayarIkonu(r.title);
    return InkWell(
      onTap: r.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: son ? null : const Border(bottom: BorderSide(color: Color(0xFFF1EADA)))),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: zemin, borderRadius: BorderRadius.circular(14)), child: Icon(ikon, color: renk, size: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.title, style: lTs(15, FontWeight.w800, kLeafyNavy)),
            if (r.sub != null) ...[const SizedBox(height: 2), Text(r.sub!, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(12, FontWeight.w600, kGri))],
          ])),
          if (r.toggle != null)
            Switch(value: r.toggle!, onChanged: r.onTap == null ? null : (_) => r.onTap!(), activeTrackColor: const Color(0xFF4CB040), activeThumbColor: Colors.white)
          else if (r.onTap != null)
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF9AA0B4)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final renkler = [(const Color(0xFFE6F4C3), const Color(0xFF2F6B2A)), (const Color(0xFFE3F4FB), const Color(0xFF1F7FA8)), (const Color(0xFFFFF1DE), const Color(0xFFC2561A))];
    final govde = LKaydir(cocuklar: [
      const SizedBox(height: 96),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          SizedBox(width: 76, height: 76, child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(color: Color(0xFF9C4FB8), shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.white, spreadRadius: 4), BoxShadow(color: Color(0x333C1E50), blurRadius: 16, offset: Offset(0, 6))]),
              alignment: Alignment.center,
              child: Text(_bas, style: lTs(28, FontWeight.w800, Colors.white)),
            ),
            Positioned(right: -8, bottom: -6, child: Container(decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.white, spreadRadius: 3)]), child: ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 30, height: 30, fit: BoxFit.cover)))),
          ])),
          const SizedBox(width: 16),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(22, FontWeight.w800, kLeafyNavy)),
            if (email.isNotEmpty) Text(email, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(13, FontWeight.w600, kGri)),
          ])),
        ]),
      ),
      const SizedBox(height: 18),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Row(children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: Container(
              padding: const EdgeInsets.fromLTRB(12, 11, 10, 12),
              decoration: BoxDecoration(color: renkler[i % 3].$1, borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(stats[i].$1, style: lTs(22, FontWeight.w800, renkler[i % 3].$2)),
                Text(stats[i].$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(11.5, FontWeight.w700, kGri)),
              ]),
            )),
          ],
        ]),
      ),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          decoration: BoxDecoration(color: kKartRenk, borderRadius: BorderRadius.circular(22), boxShadow: const [BoxShadow(color: Color(0x0D3F3319), blurRadius: 14, offset: Offset(0, 4))]),
          child: Column(children: [for (var i = 0; i < rows.length; i++) _satir(rows[i], i == rows.length - 1)]),
        ),
      ),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: lDokun(onSignOut, Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(27), border: Border.all(color: const Color(0xFFF3C2B2), width: 2), color: const Color(0xFFFFFDF5)),
          child: Text('Çıkış yap', style: lTs(15.5, FontWeight.w700, const Color(0xFFC24A26))),
        ), radius: 27, etiket: 'Çıkış yap'),
      ),
      const SizedBox(height: 124),
    ]);
    return Stack(children: [govde, Positioned(left: 0, right: 0, bottom: 0, height: 105, child: LeafyMenu(aktif: 4, onNav: onNav))]);
  }
}

/// 11 · Fotoğraf günlüğü: büyük fotoğraf (kaydırılır), tarihli küçük fotoğraflar, Leafy'nin notu.
class GunlukView extends StatefulWidget {
  const GunlukView({super.key, required this.plant, required this.photos, this.initial = 0, this.onBack, this.onDelete});
  final String plant;

  /// (dosya, tarih, açıklama), eskiden yeniye.
  final List<(File, String, String)> photos;
  final int initial;
  final VoidCallback? onBack;
  final ValueChanged<int>? onDelete;

  @override
  State<GunlukView> createState() => _GunlukViewState();
}

class _GunlukViewState extends State<GunlukView> {
  late int _i = widget.initial.clamp(0, widget.photos.length - 1);
  late final _sayfa = PageController(initialPage: _i);

  @override
  void dispose() {
    _sayfa.dispose();
    super.dispose();
  }

  void _git(int i) {
    setState(() => _i = i);
    _sayfa.animateToPage(i, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.photos;
    final n = p.length;
    final simdi = p[_i];
    return LKaydir(cocuklar: [
      const SizedBox(height: 54),
      SizedBox(height: 44, child: Stack(children: [
        lBaslik('Fotoğraf Günlüğü', widget.onBack),
        if (widget.onDelete != null) Positioned(right: 10, top: 0, child: lDokun(() => widget.onDelete!(_i), const SizedBox(width: 44, height: 44, child: Icon(Icons.delete_outline_rounded, color: kLeafyNavy)), radius: 22, etiket: 'Fotoğrafı sil')),
      ])),
      Center(child: Text('${widget.plant} · $n fotoğraf', style: lTs(13, FontWeight.w700, kGri))),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Container(
          height: 430,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: const [BoxShadow(color: Color(0x33283214), blurRadius: 28, offset: Offset(0, 12))]),
          child: ClipRRect(borderRadius: BorderRadius.circular(28), child: Stack(fit: StackFit.expand, children: [
            PageView.builder(
              controller: _sayfa,
              itemCount: n,
              onPageChanged: (i) => setState(() => _i = i),
              itemBuilder: (_, i) => Image.file(p[i].$1, fit: BoxFit.cover),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: IgnorePointer(child: Container(
              padding: const EdgeInsets.fromLTRB(18, 40, 18, 16),
              decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x99000000)])),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(simdi.$3, style: lTs(19, FontWeight.w800, Colors.white)),
                Text(simdi.$2, style: lTs(13, FontWeight.w500, Colors.white.withValues(alpha: .9))),
              ]),
            ))),
            Positioned(right: 14, top: 14, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: const Color(0x73000000), borderRadius: BorderRadius.circular(11)),
              child: Text('${_i + 1} / $n', style: lTs(12, FontWeight.w700, Colors.white)),
            )),
          ])),
        ),
      ),
      const SizedBox(height: 14),
      SizedBox(height: 96, child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        itemCount: n,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => lDokun(() => _git(i), SizedBox(width: 72, child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 72,
            height: 72,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: i == _i ? kLime : Colors.transparent, width: 3)),
            child: ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.file(p[i].$1, fit: BoxFit.cover)),
          ),
          const SizedBox(height: 4),
          Text(p[i].$2.split(' ').take(2).join(' '), maxLines: 1, style: lTs(11, FontWeight.w700, i == _i ? kLeafyNavy : kGri)),
        ])), radius: 18),
      )),
      if (n > 1) ...[
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            decoration: BoxDecoration(color: kYesilKart, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 40, height: 40, fit: BoxFit.cover)),
              const SizedBox(width: 12),
              Expanded(child: Text('${p.first.$2} tarihinden bu yana $n fotoğraf. Aynı açıdan çekersen büyümeyi daha iyi görürüz.', style: lTs(13, FontWeight.w600, const Color(0xFF3D5A1E), h: 1.45))),
            ]),
          ),
        ),
      ],
      const SizedBox(height: 24),
    ]);
  }
}

/// 12 · Haftalık rapor: sayılar, Leafy'nin notları (takvim yüzleriyle), bitkilerin sağlık halkaları.
class RaporView extends StatelessWidget {
  const RaporView({super.key, required this.range, required this.stats, required this.highlights, required this.plants, this.onBack, this.onAsk});
  final String range;
  final List<ReportStat> stats;
  final List<String> highlights;
  final List<ReportPlant> plants;
  final VoidCallback? onBack, onAsk;

  /// Notun tonuna göre takvim yüzü.
  String _yuz(String s) {
    final k = s.toLowerCase();
    if (k.contains('gecik') || k.contains('kaçır') || k.contains('sulanmadı') || k.contains('kötü') || k.contains('ilgi')) return 'assets/takvim/kizgin.webp';
    if (k.contains('iyileş') || k.contains('harika') || k.contains('düzenli') || k.contains('tam')) return 'assets/takvim/gulen.webp';
    return 'assets/takvim/sakin.webp';
  }

  @override
  Widget build(BuildContext context) {
    final renkler = [(const Color(0xFFE3F4FB), const Color(0xFF1F7FA8)), (const Color(0xFFE6F4C3), const Color(0xFF2F6B2A)), (const Color(0xFFFFF1DE), const Color(0xFFC2561A))];
    return LKaydir(cocuklar: [
      const SizedBox(height: 54),
      lBaslik('Haftalık Rapor', onBack),
      const SizedBox(height: 10),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 19),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bu hafta', style: lTs(24, FontWeight.w800, kLeafyNavy)),
          Text(range, style: lTs(13, FontWeight.w600, kGri)),
        ]),
      ),
      const SizedBox(height: 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Row(children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: Container(
              padding: const EdgeInsets.fromLTRB(12, 11, 10, 12),
              decoration: BoxDecoration(color: renkler[i % 3].$1, borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(stats[i].label, maxLines: 1, overflow: TextOverflow.ellipsis, style: lTs(11.5, FontWeight.w700, kGri)),
                const SizedBox(height: 3),
                FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(stats[i].value, maxLines: 1, style: lTs(20, FontWeight.w800, renkler[i % 3].$2))),
              ]),
            )),
          ],
        ]),
      ),
      const SizedBox(height: 10),
      lKart(kKartRenk, [
        lKartBaslik("Leafy'nin notları"),
        for (final h in highlights)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipOval(child: Image.asset(_yuz(h), width: 34, height: 34, fit: BoxFit.cover)),
              const SizedBox(width: 12),
              Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(h, style: lTs(13.5, FontWeight.w600, kLeafyNavy, h: 1.45)))),
            ]),
          ),
      ]),
      if (plants.isNotEmpty) ...[
        const SizedBox(height: 10),
        lKart(kKartRenk, [
          lKartBaslik('Bitkilerin'),
          for (final p in plants)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                lSaglikHalkasi(p.score, p.level),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: lTs(15, FontWeight.w800, kLeafyNavy)),
                  const SizedBox(height: 2),
                  Text(p.sub, style: lTs(12, FontWeight.w600, kGri, h: 1.35)),
                ])),
              ]),
            ),
          Text('Halkadaki sayı sağlık puanı (0-100).', style: lTs(11.5, FontWeight.w600, kGri)),
        ]),
      ],
      if (onAsk != null) ...[
        const SizedBox(height: 16),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: lCerceve("Çiko'ya yorumlat", onAsk, ikon: ClipOval(child: Image.asset('assets/ana/leafy_menu.webp', width: 28, height: 28, fit: BoxFit.cover)))),
      ],
      const SizedBox(height: 24),
    ]);
  }
}
