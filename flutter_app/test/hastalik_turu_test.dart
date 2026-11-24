import 'package:akilli_bitki_app/app/analysis_pages.dart' show hastalikTuru;
import 'package:flutter_test/flutter_test.dart';

// Sonuç ekranındaki tür etiketi: her model sınıfı doğru gruba düşmeli.
void main() {
  test('hastalık türleri', () {
    expect(hastalikTuru('Cactus_Dactylopius_Opuntia', 'Kaktüs - Koşnil Biti (Dactylopius opuntiae)'), 'Zararlı (böcek)');
    expect(hastalikTuru('Money_Plant_Bacterial_wilt_disease', 'Para Bitkisi - Bakteriyel Solgunluk'), 'Bakteriyel');
    expect(hastalikTuru('Money_Plant_Manganese_Toxicity', 'Para Bitkisi - Mangan Toksisitesi'), 'Besin dengesizliği');
    expect(hastalikTuru('Aloe_Sunburn', 'Aloe - Güneş Yanığı'), 'Çevresel (güneş)');
    expect(hastalikTuru('Snake_Plant_Leaf_Withering', 'Paşa Kılıcı - Yaprak Solgunluğu'), 'Bakım kaynaklı');
    expect(hastalikTuru('Spider_Plant_Leaf_Tip_Necrosis', 'Kurdele Çiçeği - Yaprak Ucu Nekrozu'), 'Bakım kaynaklı');
    for (final c in ['Aloe_Anthracnose', 'Aloe_LeafSpot', 'Aloe_Rust', 'Snake_Plant_Anthracnose', 'Spider_Plant_Fungal_leaf_spot']) {
      expect(hastalikTuru(c, ''), 'Fungal (Mantar)', reason: c);
    }
  });
}
