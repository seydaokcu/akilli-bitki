import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app_shell.dart';
import 'app/onboarding_page.dart';
import 'screens/auth/login_screen.dart';
import 'services/ad_service.dart';
import 'services/api_config.dart';
import 'services/auth_service.dart';
import 'services/plant_provider.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Android'de yapılandırma android/app/google-services.json dosyasından okunur.
  await Firebase.initializeApp();
  await ApiConfig.load();

  // Türkçe tarih formatlarını yükle
  await initializeDateFormatting('tr');
  await initializeDateFormatting('tr_TR');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlantProvider()),
      ],
      child: const AkilliBitkiApp(),
    ),
  );
}

class AkilliBitkiApp extends StatelessWidget {
  const AkilliBitkiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Akıllı Bitki',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme.copyWith(
        platform: TargetPlatform.android,
      ),
      darkTheme: AppTheme.darkTheme.copyWith(
        platform: TargetPlatform.android,
      ),
      themeMode: ThemeMode.light,
      navigatorObservers: [ReklamGozlemcisi()],
      home: const AuthGate(),
    );
  }
}

/// Açılış → oturum durumuna göre ana ekran ya da Tasarım5 açılış ekranı.
/// Oturum kapalıyken uygulama her açıldığında açılış ekranı gelir; "Giriş Yap" giriş ekranına geçer,
/// geri tuşu açılışa döner.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _giris = false; // açılıştan giriş ekranına geçildi mi

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.instance.authStateChanges,
      builder: (context, snapshot) {
        // Oturum bilgisi gelene kadar (çok kısa) açılışın gökyüzü rengi; ayrı splash ekranı yok.
        if (snapshot.connectionState == ConnectionState.waiting) return const ColoredBox(color: Color(0xFF667DD0));
        if (snapshot.data != null) {
          _giris = false; // çıkış yapılınca yine açılış ekranı gelsin
          return const HomeShell();
        }
        if (!_giris) return OnboardingPage(onDone: () => setState(() => _giris = true));
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) setState(() => _giris = false);
          },
          child: const LoginScreen(),
        );
      },
    );
  }
}
