# 🌿 Akıllı Bitki Bakım ve Sulama Sistemi

Yapay Zekâ ve IoT tabanlı Flutter uygulaması.

## Özellikler

- 🔬 **Hastalık Analizi** — Yaprak fotoğrafından AI ile hastalık tespiti
- 🔍 **Bitki Tanıma** — Fotoğraftan bitki türü, latince adı, bakım bilgileri
- 🌿 **Bitki Takibi** — Sulama/gübreleme kaydı, nem grafiği, hastalık geçmişi
- 📡 **IoT Sulama** — ESP32 + toprak nem sensörü ile otomatik sulama

## Kurulum

### Gereksinimler
- Flutter 3.x+
- Dart 3.x+
- Android Studio / Xcode

### Adımlar

```bash
cd akilli_bitki_app
flutter pub get
flutter run
```

### API Anahtarı Ayarlama

`lib/services/ai_service.dart` dosyasında:

```dart
static const String _apiKey = 'YOUR_ANTHROPIC_API_KEY';
```

[Anthropic Console](https://console.anthropic.com)'dan API anahtarı alın.

## IoT Entegrasyonu

### ESP32 Bağlantısı

Uygulamada **Sulama > Ayarlar** menüsünden ESP32 IP adresini girin.

### ESP32 API Endpoints

ESP32'nin aşağıdaki endpoint'leri sunması gerekir:

```
GET  /sensors           → {"sensor1": {"moisture": 42.5, "valve": "closed", "threshold": 40}, ...}
POST /water             → {"sensor": 1, "action": "open"}
POST /threshold         → {"sensor": 1, "threshold": 45.0}
```

### Devre Şeması

```
ESP32 ─── Nem Sensörü 1 ─── (Bitki 1)
      └── Nem Sensörü 2 ─── (Bitki 2)
      ─── Röle 1 → Selenoid Vana 1
      └── Röle 2 → Selenoid Vana 2
      ─── Su Pompası
```

## Proje Yapısı

```
lib/
├── main.dart
├── models/
│   └── plant_models.dart      # Veri modelleri
├── services/
│   ├── ai_service.dart        # Anthropic API entegrasyonu
│   ├── iot_service.dart       # ESP32 iletişimi
│   └── plant_provider.dart    # State management
├── screens/
│   ├── home_screen.dart       # Ana navigasyon
│   ├── my_plants_screen.dart  # Bitki listesi
│   ├── plant_detail_screen.dart # Bitki detayı
│   ├── add_plant_screen.dart  # Bitki ekleme
│   ├── disease_analysis_screen.dart # Hastalık analizi
│   ├── plant_recognition_screen.dart # Bitki tanıma
│   └── iot_screen.dart        # IoT kontrol paneli
└── utils/
    └── app_theme.dart         # Botanik tema
```

## Geliştirme Notları

- IoT bağlantısı yokken demo mod aktif (mock veriler)
- `shared_preferences` ile lokal veri saklama
- `fl_chart` ile nem grafiği
- `provider` ile state management
- Türkçe arayüz

## Lisans

MIT
