// Seçenek 1 · Açılış, onboarding, giriş, kayıt, şifre sıfırlama (Figma Tasarım2).
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'ak_kit.dart';

/// 01 Açılış.
class SplashView extends StatelessWidget {
  const SplashView({super.key, this.progress = 0.4});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      scroll: false,
      background: vgrad([(0, AkC.mintTop), (0.6, const Color(0xFFEAF8EF)), (1, const Color(0xFFFFF6E4))]),
      children: [
        P(65, 200, ImageFiltered(
          imageFilter: _blur30,
          child: Container(width: 260, height: 260, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.55), shape: BoxShape.circle)),
        )),
        P(103, 226, ill('filiz_duz', w: 184, h: 202)),
        P(0, 454, SizedBox(width: kW, child: t('Akıllı Bitki', 34, w7, AkC.ink, align: TextAlign.center))),
        P(0, 500, SizedBox(width: kW, child: t('Bitkilerin için akıllı bakım', 15, w4, AkC.muted, align: TextAlign.center))),
        P(0, 640, ill('cicek_seridi', w: kW, h: 130)),
        P(115, 790, Container(width: 160, height: 6, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(3)))),
        P(115, 790, AnimatedContainer(duration: const Duration(milliseconds: 300), width: 160 * progress.clamp(0.05, 1.0), height: 6, decoration: BoxDecoration(color: AkC.orange, borderRadius: BorderRadius.circular(3)))),
      ],
    );
  }
}

final _blur30 = ImageFilter.blur(sigmaX: 15, sigmaY: 15);

/// 02–03 Onboarding (iki sayfa).
class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key, required this.page, required this.onNext, required this.onSkip});
  final int page;
  final VoidCallback onNext, onSkip;

  @override
  Widget build(BuildContext context) {
    final first = page == 0;
    return AkScreen(
      height: 844,
      scroll: false,
      background: vgrad([(0, AkC.mintTop), (0.52, AkC.mintMid), (0.58, Colors.white), (1, Colors.white)]),
      children: [
        if (first) P(13, 140, ill('onboarding_takip', w: 364, h: 328)) else P(28, 96, ill('onboarding_yapay_zeka', w: 334, h: 410)),
        P(330, 50, tap(Padding(padding: const EdgeInsets.all(8), child: t('Geç', 15, w6, AkC.link)), onSkip, radius: 12)),
        P(175, 520, Row(children: [
          Container(width: first ? 24 : 8, height: 8, decoration: BoxDecoration(color: first ? AkC.orange : const Color(0xFFD7E3DC), borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 8),
          Container(width: first ? 8 : 24, height: 8, decoration: BoxDecoration(color: first ? const Color(0xFFD7E3DC) : AkC.orange, borderRadius: BorderRadius.circular(4))),
        ])),
        P(24, 552, SizedBox(width: 342, child: t(first ? 'Bitkilerin seni bekliyor' : 'Fotoğrafla tanı, lekeyi yakala', 28, w6, AkC.ink, height: 36, align: TextAlign.center))),
        P(32, first ? 600 : 636, SizedBox(
          width: 326,
          child: t(
            first
                ? 'Hangisi susadı, ne zaman sulanmalı; hepsini tek bakışta gör.'
                : 'Yapay zekâ 47 türü tanır, yapraktaki olası hastalığı söyler; sensörlü saksılar kendiliğinden sulanır.',
            15, w4, AkC.muted, height: 22, align: TextAlign.center),
        )),
        P(16, 756, AkPill(first ? 'İleri' : 'Başlayalım', width: 358, onTap: onNext)),
      ],
    );
  }
}

/// 05 Giriş.
class LoginView extends StatelessWidget {
  const LoginView({
    super.key,
    required this.email,
    required this.password,
    required this.obscure,
    required this.loading,
    required this.onToggleObscure,
    required this.onGoogle,
    required this.onLogin,
    required this.onForgot,
    required this.onRegister,
  });

  final TextEditingController email, password;
  final bool obscure, loading;
  final VoidCallback onToggleObscure, onGoogle, onLogin, onForgot, onRegister;

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      children: [
        P(0, -14, ill('manzara', w: kW, h: 300)),
        P(0, 250, fadeToWhite(kW, 46)),
        P(111, 87, ill('filiz_duz', w: 168, h: 185)),
        P(16, 300, t('Tekrar hoş geldin', 28, w6, AkC.ink)),
        P(16, 340, t('Bitkilerin seni bekliyor.', 14, w4, AkC.muted)),
        P(16, 382, AkField(label: 'E-posta', controller: email, hint: 'ornek@mail.com', keyboard: TextInputType.emailAddress)),
        P(16, 478, AkField(label: 'Şifre', controller: password, obscure: obscure, onEye: onToggleObscure, hint: 'Şifren')),
        P(258, 562, tap(Padding(padding: const EdgeInsets.all(8), child: t('Şifremi unuttum', 14, w6, AkC.link)), onForgot, radius: 10)),
        P(16, 604, AkPill('Giriş yap', width: 358, onTap: onLogin, loading: loading)),
        P(179, 676, t('ya da', 13, w4, AkC.muted)),
        P(16, 685, Container(width: 152, height: 1, color: AkC.line)),
        P(222, 685, Container(width: 152, height: 1, color: AkC.line)),
        P(16, 704, AkPill('Google ile devam et', width: 358, primary: false, icon: AkI.google, onTap: loading ? null : onGoogle)),
        P(0, 784, SizedBox(width: kW, child: Center(child: tap(Padding(
          padding: const EdgeInsets.all(8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [t('Hesabın yok mu?', 14, w4, AkC.muted), const SizedBox(width: 4), t('Kayıt ol', 14, w6, AkC.link)]),
        ), onRegister, radius: 10)))),
      ],
    );
  }
}

/// 06 Kayıt.
class RegisterView extends StatelessWidget {
  const RegisterView({
    super.key,
    required this.name,
    required this.email,
    required this.password,
    required this.obscure,
    required this.strength,
    required this.accepted,
    required this.loading,
    required this.onBack,
    required this.onGoogle,
    required this.onToggleObscure,
    required this.onToggleAccept,
    required this.onPasswordChanged,
    required this.onRegister,
    required this.onLogin,
  });

  final TextEditingController name, email, password;
  final bool obscure, accepted, loading;
  final int strength;
  final VoidCallback onBack, onGoogle, onToggleObscure, onToggleAccept, onRegister, onLogin;
  final ValueChanged<String> onPasswordChanged;

  @override
  Widget build(BuildContext context) {
    final p = password.text;
    final rules = [(p.length >= 8, 'En az 8 karakter'), (RegExp(r'\d').hasMatch(p), 'Bir rakam'), (RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(p), 'Bir büyük harf')];
    const strengthText = ['Çok zayıf şifre', 'Zayıf şifre', 'Orta şifre', 'Güçlü şifre', 'Çok güçlü şifre'];
    const strengthColor = [AkC.red, AkC.red, AkC.orange, AkC.link, AkC.link];
    return AkScreen(
      height: 844,
      background: vgrad([(0, AkC.mintTop), (0.20, AkC.mintMid), (0.25, Colors.white), (1, Colors.white)]),
      children: [
        P(0, 18, ill('cicek_seridi', w: kW, h: 130)),
        P(0, 124, fadeToWhite(kW, 40)),
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(16, 172, t('Hesap oluştur', 28, w6, AkC.ink)),
        P(16, 210, t('Bir dakikada başla; bitkilerin seninle gelsin.', 14, w4, AkC.muted)),
        P(16, 246, AkField(label: 'Ad soyad', controller: name, hint: 'Adın ve soyadın')),
        P(16, 340, AkField(label: 'E-posta', controller: email, hint: 'ornek@mail.com', keyboard: TextInputType.emailAddress)),
        P(16, 434, AkField(label: 'Şifre', controller: password, obscure: obscure, onEye: onToggleObscure, hint: 'En az 8 karakter', onChanged: onPasswordChanged)),
        for (var i = 0; i < 4; i++)
          P(16 + i * 91.7, 526, Container(
            width: 83,
            height: 5,
            decoration: BoxDecoration(
              color: i < strength ? (i < 2 ? const Color(0xFFA6DE8C) : AkC.green) : AkC.line,
              borderRadius: BorderRadius.circular(3),
            ),
          )),
        P(16, 540, t(strengthText[strength.clamp(0, 4)], 12, w6, strengthColor[strength.clamp(0, 4)])),
        P(16, 560, Row(children: [
          for (final r in rules) ...[
            svgS(r.$1 ? _tick : _dot),
            const SizedBox(width: 4),
            t(r.$2, 12, w5, AkC.muted),
            const SizedBox(width: 12),
          ],
        ])),
        P(16, 596, GestureDetector(
          onTap: onToggleAccept,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: accepted ? AkC.orange : Colors.white, borderRadius: BorderRadius.circular(7), border: accepted ? null : Border.all(color: AkC.line, width: 1.5)),
            child: accepted ? Center(child: svgS(AkI.check)) : null,
          ),
        )),
        P(50, 598, GestureDetector(
          onTap: onToggleAccept,
          child: SizedBox(
            width: 334,
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: 'KVKK aydınlatma metnini', style: _rich(w6, AkC.link)),
                TextSpan(text: ' okudum, kabul ediyorum.', style: _rich(w4, AkC.muted)),
              ]),
            ),
          ),
        )),
        P(16, 640, AkPill('Hesap oluştur', width: 358, onTap: onRegister, loading: loading)),
        P(16, 708, AkPill('Google ile devam et', width: 358, primary: false, icon: AkI.google, onTap: loading ? null : onGoogle)),
        P(0, 784, SizedBox(width: kW, child: Center(child: tap(Padding(
          padding: const EdgeInsets.all(8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [t('Zaten hesabın var mı?', 14, w4, AkC.muted), const SizedBox(width: 4), t('Giriş yap', 14, w6, AkC.link)]),
        ), onLogin, radius: 10)))),
      ],
    );
  }
}

const _tick = '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M5 12.5L10 17.5L19 7" stroke="#87938D" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>';
const _dot = '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="12" cy="12" r="6" stroke="#C9D3CE" stroke-width="2.4"/></svg>';

TextStyle _rich(FontWeight w, Color c) => TextStyle(fontFamily: 'PlusJakartaSans', fontSize: 13, fontWeight: w, color: c, height: 19 / 13, letterSpacing: 0);

/// Şifremi unuttum (Kayıt ekranının diliyle).
class ForgotView extends StatelessWidget {
  const ForgotView({super.key, required this.email, required this.sent, required this.loading, required this.onBack, required this.onSend});
  final TextEditingController email;
  final bool sent, loading;
  final VoidCallback onBack, onSend;

  @override
  Widget build(BuildContext context) {
    return AkScreen(
      height: 844,
      background: vgrad([(0, AkC.mintTop), (0.20, AkC.mintMid), (0.25, Colors.white), (1, Colors.white)]),
      children: [
        P(0, 18, ill('cicek_seridi', w: kW, h: 130)),
        P(0, 124, fadeToWhite(kW, 40)),
        P(16, 46, circleBtn(AkI.back(), onBack)),
        P(16, 172, t('Şifreni sıfırla', 28, w6, AkC.ink)),
        P(16, 210, SizedBox(width: 358, child: t('E-postana bir sıfırlama bağlantısı gönderelim.', 14, w4, AkC.muted))),
        P(16, 246, AkField(label: 'E-posta', controller: email, hint: 'ornek@mail.com', keyboard: TextInputType.emailAddress)),
        if (sent)
          P(16, 344, Container(
            width: 358,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFFE6F6EE), borderRadius: BorderRadius.circular(18)),
            child: Row(children: [
              Container(width: 28, height: 28, decoration: const BoxDecoration(color: AkC.green, shape: BoxShape.circle), child: Center(child: svgS(AkI.check))),
              const SizedBox(width: 12),
              Expanded(child: t('Bağlantı gönderildi. Gelen kutunu (ve gereksiz klasörünü) kontrol et.', 13, w5, AkC.ink, height: 19)),
            ]),
          )),
        P(16, sent ? 440 : 352, AkPill(sent ? 'Giriş ekranına dön' : 'Bağlantı gönder', width: 358, onTap: sent ? onBack : onSend, loading: loading)),
      ],
    );
  }
}
