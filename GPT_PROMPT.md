# Görev

Sen deneyimli bir Flutter, Python (FastAPI + PyTorch) ve ESP32 (Arduino) geliştiricisisin. Aşağıda ayrıntılı tanımlanan **"Akıllı Bitki — Yapay Zekâ ve IoT Tabanlı Akıllı Bitki Bakım ve Sulama Sistemi"** projesini baştan sona, çalışır halde yaz. Proje üç parçadan oluşur:

1. `ai_backend/` — Python FastAPI yapay zekâ sunucusu
2. `flutter_app/` — Flutter mobil uygulaması (Android öncelikli, iOS uyumlu)
3. `flutter_app/esp32_firmware/akilli_bitki.ino` — ESP32 sulama cihazı yazılımı

Arayüz dili, kullanıcıya görünen tüm metinler ve kod yorumları **Türkçe** olacak. Değişken, sınıf ve fonksiyon adları İngilizce olabilir.

**Önemli:** Eğitilmiş model ağırlık dosyaları elimde hazır. Model eğitimi yazma. Sunucudaki model mimarileri aşağıda verilen tanımla **birebir aynı** olmalı, yoksa mevcut `state_dict` dosyaları yüklenmez.

---

## 1. Yapay zekâ sunucusu (`ai_backend/`)

### Ortam
- Python 3.12, `fastapi`, `uvicorn`, `python-multipart`, `torch`, `torchvision`, `pillow`.
- Çalıştırma: `uvicorn main:app --host 0.0.0.0 --port 8000`
- Bir `requirements.txt` (UTF-8) üret.

### Dosyalar
```
ai_backend/
  main.py               # FastAPI uygulaması ve endpoint'ler
  predict.py            # Bitki türü tanıma
  disease_predict.py    # Hastalık tespiti
  requirements.txt
  temp/                 # Geçici yüklemeler (otomatik oluşturulur)
  model/
    class_names.json                     # 47 bitki türü adı (JSON dizi, aşağıdaki sırayla)
    bitki_model_stage2.pth               # Tür tanıma ağırlıkları (hazır)
    hastalik_resnet50_stage3_best.pth    # Hastalık ResNet50 ağırlıkları (hazır)
    hastalik_model_stage6.pth            # Hastalık EfficientNet ağırlıkları (hazır)
```

### Endpoint'ler
| Yöntem | Yol | Girdi | Çıktı |
|---|---|---|---|
| GET | `/` | – | `{"message": "Akıllı Bitki AI Backend Çalışıyor!"}` |
| POST | `/predict` | multipart, alan adı `file` (görsel) | Tür tanıma sonucu |
| POST | `/predict-disease` | multipart, alan adı `file` (görsel) | Hastalık sonucu |

Hata durumunda `HTTPException(500, detail=str(exc))` döndür.

### Güvenlik ve sağlamlık kuralları
- İstemcinin gönderdiği dosya adını **asla** dosya yolu olarak kullanma. Geçici dosyayı `temp/<uuid4>.<uzantı>` olarak kaydet. Uzantı yalnızca `.jpg .jpeg .png .webp .bmp .heic` olabilir, değilse `.jpg` kullan.
- Geçici dosyayı `finally` bloğunda sil.
- Modeller ilk istekte yüklensin ve önbellekte tutulsun (`functools.lru_cache`). Sunucu açılırken model yükleme.
- `torch.load(..., map_location=device)` kullan. Cihaz: CUDA varsa `cuda`, yoksa `cpu`.
- Her görselde önce `ImageOps.exif_transpose` uygula (telefon fotoğraflarının yönü), sonra `.convert("RGB")`.

### Tür tanıma modeli (`predict.py`)
- Mimari: `torchvision.models.efficientnet_b0(weights=None)`, ardından
  `model.classifier = nn.Sequential(nn.Dropout(0.2), nn.Linear(1280, 47))`
- State dict anahtarları: `features.*`, `classifier.1.weight` (47×1280), `classifier.1.bias`.
- Sınıf sayısını `classifier.1.weight` boyutundan oku. `class_names.json` boşsa veya yoksa anlamlı hata ver.
- Ön işleme: `Resize((224, 224))`, `ToTensor()`, `Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])`
- Softmax sonrası en olası 5 sınıf.
- Yanıt:
```json
{
  "class": "Aloe Vera",
  "confidence": 87.42,
  "top5": [{"class": "Aloe Vera", "confidence": 87.42}, ...]
}
```
`confidence` yüzde cinsinden, 2 ondalık.

**47 sınıf (bu sırayla, `class_names.json` içeriği):**
```
African Violet (Saintpaulia ionantha), Aloe Vera, Anthurium (Anthurium andraeanum), Areca Palm (Dypsis lutescens), Asparagus Fern (Asparagus setaceus), Begonia (Begonia spp.), Bird of Paradise (Strelitzia reginae), Birds Nest Fern (Asplenium nidus), Boston Fern (Nephrolepis exaltata), Calathea, Cast Iron Plant (Aspidistra elatior), Chinese Money Plant (Pilea peperomioides), Chinese evergreen (Aglaonema), Christmas Cactus (Schlumbergera bridgesii), Chrysanthemum, Ctenanthe, Daffodils (Narcissus spp.), Dracaena, Dumb Cane (Dieffenbachia spp.), Elephant Ear (Alocasia spp.), English Ivy (Hedera helix), Hyacinth (Hyacinthus orientalis), Iron Cross begonia (Begonia masoniana), Jade plant (Crassula ovata), Kalanchoe, Lilium (Hemerocallis), Lily of the valley (Convallaria majalis), Money Tree (Pachira aquatica), Monstera Deliciosa (Monstera deliciosa), Orchid, Parlor Palm (Chamaedorea elegans), Peace lily, Poinsettia (Euphorbia pulcherrima), Polka Dot Plant (Hypoestes phyllostachya), Ponytail Palm (Beaucarnea recurvata), Pothos (Ivy arum), Prayer Plant (Maranta leuconeura), Rattlesnake Plant (Calathea lancifolia), Rubber Plant (Ficus elastica), Sago Palm (Cycas revoluta), Schefflera, Snake plant (Sanseviera), Tradescantia, Tulip, Venus Flytrap, Yucca, ZZ Plant (Zamioculcas zamiifolia)
```

### Hastalık modelleri (`disease_predict.py`)
İki model birlikte (ensemble) çalışır.

**ResNet50:**
```python
model = models.resnet50(weights=None)
model.fc = nn.Sequential(nn.Dropout(0.3), nn.Linear(2048, 16))
```
State dict anahtarları `fc.1.weight` (16×2048), `fc.1.bias` içerir.

**EfficientNet-B0:**
```python
model = models.efficientnet_b0(weights=None)
model.classifier[1] = nn.Linear(1280, 16)   # Dropout(0.2) varsayılan olarak kalır
```

- Ön işleme: `Resize((300, 300))`, `ToTensor()`, ImageNet `Normalize` (yukarıdaki değerler).
- Ensemble: `prob = 0.75 * softmax(resnet) + 0.25 * softmax(efficientnet)`
- Yanıt:
```json
{
  "class": "Aloe_Rust",
  "confidence": 39.63,
  "resnet50": {"class": "Aloe_Rust", "confidence": 42.79},
  "efficientnet": {"class": "Cactus_Healthy", "confidence": 37.68},
  "ensemble": {"resnet50_weight": 0.75, "efficientnet_weight": 0.25},
  "top5": [{"class": "...", "confidence": 0.0}, ...]
}
```

**16 hastalık sınıfı (bu sırayla):**
```
Aloe_Anthracnose, Aloe_Healthy, Aloe_LeafSpot, Aloe_Rust, Aloe_Sunburn,
Cactus_Dactylopius_Opuntia, Cactus_Healthy,
Money_Plant_Bacterial_wilt_disease, Money_Plant_Healthy, Money_Plant_Manganese_Toxicity,
Snake_Plant_Anthracnose, Snake_Plant_Healthy, Snake_Plant_Leaf_Withering,
Spider_Plant_Fungal_leaf_spot, Spider_Plant_Healthy, Spider_Plant_Leaf_Tip_Necrosis
```

---

## 2. Flutter uygulaması (`flutter_app/`)

### Genel
- Paket adı: `akilli_bitki_app`, Dart SDK `>=3.3.0 <4.0.0`, Material 3.
- Bağımlılıklar: `provider`, `http`, `image_picker`, `image`, `fl_chart`, `shared_preferences`, `intl`, `cupertino_icons`. Yalnızca gerçekten kullandığın paketleri ekle.
- `main()` içinde `initializeDateFormatting('tr')`. Açık ve koyu tema, `ThemeMode.system`.
- Durum yönetimi: `ChangeNotifierProvider(create: (_) => PlantProvider())`.
- Android: `INTERNET` ve `CAMERA` izinleri, `android:usesCleartextTraffic="true"` (ESP32 ve yerel sunucu HTTP kullanır).

### Klasör yapısı
```
lib/
  main.dart
  models/plant_models.dart
  database/plant_database.dart     # 47 türün bilgi kartları (statik veri)
  services/
    api_config.dart                # Sunucu adresi
    plant_service.dart             # /predict çağrısı
    ai_service.dart                # /predict-disease çağrısı + hastalık metinleri
    iot_service.dart               # ESP32 iletişimi + sulama kararı
    plant_provider.dart            # Kullanıcının bitkileri, kalıcı kayıt
  screens/
    ana_ekran.dart                 # Alt menü
    benim_bitkiler_ekrani.dart
    bitki_ekle_ekrani.dart
    bitki_detay_ekrani.dart
    hastalik_analizi_ekrani.dart   # + kırpma ekranı
    bitki_tanima_ekrani.dart
    iot_ekrani.dart
  utils/app_theme.dart
```

### Sunucu adresi (`api_config.dart`)
```dart
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000', // Android emülatörü
  );
}
```
Gerçek telefonda: `flutter run --dart-define=API_URL=http://<bilgisayar-ip>:8000`. Adres başka hiçbir dosyada sabit yazılmasın.

### Tema (`app_theme.dart`)
Renkler: primaryGreen `#2D6A4F` (seed), lightGreen `#52B788`, mintGreen `#95D5B2`, creamWhite `#F8F9F3`, soilBrown `#8B5E3C`, warmYellow `#F4C430`, alertRed `#D62828`, deepForest `#1B4332`, paleLeaf `#D8F3DC`. Açık ve koyu tema tanımla. `withOpacity` yerine `withValues(alpha: ...)` kullan.

### Veri modelleri (`plant_models.dart`)
- `Plant`: `id`, `name`, `imagePath?`, `location` (`ev`/`balkon`/`bahçe`), `latinName?`, `addedDate`, `lastWatered?`, `lastFertilized?`, `fertilizerType?`, `diseaseHistory: List<DiseaseRecord>`, `currentMoisture?`, `moistureHistory: List<MoistureReading>`, `targetMoisture?`, `iotEnabled`, `sensorIndex?` (0 veya 1), `wateringPlan?`. `toJson` / `fromJson`.
- `DiseaseRecord`: `id`, `date`, `diseaseName`, `description`, `treatment`, `imagePath?`
- `WateringPlan`: `intervalDays`, `preferredTime` (TimeOfDay), `notificationsEnabled`
- `MoistureReading`: `time`, `moisture`
- `DiseaseAnalysisResult`: `diseaseName`, `description`, `cause`, `treatment`, `preventionTips: List<String>`, `confidence` (0–1)
- `PlantRecognitionResult`: `plantName`, `latinName`, `growingConditions`, `sunRequirement`, `wateringFrequency`, `soilType`, `averageHeight`, `generalInfo`, `otherFeatures: List<String>`
- `IoTSensorData`: `sensorId`, `moisture`, `timestamp`, `isWatering`, `threshold` (varsayılan 40). `needsWatering => moisture < threshold`

### Ana ekran
`NavigationBar` + `IndexedStack`, 4 sekme (bu sırayla):
1. **Bitkilerim** (`local_florist`)
2. **Hastalık** (`biotech`)
3. **Tanıma** (`search`)
4. **Sulama** (`water_drop`)

### Bitkilerim
- Kullanıcının bitkileri kart listesi: fotoğraf (yoksa emoji), ad, konum, sensöre bağlıysa anlık nem. Sulama zamanı gelen bitkiler için üstte uyarı kartı.
- "Bitki Ekle" düğmesi. Boş listede açıklayıcı boş durum ekranı.
- Kayıtlar `shared_preferences` içinde JSON listesi olarak saklanır. İlk açılışta 2 örnek bitki eklenebilir.
- Sulama gerekli mi: `lastWatered` yoksa veya geçen gün sayısı `wateringPlan.intervalDays` (varsayılan 3) değerine ulaştıysa.

### Bitki ekle
Form: fotoğraf (kamera/galeri), **Bitki Adı** (zorunlu), Latince ad (isteğe bağlı), konum (açılır liste), "IoT Sensörünü Etkinleştir" anahtarı ve açıksa Sensör 1 / Sensör 2 seçimi.

### Bitki detay
- Anlık nem kartı.
- `fl_chart` ile nem geçmişi çizgi grafiği ve %40 eşik çizgisi.
- Son sulama, son gübreleme, gübre türü.
- **Sula** düğmesi (`lastWatered = now`), **Gübre** düğmesi (gübre türü soran pencere), **Sil** (onay penceresi).

### Bitki tanıma
1. Kamera veya galeriden fotoğraf seç.
2. `POST {baseUrl}/predict` (multipart, alan `file`).
3. Dönen `class` adını `PlantDatabase.getPlant(className)` ile eşle. `plant_database.dart`, 47 sınıf adının her biri için bir takma ad haritası (`plantAliases`: model sınıf adı → Latince ad) ve Latince ad → `PlantRecognitionResult` haritası içerir. **47 türün hepsi için** Türkçe bilgi kartını gerçekçi bilgilerle doldur (ışık, sulama sıklığı, toprak, boy, yetişme koşulları, genel bilgi, özellikler).
4. Sonuç kartı: Türkçe ve Latince ad, güven yüzdesi, bilgi çipleri (ışık, sulama, toprak, boy), yetişme koşulları, genel bilgiler, özellik çipleri.
5. Güven %50'nin altındaysa "Emin değilim, bitkiyi daha yakından ve iyi ışıkta tekrar çekin" uyarısı göster.

### Hastalık analizi
1. Başlık kartı ve bilgi penceresi (ipuçları: yaprağı yakından çek, iyi ışık, hastalıklı bölge net görünsün).
2. Kamera veya galeriden fotoğraf.
3. İsteğe bağlı **kırpma ekranı** ("Hastalıklı Bölgeyi Seç"): kullanıcı parmağını sürükleyerek dikdörtgen seçer, `image` paketiyle kırpılır. Çok küçük seçim reddedilir.
4. `POST {baseUrl}/predict-disease`.
5. Sonuç kartı: Türkçe hastalık adı, güven çubuğu, açıklama, olası neden, bakım/tedavi, koruyucu öneriler listesi. Düşük güvende (<%50) uyarı göster.
6. Hata kartı: sunucuya ulaşılamazsa anlaşılır Türkçe mesaj.

`ai_service.dart` içinde 16 sınıfın **her biri** için `const Map<String, _DiseaseInfo>` tanımla (ad, açıklama, neden, tedavi, 3 koruyucu öneri). Türkçe adlar:

| Sınıf | Türkçe ad |
|---|---|
| Aloe_Anthracnose | Aloe - Anthracnose |
| Aloe_Healthy | Aloe - Sağlıklı |
| Aloe_LeafSpot | Aloe - Yaprak Lekesi |
| Aloe_Rust | Aloe - Pas Hastalığı |
| Aloe_Sunburn | Aloe - Güneş Yanığı |
| Cactus_Dactylopius_Opuntia | Kaktüs - Koşnil Biti (Dactylopius opuntiae) |
| Cactus_Healthy | Kaktüs - Sağlıklı |
| Money_Plant_Bacterial_wilt_disease | Para Bitkisi - Bakteriyel Solgunluk |
| Money_Plant_Healthy | Para Bitkisi - Sağlıklı |
| Money_Plant_Manganese_Toxicity | Para Bitkisi - Mangan Toksisitesi |
| Snake_Plant_Anthracnose | Paşa Kılıcı - Anthracnose |
| Snake_Plant_Healthy | Paşa Kılıcı - Sağlıklı |
| Snake_Plant_Leaf_Withering | Paşa Kılıcı - Yaprak Solgunluğu |
| Spider_Plant_Fungal_leaf_spot | Kurdele Çiçeği - Mantar Yaprak Lekesi |
| Spider_Plant_Healthy | Kurdele Çiçeği - Sağlıklı |
| Spider_Plant_Leaf_Tip_Necrosis | Kurdele Çiçeği - Yaprak Ucu Nekrozu |

Metinler bitki bakımı açısından doğru ve temkinli olsun ("olabilir", "önerilir"); kesin teşhis iddiası taşımasın. Bilinmeyen sınıf için genel bir varsayılan metin olsun.

### Sulama (IoT) ekranı
- ESP32 IP adresi uygulama içinden değiştirilebilir (`IoTService.esp32BaseUrl`, varsayılan `http://192.168.1.100`). "Yeniden Bağlan" düğmesi.
- Her sensör için kart: "Sensör N — Bitki N", toprak nemi (yüzde + ilerleme çubuğu), eşik, vana durumu, **Manuel Sula** ve **Eşik Ayarla** (kaydırıcılı pencere, "Nem bu seviyenin altına düştüğünde sulama başlar.").
- **Sistem Kararı** kartı: `evaluateWatering(s1, s2)` sonucu. Kurallar: ikisi de yeterliyse sulama yok; biri susuzsa o sulanır; ikisi de susuzsa nemi düşük olan önce.
- Algoritma adımlarını gösteren bilgi kartı ve sensöre bağlı bitkilerin listesi.
- Veriler 10 saniyede bir yenilenir (`Timer.periodic`), ekran kapanınca durdurulur.
- ESP32'ye ulaşılamazsa örnek (mock) verilerle **demo modu**na geç ve bunu ekranda açıkça belirt.
- Async işlemlerden sonra `BuildContext` kullanmadan önce `mounted` kontrolü yap.

---

## 3. ESP32 yazılımı (`esp32_firmware/akilli_bitki.ino`)

### Donanım
- ESP32 Dev Board, 2× kapasitif toprak nem sensörü, 2× selenoid vana (röle modülü ile), 1× su pompası.
- Pinler: `SENSOR1_PIN 34`, `SENSOR2_PIN 35` (ADC), `VALVE1_PIN 26`, `VALVE2_PIN 27`, `PUMP_PIN 25`.
- Kütüphaneler: `WiFi.h`, `WebServer.h`, `ArduinoJson.h`. Wi-Fi adı ve şifresi dosyanın başında sabit.

### Nem okuma
`analogRead` → kuru 4095, ıslak 1500 kalibrasyonuyla `map(raw, 4095, 1500, 0, 100)`, `constrain(0, 100)`. Kalibrasyon değerleri sabit olarak üstte tanımlı olsun.

### HTTP API (port 80, tüm yanıtlarda `Access-Control-Allow-Origin: *`)
| Yöntem | Yol | Gövde | Yanıt |
|---|---|---|---|
| GET | `/sensors` | – | `{"sensor1":{"moisture":35.2,"valve":"open|closed","threshold":40},"sensor2":{...}}` |
| POST | `/water` | `{"sensor":1,"action":"open|close"}` | `{"status":"ok"}` |
| POST | `/threshold` | `{"sensor":1,"threshold":45.0}` | `{"status":"ok"}` |
| POST | `/stop` | – | `{"status":"stopped"}` — tüm vanaları ve pompayı kapatır |

Gövdesiz istekte 400 döndür.

### Otomatik sulama (FreeRTOS görevi, 30 saniyede bir)
1. İki sensörü oku.
2. Nemi kendi eşiğinin altındaki bitki sulanır; ikisi de susuzsa nemi düşük olan önce.
3. `waterUntilTarget(sensor, threshold + 20)`: vana ve pompayı aç, nem hedefe ulaşana kadar 500 ms aralıkla kontrol et, sonra vanayı kapat; açık vana kalmadıysa pompayı durdur.
4. **Güvenlik:**
   - Vana durum değişkenleri `volatile` olsun.
   - Tek sulama en fazla `MAX_WATERING_MS = 60000` sürsün; aşılırsa dur ve seri porta uyarı yaz (sensör arızası / boş depo).
   - Sulama sırasında `/stop` veya `/water close` gelirse döngü hemen sonlansın.
   - Pompa hiçbir vana açık değilken çalışmasın.

---

## Teslim biçimi
- Her dosyayı tam yolu başlıkta olacak şekilde, **eksiksiz** ver ("...", "buraya kod gelecek" gibi boşluk bırakma).
- Önce klasör ağacını, sonra dosyaları sırayla yaz: backend → Flutter (`pubspec.yaml` ve `AndroidManifest.xml` dahil) → ESP32.
- En sonda kısa bir **Kurulum ve çalıştırma** bölümü yaz: conda ortamında backend'i başlatma, `flutter pub get`, emülatörde ve gerçek telefonda çalıştırma (`--dart-define`), ESP32'ye yükleme ve kalibrasyon.
- Kod `flutter analyze` sonrasında hata ve uyarı vermemeli.
