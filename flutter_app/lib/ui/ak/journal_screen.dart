// Bitki günlüğü: fotoğrafları tarih sırasıyla gösterir; "Oynat" ile zaman atlamalı izlenir.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ak_kit.dart';

class JournalView extends StatefulWidget {
  const JournalView({super.key, required this.plant, required this.photos, this.initial = 0, this.onBack, this.onDelete});
  final String plant;

  /// Eskiden yeniye: (dosya, tarih etiketi, "ilk fotoğraftan X gün sonra").
  final List<(File, String, String)> photos;
  final int initial;
  final VoidCallback? onBack;
  final ValueChanged<int>? onDelete;

  @override
  State<JournalView> createState() => _JournalViewState();
}

class _JournalViewState extends State<JournalView> {
  late final _page = PageController(initialPage: widget.initial);
  late int _i = widget.initial;
  Timer? _play;

  @override
  void dispose() {
    _play?.cancel();
    _page.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_play != null) {
      _play!.cancel();
      setState(() => _play = null);
      return;
    }
    if (_i >= widget.photos.length - 1) _page.jumpToPage(0);
    setState(() {
      _play = Timer.periodic(const Duration(milliseconds: 900), (_) {
        if (_i >= widget.photos.length - 1) {
          _play?.cancel();
          setState(() => _play = null);
        } else {
          _page.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.photos;
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: const Color(0xFF0F1A15),
        body: Stack(children: [
          PageView.builder(
            controller: _page,
            itemCount: p.length,
            onPageChanged: (i) => setState(() => _i = i),
            itemBuilder: (_, i) => Center(child: Image.file(p[i].$1, fit: BoxFit.contain)),
          ),
          Positioned(
            left: 16,
            right: 16,
            top: top + 8,
            child: Row(children: [
              circleBtn(AkI.back(Colors.white), widget.onBack, bg: Colors.black, opacity: 0.35, shadow: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  t(widget.plant, 17, w6, Colors.white, maxLines: 1),
                  t('${_i + 1} / ${p.length} fotoğraf', 12, w5, Colors.white70),
                ]),
              ),
              if (widget.onDelete != null)
                circleBtn('<svg width="22" height="22" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M5 7H19M10 11V17M14 11V17M6 7L7 19C7 20.1 7.9 21 9 21H15C16.1 21 17 20.1 17 19L18 7M9 7V4H15V7" stroke="white" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>',
                    () => widget.onDelete!(_i), bg: Colors.black, opacity: 0.35, shadow: false),
            ]),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.of(context).padding.bottom + 20,
            child: Column(children: [
              t(p[_i].$2, 20, w7, Colors.white),
              const SizedBox(height: 2),
              t(p[_i].$3, 13, w5, Colors.white70),
              const SizedBox(height: 14),
              Row(children: [
                for (var k = 0; k < p.length; k++)
                  Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(color: k <= _i ? AkC.orange : Colors.white24, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
              if (p.length > 1) AkPill(_play != null ? 'Durdur' : 'Zaman atlamalı oynat', width: 260, height: 50, fontSize: 15, onTap: _toggle),
            ]),
          ),
        ]),
      ),
    );
  }
}
