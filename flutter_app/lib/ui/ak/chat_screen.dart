// Tasarım5 · Çiko sohbet, "A · Krem defter" (web prototipi sohbet.html). Mesaj listesi değişken
// uzunlukta olduğundan sabit tuval yerine akışkan yerleşim; ölçüler prototipteki birimler.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ak_kit.dart';

class ChatButton {
  const ChatButton(this.label, {this.primary = false, this.onTap});
  final String label;
  final bool primary;
  final VoidCallback? onTap;
}

class ChatMessage {
  const ChatMessage({required this.fromUser, required this.text, this.steps = const [], this.tip, this.buttons = const [], this.error = false, this.image, this.badge});
  final bool fromUser, error;
  final String text;

  /// Kullanıcının eklediği fotoğraf.
  final File? image;

  /// Çiko mesajının üstündeki model sonucu ("Hastalık modeli · Yaprak Lekesi %81").
  final String? badge;
  final List<String> steps;
  final String? tip;
  final List<ChatButton> buttons;
}

/// Krem defter renkleri.
abstract final class FilizC {
  static const zemin = Color(0xFFFBF6E9);
  static const ustAcik = Color(0xFFF2F8DE);
  static const lacivert = Color(0xFF0F1438);
  static const koyu = Color(0xFF1E2747);
  static const gri = Color(0xFF7A7F93);
  static const soluk = Color(0xFF8A8FA3);
  static const zamanZemin = Color(0xFFF1EADA);
  static const yesil = Color(0xFF3F8A2B);
  static const limon = Color(0xFFB6E61F);
  static const limonAcik = Color(0xFFE6F4C3);
  static const limonYazi = Color(0xFF2F6B2A);
  static const ipucuZemin = Color(0xFFF4FADF);
  static const ipucuYazi = Color(0xFF3D5A1E);
  static const cizgi = Color(0xFFD8D1BE);
  static const hizliCizgi = Color(0xFFD9E9B0);
  static const hizliYazi = Color(0xFF2F5E1E);
  static const rozetZemin = Color(0xFFFDE8E1);
  static const rozetYazi = Color(0xFFC24A26);
  static const kirmizi = Color(0xFFD9542E);
}

BoxShadow _golge(double a, double blur, double y) => BoxShadow(color: Color.fromRGBO(60, 50, 20, a), blurRadius: blur, offset: Offset(0, y));

const _leafy = 'assets/ana/leafy_menu.webp';

const _balonFiliz = BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20), bottomRight: Radius.circular(20), bottomLeft: Radius.circular(6));

class FilizChatView extends StatelessWidget {
  const FilizChatView({
    super.key,
    required this.messages,
    required this.input,
    required this.typing,
    required this.timeLabel,
    this.quick = const [],
    this.contextTitle,
    this.contextSub,
    this.contextPhoto,
    this.contextFile,
    this.scroll,
    this.onSend,
    this.onQuick,
    this.onBack,
    this.onMenu,
    this.onPhoto,
    this.onMic,
    this.listening = false,
    this.hak,
    this.hakToplam = 3,
    this.hakOdul = 2,
    this.onReklam,
  });

  /// Kalan soru hakkı; null iken rozet gösterilmez. Başlıkta damla rozeti olarak görünür.
  final int? hak;

  /// Günlük ücretsiz hak (damla sayısı) ve reklam başına kazanılan hak.
  final int hakToplam, hakOdul;

  /// Rozet kartındaki "Reklam izle" bağlantısı.
  final VoidCallback? onReklam;

  final VoidCallback? onPhoto;

  /// Sesli soru (konuşmayı yazıya çevirir); [listening] dinlerken true.
  final VoidCallback? onMic;
  final bool listening;
  final List<ChatMessage> messages;
  final TextEditingController input;
  final bool typing;
  final String timeLabel;

  /// Yazma çubuğunun üstünde yatay kayan hızlı sorular.
  final List<String> quick;
  final String? contextTitle, contextSub, contextPhoto;
  final File? contextFile;
  final ScrollController? scroll;
  final VoidCallback? onSend, onBack, onMenu;
  final ValueChanged<String>? onQuick;

  static String _geri(String c) => '<svg width="12" height="20" viewBox="0 0 12 20"><path d="M10 2 2 10l8 8" fill="none" stroke="$c" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  static String _menu(String c) => '<svg width="20" height="6" viewBox="0 0 20 6"><circle cx="3" cy="3" r="2.6" fill="$c"/><circle cx="10" cy="3" r="2.6" fill="$c"/><circle cx="17" cy="3" r="2.6" fill="$c"/></svg>';
  static String _foto(String c) => '<svg width="22" height="22" viewBox="0 0 24 24" fill="none"><rect x="3" y="6" width="18" height="14" rx="4" stroke="$c" stroke-width="1.9"/><circle cx="12" cy="13" r="3.6" stroke="$c" stroke-width="1.9"/><path d="M8.5 6 10 3.8h4L15.5 6" stroke="$c" stroke-width="1.9" stroke-linejoin="round"/></svg>';
  static String _mik(String c) => '<svg width="22" height="22" viewBox="0 0 24 24" fill="none"><rect x="9" y="3" width="6" height="11" rx="3" stroke="$c" stroke-width="1.9"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21" stroke="$c" stroke-width="1.9" stroke-linecap="round"/></svg>';
  static String _gonder(String c) => '<svg width="22" height="22" viewBox="0 0 24 24"><path d="M4 12 20 4l-5 16-3-7-8-1Z" fill="$c"/></svg>';
  static String _ok(String c) => '<svg width="8" height="14" viewBox="0 0 8 14"><path d="M1.5 1.5 6.5 7l-5 5.5" fill="none" stroke="$c" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  static String _ampul(String c) => '<svg width="16" height="16" viewBox="0 0 24 24" fill="none"><path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2V16h5v-.1c0-.8.4-1.5 1-2A6 6 0 0 0 12 3Z" stroke="$c" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/></svg>';

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: FilizC.zemin,
        resizeToAvoidBottomInset: true,
        body: Column(children: [
          Container(
            padding: EdgeInsets.fromLTRB(16, top + 8, 16, 12),
            decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [FilizC.ustAcik, FilizC.zemin])),
            child: _baslik(),
          ),
          if (contextTitle != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _baglam()),
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: FilizC.zamanZemin, borderRadius: BorderRadius.circular(10)),
                    child: t(timeLabel, 11.5, w6, FilizC.soluk),
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < messages.length; i++) ...[
                  _Gel(key: ValueKey('m$i'), child: messages[i].fromUser ? _ben(messages[i]) : _filiz(messages[i])),
                  const SizedBox(height: 12),
                ],
                if (typing) _Gel(key: const ValueKey('yz'), child: _yaziyor()),
              ],
            ),
          ),
          if (quick.isNotEmpty) _hizli(),
          _giris(context),
        ]),
      ),
    );
  }

  Widget _kare(String svg, VoidCallback? onTap, String tip) => Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [_golge(0.08, 8, 2)]),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: Tooltip(message: tip, child: Center(child: svgS(svg)))),
        ),
      );

  Widget _mini() => ClipOval(child: Image.asset(_leafy, width: 28, height: 28, fit: BoxFit.cover));

  Widget _baslik() => Row(children: [
        _kare(_geri('#0F1438'), onBack, 'Geri'),
        const SizedBox(width: 12),
        Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.white, spreadRadius: 3)]),
            child: ClipOval(child: Image.asset(_leafy, fit: BoxFit.cover)),
          ),
          Positioned(
            right: 0,
            bottom: 1,
            child: Container(width: 11, height: 11, decoration: BoxDecoration(color: const Color(0xFF4CB040), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2))),
          ),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            t('Çiko', 18, w8, FilizC.lacivert),
            t(typing ? 'yazıyor…' : 'Bitki asistanın · çevrimiçi', 12.5, w6, FilizC.yesil),
          ]),
        ),
        if (hak != null) ...[_hakRozeti(), const SizedBox(width: 8)],
        if (onMenu != null) _kare(_menu('#0F1438'), onMenu, 'Menü'),
      ]);

  static String _damla(bool dolu, String bos) => dolu
      ? '<svg width="12" height="14" viewBox="0 0 12 14"><path d="M6 1C3 5 1.5 7.3 1.5 9a4.5 4.5 0 0 0 9 0C10.5 7.3 9 5 6 1Z" fill="#7DB51A"/></svg>'
      : '<svg width="12" height="14" viewBox="0 0 12 14"><path d="M6 1C3 5 1.5 7.3 1.5 9a4.5 4.5 0 0 0 9 0C10.5 7.3 9 5 6 1Z" fill="none" stroke="$bos" stroke-width="1.4"/></svg>';

  /// Başlıktaki kalan hak rozeti: dolu damla = kalan hak. Dokununca ayrıntı kartı açılır.
  Widget _hakRozeti() => Builder(builder: (context) {
        final k = hak!;
        final bitti = k <= 0;
        return Semantics(
          button: true,
          label: bitti ? 'Soru hakkın bitti' : 'Kalan soru hakkı: $k',
          child: Material(
            color: bitti ? FilizC.rozetZemin : Colors.white,
            shape: StadiumBorder(side: BorderSide(color: bitti ? const Color(0xFFF3C9BA) : FilizC.hizliCizgi)),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => _hakKarti(context),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 11),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < hakToplam; i++) ...[
                    if (i > 0) const SizedBox(width: 3),
                    svgS(_damla(i < k, bitti ? '#E0A08A' : '#C9C2AE')),
                  ],
                  const SizedBox(width: 7),
                  t('$k', 14, w8, bitti ? FilizC.rozetYazi : FilizC.hizliYazi),
                ]),
              ),
            ),
          ),
        );
      });

  void _hakKarti(BuildContext context) {
    final k = hak ?? 0;
    final ucretsiz = k.clamp(0, hakToplam);
    final ek = k - ucretsiz;
    final top = MediaQuery.of(context).padding.top + 66;
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Kapat',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 140),
      pageBuilder: (ctx, _, __) => Stack(children: [
        Positioned(
          top: top,
          right: 16,
          width: 250,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            elevation: 0,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: [_golge(0.16, 30, 10)]),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                t('Bugünkü soru hakkın', 13, w8, FilizC.lacivert),
                const SizedBox(height: 10),
                Row(children: [
                  for (var i = 0; i < hakToplam; i++) ...[
                    if (i > 0) const SizedBox(width: 5),
                    Expanded(
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(color: i < ucretsiz ? const Color(0xFF7DB51A) : const Color(0xFFECE6D6), borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 10),
                t(
                  [
                    if (ucretsiz == hakToplam)
                      '$hakToplam ücretsiz sorunun hepsi duruyor.'
                    else if (ucretsiz == 0)
                      'Bugünkü ücretsiz soruların bitti.'
                    else
                      '$hakToplam ücretsiz sorudan $ucretsiz${const ["'i", "'si", "'ü", "'ü", "'i", "'sı", "'si", "'i", "'u"][(ucretsiz - 1) % 9]} kaldı.',
                    if (ek > 0) 'Reklamla kazandığın $ek soru da duruyor.',
                    'Gece yarısı yeniden $hakToplam olur.',
                  ].join(' '),
                  12.5, w6, const Color(0xFF5E6375),
                ),
                if (onReklam != null) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      Navigator.pop(ctx);
                      onReklam!();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: t('Reklam izle · +$hakOdul soru', 12.5, w8, FilizC.yesil),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ]),
      transitionBuilder: (ctx, a, _, child) => FadeTransition(opacity: a, child: ScaleTransition(alignment: Alignment.topRight, scale: Tween(begin: 0.92, end: 1.0).animate(a), child: child)),
    );
  }

  Widget _baglam() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [_golge(0.07, 12, 3)]),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(width: 52, height: 52, color: const Color(0xFFF3F1E8), child: plantImg(contextPhoto, file: contextFile, fit: contextFile != null || contextPhoto == 'aloe_lekeli' ? BoxFit.cover : BoxFit.contain)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              t(contextTitle!, 14.5, w8, FilizC.lacivert, maxLines: 1),
              if (contextSub != null) ...[const SizedBox(height: 2), t(contextSub!, 12, w5, FilizC.gri, maxLines: 1)],
            ]),
          ),
          const SizedBox(width: 8),
          svgS(_ok('#9AA0B4')),
        ]),
      );

  Widget _filiz(ChatMessage m) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        _mini(),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 290),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(color: m.error ? FilizC.rozetZemin : Colors.white, borderRadius: _balonFiliz, boxShadow: [_golge(0.06, 10, 2)]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (m.badge != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: FilizC.rozetZemin, borderRadius: BorderRadius.circular(10)),
                  child: t(m.badge!, 11.5, w8, FilizC.rozetYazi),
                ),
              SelectableText(m.text, style: TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 14.5, height: 1.5, fontWeight: w5, color: m.error ? FilizC.rozetYazi : FilizC.lacivert, letterSpacing: 0)),
              for (var i = 0; i < m.steps.length; i++)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 10 : 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(width: 22, height: 22, decoration: const BoxDecoration(color: FilizC.limonAcik, shape: BoxShape.circle), alignment: Alignment.center, child: t('${i + 1}', 12, w8, FilizC.limonYazi)),
                    const SizedBox(width: 10),
                    Expanded(child: Padding(padding: const EdgeInsets.only(top: 2), child: t(m.steps[i], 14, w5, FilizC.lacivert, height: 19))),
                  ]),
                ),
              if (m.tip != null)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
                  decoration: BoxDecoration(color: FilizC.ipucuZemin, borderRadius: BorderRadius.circular(12)),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.only(top: 1), child: svgS(_ampul('#5E8A1F'))),
                    const SizedBox(width: 8),
                    Expanded(child: t(m.tip!, 13, w6, FilizC.ipucuYazi, height: 18)),
                  ]),
                ),
              if (m.buttons.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(spacing: 8, runSpacing: 8, children: [for (final b in m.buttons) _eylem(b)]),
                ),
            ]),
          ),
        ),
      ]);

  Widget _eylem(ChatButton b) => Material(
        color: b.primary ? FilizC.koyu : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: b.primary ? BorderSide.none : const BorderSide(color: FilizC.cizgi, width: 1.5)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: b.onTap,
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), child: t(b.label, 13, w7, b.primary ? Colors.white : FilizC.lacivert)),
        ),
      );

  Widget _hizli() => SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          itemCount: quick.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: FilizC.hizliCizgi, width: 1.5)),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: typing ? null : () => onQuick?.call(quick[i]),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 13), child: Center(child: t(quick[i], 13, w6, FilizC.hizliYazi))),
            ),
          ),
        ),
      );

  Widget _ben(ChatMessage m) => Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 290),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: const BoxDecoration(
            color: FilizC.koyu,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20), bottomRight: Radius.circular(6), bottomLeft: Radius.circular(20)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (m.image != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(m.image!, width: 190, height: 150, fit: BoxFit.cover)),
              ),
            t(m.text, 14.5, w5, Colors.white, height: 21),
          ]),
        ),
      );

  Widget _yaziyor() => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        _mini(),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: _balonFiliz, boxShadow: [_golge(0.06, 10, 2)]),
          child: const _Noktalar(),
        ),
      ]);

  Widget _ikon(String svg, VoidCallback? onTap, String tip) => SizedBox(
        width: 38,
        height: 38,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: Tooltip(message: tip, child: Center(child: svgS(svg)))),
        ),
      );

  Widget _giris(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom > 0 ? 8.0 : MediaQuery.of(context).padding.bottom + 6;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25), boxShadow: [_golge(0.08, 12, 3)]),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: input,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 2000,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend?.call(),
                    cursorColor: FilizC.koyu,
                    style: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 14.5, fontWeight: w5, color: FilizC.lacivert, letterSpacing: 0),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      filled: false,
                      counterText: '',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: listening ? 'Dinliyorum…' : "Çiko'ya bir şey sor…",
                      hintStyle: const TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 14.5, fontWeight: w5, color: Color(0xFF9DA2B3)),
                    ),
                  ),
                ),
                if (onPhoto != null) _ikon(_foto('#7A7F93'), typing ? null : onPhoto, 'Fotoğraf ekle'),
                if (onMic != null)
                  listening ? _Nabiz(child: _ikon(_mik('#FFFFFF'), onMic, 'Dinlemeyi durdur')) : _ikon(_mik('#7A7F93'), typing ? null : onMic, 'Sesli sor'),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          _Gonder(enabled: !typing, onTap: onSend, svg: _gonder('#0F1438')),
        ]),
        const SizedBox(height: 6),
        t('Çiko yapay zekâ ile yanıt verir; kesin teşhis değildir.', 10.5, w5, FilizC.soluk),
      ]),
    );
  }
}

/// Sohbet menüsü (krem alt sayfa): sesli okuma anahtarı ve sohbeti temizle.
class FilizMenuSayfasi extends StatefulWidget {
  const FilizMenuSayfasi({super.key, required this.sesli, required this.onSesli, required this.onTemizle});
  final bool sesli;
  final ValueChanged<bool> onSesli;
  final VoidCallback onTemizle;

  @override
  State<FilizMenuSayfasi> createState() => _FilizMenuSayfasiState();
}

class _FilizMenuSayfasiState extends State<FilizMenuSayfasi> {
  late bool _sesli = widget.sesli;

  Widget _satir(String yazi, Widget? sag, VoidCallback onTap, {Color renk = FilizC.lacivert}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [Expanded(child: t(yazi, 15, w7, renk)), if (sag != null) sag])),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _satir(
              'Yanıtları sesli oku',
              Semantics(
                toggled: _sesli,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  height: 26,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(color: _sesli ? const Color(0xFF4CB040) : const Color(0xFFD6D9E2), borderRadius: BorderRadius.circular(13)),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment: _sesli ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(width: 20, height: 20, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                  ),
                ),
              ),
              () {
                setState(() => _sesli = !_sesli);
                widget.onSesli(_sesli);
              },
            ),
            _satir('Sohbeti temizle', null, widget.onTemizle, renk: FilizC.rozetYazi),
          ]),
        ),
      );
}

/// Mesaj gelişi: aşağıdan hafif yaylanarak belirir.
class _Gel extends StatefulWidget {
  const _Gel({super.key, required this.child});
  final Widget child;

  @override
  State<_Gel> createState() => _GelState();
}

class _GelState extends State<_Gel> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 350))..forward();
  late final _a = CurvedAnimation(parent: _c, curve: const Cubic(0.3, 1.4, 0.5, 1));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        child: widget.child,
        builder: (_, child) => Opacity(
          opacity: _c.value,
          child: Transform.translate(offset: Offset(0, 10 * (1 - _a.value)), child: Transform.scale(scale: 0.98 + 0.02 * _a.value, child: child)),
        ),
      );
}

class _Gonder extends StatefulWidget {
  const _Gonder({required this.enabled, required this.onTap, required this.svg});
  final bool enabled;
  final VoidCallback? onTap;
  final String svg;

  @override
  State<_Gonder> createState() => _GonderState();
}

class _GonderState extends State<_Gonder> {
  bool _bas = false;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Gönder',
        child: GestureDetector(
          onTapDown: widget.enabled ? (_) => setState(() => _bas = true) : null,
          onTapCancel: () => setState(() => _bas = false),
          onTapUp: (_) => setState(() => _bas = false),
          onTap: widget.enabled ? widget.onTap : null,
          child: AnimatedScale(
            scale: _bas ? 0.92 : 1,
            duration: const Duration(milliseconds: 200),
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(color: widget.enabled ? FilizC.limon : FilizC.limonAcik, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: svgS(widget.svg),
            ),
          ),
        ),
      );
}

/// Dinlerken mikrofonun etrafında atan turuncu halka.
class _Nabiz extends StatefulWidget {
  const _Nabiz({required this.child});
  final Widget child;

  @override
  State<_Nabiz> createState() => _NabizState();
}

class _NabizState extends State<_Nabiz> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, child) {
          final v = _c.value < 0.5 ? _c.value * 2 : (1 - _c.value) * 2;
          return Container(
            decoration: BoxDecoration(
              color: FilizC.kirmizi,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: FilizC.kirmizi.withValues(alpha: 0.45 * (1 - v)), spreadRadius: 10 * v)],
            ),
            child: child,
          );
        },
      );
}

/// "Yazıyor" noktaları: 0.15 sn arayla zıplar.
class _Noktalar extends StatefulWidget {
  const _Noktalar();

  @override
  State<_Noktalar> createState() => _NoktalarState();
}

class _NoktalarState extends State<_Noktalar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _z(int i) {
    final p = ((_c.value - i * 0.15) % 1) / 0.6;
    return p < 1 ? (p < 0.5 ? p * 2 : (1 - p) * 2) : 0;
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 20,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Transform.translate(
                offset: Offset(0, -4 * _z(i)),
                child: Opacity(opacity: 0.45 + 0.55 * _z(i), child: Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFFA6AEC4), shape: BoxShape.circle))),
              ),
            ],
          ]),
        ),
      );
}
