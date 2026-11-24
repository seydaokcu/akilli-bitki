import 'package:akilli_bitki_app/models/plant_models.dart';
import 'package:akilli_bitki_app/services/ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

// Düşük güven ekranında başka bir olasılık seçilince sonucun o sınıfa dönmesi.
void main() {
  final r = DiseaseAnalysisResult(
    diseaseName: 'Kaktüs - Koşnil Biti (Dactylopius opuntiae)',
    description: 'koşnil',
    cause: '',
    treatment: '',
    preventionTips: const [],
    confidence: .45,
    rawClass: 'x',
    top5: const [('Kaktüs - Koşnil Biti (Dactylopius opuntiae)', 45), ('Paşa Kılıcı - Anthracnose', 17)],
  );

  test('ikinci olasılık seçilince o hastalığın bilgisi gelir', () {
    final s = AIService.secimle(r, 1);
    expect(s.diseaseName, 'Paşa Kılıcı - Anthracnose');
    expect(s.confidence, closeTo(.17, 1e-9));
    expect(s.rawClass, isNot('Paşa Kılıcı - Anthracnose'));
    expect(s.description, isNot('koşnil'));
    expect(s.top5, r.top5);
  });

  test('ilk olasılık ya da geçersiz sıra sonucu değiştirmez', () {
    expect(identical(AIService.secimle(r, 0), r), isTrue);
    expect(identical(AIService.secimle(r, 5), r), isTrue);
  });
}
