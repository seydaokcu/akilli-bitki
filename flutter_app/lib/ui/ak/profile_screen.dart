// Seçenek 1 · Profil (Figma 110:439) ve Bitkilerim listesi.
import 'dart:io';

import 'package:flutter/material.dart';

import 'ak_kit.dart';

class ProfileRow {
  const ProfileRow(this.title, {this.sub, this.toggle, this.onTap});
  final String title;
  final String? sub;

  /// null değilse satırda anahtar gösterilir.
  final bool? toggle;
  final VoidCallback? onTap;
}

class ProfileView extends StatelessWidget {
  const ProfileView({super.key, required this.name, required this.email, required this.stats, required this.rows, required this.onSignOut, required this.onNav});
  final String name, email;
  final List<(String, String)> stats;
  final List<ProfileRow> rows;
  final VoidCallback onSignOut;
  final ValueChanged<int> onNav;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final listH = rows.length * 62.0;
    return AkScreen(
      height: 306 + listH + 14 + 52 + 140,
      background: vgrad([(0, AkC.mintTop), (0.32, Colors.white), (1, Colors.white)]),
      bottom: navLayer(4, onNav),
      bottomHeight: kNavLayerH,
      children: [
        P(151, 60, Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(color: AkC.orange, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 4, strokeAlign: BorderSide.strokeAlignOutside), boxShadow: [sh(0.15, 18, 6)]),
          alignment: Alignment.center,
          child: t(_initials, 30, w7, Colors.white),
        )),
        P(0, 160, SizedBox(width: kW, child: t(name, 22, w7, AkC.ink, align: TextAlign.center))),
        P(0, 192, SizedBox(width: kW, child: t(email, 13, w4, AkC.muted, align: TextAlign.center))),
        for (var i = 0; i < stats.length && i < 3; i++)
          P(16 + i * 124.0, 220, Container(
            width: 110,
            height: 72,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [sh(0.06, 14, 5)]),
            child: Stack(children: [
              Positioned(left: 0, right: 0, top: 12, child: t(stats[i].$1, 22, w7, AkC.ink, align: TextAlign.center)),
              Positioned(left: 0, right: 0, top: 44, child: t(stats[i].$2, 11, w5, AkC.muted, align: TextAlign.center)),
            ]),
          )),
        P(16, 306, Container(
          width: 358,
          height: listH,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: [sh(0.06, 16, 6)]),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (var i = 0; i < rows.length; i++)
              SizedBox(
                height: 62,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: rows[i].onTap,
                    child: Stack(children: [
                      Positioned(left: 18, top: rows[i].sub != null ? 12 : 21, child: t(rows[i].title, 14, w6, AkC.ink)),
                      if (rows[i].sub != null) Positioned(left: 18, top: 33, child: SizedBox(width: 260, child: t(rows[i].sub!, 12, w4, AkC.muted, maxLines: 1))),
                      if (rows[i].toggle != null)
                        Positioned(left: 294, top: 17, child: akToggle(rows[i].toggle!, rows[i].onTap))
                      else
                        Positioned(left: 322, top: 21, child: svgS(AkI.chevron)),
                      if (i < rows.length - 1) Positioned(left: 18, top: 61, child: Container(width: 322, height: 1, color: const Color(0xFFEEF3F0))),
                    ]),
                  ),
                ),
              ),
          ]),
        )),
        P(16, 306 + listH + 14, Container(
          width: 358,
          height: 52,
          decoration: BoxDecoration(color: const Color(0xFFFDEBDD), borderRadius: BorderRadius.circular(28)),
          child: Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(28), onTap: onSignOut, child: Center(child: t('Çıkış yap', 15, w6, AkC.red)))),
        )),
      ],
    );
  }
}

/// Tüm bitkiler (ana sayfadaki "Tümü"). Figma'da ayrı çizimi yok; Profil listesinin diliyle.
class PlantListView extends StatelessWidget {
  const PlantListView({super.key, required this.items, required this.query, required this.onBack, required this.onAdd});
  final List<PlantListItem> items;
  final TextEditingController query;
  final VoidCallback onBack, onAdd;

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 210 + items.length * 88.0 + 120,
      background: vgrad([(0, AkC.mintTop), (0.18, AkC.mintMid), (0.24, Colors.white), (1, Colors.white)]),
      bottom: Stack(children: [Positioned(left: 16, top: 20, child: AkPill('+ Bitki ekle', width: 358, onTap: onAdd))]),
      bottomHeight: 100,
      children: [
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(0, 58, IgnorePointer(child: SizedBox(width: kW, child: t('Bitkilerim', 16, w6, AkC.ink, align: TextAlign.center)))),
        P(16, 110, Container(
          width: 358,
          height: 56,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AkC.line), boxShadow: [sh(0.05, 14, 6)]),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(children: [
            svgS('<svg width="20" height="20" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="11" cy="11" r="6.5" stroke="#87938D" stroke-width="1.8"/><path d="M16 16L20 20" stroke="#87938D" stroke-width="1.8" stroke-linecap="round"/></svg>'),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: query,
                cursorColor: AkC.orange,
                style: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 15, fontWeight: FontWeight.w500, color: AkC.ink, letterSpacing: 0),
                decoration: const InputDecoration(isCollapsed: true, filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, hintText: 'Bitkilerimde ara', hintStyle: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 15, color: Color(0xFF9AA7A0))),
              ),
            ),
          ]),
        )),
        for (var i = 0; i < items.length; i++) P(16, 186 + i * 88.0, _row(items[i])),
        if (items.isEmpty) P(0, 220, SizedBox(width: kW, child: t('Aramana uyan bitki yok', 14, w5, AkC.muted, align: TextAlign.center))),
      ],
    );
  }

  Widget _row(PlantListItem it) {
    const ring = [AkC.green, Color(0xFFB45309), AkC.red];
    const bg = [Color(0xFFE6F6EE), Color(0xFFFFF4E2), Color(0xFFFDEBDD)];
    const fg = [Color(0xFF2F7A58), Color(0xFFB45309), AkC.red];
    return GestureDetector(
      onTap: it.onTap,
      child: Container(
        width: 358,
        height: 76,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [sh(0.06, 14, 5)]),
        child: Stack(children: [
          Positioned(left: 10, top: 10, child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: const Color(0xFFF3F7F4), shape: BoxShape.circle, border: Border.all(color: ring[it.state], width: 2)),
            clipBehavior: Clip.antiAlias,
            padding: EdgeInsets.fromLTRB(it.file != null ? 0 : 5, it.file != null ? 0 : 4, it.file != null ? 0 : 5, 0),
            child: plantImg(it.photo, file: it.file, fit: it.file != null ? BoxFit.cover : BoxFit.contain),
          )),
          Positioned(left: 80, top: 16, child: SizedBox(width: 170, child: t(it.name, 15, w6, AkC.ink, maxLines: 1))),
          Positioned(left: 80, top: 40, child: SizedBox(width: 170, child: t(it.sub, 12, w4, AkC.muted, maxLines: 1))),
          Positioned(right: 14, top: 26, child: badge(it.status, bg: bg[it.state], fg: fg[it.state], dot: fg[it.state], size: 11)),
        ]),
      ),
    );
  }
}

class PlantListItem {
  const PlantListItem({required this.name, required this.sub, required this.status, required this.state, this.photo, this.file, this.onTap, this.nem, this.esik});
  final String name, sub, status;

  /// Sensörlü bitkide anlık nem ve sulama eşiği (yüzde).
  final double? nem, esik;
  final int state;
  final String? photo;
  final File? file;
  final VoidCallback? onTap;
}
