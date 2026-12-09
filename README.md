# Akıllı Bitki

Yapay zekâ ve IoT tabanlı akıllı bitki bakım ve sulama sistemi (bitirme projesi).

Proje üç parçadan oluşur:

| Parça | Klasör | Ne yapar |
|---|---|---|
| Mobil uygulama | `flutter_app/` | Flutter (Android öncelikli). Bitkilerim, hastalık analizi, bitki tanıma, Çiko sohbet asistanı, akıllı sulama ve ana ekran widget'ı. Giriş ve veriler Firebase'de. |
| Yapay zekâ sunucusu | `ai_backend/` | FastAPI + PyTorch. Fotoğraftan bitki türü (48 tür, kaktüs dahil) ve hastalık (16 sınıf) tahmini. |
| Sulama cihazı | `flutter_app/esp32_firmware/` | ESP32 + 2 toprak nem sensörü + 2 selenoid vana + pompa. Eşik altında otomatik sulama. |

Uygulamanın ayrıntılı mantığı (kurallar, ekranlar, algoritmalar) için: [`Akilli_Bitki_Uygulama_Mantigi.txt`](Akilli_Bitki_Uygulama_Mantigi.txt)

```
BitirmeProjem/
├── ai_backend/                 FastAPI sunucusu
│   ├── main.py                 uç noktalar: /, /predict, /predict-disease, /chat
│   ├── predict.py              tür tanıma (YOLOv8s-cls, 48 tür)
│   ├── disease_predict.py      hastalık tespiti (YOLOv8s-cls, 16 sınıf)
│   ├── filiz_chat.py           Çiko sohbet asistanı (LangGraph + Gemini)
│   ├── requirements.txt
│   ├── .env.example            Gemini anahtarı şablonu (.env olarak kopyalanır)
│   └── model/                  model ağırlıkları (Git LFS ile repoda)
├── flutter_app/                mobil uygulama
│   ├── lib/
│   │   ├── app/                sayfalar ve akışlar (mantık)
│   │   ├── ui/leafy/           Tasarım5 (Leafy) ekranları ve kiti (leafy_kit.dart)
│   │   ├── ui/ak/              eski ekranlar (veri sınıfları ve bazı ortak parçalar hâlâ buradan)
│   │   ├── services/           API, Firebase, ESP32, bitki deposu
│   │   ├── models/ database/   veri modelleri, 48 türlük bitki bilgi kartları
│   │   └── main.dart           uygulama girişi
│   ├── android/app/src/main/   ana ekran widget'ı (PlantWidgetProvider.kt, layout/plant_widget.xml)
│   ├── esp32_firmware/akilli_bitki/akilli_bitki.ino
│   └── test/                   birim testleri ve ekranları PNG olarak çizen golden testleri
├── firebase.json, firestore.rules, firestore.indexes.json, .firebaserc
├── tasarim_tasarim5/           Tasarım5 (Leafy) maskot ve bileşen görselleri
├── tasarim_3d_gorseller/       Figma "Page 2" için üretilen 3D görseller
└── tasarim_logolar/            logo önerileri (uygulama ikonu: tarama_4_egrelti.png)
```

---

## 0. Projeyi indirme

Model dosyaları **Git LFS** ile saklanır; klonlamadan önce LFS'nin kurulu olması gerekir
(Git for Windows ile birlikte gelir; `git lfs version` ile kontrol edin).

```bash
git lfs install                 # bilgisayarda bir kez
git clone https://github.com/erdem2003/Bitki.git BitirmeProjem
cd BitirmeProjem
git lfs pull                    # modeller inmediyse (dosyalar 1 KB civarındaysa) indirir
```

Repo gizlidir; erişim için repo sahibinin sizi GitHub'da **collaborator** olarak eklemesi gerekir.

---

## 1. Gereksinimler

- **Python 3.12** (Anaconda ya da python.org). İlk kurulumda internet gerekir (PyTorch indirilir).
- **Flutter 3.x** (Dart SDK `>=3.3.0 <4.0.0`) ve **Android Studio** (Android SDK + `adb`).
- Android telefon (USB hata ayıklama açık) ya da Android emülatörü.
- ESP32 kullanılacaksa: **Arduino IDE** + ESP32 kart paketi + `ArduinoJson` kütüphanesi.

---

## 2. Model dosyaları (önemli)

Model ağırlıkları **Git LFS** ile repodadır; `git clone` (LFS kuruluyken) ile otomatik iner.
Sunucunun kullandığı dosyalar:

```
ai_backend/model/
├── tanima_best.pt      tür tanıma · YOLOv8s-cls, 48 tür (~10 MB)
└── hastalik_best.pt    hastalık tespiti · YOLOv8s-cls, 16 sınıf (~10 MB)
```

Sınıf adları modelin içinde saklıdır (`model.names`); ayrı bir liste dosyası gerekmez. Modeller
[ultralytics](https://docs.ultralytics.com) ile yüklenir (`requirements.txt` içinde).

Klasördeki `bitki_model_stage2.pth`, `hastalik_resnet50_stage3_best.pth`, `hastalik_model_stage6.pth` ve
`class_names.json` eski EfficientNet/ResNet modellerine aittir; sunucu artık bunları kullanmaz.

Dosya adları `predict.py` ve `disease_predict.py` içinde sabittir. Biri eksikse sunucu açılır ama ilgili istekte
`... bulunamadı` hatası döner. Dosyalar yalnızca ~130 baytlık metin ise LFS inmemiştir: `git lfs pull`.

---

## 3. Yapay zekâ sunucusunu çalıştırma

Sanal ortam bilgisayara özel olduğu için repoya eklenmez; her bilgisayarda bir kez oluşturun.

```bash
cd ai_backend

# Sanal ortam (bir kez)
python -m venv venv
venv\Scripts\activate            # Windows
# source venv/bin/activate       # macOS / Linux

pip install -r requirements.txt   # bir kez

# Çiko asistanı için Gemini anahtarı (bir kez): .env.example → .env, anahtarı yazın
copy .env.example .env            # Windows  (macOS / Linux: cp .env.example .env)

# Sunucuyu başlat (uygulama varsayılan olarak 8765 portunu kullanır)
uvicorn main:app --host 0.0.0.0 --port 8765
```

Conda kullanıyorsanız `venv` yerine: `conda create -n akilli-bitki python=3.12` → `conda activate akilli-bitki` → `pip install -r requirements.txt`.

Çalıştığını kontrol edin:

```bash
curl http://127.0.0.1:8765/
# {"message":"Akıllı Bitki AI Backend Çalışıyor!"}
```

| Yöntem | Yol | Girdi | Çıktı |
|---|---|---|---|
| GET | `/` | – | sağlık kontrolü |
| POST | `/predict` | multipart, alan adı `file` (fotoğraf) | `class`, `confidence` (%), `top5` |
| POST | `/predict-disease` | multipart, alan adı `file` (fotoğraf) | `class`, `confidence` (%), `top5`, `heatmap` (artık hep `null`) |
| POST | `/chat` | JSON `message`, `history`, `context` | Çiko yanıtı (`reply`, `steps`, `actions`) |

Modeller ilk istekte yüklenir; ilk yanıt birkaç saniye sürebilir. CUDA'lı ekran kartı varsa otomatik kullanılır.
`/chat` için `.env` içinde geçerli bir `GOOGLE_API_KEY` gerekir (anahtar [Google AI Studio](https://aistudio.google.com/apikey)'dan
ücretsiz alınır); anahtar yoksa yalnız sohbet çalışmaz, diğer uçlar çalışır.

---

## 4. Mobil uygulamayı çalıştırma

```bash
cd flutter_app
flutter pub get
```

### Telefonu sunucuya bağlama

Uygulama sunucuya varsayılan olarak `http://127.0.0.1:8765` adresinden bağlanır. İki yol vardır:

**a) USB ile (önerilen, Wi-Fi gerekmez)** — telefon bilgisayara takılıyken:

```bash
adb reverse tcp:8765 tcp:8765
flutter run
```

`adb reverse`, telefondaki `127.0.0.1:8765` adresini bilgisayardaki sunucuya yönlendirir. Telefon her yeniden
takıldığında komutu tekrar çalıştırın. Test boyunca kabloyu çıkarmayın.

**b) Aynı Wi-Fi ağı üzerinden** — bilgisayarın yerel IP'si ile derleyin:

```bash
flutter run --dart-define=API_URL=http://192.168.1.25:8765
```

Adres uygulama içinden de değiştirilebilir: sunucuya ulaşılamadığında açılan hata ekranında
**"Sunucu ayarlarını kontrol et"** → adresi yazıp **Kaydet**. Seçilen adres telefonda saklanır.
(Windows güvenlik duvarının 8765 portuna izin verdiğinden emin olun.)

**Android emülatöründe** bilgisayar `10.0.2.2` adresindedir:
`flutter run --dart-define=API_URL=http://10.0.2.2:8765`

### Sürüm derleme

```bash
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk (tüm işlemciler)
```

Derlemeyi hızlandırmak için tek mimari seçilebilir: 64-bit telefonlar `--target-platform android-arm64`,
eski/32-bit telefonlar (ör. Galaxy A13) `--target-platform android-arm`. Yanlış mimari seçilirse uygulama
açılır açılmaz kapanır (`Could not find 'libflutter.so'`). Telefonun mimarisi:
`adb shell getprop ro.product.cpu.abilist`.

Hata ayıklama (debug) sürümü belirgin şekilde yavaştır; akıcılığı değerlendirmek için release ya da
`flutter run --profile` kullanın.

### Ana ekran widget'ı

Telefonda ana ekrana basılı tut → **Widget'lar** → **Akıllı Bitki** → widget'ı sürükleyin (4x2, boyutlandırılabilir).
Bitkinin nemi, Leafy'nin yüzü ve haftalık sulama şeridi uygulama her açıldığında güncellenir.

### Testler

```bash
flutter analyze
flutter test                     # birim testleri + ekranları çizen golden testleri
```

Golden testleri ekranları `test/*_out/` klasörlerine PNG olarak yazar.

---

## 5. Firebase

Proje kimliği: **`akilli-bitki`** (`.firebaserc`). Android ayar dosyası `flutter_app/android/app/google-services.json`
repoda bulunur; ek bir şey yapmadan e-posta/şifre ile giriş çalışır.

- **Kimlik doğrulama:** Firebase Authentication → *E-posta/Şifre* ve *Google* sağlayıcıları açık olmalı.
- **Veriler:** Cloud Firestore, yol `users/{uid}/plants`. Güvenlik kuralları `firestore.rules` dosyasındadır;
  değiştirirseniz yayınlamak için:
  ```bash
  npm install -g firebase-tools
  firebase login
  firebase deploy --only firestore:rules,firestore:indexes
  ```
- **Google ile giriş başka bilgisayarda:** Google girişi, uygulamayı imzalayan anahtarın SHA-1 parmak izinin
  Firebase'e kayıtlı olmasını ister. Projeyi yeni bir bilgisayarda derliyorsanız o bilgisayarın debug anahtarının
  SHA-1'ini ekleyin:
  ```bash
  cd flutter_app/android
  gradlew signingReport          # "Variant: debug" altındaki SHA1 satırını kopyalayın
  ```
  Firebase konsolu → Proje ayarları → Android uygulaması → **Parmak izi ekle** → yeni `google-services.json`
  dosyasını indirip `flutter_app/android/app/` içine koyun. (E-posta/şifre girişi bu adım olmadan da çalışır.)

---

## 6. ESP32 sulama cihazı

Kod: `flutter_app/esp32_firmware/akilli_bitki/akilli_bitki.ino`

**Bağlantılar**

| Parça | ESP32 pini |
|---|---|
| Nem sensörü 1 (analog) | GPIO 34 |
| Nem sensörü 2 (analog) | GPIO 35 |
| Vana 1 (röle) | GPIO 26 |
| Vana 2 (röle) | GPIO 27 |
| Pompa (röle) | GPIO 25 |

**Yükleme**

1. Dosyanın başındaki Wi-Fi bilgilerini doldurun:
   ```cpp
   const char* ssid = "WIFI_ADINIZ";
   const char* password = "WIFI_SIFRENIZ";
   ```
2. Arduino IDE → Kart: *ESP32 Dev Module* → Kütüphane yöneticisinden **ArduinoJson** kurun → Yükle.
3. Seri monitörde (115200) cihazın aldığı IP adresini görün.
4. Uygulamada **Sulama** sekmesi → *ESP32 IP adresi* alanına bu adresi yazıp **Yeniden bağlan**.
   Telefon ile ESP32 aynı Wi-Fi ağında olmalıdır.

**Kalibrasyon:** Nem okuması, dosyanın üstündeki kuru (`4095`) ve ıslak (`1500`) ham değerlerine göre 0–100'e
çevrilir. Sensörünüz farklıysa, sensör havadayken ve suyun içindeyken seri monitörde okunan ham değerleri bu
sabitlere yazın.

**Güvenlik:** Tek sulama en fazla 60 saniye sürer; hedef nem (eşik + 20) ya da süre dolunca vana ve pompa kapanır.

ESP32'ye ulaşılamazsa uygulama **Demo modu**na geçer ve örnek sensör verilerini açıkça "örnek veri" olarak gösterir.

---

## 7. Hızlı başlangıç (özet)

```bash
# 0) İndir (Git LFS kurulu olmalı)
git lfs install && git clone https://github.com/erdem2003/Bitki.git BitirmeProjem && cd BitirmeProjem
# 1) Sunucu (.env içine Gemini anahtarını yazın)
cd ai_backend && python -m venv venv && venv\Scripts\activate && pip install -r requirements.txt
copy .env.example .env
uvicorn main:app --host 0.0.0.0 --port 8765
# 2) Uygulama (yeni terminal, telefon USB ile bağlı)
cd flutter_app && flutter pub get
adb reverse tcp:8765 tcp:8765
flutter run
```

---

## 8. Tasarım

- **Uygulama arayüzü:** Figma dosyası "Akıllı Bitki — Mobil Ekranlar" → **Mobil ekranlar** sayfası
  (uygulama bu tasarıma göre yapıldı). Aynı dosyada alternatif "Kil Bahçe" tasarımı (**Page 2**) ve
  **Logo** sayfası bulunur. Figma dosyası sahibinin hesabındadır; görmek için paylaşım daveti gerekir.
- **Güncel arayüz (Tasarım5 · Leafy):** krem zemin, lacivert + limon yeşili, yaprak maskot Leafy.
  Figma "Bitkiler" dosyasındadır. Eski tasarımlar `tasarim2` ve `tasarim3` dallarındadır.
- **Yazı tipi:** Plus Jakarta Sans — `flutter_app/assets/fonts/`.
- **Renkler ve bileşenler:** `flutter_app/lib/ui/leafy/leafy_kit.dart`.
- **Uygulama ikonu:** `tasarim_logolar/tarama_4_egrelti.png` (Android, iOS ve web ikonları bundan üretildi).

---

## 9. Sık karşılaşılan sorunlar

| Belirti | Çözüm |
|---|---|
| Uygulamada "Yapay zekâ sunucusuna ulaşılamadı" | Sunucu açık mı (`curl http://127.0.0.1:8765/`)? USB'de `adb reverse tcp:8765 tcp:8765` çalıştırıldı mı? Wi-Fi'da adres doğru mu? |
| `... bulunamadı` (sunucu) | Model dosyaları `ai_backend/model/` içinde ve adları birebir aynı mı? Dosyalar ~130 bayt ise `git lfs pull`. |
| Çiko "yanıt veremedi" / `GOOGLE_API_KEY tanımlı değil` | `ai_backend/.env` var mı, içinde geçerli anahtar yazılı mı? Sunucuyu yeniden başlatın. Kota dolduysa (429) `.env`'de `GEMINI_MODEL=gemini-3.1-flash-lite` deneyin. |
| Uygulama açılır açılmaz kapanıyor | APK telefonun mimarisine uygun değil; `--target-platform` olmadan derleyin (bölüm 4). |
| Google ile giriş olmuyor | Bu bilgisayarın SHA-1 parmak izini Firebase'e ekleyin (bölüm 5). |
| Sulama sekmesi "Demo modu" | ESP32 kapalı ya da farklı ağda; IP adresini kontrol edip **Yeniden bağlan**. |
| Gradle derlemesi yarıda kesiliyor | Diskte yer açın (Gradle önbelleği `C:\Users\<kullanıcı>\.gradle` altında birkaç GB kullanır). |

## Bulut mimarisi (`cloud-run` dalı)

Bilgisayar, köprü sunucusu (`esp_server`) ve ngrok artık gerekmiyor:

| Parça | Nerede |
| --- | --- |
| Yapay zekâ sunucusu (`ai_backend`: tanıma, hastalık, Çiko sohbeti) | Google Cloud Run, `akilli-bitki-ai` servisi, `europe-west3` |
| ESP32 kartı ↔ uygulama | Firebase Realtime Database (`devices/{kimlik}/latest`, `commands`, `members`) |
| Hesaplar, bitkiler | Firebase Auth + Firestore (değişmedi) |

**Kart (`flutter_app/esp32_firmware/tamkod`)**: internete çıkan herhangi bir Wi-Fi yeter.
- Kart kayıtlı ağa bağlanamazsa `AkilliBitki-XXXX` adında açık bir ağ kurar. Telefonla bu ağa bağlanınca açılan sayfadan (açılmazsa `http://192.168.4.1`) Wi-Fi seçilir.
- BOOT düğmesi 5 sn basılı tutulursa kurulum sayfası yeniden açılır.
- Kart anonim Firebase hesabıyla giriş yapar, ölçümleri 5 sn'de bir yazar, komutları 3 sn'de bir alır. 2 dakikadan eski komutları uygulamaz.

**Uygulama**: Cihazım → kimlik + eşleşme kodu. Kod, kuralların karşılaştırdığı gizli koddur. Aynı kart birden fazla telefona eşleştirilebilir.

**Sunucuyu güncellemek**:
```
cd ai_backend
gcloud run deploy akilli-bitki-ai --source . --region europe-west3
```
Gemini anahtarı Secret Manager'da (`GOOGLE_API_KEY`); imaja girmez.
