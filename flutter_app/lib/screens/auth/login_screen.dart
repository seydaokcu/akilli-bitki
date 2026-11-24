import 'package:flutter/material.dart';

import '../../app/helpers.dart';
import '../../services/auth_service.dart';
import '../../ui/leafy/giris_view.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

/// Figma Tasarım5 · 06 Giriş yap: e-posta/şifre ile giriş; Leafy forma tepki verir.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  LeafyTepki _tepki = LeafyTepki.normal;
  int _tepkiSayac = 0;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _loading = true);
    try {
      await action(); // Başarılı girişte AuthGate ana ekrana geçer.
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

  void _login() {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _uzul();
      toast(context, 'Geçerli bir e-posta gir', error: true);
      return;
    }
    if (_password.text.isEmpty) {
      _uzul();
      toast(context, 'Şifreni gir', error: true);
      return;
    }
    _run(() => AuthService.instance.signInWithEmail(email, _password.text));
  }

  @override
  Widget build(BuildContext context) {
    return GirisView(
      email: _email,
      password: _password,
      obscure: _obscure,
      loading: _loading,
      onToggleObscure: () => setState(() => _obscure = !_obscure),
      onLogin: _login,
      onForgot: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ForgotPasswordScreen(initialEmail: _email.text))),
      onRegister: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
      onGoogle: () => _run(() => AuthService.instance.signInWithGoogle()),
      tepki: _tepki,
      tepkiSayac: _tepkiSayac,
    );
  }
}
