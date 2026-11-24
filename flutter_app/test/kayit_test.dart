import 'package:akilli_bitki_app/ui/leafy/kayit_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Kayıt ekranında Leafy'nin tepkilerini çizer: flutter test test/kayit_test.dart --update-goldens
void main() {
  testWidgets('kayıt tepkileri', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final name = TextEditingController(), email = TextEditingController(), pass = TextEditingController();
    var obscure = true, accepted = false;
    late StateSetter set;
    await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, home: StatefulBuilder(builder: (context, s) {
      set = s;
      return KayitView(name: name, email: email, password: pass, obscure: obscure, accepted: accepted, loading: false,
          onGoogle: () {}, onToggleObscure: () => s(() => obscure = !obscure), onToggleAccept: () => s(() => accepted = !accepted), onRegister: () {}, onLogin: () {});
    })));
    Future<void> kare(String ad) async {
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await expectLater(find.byType(KayitView), matchesGoldenFile('kayit_out/$ad.png'));
    }
    await kare('1_bos');
    await tester.tap(find.byType(TextField).at(0));
    await tester.enterText(find.byType(TextField).at(0), 'Erdem Kılıç');
    await kare('2_ad');
    await tester.tap(find.byType(TextField).at(2));
    await tester.enterText(find.byType(TextField).at(2), 'yaprak123');
    set(() => accepted = true);
    await kare('3_sifre');
    set(() => obscure = false);
    await kare('4_goster');
  });
}