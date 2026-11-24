import 'package:flutter/material.dart';

import '../../app/helpers.dart';
import '../../services/auth_service.dart';
import '../../ui/leafy/kayit_view.dart';

/// Figma Tasarım5 · 07 Kayıt ol; Leafy forma tepki verir.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _accepted = false;
  bool _loading = false;
  LeafyTepki _tepki = LeafyTepki.normal;
  int _tepkiSayac = 0;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<Object?> Function() action) async {
    setState(() => _loading = true);
    try {
      final r = await action();
      if (r != null && mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) {
        _uzul();
        toast(context, AuthService.messageFor(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _uzul() => setState(() {
        _tepki = LeafyTepki.uzgun;
        _tepkiSayac++;
      });

  void _hata(String mesaj) {
    _uzul();
    toast(context, mesaj, error: true);
  }

  void _register() {
    if (_name.text.trim().length < 2) return _hata('Adını yaz');
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim())) return _hata('Geçerli bir e-posta gir');
    if (_password.text.length < 8) return _hata('Şifre en az 8 karakter olmalı');
    if (!_accepted) return _hata('Devam etmek için koşulları kabul etmelisin');
    _run(() => AuthService.instance.registerWithEmail(_name.text, _email.text, _password.text));
  }

  @override
  Widget build(BuildContext context) {
    return KayitView(
      name: _name,
      email: _email,
      password: _password,
      obscure: _obscure,
      accepted: _accepted,
      loading: _loading,
      onGoogle: () => _run(() => AuthService.instance.signInWithGoogle()),
      onToggleObscure: () => setState(() => _obscure = !_obscure),
      onToggleAccept: () => setState(() => _accepted = !_accepted),
      onRegister: _register,
      onLogin: () => Navigator.pop(context),
      tepki: _tepki,
      tepkiSayac: _tepkiSayac,
    );
  }
}
