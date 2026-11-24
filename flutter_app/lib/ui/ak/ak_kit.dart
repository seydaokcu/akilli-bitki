// Seçenek 1 tasarım kiti (Figma "Tasarım2" sayfası).
//
// Ekranlar Figma'daki 390 px genişlikli tasarım koordinatlarıyla kurulur ve
// cihaz genişliğine ölçeklenir; böylece yerleşim Figma ile birebir aynı kalır.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../leafy/ana_sayfa_view.dart' show LeafyMenu;

const double kW = 390;

abstract final class AkC {
  static const ink = Color(0xFF1E3B30);
  static const muted = Color(0xFF87938D);
  static const body = Color(0xFF56625C);
  static const body2 = Color(0xFF4F5D56);
  static const orange = Color(0xFFEB8E2C);
  static const link = Color(0xFF3E8A2E);
  static const green = Color(0xFF5CC45A);
  static const red = Color(0xFFC2410C);
  static const blue = Color(0xFF3DB2E0);
  static const line = Color(0xFFE3ECE7);
  static const mintTop = Color(0xFFB5EFE9);
  static const mintMid = Color(0xFFEDF9F2);
  static const navOff = Color(0xFFA3AFA9);
  static const navOffText = Color(0xFF8E9A94);
}

/// Plus Jakarta Sans metin.
Text t(String s, double size, FontWeight w, Color c,
        {bool italic = false, double? height, TextAlign? align, double? width, int? maxLines}) =>
    Text(
      s,
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : null,
      style: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: size,
        fontWeight: w,
        color: c,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        height: height != null ? height / size : null,
        letterSpacing: 0,
        fontFamilyFallback: const ['GlyphFallback'],
      ),
    );

const w4 = FontWeight.w400, w5 = FontWeight.w500, w6 = FontWeight.w600, w7 = FontWeight.w700, w8 = FontWeight.w800;

/// Figma'daki gölge: renk (0.1,0.3,0.22), opaklık, bulanıklık, y kayması.
BoxShadow sh(double a, double blur, double y, [Color base = const Color(0xFF1A4D38)]) =>
    BoxShadow(color: base.withValues(alpha: a), blurRadius: blur, offset: Offset(0, y));

BoxShadow shOrange(double a, double blur, double y) => BoxShadow(color: const Color(0xFFEB8C2B).withValues(alpha: a), blurRadius: blur, offset: Offset(0, y));

LinearGradient vgrad(List<(double, Color)> stops) => LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: [for (final s in stops) s.$1],
      colors: [for (final s in stops) s.$2],
    );

/// Ana sayfa / giriş zemini: nane → beyaz.
LinearGradient mintBg(double k) => vgrad([(0, AkC.mintTop), (k, AkC.mintMid), (k + 0.05, Colors.white), (1, Colors.white)]);

Widget P(double x, double y, Widget child, {double? w, double? h}) => Positioned(left: x, top: y, width: w, height: h, child: child);

/// Satır içi SVG.
Widget svgS(String s, {double? w, double? h}) {
  // Genişlik/yükseklik verilmezse SVG'nin kendi width/height özniteliği kullanılır.
  final mw = RegExp(r'<svg[^>]*?\swidth="([\d.]+)"').firstMatch(s);
  final mh = RegExp(r'<svg[^>]*?\sheight="([\d.]+)"').firstMatch(s);
  return SvgPicture.string(s, width: w ?? (mw != null ? double.parse(mw.group(1)!) : null), height: h ?? (mh != null ? double.parse(mh.group(1)!) : null));
}

/// assets/illustrations altındaki vektör çizim.
Widget ill(String name, {double? w, double? h, BoxFit fit = BoxFit.contain}) =>
    SvgPicture.asset('assets/illustrations/$name.svg', width: w, height: h, fit: fit);

/// Bitki fotoğrafı: uygulama içi dekupe ya da kullanıcının dosyası.
Widget plantImg(String? key, {File? file, BoxFit fit = BoxFit.contain, double? w, double? h}) {
  if (file != null) return Image.file(file, fit: fit, width: w, height: h);
  return Image.asset('assets/images/${key ?? 'pothos'}.png', fit: fit, width: w, height: h);
}

/// Figma çerçevesini cihaz genişliğine ölçekleyerek çizer.
/// [body] kaydırılabilir alan (tasarım yüksekliği [height]); [fixed] ekrana sabit katman
/// (tasarım koordinatları, 844 yüksekliğe göre değil ekranın altına göre: [fixedBottom]).
class AkScreen extends StatefulWidget {
  const AkScreen({
    super.key,
    required this.height,
    required this.children,
    this.background,
    this.color = Colors.white,
    this.bottom,
    this.bottomHeight = 0,
    this.scroll = true,
    this.lightStatus = false,
  });

  final double height;
  final List<Widget> children;
  final Gradient? background;
  final Color color;

  /// Ekranın altına sabit katman (alt menü, eylem çubuğu); tasarım genişliğinde.
  final Widget? bottom;
  final double bottomHeight;
  final bool scroll;
  final bool lightStatus;

  @override
  State<AkScreen> createState() => _AkScreenState();
}

class _AkScreenState extends State<AkScreen> {
  final _scrolled = ValueNotifier(false);

  Color get _top {
    final g = widget.background;
    return g is LinearGradient ? g.colors.first : widget.color;
  }

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final scale = mq.size.width / kW;
    final screenH = mq.size.height / scale;
    final h = widget.scroll ? widget.height : screenH;
    final ch = h < screenH ? screenH : h;
    final canvas = SizedBox(width: kW, height: ch, child: Stack(clipBehavior: Clip.hardEdge, children: widget.children));
    final content = SizedBox(width: mq.size.width, height: ch * scale, child: FittedBox(fit: BoxFit.fill, alignment: Alignment.topLeft, child: canvas));
    final scrollable = widget.scroll
        ? SingleChildScrollView(padding: EdgeInsets.only(bottom: widget.bottom != null ? widget.bottomHeight * scale : 0), child: content)
        : content;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (widget.lightStatus ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: widget.color,
        resizeToAvoidBottomInset: false,
        body: Container(
          decoration: BoxDecoration(gradient: widget.background, color: widget.background == null ? widget.color : null),
          child: Stack(children: [
            Positioned.fill(
              child: widget.scroll
                  ? NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n.depth == 0) _scrolled.value = n.metrics.pixels > 4;
                        return false;
                      },
                      child: scrollable,
                    )
                  : scrollable,
            ),
            // Kaydırınca içerik durum çubuğunun altına girmesin.
            if (widget.scroll)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: mq.padding.top + 8,
                child: IgnorePointer(
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _scrolled,
                    builder: (_, on, __) => AnimatedOpacity(
                      opacity: on ? 1 : 0,
                      duration: const Duration(milliseconds: 160),
                      child: Container(decoration: BoxDecoration(gradient: vgrad([(0, _top), (mq.padding.top / (mq.padding.top + 8), _top), (1, _top.withValues(alpha: 0))]))),
                    ),
                  ),
                ),
              ),
            if (widget.bottom != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SizedBox(
                  height: widget.bottomHeight * scale,
                  child: FittedBox(fit: BoxFit.fill, alignment: Alignment.topLeft, child: SizedBox(width: kW, height: widget.bottomHeight, child: widget.bottom)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Dokunulabilir alan.
Widget tap(Widget child, VoidCallback? onTap, {double radius = 0}) => Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: child),
    );

/// Turuncu ana düğme / beyaz ikincil düğme (56 yükseklik, tam yuvarlak).
class AkPill extends StatelessWidget {
  const AkPill(this.label, {super.key, required this.width, this.primary = true, this.onTap, this.height = 56, this.icon, this.loading = false, this.fontSize = 16, this.outlined = false, this.dark = false});
  final String label;
  final double width, height, fontSize;
  final bool primary, loading;

  /// İkincil düğme: kenarlıklı (true) ya da gölgeli (false, giriş ekranları).
  final bool outlined;

  /// Koyu yeşil düğme (Sulamayı durdur).
  final bool dark;
  final VoidCallback? onTap;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: dark ? AkC.ink : (primary ? AkC.orange : Colors.white),
        borderRadius: BorderRadius.circular(height / 2),
        border: !primary && !dark && outlined ? Border.all(color: AkC.line) : null,
        boxShadow: dark ? [sh(0.2, 18, 8)] : (primary ? [shOrange(0.28, 18, 8)] : (outlined ? null : [sh(0.07, 16, 6)])),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2),
          onTap: loading ? null : onTap,
          child: Center(
            child: loading
                ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: primary || dark ? Colors.white : AkC.orange))
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    if (icon != null) ...[svgS(icon!), const SizedBox(width: 10)],
                    t(label, fontSize, w6, primary || dark ? Colors.white : AkC.ink),
                  ]),
          ),
        ),
      ),
    );
  }
}

/// 44 px beyaz yuvarlak ikon düğmesi.
Widget circleBtn(String icon, VoidCallback? onTap, {Color bg = Colors.white, double opacity = 0.92, bool shadow = true}) => Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: bg.withValues(alpha: opacity), shape: BoxShape.circle, boxShadow: shadow ? [sh(0.08, 14, 4)] : null),
      child: Material(color: Colors.transparent, shape: const CircleBorder(), child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: Center(child: svgS(icon)))),
    );

/// Küçük rozet (nokta + metin).
Widget badge(String label, {Color bg = Colors.white, Color fg = AkC.ink, Color? dot, double size = 12, List<BoxShadow>? shadow, FontWeight weight = w6}) => Container(
      padding: EdgeInsets.fromLTRB(dot != null ? 10 : 12, 6, 12, 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14), boxShadow: shadow),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (dot != null) ...[Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)), const SizedBox(width: 6)],
        t(label, size, weight, fg),
      ]),
    );

/// Giriş alanı (etiket + 56 px beyaz kutu).
class AkField extends StatefulWidget {
  const AkField({super.key, required this.label, required this.controller, this.focus = false, this.obscure = false, this.onEye, this.hint, this.keyboard, this.onChanged, this.italic = false, this.tag});
  final String label;
  final TextEditingController controller;
  final bool focus, obscure, italic;
  final VoidCallback? onEye;
  final String? hint, tag;
  final TextInputType? keyboard;
  final ValueChanged<String>? onChanged;

  @override
  State<AkField> createState() => _AkFieldState();
}

class _AkFieldState extends State<AkField> {
  final _node = FocusNode();

  @override
  void initState() {
    super.initState();
    _node.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 358,
      height: 80,
      child: Stack(children: [
        P(0, 0, t(widget.label, 13, w5, AkC.ink)),
        P(0, 24, Container(
          width: 358,
          height: 56,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: (widget.focus || _node.hasFocus) ? AkC.orange : AkC.line, width: (widget.focus || _node.hasFocus) ? 1.5 : 1), boxShadow: [sh(0.05, 14, 6)]),
          padding: EdgeInsets.only(left: 18, right: widget.onEye != null || widget.tag != null ? 6 : 18),
          child: Row(children: [
            Expanded(
              child: TextField(
                focusNode: _node,
                controller: widget.controller,
                obscureText: widget.obscure,
                keyboardType: widget.keyboard,
                onChanged: widget.onChanged,
                cursorColor: AkC.orange,
                obscuringCharacter: '•',
                style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 15, fontWeight: w5, color: AkC.ink, letterSpacing: 0, fontStyle: widget.italic ? FontStyle.italic : FontStyle.normal),
                decoration: InputDecoration(isCollapsed: true, filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, hintText: widget.hint, hintStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 15, color: Color(0xFF9AA7A0))),
              ),
            ),
            if (widget.tag != null)
              Container(
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFE6F6EE), borderRadius: BorderRadius.circular(10)),
                child: t(widget.tag!, 11, w6, AkC.link),
              ),
            if (widget.onEye != null) IconButton(onPressed: widget.onEye, icon: svgS(AkI.eye)),
          ]),
        )),
      ]),
    );
  }
}

/// Beyaz-saydam geçiş katmanı (alt kenar).
Widget fadeToWhite(double w, double h, {Color c = Colors.white}) => IgnorePointer(
      child: Container(width: w, height: h, decoration: BoxDecoration(gradient: vgrad([(0, c.withValues(alpha: 0)), (1, c)]))),
    );

/// Açık-kapalı anahtarı (Figma: 46×28, yeşil).
Widget akToggle(bool on, VoidCallback? onTap) => GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 46,
        height: 28,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: on ? AkC.green : const Color(0xFFD7E3DC), borderRadius: BorderRadius.circular(14)),
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(width: 22, height: 22, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
      ),
    );

// ─────────────────────────── Alt menü (bileşen 95:195) ───────────────────────────

class AkNavBar extends StatelessWidget {
  const AkNavBar({super.key, required this.active, required this.onTap});

  /// 0 Bitkilerim, 1 Hastalık, 2 Tanıma, 3 Takvim, 4 Profil
  final int active;
  final ValueChanged<int> onTap;

  static const _labels = ['Bitkilerim', 'Hastalık', 'Tanıma', 'Takvim', 'Profil'];

  @override
  Widget build(BuildContext context) {
    final icons = [AkI.navHome, AkI.navHeart, null, AkI.navCal, AkI.navUser];
    return SizedBox(
      width: 358,
      height: 70,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(width: 358, height: 70, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [sh(0.10, 24, 8)])),
        for (var i = 0; i < 5; i++)
          if (i != 2)
            Positioned(
              left: 36 + i * 71.5 - 30,
              top: 0,
              width: 60,
              height: 70,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: Stack(children: [
                  Positioned(left: 18, top: 13, child: svgS(icons[i]!(i == active ? AkC.green : AkC.navOff))),
                  Positioned(left: 0, right: 0, top: 43, child: t(_labels[i], 10.5, i == active ? w6 : w5, i == active ? AkC.green : AkC.navOffText, align: TextAlign.center)),
                ]),
              ),
            ),
        Positioned(
          left: 179 - 36,
          top: -24,
          width: 72,
          height: 72,
          child: GestureDetector(
            onTap: () => onTap(2),
            child: Container(
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: const Color(0xFFDDF4E7), width: 4, strokeAlign: BorderSide.strokeAlignOutside), boxShadow: [sh(0.16, 16, 6)]),
              child: Center(child: svgS(AkI.navScan)),
            ),
          ),
        ),
        Positioned(left: 0, right: 0, top: 49, child: IgnorePointer(child: t('Tanıma', 10.5, active == 2 ? w6 : w5, active == 2 ? AkC.green : AkC.navOffText, align: TextAlign.center))),
      ]),
    );
  }
}

/// Alt menü katmanı (118 birim): bütün sekmelerde aynı Leafy menüsü (A · Kayan damla).
Widget navLayer(int active, ValueChanged<int> onTap) => Stack(clipBehavior: Clip.none, children: [
      Positioned(left: 0, right: 0, bottom: 0, height: 105, child: LeafyMenu(aktif: active, onNav: onTap)),
    ]);

const double kNavLayerH = 118;

// ─────────────────────────── İkonlar (Figma'daki SVG'ler) ───────────────────────────

abstract final class AkI {
  static String navHome(Color c) => '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M3.5 11.2C3.5 10.6 3.8 10 4.3 9.6L10.8 4.6C11.5 4.1 12.5 4.1 13.2 4.6L19.7 9.6C20.2 10 20.5 10.6 20.5 11.2V19C20.5 20.1 19.6 21 18.5 21H5.5C4.4 21 3.5 20.1 3.5 19V11.2Z" fill="${hex(c)}"/><rect x="9" y="17" width="6" height="2" rx="1" fill="#FFFFFF" fill-opacity="0.8"/></svg>';
  static String navHeart(Color c) => '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M12 20.5C12 20.5 3 15.2 3 8.8C3 6.1 5.1 4 7.7 4C9.5 4 11.1 5 12 6.5C12.9 5 14.5 4 16.3 4C18.9 4 21 6.1 21 8.8C21 15.2 12 20.5 12 20.5Z" fill="${hex(c)}"/><path d="M15 10.5H19M17 8.5V12.5" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round"/></svg>';
  static String navCal(Color c) => '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><rect x="3.5" y="5" width="17" height="16" rx="3.5" fill="${hex(c)}"/><path d="M8 3V6.5M16 3V6.5" stroke="${hex(c)}" stroke-width="1.8" stroke-linecap="round"/><path d="M3.5 9.5H20.5" stroke="#FFFFFF" stroke-opacity="0.85" stroke-width="1.6"/><circle cx="8.5" cy="14.5" r="1.3" fill="#FFFFFF"/><circle cx="12" cy="14.5" r="1.3" fill="#FFFFFF"/><circle cx="15.5" cy="14.5" r="1.3" fill="#FFFFFF"/></svg>';
  static String navDrop(Color c) => '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M12 2.8C12 2.8 4.8 10.4 4.8 15C4.8 18.9 8 22 12 22C16 22 19.2 18.9 19.2 15C19.2 10.4 12 2.8 12 2.8Z" fill="${hex(c)}"/><path d="M9 15.5C9 17.2 10.3 18.5 12 18.5" stroke="#FFFFFF" stroke-opacity="0.85" stroke-width="1.6" stroke-linecap="round"/></svg>';
  static String navUser(Color c) => '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="12" cy="8" r="4.5" fill="${hex(c)}"/><path d="M3.8 20.2C4.6 16.3 7.9 14 12 14C16.1 14 19.4 16.3 20.2 20.2C20.3 20.7 19.9 21 19.4 21H4.6C4.1 21 3.7 20.7 3.8 20.2Z" fill="${hex(c)}"/></svg>';
  static const navScan = '<svg width="34" height="34" viewBox="0 0 34 34" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M3 10V6C3 4.3 4.3 3 6 3H10M24 3H28C29.7 3 31 4.3 31 6V10M31 24V28C31 29.7 29.7 31 28 31H24M10 31H6C4.3 31 3 29.7 3 28V24" stroke="#2B3A33" stroke-width="2.4" stroke-linecap="round"/><path d="M17 25V16" stroke="#5CC45A" stroke-width="2.4" stroke-linecap="round"/><path d="M17 18C17 13.5 13.8 11 10 11.5C10 15.2 12.8 18 17 18Z" fill="#5CC45A"/><path d="M17 16.5C17 12.5 20 10 24 10.5C23.8 14.3 20.9 16.8 17 16.5Z" fill="#5CC45A"/></svg>';

  static String back([Color c = AkC.ink]) => '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M15 5L8 12L15 19" stroke="${hex(c)}" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  static const more = '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="12" cy="5.5" r="1.7" fill="#1E3B30"/><circle cx="12" cy="12" r="1.7" fill="#1E3B30"/><circle cx="12" cy="18.5" r="1.7" fill="#1E3B30"/></svg>';
  static const bell = '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M6 10C6 6.7 8.7 4 12 4C15.3 4 18 6.7 18 10V14L20 17H4L6 14V10Z" stroke="#1E3B30" stroke-width="1.7" stroke-linejoin="round"/><path d="M10 20C10.4 20.6 11.1 21 12 21C12.9 21 13.6 20.6 14 20" stroke="#1E3B30" stroke-width="1.7" stroke-linecap="round"/></svg>';
  static const share = '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M12 15V4M12 4L8 8M12 4L16 8" stroke="#1E3B30" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/><path d="M5 12V18C5 19.1 5.9 20 7 20H17C18.1 20 19 19.1 19 18V12" stroke="#1E3B30" stroke-width="1.8" stroke-linecap="round"/></svg>';
  static const eye = '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M2 12C4 7.5 7.6 5 12 5C16.4 5 20 7.5 22 12C20 16.5 16.4 19 12 19C7.6 19 4 16.5 2 12Z" stroke="#87938D" stroke-width="1.6"/><circle cx="12" cy="12" r="3" stroke="#87938D" stroke-width="1.6"/></svg>';
  static const google = '<svg width="20" height="20" viewBox="0 0 48 48" xmlns="http://www.w3.org/2000/svg"><path fill="#FFC107" d="M43.6 20.1H42V20H24v8h11.3C33.7 32.7 29.2 36 24 36c-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.8 1.2 7.9 3l5.7-5.7C34 6.1 29.3 4 24 4 12.9 4 4 12.9 4 24s8.9 20 20 20 20-8.9 20-20c0-1.3-.1-2.6-.4-3.9z"/><path fill="#FF3D00" d="M6.3 14.7l6.6 4.8C14.7 15.1 19 12 24 12c3.1 0 5.8 1.2 7.9 3l5.7-5.7C34 6.1 29.3 4 24 4 16.3 4 9.7 8.3 6.3 14.7z"/><path fill="#4CAF50" d="M24 44c5.2 0 9.9-2 13.4-5.2l-6.2-5.2C29.2 35.1 26.7 36 24 36c-5.2 0-9.6-3.3-11.3-7.9l-6.5 5C9.5 39.6 16.2 44 24 44z"/><path fill="#1976D2" d="M43.6 20.1H42V20H24v8h11.3c-.8 2.2-2.2 4.2-4.1 5.6l6.2 5.2C37 39.2 44 34 44 24c0-1.3-.1-2.6-.4-3.9z"/></svg>';
  static const check = '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M5 12.5L10 17.5L19 7" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  static const checkBig = '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M5 12.5L10 17.5L19 7" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  static const dropWhite = '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M12 2.8C12 2.8 4.8 10.4 4.8 15C4.8 18.9 8 22 12 22C16 22 19.2 18.9 19.2 15C19.2 10.4 12 2.8 12 2.8Z" fill="#FFFFFF"/></svg>';
  static const chatWhite = '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4 6C4 4.9 4.9 4 6 4H18C19.1 4 20 4.9 20 6V15C20 16.1 19.1 17 18 17H10L6 20V17C4.9 17 4 16.1 4 15V6Z" fill="#FFFFFF"/><circle cx="9" cy="10.5" r="1.2" fill="#EB8E2C"/><circle cx="12" cy="10.5" r="1.2" fill="#EB8E2C"/><circle cx="15" cy="10.5" r="1.2" fill="#EB8E2C"/></svg>';
  static const camera = '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4 8C4 6.9 4.9 6 6 6H8L9.5 4H14.5L16 6H18C19.1 6 20 6.9 20 8V17C20 18.1 19.1 19 18 19H6C4.9 19 4 18.1 4 17V8Z" stroke="#FFFFFF" stroke-width="1.7"/><circle cx="12" cy="12.5" r="3.5" stroke="#FFFFFF" stroke-width="1.7"/></svg>';
  static const chevron = '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M9 5L16 12L9 19" stroke="#B3BDB7" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  static const leafGreen = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M4 20C4 11 9 5 19 4C19 14 13 19 4 20Z" fill="#5CC45A"/></svg>';
}

String hex(Color c) {
  final v = c.toARGB32() & 0xFFFFFF;
  return '#${v.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}
