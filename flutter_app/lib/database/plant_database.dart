import '../models/plant_models.dart';

class PlantDatabase {
  // ---------------------------------------------------------------------
  // ALIAS TABLOSU
  // Anahtarlar (sol taraf) modelin ürettiği/class_names.json'daki TAM
  // sınıf isimleridir. Değerler (sağ taraf), aşağıdaki `plants` map'inde
  // kullanılan kanonik (botanik) anahtarlardır.
  // ---------------------------------------------------------------------
  static final Map<String, String> plantAliases = {
    'African Violet (Saintpaulia ionantha)': 'Saintpaulia ionantha',
    'Aloe Vera': 'Aloe vera',
    'Aloe vera': 'Aloe vera',
    'Anthurium (Anthurium andraeanum)': 'Anthurium andraeanum',
    'Areca Palm (Dypsis lutescens)': 'Dypsis lutescens',
    'Asparagus Fern (Asparagus setaceus)': 'Asparagus setaceus',
    'Begonia (Begonia spp.)': 'Begonia spp.',
    'Bird of Paradise (Strelitzia reginae)': 'Strelitzia reginae',
    'Birds Nest Fern (Asplenium nidus)': 'Asplenium nidus',
    'Boston Fern (Nephrolepis exaltata)': 'Nephrolepis exaltata',
    'cactus': 'cactus',
    'Calathea': 'Calathea orbifolia',
    'Calathea orbifolia': 'Calathea orbifolia',
    'Cast Iron Plant (Aspidistra elatior)': 'Aspidistra elatior',
    'Chinese evergreen (Aglaonema)': 'Aglaonema',
    'Chinese Money Plant (Pilea peperomioides)': 'Pilea peperomioides',
    'Christmas Cactus (Schlumbergera bridgesii)': 'Schlumbergera bridgesii',
    'Chrysanthemum': 'Chrysanthemum',
    'Ctenanthe': 'Ctenanthe',
    'Daffodils (Narcissus spp.)': 'Narcissus spp.',
    'Dracaena': 'Dracaena',
    'Dumb Cane (Dieffenbachia spp.)': 'Dieffenbachia spp.',
    'Elephant Ear (Alocasia spp.)': 'Alocasia spp.',
    'English Ivy (Hedera helix)': 'Hedera helix',
    'Hyacinth (Hyacinthus orientalis)': 'Hyacinthus orientalis',
    'Iron Cross begonia (Begonia masoniana)': 'Begonia masoniana',
    'Jade plant (Crassula ovata)': 'Crassula ovata',
    'Kalanchoe': 'Kalanchoe',
    'Lilium (Hemerocallis)': 'Hemerocallis',
    'Lily of the valley (Convallaria majalis)': 'Convallaria majalis',
    'Money Tree (Pachira aquatica)': 'Pachira aquatica',
    'Monstera Deliciosa (Monstera deliciosa)': 'Monstera deliciosa',
    'Monstera deliciosa': 'Monstera deliciosa',
    'Orchid': 'Phalaenopsis',
    'Parlor Palm (Chamaedorea elegans)': 'Chamaedorea elegans',
    'Peace lily': 'Spathiphyllum',
    'Poinsettia (Euphorbia pulcherrima)': 'Euphorbia pulcherrima',
    'Polka Dot Plant (Hypoestes phyllostachya)': 'Hypoestes phyllostachya',
    'Ponytail Palm (Beaucarnea recurvata)': 'Beaucarnea recurvata',
    'Pothos (Ivy arum)': 'Epipremnum aureum',
    'Prayer Plant (Maranta leuconeura)': 'Maranta leuconeura',
    'Rattlesnake Plant (Calathea lancifolia)': 'Calathea lancifolia',
    'Rubber Plant (Ficus elastica)': 'Ficus elastica',
    'Sago Palm (Cycas revoluta)': 'Cycas revoluta',
    'Schefflera': 'Schefflera',
    'Snake plant (Sanseviera)': 'Sansevieria trifasciata',
    'Sanseviera': 'Sansevieria trifasciata',
    'Tradescantia': 'Tradescantia',
    'Tulip': 'Tulipa',
    'Venus Flytrap': 'Dionaea muscipula',
    'Yucca': 'Yucca',
    'ZZ Plant (Zamioculcas zamiifolia)': 'Zamioculcas zamiifolia',
  };

  // ---------------------------------------------------------------------
  // BİTKİ VERİTABANI (48 sınıfın tamamı, kaktüs dahil)
  // ---------------------------------------------------------------------
  static final Map<String, PlantRecognitionResult> plants = {
    "Saintpaulia ionantha": PlantRecognitionResult(
      plantName: "Afrika Menekşesi",
      latinName: "Saintpaulia ionantha",
      growingConditions: "İç mekan, ılık ve orta nemli ortam",
      sunRequirement: "Parlak, dolaylı ışık (doğrudan güneşten kaçının)",
      wateringFrequency:
          "Toprağın üstü kuruyunca, ılık suyla, yapraklara su değdirmeden",
      soilType: "Hafif, geçirgen Afrika menekşesi toprağı",
      averageHeight: "15-30 cm",
      generalInfo:
          "Kadife dokulu yaprakları ve renkli, sürekli açan çiçekleriyle bilinen küçük bir salon bitkisidir.",
      otherFeatures: ["Sürekli çiçek açar", "Kompakt boy"],
    ),
    "Aloe vera": PlantRecognitionResult(
      plantName: "Aloe Vera",
      latinName: "Aloe vera",
      growingConditions: "Bol ışık",
      sunRequirement: "Tam güneş",
      wateringFrequency: "15-20 günde bir",
      soilType: "Kaktüs toprağı",
      averageHeight: "40-60 cm",
      generalInfo: "Şifalı jel içeren sukulent bitkisidir.",
      otherFeatures: ["Tıbbi kullanım", "Sukulent"],
    ),
    "Anthurium andraeanum": PlantRecognitionResult(
      plantName: "Anthurium (Flamingo Çiçeği)",
      latinName: "Anthurium andraeanum",
      growingConditions: "İç mekan, sıcak ve nemli ortam",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca, haftada 1 kez",
      soilType: "Geçirgen, orkide/torf karışımı",
      averageHeight: "30-60 cm",
      generalInfo:
          "Parlak, kalp şeklinde çiçek benzeri yaprakları (spat) ile bilinen uzun ömürlü çiçekli bir bitkidir.",
      otherFeatures: ["Uzun süre çiçek açar", "Nem sever"],
    ),
    "Dypsis lutescens": PlantRecognitionResult(
      plantName: "Areka Palmiyesi",
      latinName: "Dypsis lutescens",
      growingConditions: "İç mekan, parlak ortam",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprak hafif nemli tutulmalı, haftada 1-2 kez",
      soilType: "Geçirgen, torf bazlı",
      averageHeight: "180-300 cm (iç mekanda)",
      generalInfo:
          "Zarif, tüy gibi yapraklarıyla iç mekanlarda popüler bir palmiye türüdür.",
      otherFeatures: ["Hava temizleyici", "Gölgeye toleranslı"],
    ),
    "Asparagus setaceus": PlantRecognitionResult(
      plantName: "Kuşkonmaz Eğreltisi",
      latinName: "Asparagus setaceus",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağı hafif nemli tutun",
      soilType: "Geçirgen, organik madde zengin",
      averageHeight: "30-90 cm (sarkan/dökülen)",
      generalInfo:
          "İnce, tüy gibi yaprakları olan; aslında eğrelti değil zambakgiller familyasından bir bitkidir.",
      otherFeatures: ["Sarkan dallar", "Dekoratif görünüm"],
    ),
    "cactus": PlantRecognitionResult(
      plantName: "Kaktüs",
      latinName: "Cactaceae",
      growingConditions: "İç mekan, sıcak ve kuru ortam",
      sunRequirement: "Bol, parlak ışık ve mümkünse doğrudan güneş",
      wateringFrequency:
          "Toprak tamamen kuruduktan sonra sulayın. Kış aylarında sulamayı azaltın.",
      soilType: "Kaktüs ve sukulentler için özel, geçirgen ve kumlu toprak",
      averageHeight: "5-100 cm (türüne göre değişir)",
      generalInfo:
          "Kalın ve etli gövdesinde su depolayabilen, dikenli veya dikensiz türleri bulunan kuraklığa dayanıklı bir bitki grubudur.",
      otherFeatures: [
        "Kuraklığa dayanıklı",
        "Az bakım gerektirir",
        "Su depolayan gövde",
        "Farklı boyut ve şekillerde türleri bulunur"
      ],
    ),
    "Begonia spp.": PlantRecognitionResult(
      plantName: "Begonya",
      latinName: "Begonia spp.",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency:
          "Toprağın üstü kuruyunca sulayın, fazla sulamaktan kaçının",
      soilType: "Geçirgen, hafif nemli tutan toprak",
      averageHeight: "20-45 cm",
      generalInfo:
          "Desenli yaprakları veya renkli çiçekleriyle bilinen geniş bir bitki grubudur.",
      otherFeatures: ["Çeşit zenginliği", "Renkli yapraklar/çiçekler"],
    ),
    "Strelitzia reginae": PlantRecognitionResult(
      plantName: "Cennet Kuşu Çiçeği",
      latinName: "Strelitzia reginae",
      growingConditions: "İç mekan, parlak ortam",
      sunRequirement: "Bol, parlak ışık",
      wateringFrequency: "Toprağın üstü kuruyunca, haftada 1 kez",
      soilType: "Geçirgen, besin zengin toprak",
      averageHeight: "1-2 metre (iç mekanda)",
      generalInfo:
          "Turuncu-mavi, uçan bir kuşu andıran gösterişli çiçekleriyle bilinir.",
      otherFeatures: ["Gösterişli çiçek", "Büyük yapraklar"],
    ),
    "Asplenium nidus": PlantRecognitionResult(
      plantName: "Kuş Yuvası Eğreltisi",
      latinName: "Asplenium nidus",
      growingConditions: "İç mekan, yüksek nem",
      sunRequirement: "Dolaylı, orta ışık",
      wateringFrequency: "Toprağı sürekli hafif nemli tutun",
      soilType: "Geçirgen, organik madde zengin",
      averageHeight: "30-60 cm",
      generalInfo:
          "Dalgalı, geniş yaprakları ortadan bir \"yuva\" gibi açılan bir eğrelti türüdür.",
      otherFeatures: ["Nem sever", "Gölgeye dayanıklı"],
    ),
    "Nephrolepis exaltata": PlantRecognitionResult(
      plantName: "Boston Eğreltisi",
      latinName: "Nephrolepis exaltata",
      growingConditions: "İç mekan, yüksek nem",
      sunRequirement: "Dolaylı, orta ışık",
      wateringFrequency: "Toprağı sürekli nemli tutun, düzenli nemlendirin",
      soilType: "Geçirgen, organik madde zengin",
      averageHeight: "60-90 cm",
      generalInfo:
          "Gür ve sarkan yapraklarıyla bilinen klasik bir asma salon bitkisidir.",
      otherFeatures: ["Yüksek nem ister", "Hava temizleyici"],
    ),
    "Calathea orbifolia": PlantRecognitionResult(
      plantName: "Kalatya",
      latinName: "Calathea orbifolia",
      growingConditions: "Nemli ortam",
      sunRequirement: "Dolaylı ışık",
      wateringFrequency: "Haftada 2 kez",
      soilType: "Torf",
      averageHeight: "60 cm",
      generalInfo: "Desenli büyük yapraklara sahip süs bitkisidir.",
      otherFeatures: ["Nem sever"],
    ),
    "Aspidistra elatior": PlantRecognitionResult(
      plantName: "Demir Bitkisi",
      latinName: "Aspidistra elatior",
      growingConditions: "İç mekan, düşük ışıkta bile yaşar",
      sunRequirement: "Az ışıkta bile yaşar, dolaylı ışık idealdir",
      wateringFrequency: "Toprağın üstü kuruyunca, ayda 2-3 kez",
      soilType: "Geçirgen, standart saksı toprağı",
      averageHeight: "45-60 cm",
      generalInfo:
          "Adından da anlaşılacağı gibi son derece dayanıklı, ihmale toleranslı bir bitkidir.",
      otherFeatures: ["Çok dayanıklı", "Az bakım ister"],
    ),
    "Aglaonema": PlantRecognitionResult(
      plantName: "Çin Yeşili",
      latinName: "Aglaonema",
      growingConditions: "İç mekan, düşük-orta ışık",
      sunRequirement: "Az-orta dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, torf bazlı",
      averageHeight: "30-60 cm",
      generalInfo:
          "Desenli yapraklarıyla düşük ışıkta bile iyi yetişen dayanıklı bir salon bitkisidir.",
      otherFeatures: ["Az ışıkta yaşar", "Hava temizleyici"],
    ),
    "Pilea peperomioides": PlantRecognitionResult(
      plantName: "Çin Para Bitkisi",
      latinName: "Pilea peperomioides",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, iyi drenajlı",
      averageHeight: "20-30 cm",
      generalInfo:
          "Yuvarlak, madeni para şeklindeki yapraklarıyla tanınan popüler bir bitkidir.",
      otherFeatures: ["Kolay çoğaltılır", "Kompakt boy"],
    ),
    "Schlumbergera bridgesii": PlantRecognitionResult(
      plantName: "Noel Kaktüsü",
      latinName: "Schlumbergera bridgesii",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency:
          "Toprağın üstü kuruyunca, çiçeklenme döneminde biraz daha sık",
      soilType: "Geçirgen, kaktüs karışımı",
      averageHeight: "30-45 cm",
      generalInfo:
          "Kış aylarında (genelde Noel civarı) çiçek açan yapraksı bir kaktüs türüdür.",
      otherFeatures: ["Mevsimsel çiçeklenme", "Epifit bitki"],
    ),
    "Chrysanthemum": PlantRecognitionResult(
      plantName: "Kasımpatı",
      latinName: "Chrysanthemum",
      growingConditions: "İç/dış mekan, serin ortam",
      sunRequirement: "Bol, doğrudan güneş",
      wateringFrequency: "Toprağı hafif nemli tutun",
      soilType: "Geçirgen, besin zengin",
      averageHeight: "30-90 cm",
      generalInfo:
          "Sonbaharda çiçek açan, çok sayıda renk ve çeşide sahip popüler bir süs bitkisidir.",
      otherFeatures: ["Sonbahar çiçeği", "Çok çeşitli renkler"],
    ),
    "Ctenanthe": PlantRecognitionResult(
      plantName: "Ctenanthe",
      latinName: "Ctenanthe",
      growingConditions: "İç mekan, yüksek nem",
      sunRequirement: "Dolaylı, orta ışık",
      wateringFrequency: "Toprağı hafif nemli tutun",
      soilType: "Geçirgen, organik madde zengin",
      averageHeight: "30-90 cm",
      generalInfo:
          "Desenli yapraklarıyla Calathea'ya benzeyen, nem seven bir salon bitkisidir.",
      otherFeatures: ["Nem sever", "Desenli yapraklar"],
    ),
    "Narcissus spp.": PlantRecognitionResult(
      plantName: "Nergis",
      latinName: "Narcissus spp.",
      growingConditions: "Dış/iç mekan, serin ortam",
      sunRequirement: "Bol güneş",
      wateringFrequency: "Büyüme döneminde düzenli sulama",
      soilType: "Geçirgen, iyi drenajlı",
      averageHeight: "30-40 cm",
      generalInfo: "İlkbaharda çiçek açan soğanlı bir bitkidir.",
      otherFeatures: ["Mevsimsel", "Soğanlı bitki"],
    ),
    "Dracaena": PlantRecognitionResult(
      plantName: "Dracaena",
      latinName: "Dracaena",
      growingConditions: "İç mekan, orta ışık",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, standart saksı toprağı",
      averageHeight: "60-180 cm (türe göre değişir)",
      generalInfo:
          "Uzun, şerit benzeri yapraklarıyla bilinen dayanıklı bir iç mekan bitkisi grubudur.",
      otherFeatures: ["Az bakım ister", "Hava temizleyici"],
    ),
    "Dieffenbachia spp.": PlantRecognitionResult(
      plantName: "Dilsiz Kamış",
      latinName: "Dieffenbachia spp.",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, torf bazlı",
      averageHeight: "60-120 cm",
      generalInfo:
          "Benekli, geniş yapraklarıyla bilinir; özsuyu tahriş edici olabileceğinden dikkatli tutulmalıdır.",
      otherFeatures: ["Dikkat: özsuyu tahriş edici", "Gösterişli yapraklar"],
    ),
    "Alocasia spp.": PlantRecognitionResult(
      plantName: "Fil Kulağı",
      latinName: "Alocasia spp.",
      growingConditions: "İç mekan, yüksek nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağı hafif nemli tutun",
      soilType: "Geçirgen, organik madde zengin, nem tutan",
      averageHeight: "60-150 cm",
      generalInfo:
          "Büyük, ok/kalp şeklindeki yapraklarıyla dikkat çeken tropikal bir bitkidir.",
      otherFeatures: ["Yüksek nem ister", "Gösterişli yapraklar"],
    ),
    "Hedera helix": PlantRecognitionResult(
      plantName: "Duvar Sarmaşığı",
      latinName: "Hedera helix",
      growingConditions: "İç/dış mekan, orta nem",
      sunRequirement: "Orta, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, standart saksı toprağı",
      averageHeight: "Sarılıcı/dökülen, 1-2 metreye kadar uzayabilir",
      generalInfo:
          "Hızlı büyüyen, sarılıcı veya asılı yetişen klasik bir salon bitkisidir.",
      otherFeatures: ["Hızlı büyür", "Hava temizleyici"],
    ),
    "Hyacinthus orientalis": PlantRecognitionResult(
      plantName: "Sümbül",
      latinName: "Hyacinthus orientalis",
      growingConditions: "Dış/iç mekan, serin ortam",
      sunRequirement: "Bol güneş",
      wateringFrequency: "Büyüme döneminde düzenli sulama",
      soilType: "Geçirgen, iyi drenajlı",
      averageHeight: "15-30 cm",
      generalInfo:
          "Yoğun kokulu, renkli çiçek başaklarıyla bilinen soğanlı bir bitkidir.",
      otherFeatures: ["Mevsimsel", "Güçlü koku"],
    ),
    "Begonia masoniana": PlantRecognitionResult(
      plantName: "Demir Haç Begonyası",
      latinName: "Begonia masoniana",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Dolaylı, orta ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, hafif nemli tutan",
      averageHeight: "20-30 cm",
      generalInfo:
          "Yaprağının ortasındaki koyu haç desenden adını alan dekoratif bir begonya türüdür.",
      otherFeatures: ["Desenli yapraklar"],
    ),
    "Crassula ovata": PlantRecognitionResult(
      plantName: "Para Ağacı",
      latinName: "Crassula ovata",
      growingConditions: "İç mekan",
      sunRequirement: "Bol ışık",
      wateringFrequency: "15 günde bir",
      soilType: "Kaktüs toprağı",
      averageHeight: "1 metre",
      generalInfo: "Bereket getirdiğine inanılan sukulenttir.",
      otherFeatures: ["Kolay bakım"],
    ),
    "Kalanchoe": PlantRecognitionResult(
      plantName: "Kalanşo",
      latinName: "Kalanchoe",
      growingConditions: "İç mekan, bol ışık",
      sunRequirement: "Bol, parlak ışık",
      wateringFrequency: "Toprağın üstü tamamen kuruyunca",
      soilType: "Geçirgen, kaktüs/sukulent karışımı",
      averageHeight: "15-45 cm",
      generalInfo:
          "Etli yaprakları ve renkli çiçek kümeleriyle bilinen bir sukulenttir.",
      otherFeatures: ["Kuraklığa dayanıklı", "Kolay bakım"],
    ),
    "Hemerocallis": PlantRecognitionResult(
      plantName: "Zambak",
      latinName: "Hemerocallis",
      growingConditions: "Dış/iç mekan, bol güneş",
      sunRequirement: "Bol güneş",
      wateringFrequency: "Toprağı hafif nemli tutun",
      soilType: "Geçirgen, besin zengin",
      averageHeight: "45-90 cm",
      generalInfo:
          "Büyük, gösterişli çiçekleriyle bilinen, genelde bahçelerde yetiştirilen bir bitkidir.",
      otherFeatures: ["Gösterişli çiçekler", "Mevsimsel"],
    ),
    "Convallaria majalis": PlantRecognitionResult(
      plantName: "İnci Çiçeği",
      latinName: "Convallaria majalis",
      growingConditions: "Yarı gölge, nemli ortam",
      sunRequirement: "Yarı gölge, dolaylı ışık",
      wateringFrequency: "Toprağı nemli tutun",
      soilType: "Geçirgen, organik madde zengin, nemli",
      averageHeight: "15-30 cm",
      generalInfo:
          "Küçük, çan şeklindeki beyaz çiçekleri ve hoş kokusuyla bilinir; tüm parçaları zehirlidir.",
      otherFeatures: ["Dikkat: zehirlidir", "Hoş koku"],
    ),
    "Pachira aquatica": PlantRecognitionResult(
      plantName: "Para Ağacı (Pachira)",
      latinName: "Pachira aquatica",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, iyi drenajlı",
      averageHeight: "100-250 cm (iç mekanda)",
      generalInfo:
          "Örülü gövdesiyle bilinen, feng shui'de bereket sembolü sayılan bir bitkidir.",
      otherFeatures: ["Örgülü gövde", "Şans sembolü"],
    ),
    "Monstera deliciosa": PlantRecognitionResult(
      plantName: "Deve Tabanı",
      latinName: "Monstera deliciosa",
      growingConditions: "İç mekan, sıcak ve nemli ortam",
      sunRequirement: "Aydınlık, dolaylı güneş ışığı",
      wateringFrequency: "Toprak kurudukça haftada 1-2 kez",
      soilType: "Geçirgen torf karışımı",
      averageHeight: "1-3 metre",
      generalInfo:
          "Geniş ve delikli yapraklarıyla popüler bir salon bitkisidir.",
      otherFeatures: ["Hava temizleyici", "Kolay bakım", "İç mekan bitkisi"],
    ),
    "Phalaenopsis": PlantRecognitionResult(
      plantName: "Orkide",
      latinName: "Phalaenopsis",
      growingConditions: "İç mekan",
      sunRequirement: "Dolaylı güneş",
      wateringFrequency: "7-10 günde bir",
      soilType: "Orkide kabuğu",
      averageHeight: "40-70 cm",
      generalInfo: "En popüler orkide türüdür.",
      otherFeatures: ["Uzun süre çiçek açar"],
    ),
    "Chamaedorea elegans": PlantRecognitionResult(
      plantName: "Cüce Palmiye",
      latinName: "Chamaedorea elegans",
      growingConditions: "İç mekan, düşük-orta ışık",
      sunRequirement: "Az-orta dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, standart saksı toprağı",
      averageHeight: "60-120 cm",
      generalInfo:
          "Düşük ışıkta bile iyi yetişen, kompakt bir iç mekan palmiyesidir.",
      otherFeatures: ["Az ışıkta yaşar", "Evcil hayvanlar için güvenli"],
    ),
    "Spathiphyllum": PlantRecognitionResult(
      plantName: "Barış Zambağı",
      latinName: "Spathiphyllum",
      growingConditions: "İç mekan, düşük-orta ışık",
      sunRequirement: "Az-orta dolaylı ışık",
      wateringFrequency:
          "Toprağın üstü kuruyunca; susayınca yaprakları düşer (uyarı işareti)",
      soilType: "Geçirgen, torf bazlı",
      averageHeight: "40-100 cm",
      generalInfo:
          "Zarif beyaz çiçekleri ve hava temizleme özelliğiyle bilinen popüler bir salon bitkisidir.",
      otherFeatures: ["Hava temizleyici", "Susadığını belli eder"],
    ),
    "Euphorbia pulcherrima": PlantRecognitionResult(
      plantName: "Atatürk Çiçeği (Noel Yıldızı)",
      latinName: "Euphorbia pulcherrima",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, standart saksı toprağı",
      averageHeight: "30-90 cm",
      generalInfo:
          "Kırmızı renkli üst yapraklarıyla (brakte) Noel döneminde popüler olan bir bitkidir.",
      otherFeatures: ["Mevsimsel", "Özsuyu tahriş edici olabilir"],
    ),
    "Hypoestes phyllostachya": PlantRecognitionResult(
      plantName: "Benekli Yaprak",
      latinName: "Hypoestes phyllostachya",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağı hafif nemli tutun",
      soilType: "Geçirgen, organik madde zengin",
      averageHeight: "20-30 cm",
      generalInfo:
          "Pembe, beyaz veya kırmızı benekli yapraklarıyla bilinen dekoratif bir bitkidir.",
      otherFeatures: ["Renkli yapraklar", "Kompakt boy"],
    ),
    "Beaucarnea recurvata": PlantRecognitionResult(
      plantName: "At Kuyruğu Palmiyesi",
      latinName: "Beaucarnea recurvata",
      growingConditions: "İç mekan, bol ışık",
      sunRequirement: "Bol, parlak ışık",
      wateringFrequency: "Toprak tamamen kuruyunca, seyrek sulama",
      soilType: "Geçirgen, kaktüs/sukulent karışımı",
      averageHeight: "60-180 cm (iç mekanda)",
      generalInfo:
          "Şişkin gövdesinde su depolayan, kuraklığa çok dayanıklı bir bitkidir.",
      otherFeatures: ["Kuraklığa çok dayanıklı", "Az bakım"],
    ),
    "Epipremnum aureum": PlantRecognitionResult(
      plantName: "Salon Sarmaşığı",
      latinName: "Epipremnum aureum",
      growingConditions: "İç mekan",
      sunRequirement: "Dolaylı güneş",
      wateringFrequency: "Haftada 1 kez",
      soilType: "Torf",
      averageHeight: "2 metre",
      generalInfo: "En dayanıklı ev bitkilerinden biridir.",
      otherFeatures: ["Hızlı büyür", "Hava temizler"],
    ),
    "Maranta leuconeura": PlantRecognitionResult(
      plantName: "Dua Bitkisi",
      latinName: "Maranta leuconeura",
      growingConditions: "İç mekan, yüksek nem",
      sunRequirement: "Dolaylı, orta ışık",
      wateringFrequency: "Toprağı hafif nemli tutun",
      soilType: "Geçirgen, organik madde zengin",
      averageHeight: "20-40 cm",
      generalInfo:
          "Gece yapraklarını dua eder gibi katlamasıyla bilinen desenli bir bitkidir.",
      otherFeatures: ["Gece yaprak hareketi", "Nem sever"],
    ),
    "Calathea lancifolia": PlantRecognitionResult(
      plantName: "Çıngıraklı Yılan Bitkisi",
      latinName: "Calathea lancifolia",
      growingConditions: "İç mekan, yüksek nem",
      sunRequirement: "Dolaylı, orta ışık",
      wateringFrequency: "Toprağı hafif nemli tutun",
      soilType: "Geçirgen, organik madde zengin",
      averageHeight: "30-75 cm",
      generalInfo:
          "Uzun, dalgalı ve desenli yapraklarıyla bilinen bir Calathea türüdür.",
      otherFeatures: ["Desenli yapraklar", "Nem sever"],
    ),
    "Ficus elastica": PlantRecognitionResult(
      plantName: "Kauçuk",
      latinName: "Ficus elastica",
      growingConditions: "İç mekan",
      sunRequirement: "Dolaylı güneş",
      wateringFrequency: "Haftada 1 kez",
      soilType: "Torf",
      averageHeight: "2 metre",
      generalInfo: "Kalın ve parlak yapraklı salon bitkisidir.",
      otherFeatures: ["Uzun ömürlü"],
    ),
    "Cycas revoluta": PlantRecognitionResult(
      plantName: "Palmiye Sikası",
      latinName: "Cycas revoluta",
      growingConditions: "İç mekan, bol ışık",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca, seyrek sulama",
      soilType: "Geçirgen, iyi drenajlı",
      averageHeight: "60-90 cm (iç mekanda, çok yavaş büyür)",
      generalInfo:
          "Aslında palmiye değil, çok yavaş büyüyen eski bir bitki (sika) türüdür.",
      otherFeatures: [
        "Dikkat: evcil hayvanlar için zehirlidir",
        "Çok yavaş büyür"
      ],
    ),
    "Schefflera": PlantRecognitionResult(
      plantName: "Şemsiye Ağacı",
      latinName: "Schefflera",
      growingConditions: "İç mekan, orta ışık",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, standart saksı toprağı",
      averageHeight: "100-250 cm (iç mekanda)",
      generalInfo:
          "Şemsiye şeklinde açılan parlak yapraklarıyla bilinen dayanıklı bir salon bitkisidir.",
      otherFeatures: ["Kolay bakım", "Hızlı büyür"],
    ),
    "Sansevieria trifasciata": PlantRecognitionResult(
      plantName: "Paşa Kılıcı",
      latinName: "Sansevieria trifasciata",
      growingConditions: "İç mekan",
      sunRequirement: "Az ışıkta yaşayabilir",
      wateringFrequency: "15 günde bir",
      soilType: "Kaktüs toprağı",
      averageHeight: "60-120 cm",
      generalInfo: "Bakımı en kolay salon bitkilerindendir.",
      otherFeatures: ["Kuraklığa dayanıklı", "Hava temizleyici"],
    ),
    "Tradescantia": PlantRecognitionResult(
      plantName: "Gezgin Yahudi",
      latinName: "Tradescantia",
      growingConditions: "İç mekan, orta nem",
      sunRequirement: "Parlak, dolaylı ışık",
      wateringFrequency: "Toprağın üstü kuruyunca",
      soilType: "Geçirgen, standart saksı toprağı",
      averageHeight: "Sarkan/dökülen, saksı derinliği 15-20 cm",
      generalInfo:
          "Mor-yeşil renkli, hızlı büyüyen ve kolay çoğaltılan bir asma bitkisidir.",
      otherFeatures: ["Hızlı büyür", "Renkli yapraklar"],
    ),
    "Tulipa": PlantRecognitionResult(
      plantName: "Lale",
      latinName: "Tulipa",
      growingConditions: "Dış/iç mekan, serin ortam",
      sunRequirement: "Bol güneş",
      wateringFrequency: "Büyüme döneminde düzenli sulama",
      soilType: "Geçirgen, iyi drenajlı",
      averageHeight: "25-45 cm",
      generalInfo:
          "İlkbaharda çiçek açan, çok çeşitli renklere sahip soğanlı bir bitkidir.",
      otherFeatures: ["Mevsimsel", "Soğanlı bitki"],
    ),
    "Dionaea muscipula": PlantRecognitionResult(
      plantName: "Sinekkapan",
      latinName: "Dionaea muscipula",
      growingConditions: "Bol nem, besin fakir toprak",
      sunRequirement: "Bol, doğrudan güneş",
      wateringFrequency:
          "Sadece yağmur suyu veya saf su ile, toprağı sürekli nemli tutun",
      soilType: "Turba yosunu (sphagnum) bazlı, besin fakir toprak",
      averageHeight: "10-15 cm",
      generalInfo: "Yapraklarını kapatarak böcek yakalayan etçil bir bitkidir.",
      otherFeatures: ["Etçil bitki", "Özel bakım gerektirir"],
    ),
    "Yucca": PlantRecognitionResult(
      plantName: "Yuka",
      latinName: "Yucca",
      growingConditions: "İç mekan, bol ışık",
      sunRequirement: "Bol, parlak ışık",
      wateringFrequency: "Toprağın üstü tamamen kuruyunca, seyrek sulama",
      soilType: "Geçirgen, kaktüs/sukulent karışımı",
      averageHeight: "60-180 cm (iç mekanda)",
      generalInfo:
          "Sivri, sert yapraklarıyla bilinen kuraklığa dayanıklı bir bitkidir.",
      otherFeatures: ["Kuraklığa dayanıklı", "Az bakım"],
    ),
    "Zamioculcas zamiifolia": PlantRecognitionResult(
      plantName: "ZZ Bitkisi",
      latinName: "Zamioculcas zamiifolia",
      growingConditions: "İç mekan",
      sunRequirement: "Az ışık",
      wateringFrequency: "15 günde bir",
      soilType: "Geçirgen toprak",
      averageHeight: "90 cm",
      generalInfo: "Oldukça dayanıklı salon bitkisidir.",
      otherFeatures: ["Kuraklığa dayanıklı"],
    ),
  };

  // ---------------------------------------------------------------------
  // SULAMA EŞİKLERİ (toprak nemi, %)
  // Toprak nemi bu değerin altına inince sulama başlar. %100 = sulanıp süzülmüş
  // toprak (su tutma kapasitesi), %0 = kuru toprak. Yöntem ve kaynaklar:
  // "48 Bitki Türü İçin Sulama Eşikleri ve Kaynakça" dokümanı.
  //  1) Türün nem kategorisi üniversite yayım kaynaklarından alındı:
  //     W/M/I/D: Streich (2007) NebGuide G837, UNL; NC State Extension Gardener
  //     Plant Toolbox; Clemson HGIC; UF/IFAS EP480; UW–Madison Extension.
  //  2) Kategori FAO-56 (Allen vd., 1998) izin verilen tüketim oranı p ile
  //     yüzdeye çevrildi: eşik = (1 − p) × 100. W 0,20 → 80 · M 0,30 → 70 ·
  //     I-M 0,40 → 60 · I 0,50 → 50 · D 0,70 → 30 · D+ 0,80 → 20.
  //  Değerler FAO-56 tablolarının geçerli olduğu ETc ≈ 5 mm/gün içindir.
  //  İç mekân ETc'si ölçülünce p = p5 + 0,04 × (5 − ETc) ile düşürülür.
  // ---------------------------------------------------------------------
  static const Map<String, int> sulamaEsikleri = {
    'Saintpaulia ionantha': 50, // I
    'Aloe vera': 30, // D
    'Anthurium andraeanum': 70, // M
    'Dypsis lutescens': 70, // M
    'Asparagus setaceus': 70, // M
    'Begonia spp.': 50, // I
    'Strelitzia reginae': 50, // I
    'Asplenium nidus': 70, // M
    'Nephrolepis exaltata': 70, // M
    'cactus': 20, // D+
    'Calathea orbifolia': 70, // M
    'Aspidistra elatior': 70, // M
    'Aglaonema': 50, // I
    'Pilea peperomioides': 70, // M
    'Schlumbergera bridgesii': 70, // M
    'Chrysanthemum': 70, // M
    'Ctenanthe': 70, // M
    'Narcissus spp.': 70, // M
    'Dracaena': 70, // M
    'Dieffenbachia spp.': 50, // I
    'Alocasia spp.': 70, // M
    'Hedera helix': 50, // I
    'Hyacinthus orientalis': 70, // M
    'Begonia masoniana': 50, // I
    'Crassula ovata': 30, // D
    'Kalanchoe': 30, // D
    'Hemerocallis': 50, // I
    'Convallaria majalis': 70, // M
    'Pachira aquatica': 70, // M
    'Monstera deliciosa': 70, // M
    'Phalaenopsis': 50, // I
    'Chamaedorea elegans': 50, // I
    'Spathiphyllum': 70, // M
    'Euphorbia pulcherrima': 70, // M
    'Hypoestes phyllostachya': 60, // I-M
    'Beaucarnea recurvata': 50, // I
    'Epipremnum aureum': 70, // M
    'Maranta leuconeura': 70, // M
    'Calathea lancifolia': 70, // M
    'Ficus elastica': 50, // I
    'Cycas revoluta': 70, // M
    'Schefflera': 30, // D
    'Sansevieria trifasciata': 60, // I-M
    'Tradescantia': 50, // I
    'Tulipa': 70, // M
    'Dionaea muscipula': 80, // W
    'Yucca': 30, // D
    'Zamioculcas zamiifolia': 30, // D
  };

  /// Bitkinin kaynaklı sulama eşiği (toprak nemi, %). Bilinmeyen tür için null.
  static int? sulamaEsigi(String? latinVeyaAd) {
    final ad = (latinVeyaAd ?? '').trim();
    if (ad.isEmpty) return null;
    final bulunan = getPlant(ad);
    for (final e in plants.entries) {
      if (identical(e.value, bulunan)) return sulamaEsikleri[e.key];
    }
    return null;
  }

  /// Eşiğe göre kartın sulamayı durduracağı hedef nem (karttaki HEDEF_FARKI ile aynı).
  static int hedefNem(int esik) => (esik + 20).clamp(0, 100);

  static String _normalizeKey(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  static PlantRecognitionResult getPlant(String latinName) {
    final aliasKey = plantAliases[latinName] ?? latinName;
    final exactMatch = plants[aliasKey];
    if (exactMatch != null) {
      return exactMatch;
    }

    final normalizedInput = _normalizeKey(latinName);
    for (final entry in plants.entries) {
      final normalizedEntryKey = _normalizeKey(entry.key);
      if (normalizedEntryKey == normalizedInput) {
        return entry.value;
      }

      final normalizedLatin = _normalizeKey(entry.value.latinName);
      if (normalizedLatin == normalizedInput) {
        return entry.value;
      }
      if (_normalizeKey(entry.value.plantName) == normalizedInput) {
        return entry.value;
      }
    }

    // Kullanıcının yazdığı yaygın adlar: "Pothos" → 'Pothos (Ivy arum)' takma adı.
    for (final alias in plantAliases.entries) {
      final names = alias.key
          .split(RegExp(r'[()]'))
          .map(_normalizeKey)
          .where((n) => n.isNotEmpty);
      if (names.contains(normalizedInput) && plants[alias.value] != null) {
        return plants[alias.value]!;
      }
    }

    return PlantRecognitionResult(
      plantName: latinName,
      latinName: latinName,
      growingConditions: "Bilgi bulunamadı",
      sunRequirement: "-",
      wateringFrequency: "-",
      soilType: "-",
      averageHeight: "-",
      generalInfo: "Bu bitki henüz veritabanına eklenmedi.",
      otherFeatures: [],
    );
  }
}
