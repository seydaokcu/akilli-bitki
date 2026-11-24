import 'package:akilli_bitki_app/ui/leafy/giris_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Giriş ekranında Leafy'nin tepkilerini çizer: flutter test test/giris_test.dart --update-goldens
void main() {
  testWidgets('giriş tepkileri', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final email = TextEditingController(), pass = TextEditingController();
    var obscure = true;
    late StateSetter set;
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, home: StatefulBuilder(builder: (context, s) {
      set = s;
      return GirisView(email: email, password: pass, obscure: obscure, loading: false,
          onToggleObscure: () => s(() => obscure = !obscure), onLogin: () {}, onForgot: () {}, onRegister: () {}, onGoogle: () {});
    })));
    Future<void> kare(String ad) async {
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await expectLater(find.byType(GirisView), matchesGoldenFile('giris_out/$ad.png'));
    }
    await kare('1_bos');
    await tester.tap(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, 'erdem@bitki.app');
    await kare('2_eposta');
    await tester.tap(find.byType(TextField).last);
    await tester.enterText(find.byType(TextField).last, 'yaprak123');
    await kare('3_sifre');
    set(() => obscure = false);
    await kare('4_goster');
  });
}