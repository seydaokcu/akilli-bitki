// Tasarım5 · 06 Giriş yap: krem kart + alttan bakan Leafy (tepkiler leafy_yuz.dart'ta).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../ak/ak_kit.dart' show AkI;

import 'leafy_yuz.dart';

export 'leafy_yuz.dart' show LeafyTepki;

class GirisView extends StatefulWidget {
  const GirisView({
    super.key,
    required this.email,
    required this.password,
    required this.obscure,
    required this.loading,
    required this.onToggleObscure,
    required this.onLogin,
    required this.onForgot,
    required this.onRegister,
    required this.onGoogle,
    this.tepki = LeafyTepki.normal,
    this.tepkiSayac = 0,
  });

  final TextEditingController email, password;
  final bool obscure, loading;
  final VoidCallback onToggleObscure, onLogin, onForgot, onRegister, onGoogle;
  final LeafyTepki tepki;

  /// Her artışta tepki yeniden oynatılır (ör. art arda iki hatalı deneme).
  final int tepkiSayac;

  @override
  State<GirisView> createState() => _GirisViewState();
}

class _GirisViewState extends State<GirisView> with TickerProviderStateMixin, LeafyYuzMixin {
  final _ef = FocusNode(), _pf = FocusNode();
  bool _uzgun = false;

  @override
  void initState() {
    super.initState();
    for (final n in [_ef, _pf]) {
      n.addListener(_hedefle);
    }
    widget.email.addListener(_hedefle);
    _hedefle();
  }

  @override
  void didUpdateWidget(GirisView old) {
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
    if (old.email != widget.email) {
      old.email.removeListener(_hedefle);
      widget.email.addListener(_hedefle);
    }
    _hedefle();
  }

  @override
  void dispose() {
    widget.email.removeListener(_hedefle);
    yuzKapat();
    _ef.dispose();
    _pf.dispose();
    super.dispose();
  }

  void _hedefle() => yuzTepki(
        mutlu: widget.loading || widget.tepki == LeafyTepki.mutlu,
        uzgun: _uzgun,
        sifre: _pf.hasFocus,
        sifreAcik: !widget.obscure,
        izlenen: _ef.hasFocus ? widget.email : null,
      );

  Widget _daire(double x, double y, double d, Color c) => Positioned(left: x, top: y, width: d, height: d, child: DecoratedBox(decoration: BoxDecoration(color: c, shape: BoxShape.circle)));

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      // Klavye açıkken Leafy'nin gözleri (762) klavyenin üstünde kalsın; e-posta alanı (262) ekrandan çıkmasın.
      child: LeafyTuval(gorunsun: 762, ustSinir: 262, child: Stack(clipBehavior: Clip.hardEdge, children: [
        _daire(-72, -150, 268, kLeafyLime),
        _daire(206, 32, 84, kLeafyNavy),
        _daire(312, 34, 160, const Color(0xFF8C9CF6)),
        const Positioned(left: 58, top: 122, child: Text('Tekrar\nhoş geldin!', style: TextStyle(fontFamily: kLeafyFont, fontSize: 34, height: 38 / 34, fontWeight: FontWeight.w800, color: kLeafyNavy, letterSpacing: -0.5))),
        const Positioned(left: 58, top: 206, child: Text('Bitkilerin seni bekliyor.\nGiriş yap, Leafy hazır.', style: TextStyle(fontFamily: kLeafyFont, fontSize: 14.5, height: 20 / 14.5, fontWeight: FontWeight.w500, color: Color(0xFF4A4F66)))),
        Positioned(left: 58, top: 262, width: 274, height: 54, child: LeafyAlan(controller: widget.email, focus: _ef, ipucu: 'E-posta', klavye: TextInputType.emailAddress, sonraki: () => _pf.requestFocus())),
        Positioned(left: 58, top: 326, width: 274, height: 54, child: LeafyAlan(controller: widget.password, focus: _pf, ipucu: 'Şifre', gizli: widget.obscure, onGoz: widget.onToggleObscure, gonder: widget.onLogin)),
        Positioned(right: 50, top: 378, child: LeafyBag(onTap: widget.onForgot, child: const Text('Şifremi unuttum', style: TextStyle(fontFamily: kLeafyFont, fontSize: 13.5, fontWeight: FontWeight.w600, color: Color(0xFF86B10F))))),
        Positioned(left: 58, top: 416, width: 274, height: 52, child: LeafyDugme(yazi: 'Giriş Yap', dolgu: kLeafyNavy, yaziRenk: Colors.white, yukleniyor: widget.loading, onTap: widget.loading ? null : () {
          FocusScope.of(context).unfocus();
          widget.onLogin();
        })),
        Positioned(left: 58, top: 478, width: 274, height: 52, child: LeafyDugme(yazi: 'Google ile devam et', dolgu: const Color(0xFFFFFDF5), cerceve: kLeafyLime, yaziRenk: kLeafyNavy, ikon: SvgPicture.string(AkI.google, width: 20, height: 20), onTap: widget.loading ? null : widget.onGoogle)),
        Positioned(left: 24, right: 24, top: 532, child: Center(child: LeafyBag(onTap: widget.loading ? null : widget.onRegister, child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Text('Hesabın yok mu?', style: TextStyle(fontFamily: kLeafyFont, fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF6E6852))),
          SizedBox(width: 5),
          Text('Kayıt ol', style: TextStyle(fontFamily: kLeafyFont, fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF86B10F))),
        ])))),
        leafyYuz(),
      ])),
    );
  }
}