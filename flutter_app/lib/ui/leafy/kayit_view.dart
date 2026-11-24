// Tasarım5 · 07 Kayıt ol: tam limon gövde, üstte Leafy'nin yüzü. Yüz forma giriş ekranındaki gibi tepki verir;
// eller yüzün altından çıkıp gözleri kapatır.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'leafy_yuz.dart';

export 'leafy_yuz.dart' show LeafyTepki;

const _googleBeyaz = '<svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24"><path fill="#FFFFFF" d="M21.6 10.2H12v3.9h5.5c-.5 2.5-2.7 4.3-5.5 4.3a6.4 6.4 0 1 1 4.2-11.2l2.8-2.8A10.3 10.3 0 0 0 12 1.7a10.3 10.3 0 1 0 0 20.6c5.9 0 9.9-4.2 9.9-10 0-.7-.1-1.4-.3-2.1z"/></svg>';

class KayitView extends StatefulWidget {
  const KayitView({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.obscure,
    required this.accepted,
    required this.loading,
    required this.onGoogle,
    required this.onToggleObscure,
    required this.onToggleAccept,
    required this.onRegister,
    required this.onLogin,
    this.tepki = LeafyTepki.normal,
    this.tepkiSayac = 0,
  });

  final TextEditingController name, email, password;
  final bool obscure, accepted, loading;
  final VoidCallback onGoogle, onToggleObscure, onToggleAccept, onRegister, onLogin;
  final LeafyTepki tepki;
  final int tepkiSayac;

  @override
  State<KayitView> createState() => _KayitViewState();
}

class _KayitViewState extends State<KayitView> with TickerProviderStateMixin, LeafyYuzMixin {
  final _nf = FocusNode(), _ef = FocusNode(), _pf = FocusNode();
  bool _uzgun = false;

  // Yüz, giriş ekranındaki yerinden 502 birim yukarıda; eller 290 çizgisinin altında gizli.
  static const _dy = -502.0, _kirp = 290.0;

  @override
  void initState() {
    super.initState();
    for (final n in [_nf, _ef, _pf]) {
      n.addListener(_hedefle);
    }
    for (final c in [widget.name, widget.email]) {
      c.addListener(_hedefle);
    }
    _hedefle();
  }

  @override
  void didUpdateWidget(KayitView old) {
    super.didUpdateWidget(old);
    if (old.tepkiSayac != widget.tepkiSayac && widget.tepki == LeafyTepki.uzgun) {
      _uzgun = true;
      yuzSalla();
      Future.delayed(const Duration(milliseconds: 1600), () {
        if (mounted) {
          _uzgun = false;
          _hedefle();
        }
      });
    }
    _hedefle();
  }

  @override
  void dispose() {
    for (final c in [widget.name, widget.email]) {
      c.removeListener(_hedefle);
    }
    yuzKapat();
    for (final n in [_nf, _ef, _pf]) {
      n.dispose();
    }
    super.dispose();
  }

  void _hedefle() => yuzTepki(
        mutlu: widget.loading || widget.tepki == LeafyTepki.mutlu,
        uzgun: _uzgun,
        sifre: _pf.hasFocus,
        sifreAcik: !widget.obscure,
        izlenen: _nf.hasFocus ? widget.name : (_ef.hasFocus ? widget.email : null),
      );

  /// Klavye açıkken odaktaki alanın alt kenarı görünsün.
  double get _gorunsun => _pf.hasFocus ? 560 : (_ef.hasFocus ? 494 : 428);

  @override
  Widget build(BuildContext context) {
    const kucuk = TextStyle(fontFamily: kLeafyFont, fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF5F7A12));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: LeafyTuval(arkaPlan: kLeafyLime, gorunsun: _gorunsun, ustSinir: 2000, child: Stack(clipBehavior: Clip.hardEdge, children: [
        const Positioned.fill(child: ColoredBox(color: kLeafyLime)),
        leafyYuz(kubbe: false, dy: _dy, kirpAlt: _kirp),
        const Positioned(left: 0, right: 0, top: 298, child: Text('Büyümeye hazır mısın?', textAlign: TextAlign.center, style: TextStyle(fontFamily: kLeafyFont, fontSize: 27, fontWeight: FontWeight.w800, color: kLeafyNavy, letterSpacing: -0.6))),
        Positioned(left: 50, top: 358, width: 290, height: 54, child: LeafyAlan(limon: true, controller: widget.name, focus: _nf, ipucu: 'Adın', buyukHarf: TextCapitalization.words, sonraki: () => _ef.requestFocus())),
        Positioned(left: 50, top: 424, width: 290, height: 54, child: LeafyAlan(limon: true, controller: widget.email, focus: _ef, ipucu: 'E-posta', klavye: TextInputType.emailAddress, sonraki: () => _pf.requestFocus())),
        Positioned(left: 50, top: 490, width: 290, height: 54, child: LeafyAlan(limon: true, controller: widget.password, focus: _pf, ipucu: 'Şifre (en az 8 karakter)', gizli: widget.obscure, onGoz: widget.onToggleObscure, gonder: widget.onRegister)),
        Positioned(left: 44, right: 40, top: 551, child: LeafyBag(onTap: widget.onToggleAccept, child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 20, height: 20,
            decoration: BoxDecoration(color: widget.accepted ? kLeafyNavy : Colors.transparent, borderRadius: BorderRadius.circular(6), border: Border.all(color: kLeafyNavy, width: 2)),
            child: widget.accepted ? const Icon(Icons.check_rounded, size: 15, color: Color(0xFFC9F03F)) : null,
          ),
          const SizedBox(width: 10),
          const Flexible(child: Text.rich(TextSpan(children: [
            TextSpan(text: 'KVKK metnini', style: TextStyle(fontWeight: FontWeight.w700, color: kLeafyNavy)),
            TextSpan(text: ' okudum, kabul ediyorum.'),
          ]), style: TextStyle(fontFamily: kLeafyFont, fontSize: 12.5, fontWeight: FontWeight.w500, color: Color(0xFF4E6410)))),
        ]))),
        Positioned(left: 50, top: 598, width: 290, height: 54, child: LeafyDugme(yazi: 'Google ile devam et', dolgu: const Color(0xFFF2726B), yaziRenk: Colors.white, ikon: SvgPicture.string(_googleBeyaz, width: 18, height: 18), onTap: widget.loading ? null : widget.onGoogle)),
        Positioned(left: 50, top: 664, width: 290, height: 54, child: LeafyDugme(yazi: 'Haydi başlayalım!', dolgu: const Color(0xFF9ECC12), yaziRenk: kLeafyNavy, yukleniyor: widget.loading, onTap: widget.loading ? null : () {
          FocusScope.of(context).unfocus();
          widget.onRegister();
        })),
        Positioned(left: 24, right: 24, top: 726, child: Center(child: LeafyBag(onTap: widget.onLogin, child: const FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('Zaten hesabın var mı?', style: kucuk),
          SizedBox(width: 5),
          Text('Giriş yap', style: TextStyle(fontFamily: kLeafyFont, fontSize: 13.5, fontWeight: FontWeight.w700, color: kLeafyNavy)),
        ]))))),
      ])),
    );
  }
}