import 'package:flutter/material.dart';

import '../screens/auth/register_screen.dart';
import '../ui/leafy/acilis_view.dart';

/// Uygulama açılış ekranı (Tasarım5 · Leafy, kamera geri çekilir animasyonu).
/// Oturum kapalıyken her açılışta gösterilir; [onDone] giriş ekranına geçer.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  // Kayıt başarılıysa AuthGate ana ekrana geçer; vazgeçilirse açılışta kalınır.
  void _register() => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));

  @override
  Widget build(BuildContext context) => AcilisView(onRegister: _register, onLogin: widget.onDone);
}
