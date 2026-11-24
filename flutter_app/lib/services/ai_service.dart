import 'dart:convert';


import '../models/plant_models.dart';
import 'api_config.dart';
import 'yukleme.dart';

class AIService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Future<DiseaseAnalysisResult> analyzeDiseaseFromImage(
    String imagePath,
  ) async {
    try {
      final response = await Yukleme.fotografGonder('/predict-disease', imagePath);

      if (response.statusCode != 200) {
        throw Exception(
          'Sunucu hatası: ${response.statusCode}\n${response.body}',
        );
      }

      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;

      final String disease =
          data['class']?.toString() ?? 'Bilinmeyen';

      final double confidence =
          (data['confidence'] as num?)?.toDouble() ?? 0.0;

      final info = _diseaseInfo[disease];

      return DiseaseAnalysisResult(
        diseaseName: info?.name ?? disease.replaceAll('_', ' '),
        description: info?.description ??
            'Yapay zekâ modeli görüntüyü ${disease.replaceAll('_', ' ')} sınıfında değerlendirdi.',
        cause: info?.cause ?? _defaultCause,
        treatment: info?.treatment ?? _defaultTreatment,
        preventionTips: info?.preventionTips ?? _defaultTips,
        confidence: confidence / 100,
        rawClass: disease,
        resnetConfidence: (data['resnet50']?['confidence'] as num?)?.toDouble(),
        efficientnetConfidence: (data['efficientnet']?['confidence'] as num?)?.toDouble(),
        isiHaritasi: data['heatmap'] is String ? base64Decode(data['heatmap'] as String) : null,
        top5: [
          for (final t in (data['top5'] as List<dynamic>? ?? []))
            (
              _diseaseInfo[t['class']]?.name ?? t['class'].toString().replaceAll('_', ' '),
              (t['confidence'] as num).toDouble(),
            ),
        ],
      );
    } catch (e) {
      throw Exception(
        'Hastalık analizi yapılamadı: $e',
      );
    }
  }

  // ============================================================
  // VARSAYILAN METİNLER (bilinmeyen sınıf için)
  // ============================================================

  /// Hastalık modelinin bütün sınıfları: (ham ad, Türkçe ad).
  static List<(String, String)> get diseaseClasses => [for (final e in _diseaseInfo.entries) (e.key, e.value.name)];

  /// Kullanıcı düşük güven ekranında başka bir olasılığı seçince: [r.top5]'teki i. sınıfın sonucu.
  static DiseaseAnalysisResult secimle(DiseaseAnalysisResult r, int i) {
    if (i <= 0 || i >= r.top5.length) return r;
    final (ad, guven) = r.top5[i];
    final e = _diseaseInfo.entries.where((e) => e.value.name == ad).firstOrNull;
    final info = e?.value;
    return DiseaseAnalysisResult(
      diseaseName: ad,
      description: info?.description ?? r.description,
      cause: info?.cause ?? _defaultCause,
      treatment: info?.treatment ?? _defaultTreatment,
      preventionTips: info?.preventionTips ?? _defaultTips,
      confidence: guven / 100,
      rawClass: e?.key ?? ad,
      top5: r.top5,
    );
  }

  /// Ham model sınıfının Türkçe adı (ör. Aloe_LeafSpot → "Aloe - Yaprak Lekesi").
  static String displayName(String rawClass) => _diseaseInfo[rawClass]?.name ?? rawClass.replaceAll('_', ' ');

  static const String _defaultCause =
      'Kesin neden yalnızca görüntü sınıflandırmasıyla belirlenemez. Bitkinin bakım koşulları ve geçmişi de değerlendirilmelidir.';

  static const String _defaultTreatment =
      'Bitkinin bakım koşullarını uygun seviyede tutun ve görüntüdeki belirtileri düzenli olarak takip edin.';

  static const List<String> _defaultTips = [
    'Bitkiyi düzenli olarak kontrol edin.',
    'Uygun sulama düzenini koruyun.',
    'Bitkinin ışık ve hava koşullarını takip edin.',
  ];

  static const List<String> _healthyTips = [
    'Toprak kurudukça sulayın, saksıda su birikmesine izin vermeyin.',
    'Bitkinin ışık ihtiyacına uygun bir yerde tutun.',
    'Yaprakları ayda bir leke ve zararlı açısından kontrol edin.',
  ];

  // ============================================================
  // HASTALIK BİLGİLERİ (model sınıf adı → gösterilecek bilgi)
  // ============================================================

  static const Map<String, _DiseaseInfo> _diseaseInfo = {
    // ---------------------------- ALOE ----------------------------
    'Aloe_Anthracnose': _DiseaseInfo(
      name: 'Aloe - Anthracnose',
      description:
          'Yapay zekâ modeli görüntüyü Aloe bitkisinde Anthracnose hastalığı sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Anthracnose benzeri hastalıklar nemli koşullarda gelişebilen fungal etkenlerle ilişkili olabilir.',
      treatment:
          'Etkilenen bölgeleri takip edin, hava dolaşımını artırın ve yaprakların uzun süre nemli kalmasını önleyin.',
      preventionTips: [
        'Yaprakları gereksiz yere ıslatmayın.',
        'Hava dolaşımını yeterli tutun.',
        'Hastalıklı görünen bölgeleri düzenli olarak kontrol edin.',
      ],
    ),
    'Aloe_Healthy': _DiseaseInfo(
      name: 'Aloe - Sağlıklı',
      description:
          'Yapay zekâ modeli görüntüyü sağlıklı Aloe sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Model sağlıklı sınıfını tahmin etti. Belirgin bir hastalık sınıfı tespit edilmedi.',
      treatment:
          'Özel bir hastalık müdahalesi gerekmeyebilir. Uygun sulama, ışık ve düzenli gözlem sürdürülmelidir.',
      preventionTips: _healthyTips,
    ),
    'Aloe_LeafSpot': _DiseaseInfo(
      name: 'Aloe - Yaprak Lekesi',
      description:
          'Yapay zekâ modeli görüntüyü Aloe bitkisinde yaprak lekesi sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Yaprak lekeleri fungal veya bakteriyel etkenler ve uygun olmayan çevresel koşullarla ilişkili olabilir.',
      treatment:
          'Etkilenen yaprakları takip edin ve sulama sırasında yaprakların uzun süre ıslak kalmasını önleyin.',
      preventionTips: [
        'Yaprakları düzenli olarak kontrol edin.',
        'Sulama sırasında yaprakları mümkün olduğunca kuru tutun.',
        'Bitkinin hava dolaşımını yeterli tutun.',
      ],
    ),
    'Aloe_Rust': _DiseaseInfo(
      name: 'Aloe - Pas Hastalığı',
      description:
          'Yapay zekâ modeli görüntüyü Aloe bitkisinde pas hastalığı sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Pas hastalığıyla ilişkili belirtiler nem, hava dolaşımı ve bitkinin genel stres koşullarıyla ilişkili olabilir.',
      treatment:
          'Etkilenen bölgeleri takip edin, hava dolaşımını iyileştirin ve yaprakların uzun süre ıslak kalmasını önleyin.',
      preventionTips: [
        'Yaprakların uzun süre ıslak kalmasını önleyin.',
        'Bitkinin hava dolaşımını yeterli tutun.',
        'Yeni oluşan lekeleri düzenli olarak kontrol edin.',
      ],
    ),
    'Aloe_Sunburn': _DiseaseInfo(
      name: 'Aloe - Güneş Yanığı',
      description:
          'Yapay zekâ modeli görüntüyü Aloe bitkisinde güneş yanığı sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Ani ve yoğun güneş ışığına maruz kalmak yapraklarda güneş yanığına benzer belirtiler oluşturabilir.',
      treatment:
          'Bitkiyi yoğun doğrudan güneş ışığından koruyun ve daha kontrollü ışık koşullarına kademeli olarak alıştırın.',
      preventionTips: [
        'Yoğun doğrudan güneş ışığından kaçının.',
        'Işık değişikliklerini kademeli yapın.',
        'Yapraklarda renk değişikliklerini takip edin.',
      ],
    ),

    // --------------------------- KAKTÜS ---------------------------
    'Cactus_Dactylopius_Opuntia': _DiseaseInfo(
      name: 'Kaktüs - Koşnil Biti (Dactylopius opuntiae)',
      description:
          'Yapay zekâ modeli görüntüyü kaktüste koşnil biti bulaşması sınıfına en yakın görüntü olarak değerlendirdi. Gövde üzerinde beyaz, pamuksu kümeler bu zararlının tipik belirtisidir.',
      cause:
          'Koşnil biti, kaktüsün özsuyunu emen küçük bir böcektir. Sıcak ve kuru ortamlarda hızla çoğalır, çoğunlukla yeni getirilen bulaşık bitkilerle yayılır.',
      treatment:
          'Bitkiyi diğerlerinden ayırın. Beyaz kümeleri alkole batırılmış pamuk ya da yumuşak fırçayla temizleyin. Yoğun bulaşmada sabunlu su veya bitkisel yağ bazlı bir böcek ilacı uygulayın, işlemi birkaç gün arayla tekrarlayın.',
      preventionTips: [
        'Yeni aldığınız bitkileri bir süre ayrı tutup kontrol edin.',
        'Gövde ve eklem aralarını düzenli olarak inceleyin.',
        'Bulaşık bitkiye dokunduktan sonra diğer bitkilere dokunmadan önce ellerinizi yıkayın.',
      ],
    ),
    'Cactus_Healthy': _DiseaseInfo(
      name: 'Kaktüs - Sağlıklı',
      description:
          'Yapay zekâ modeli görüntüyü sağlıklı kaktüs sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Model sağlıklı sınıfını tahmin etti. Belirgin bir hastalık veya zararlı tespit edilmedi.',
      treatment:
          'Özel bir müdahale gerekmeyebilir. Toprak tamamen kuruduktan sonra seyrek sulama ve bol ışık sürdürülmelidir.',
      preventionTips: [
        'Toprak tamamen kurumadan tekrar sulamayın.',
        'Süzek, kumlu kaktüs toprağı kullanın.',
        'Gövdede beyaz kümeler veya yumuşama olup olmadığını kontrol edin.',
      ],
    ),

    // ------------------------ PARA BİTKİSİ ------------------------
    'Money_Plant_Bacterial_wilt_disease': _DiseaseInfo(
      name: 'Para Bitkisi - Bakteriyel Solgunluk',
      description:
          'Yapay zekâ modeli görüntüyü para bitkisinde bakteriyel solgunluk sınıfına en yakın görüntü olarak değerlendirdi. Toprak nemli olduğu halde yaprakların sararıp solması bu hastalığın tipik belirtisidir.',
      cause:
          'Bakteriler bitkinin su iletim dokusunu tıkar. Bulaşık toprak, temizlenmemiş budama aletleri ve aşırı sulama hastalığın yayılmasını kolaylaştırır.',
      treatment:
          'Bakteriyel solgunluğun kesin bir ilacı yoktur. Etkilenen dalları dezenfekte edilmiş makasla kesin. Bitkinin büyük kısmı etkilendiyse sağlıklı uçlardan çelik alıp yeni toprakta köklendirin ve eski bitkiyi toprağıyla birlikte atın.',
      preventionTips: [
        'Budama aletlerini her kullanımdan sonra alkolle silin.',
        'Toprağın sürekli ıslak kalmasını önleyin.',
        'Hastalıklı bitkinin toprağını başka saksıda kullanmayın.',
      ],
    ),
    'Money_Plant_Healthy': _DiseaseInfo(
      name: 'Para Bitkisi - Sağlıklı',
      description:
          'Yapay zekâ modeli görüntüyü sağlıklı para bitkisi sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Model sağlıklı sınıfını tahmin etti. Belirgin bir hastalık sınıfı tespit edilmedi.',
      treatment:
          'Özel bir müdahale gerekmeyebilir. Toprağın üst kısmı kurudukça sulama ve dolaylı ışık sürdürülmelidir.',
      preventionTips: _healthyTips,
    ),
    'Money_Plant_Manganese_Toxicity': _DiseaseInfo(
      name: 'Para Bitkisi - Mangan Toksisitesi',
      description:
          'Yapay zekâ modeli görüntüyü para bitkisinde mangan toksisitesi sınıfına en yakın görüntü olarak değerlendirdi. Yaşlı yapraklarda kahverengi noktalar ve damar aralarında sararma görülebilir.',
      cause:
          'Toprakta fazla mangan birikmesi genellikle toprağın fazla asidik olmasından, aşırı mikro besinli gübre kullanımından veya sürekli ıslak kalan topraktan kaynaklanır.',
      treatment:
          'Gübrelemeyi bir süre durdurun. Saksıyı bol suyla yıkayıp fazla suyun akmasını sağlayın. Belirtiler sürerse bitkiyi taze, pH değeri nötre yakın bir toprağa aktarın.',
      preventionTips: [
        'Gübreyi önerilen dozun altında ve seyrek kullanın.',
        'Saksının drenaj deliklerinin açık olduğundan emin olun.',
        'Toprağı 1-2 yılda bir yenileyin.',
      ],
    ),

    // ------------------------ PAŞA KILICI -------------------------
    'Snake_Plant_Anthracnose': _DiseaseInfo(
      name: 'Paşa Kılıcı - Anthracnose',
      description:
          'Yapay zekâ modeli görüntüyü paşa kılıcında Anthracnose hastalığı sınıfına en yakın görüntü olarak değerlendirdi. Yapraklarda kahverengi, çökük ve çevresi sarı halkalı lekeler görülebilir.',
      cause:
          'Anthracnose, nemli ortamda ve uzun süre ıslak kalan yapraklarda gelişen bir mantar hastalığıdır. Su sıçraması ile bir yapraktan diğerine yayılır.',
      treatment:
          'Lekeli yaprakları dipten, dezenfekte edilmiş bir bıçakla kesin. Yaprakları kuru tutun ve bitkiyi havadar bir yere alın. Yayılma devam ederse bakır içerikli bir fungisit kullanın.',
      preventionTips: [
        'Sulamayı yapraklara değil doğrudan toprağa yapın.',
        'Bitkiyi havalandırılan bir ortamda tutun.',
        'Kesilen hastalıklı yaprakları çöpe atın, saksıda bırakmayın.',
      ],
    ),
    'Snake_Plant_Healthy': _DiseaseInfo(
      name: 'Paşa Kılıcı - Sağlıklı',
      description:
          'Yapay zekâ modeli görüntüyü sağlıklı paşa kılıcı sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Model sağlıklı sınıfını tahmin etti. Belirgin bir hastalık sınıfı tespit edilmedi.',
      treatment:
          'Özel bir müdahale gerekmeyebilir. Toprak tamamen kuruduktan sonra sulama sürdürülmelidir.',
      preventionTips: _healthyTips,
    ),
    'Snake_Plant_Leaf_Withering': _DiseaseInfo(
      name: 'Paşa Kılıcı - Yaprak Solgunluğu',
      description:
          'Yapay zekâ modeli görüntüyü paşa kılıcında yaprak solgunluğu sınıfına en yakın görüntü olarak değerlendirdi. Yapraklarda buruşma, yumuşama veya devrilme görülebilir.',
      cause:
          'En sık neden aşırı sulama ve buna bağlı kök çürüklüğüdür. Çok uzun süre susuz kalmak veya soğuk ortam da yaprakların solmasına yol açabilir.',
      treatment:
          'Önce toprağı kontrol edin. Toprak ıslaksa sulamayı durdurun, bitkiyi saksıdan çıkarıp kararmış ve yumuşamış kökleri kesin, kuru kaktüs toprağına aktarın. Toprak kupkuruysa bitkiyi iyice sulayıp düzenli sulamaya geçin.',
      preventionTips: [
        'Toprak tamamen kurumadan tekrar sulamayın.',
        'Drenaj delikli saksı ve süzek toprak kullanın.',
        'Bitkiyi 10 °C altındaki ortamlardan uzak tutun.',
      ],
    ),

    // ----------------------- KURDELE ÇİÇEĞİ -----------------------
    'Spider_Plant_Fungal_leaf_spot': _DiseaseInfo(
      name: 'Kurdele Çiçeği - Mantar Yaprak Lekesi',
      description:
          'Yapay zekâ modeli görüntüyü kurdele çiçeğinde mantar kaynaklı yaprak lekesi sınıfına en yakın görüntü olarak değerlendirdi. Yapraklarda kahverengi veya siyah, çevresi sarımsı lekeler görülebilir.',
      cause:
          'Mantar sporları, uzun süre ıslak kalan yapraklarda ve hava dolaşımının zayıf olduğu ortamlarda çoğalır.',
      treatment:
          'Lekeli yaprakları kesip atın. Bitkiyi yalnızca dipten sulayın ve havadar bir yere alın. Lekeler yayılmaya devam ederse bir fungisit uygulayın.',
      preventionTips: [
        'Yaprakları ıslatmadan sulayın.',
        'Bitkiler arasında hava dolaşımı için boşluk bırakın.',
        'Düşen ve kuruyan yaprakları saksıdan temizleyin.',
      ],
    ),
    'Spider_Plant_Healthy': _DiseaseInfo(
      name: 'Kurdele Çiçeği - Sağlıklı',
      description:
          'Yapay zekâ modeli görüntüyü sağlıklı kurdele çiçeği sınıfına en yakın görüntü olarak değerlendirdi.',
      cause:
          'Model sağlıklı sınıfını tahmin etti. Belirgin bir hastalık sınıfı tespit edilmedi.',
      treatment:
          'Özel bir müdahale gerekmeyebilir. Toprağın üst kısmı kurudukça sulama ve parlak dolaylı ışık sürdürülmelidir.',
      preventionTips: _healthyTips,
    ),
    'Spider_Plant_Leaf_Tip_Necrosis': _DiseaseInfo(
      name: 'Kurdele Çiçeği - Yaprak Ucu Nekrozu',
      description:
          'Yapay zekâ modeli görüntüyü kurdele çiçeğinde yaprak ucu nekrozu sınıfına en yakın görüntü olarak değerlendirdi. Yaprak uçlarının kahverengileşip kuruması bu durumun tipik belirtisidir.',
      cause:
          'Kurdele çiçeği musluk suyundaki flor ve klora duyarlıdır. Toprakta gübre tuzu birikmesi, düşük hava nemi ve düzensiz sulama da yaprak uçlarının kurumasına neden olur.',
      treatment:
          'Kahverengi uçları temiz bir makasla kesin. Sulamada bir gün bekletilmiş, arıtılmış ya da yağmur suyu kullanın. Biriken tuzları atmak için saksıyı bol suyla yıkayın ve gübre dozunu azaltın.',
      preventionTips: [
        'Musluk suyunu kullanmadan önce bir gün bekletin.',
        'Gübreyi seyreltilmiş olarak ve seyrek verin.',
        'Toprağın tamamen kuruyup uzun süre susuz kalmasını önleyin.',
      ],
    ),
  };
}

class _DiseaseInfo {
  final String name;
  final String description;
  final String cause;
  final String treatment;
  final List<String> preventionTips;

  const _DiseaseInfo({
    required this.name,
    required this.description,
    required this.cause,
    required this.treatment,
    required this.preventionTips,
  });
}
