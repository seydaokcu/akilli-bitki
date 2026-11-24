/*
 * Akıllı Bitki Sulama Sistemi - ESP32 Firmware
 *
 * Donanım:
 * - ESP32 Dev Board
 * - 2x Kapasitif Toprak Nem Sensörü
 * - 2x Selenoid Vana
 * - Röle Modülü
 * - Su Pompası
 *
 * Kurulum: Arduino IDE, kart olarak "ESP32 Dev Module" (esp32 by Espressif)
 * Kütüphaneler: WiFiManager (tzapu), ArduinoJson
 *
 * İlk açılışta Wi-Fi bilgisi yoksa "AkilliBitki-XXXX" adında bir ağ açılır.
 * Telefonla bu ağa bağlanıp ev Wi-Fi'ını seçin. Wi-Fi ayarlarını silmek için
 * kartı BOOT düğmesine basılı tutarak açın (3 sn).
 *
 * Cihaz Firebase Realtime Database'e anonim olarak bağlanır:
 * - devices/{kimlik}/latest   : 15 sn'de bir son ölçüm
 * - devices/{kimlik}/history  : 10 dk'da bir geçmiş kaydı
 * - devices/{kimlik}/commands : uygulamadan gelen komutlar (sula, durdur, eşik)
 * Cihaz kimliği ve eşleştirme kodu Serial Monitor'de (115200) yazar.
 */

#include <WiFi.h>
#include <WebServer.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <Preferences.h>
#include <WiFiManager.h>
#include <ArduinoJson.h>
#include <time.h>
#include "config.h"

// Pin tanımları (indeks = sensör/vana numarası, 0 kullanılmıyor)
const int SENSOR_PIN[3] = {0, 34, 35};  // ADC1 pinleri; ADC2 Wi-Fi açıkken çalışmaz
const int VANA_PIN[3]   = {0, 26, 27};  // Röle 1 ve 2
const int POMPA_PIN     = 25;           // Röle 3
const int BOOT_PIN      = 0;

// Çoğu röle modülü LOW ile çeker. Modülünüz HIGH ile çekiyorsa false yapın;
// yanlış ayarda pompa açılışta çalışmaya başlar.
const bool ROLE_LOW_TETIK = true;

// Tek seferde en uzun sulama süresi. Sensör arızalanırsa veya depo
// boşalırsa nem hedefe hiç ulaşmaz; bu süre pompanın sonsuza kadar
// çalışmasını engeller. Uygulamadan elle açılan vana da bu sürede kapanır.
const unsigned long MAX_WATERING_MS = 60000;

const unsigned long OLCUM_ARALIK  = 15000;   // latest
const unsigned long GECMIS_ARALIK = 600000;  // history
const unsigned long KOMUT_ARALIK  = 3000;    // commands
const double KOMUT_GECERLILIK_MS  = 120000;  // daha eski komutlar uygulanmaz

// Vana durumu (web sunucusu, bulut ve sulama görevi birlikte kullanır)
volatile bool vanaAcik[3] = {false, false, false};
volatile bool manuelAcik[3] = {false, false, false};
unsigned long manuelBaslangic[3] = {0, 0, 0};
// Uygulamadaki pompa düğmesi: pompa vanalardan bağımsız, en fazla MAX_WATERING_MS açık.
volatile bool pompaElle = false;
unsigned long pompaBaslangic = 0;
float esik[3] = {0, 40.0, 40.0};

Preferences prefs;
WebServer server(80);
WiFiClientSecure dbTls, authTls;
HTTPClient dbHttp;

String cihazId;        // MAC adresi, iki nokta olmadan
String eslesmeKodu;    // ilk açılışta üretilen gizli kod
String cihazUid, yenilemeToken, idToken;
unsigned long tokenBitis = 0, sonOlcum = 0, sonGecmis = 0, sonKomut = 0, sonWifiDeneme = 0, sonGiris = 0;
bool kayitli = false, kayitReddedildi = false;

void autoWaterTask(void* parameter);
void pompaGuncelle();

// ─────────────── Röle ve vanalar ───────────────

void role(int pin, bool acik) {
  digitalWrite(pin, (acik != ROLE_LOW_TETIK) ? HIGH : LOW);
}

void vanaAyarla(int sensor, bool acik) {
  if (sensor < 1 || sensor > 2) return;
  vanaAcik[sensor] = acik;
  if (!acik) manuelAcik[sensor] = false;
  role(VANA_PIN[sensor], acik);
  pompaGuncelle();
}

// Pompa: herhangi bir vana açıksa ya da uygulamadan elle açıldıysa çalışır
void pompaGuncelle() {
  role(POMPA_PIN, vanaAcik[1] || vanaAcik[2] || pompaElle);
}

void pompaAyarla(bool acik) {
  pompaElle = acik;
  if (acik) pompaBaslangic = millis();
  pompaGuncelle();
  Serial.println(acik ? ">>> POMPA ACILDI" : ">>> POMPA KAPANDI");
}

// Elle açılan vana MAX_WATERING_MS sonunda kendiliğinden kapanır.
void manuelSula(int sensor) {
  if (sensor < 1 || sensor > 2) return;
  vanaAyarla(sensor, true);
  manuelAcik[sensor] = true;
  manuelBaslangic[sensor] = millis();
}

void esikAyarla(int sensor, float deger) {
  if (sensor < 1 || sensor > 2) return;
  esik[sensor] = constrain(deger, 5.0, 95.0);
  prefs.putFloat(sensor == 1 ? "e1" : "e2", esik[sensor]);
}

// Nem oku (0-100%)
float readMoisture(int sensor) {
  // Kalibrasyon: kuru=4095, ıslak=1500 (sensöre göre ayarlayın)
  int raw = analogRead(SENSOR_PIN[sensor]);
  float moisture = map(raw, 4095, 1500, 0, 100);
  return constrain(moisture, 0.0, 100.0);
}

// ─────────────── Kimlik ───────────────

String kodUret() {
  // 0/O ve 1/I gibi karışan karakterler yok; 32 karakter, esp_random ile eşit dağılır.
  const char* harfler = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  String kod;
  for (int i = 0; i < 8; i++) kod += harfler[esp_random() % 32];
  return kod;
}

void bilgiYaz() {
  Serial.println();
  Serial.println("========================================");
  Serial.println(" Akilli Bitki - cihaz bilgileri");
  Serial.println(" Cihaz kimligi : " + cihazId);
  Serial.println(" Eslesme kodu  : " + eslesmeKodu);
  Serial.println(" Bu iki bilgiyi uygulamada 'Cihaz ekle' ekranina girin.");
  Serial.println("========================================");
}

// ─────────────── Firebase: giriş ───────────────

int authIstek(const String& url, const String& govde, const char* tip, DynamicJsonDocument& doc) {
  HTTPClient http;
  http.begin(authTls, url);
  http.addHeader("Content-Type", tip);
  int kod = http.POST(govde);
  String cevap = http.getString();
  http.end();
  if (kod == 200) {
    if (deserializeJson(doc, cevap)) return -2;
  } else {
    Serial.printf("Firebase giris hatasi (%d): %s\n", kod, cevap.c_str());
  }
  return kod;
}

// Kayıtlı yenileme anahtarı varsa onunla, yoksa yeni anonim hesapla giriş yapar.
// Cihazın bulut kimliği (uid) yenileme anahtarı saklandığı sürece değişmez.
bool girisYap() {
  DynamicJsonDocument doc(6144);
  if (yenilemeToken.length()) {
    int kod = authIstek("https://securetoken.googleapis.com/v1/token?key=" FIREBASE_API_KEY,
                        "grant_type=refresh_token&refresh_token=" + yenilemeToken,
                        "application/x-www-form-urlencoded", doc);
    if (kod == 200) {
      idToken = doc["id_token"].as<String>();
      yenilemeToken = doc["refresh_token"].as<String>();
      cihazUid = doc["user_id"].as<String>();
      tokenBitis = millis() + (doc["expires_in"].as<String>().toInt() - 300) * 1000UL;
      prefs.putString("rt", yenilemeToken);
      return true;
    }
    if (kod != 400) return false;  // ağ sorunu; sonra yeniden denenir
    // Anahtar geçersiz (hesap silinmiş vb.): yeni hesap açılır, kayıt yenilenmeli.
    Serial.println("Bulut kimligi gecersiz, yeni kimlik aliniyor.");
    yenilemeToken = "";
    kayitli = false;
    prefs.putBool("kayit", false);
  }
  int kod = authIstek("https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=" FIREBASE_API_KEY,
                      "{\"returnSecureToken\":true}", "application/json", doc);
  if (kod != 200) return false;
  idToken = doc["idToken"].as<String>();
  yenilemeToken = doc["refreshToken"].as<String>();
  cihazUid = doc["localId"].as<String>();
  tokenBitis = millis() + (doc["expiresIn"].as<String>().toInt() - 300) * 1000UL;
  prefs.putString("rt", yenilemeToken);
  return true;
}

// ─────────────── Firebase: veritabanı ───────────────

int dbIstek(const char* yontem, const String& yol, const String& govde, String* cevap = nullptr) {
  if (idToken.isEmpty()) return -1;
  dbHttp.begin(dbTls, String(FIREBASE_DB_URL) + "/" + yol + ".json?auth=" + idToken);
  dbHttp.addHeader("Content-Type", "application/json");
  int kod = dbHttp.sendRequest(yontem, govde);
  String c = dbHttp.getString();  // bağlantı yeniden kullanılsın diye cevap hep okunur
  dbHttp.end();
  if (cevap) *cevap = c;
  return kod;
}

// Cihaz kimliğini ve gizli kodu buluta bir kez yazar. Kod sonradan kimse
// tarafından okunamaz; uygulama sahiplenirken kurallar yalnız karşılaştırır.
void kaydol() {
  if (kayitli || kayitReddedildi) return;
  String govde = "{\"deviceUid\":\"" + cihazUid + "\",\"secret\":\"" + eslesmeKodu + "\"}";
  int kod = dbIstek("PUT", "deviceKeys/" + cihazId, govde);
  if (kod == 200) {
    kayitli = true;
    prefs.putBool("kayit", true);
    Serial.println("Cihaz buluta kaydedildi.");
    bilgiYaz();
  } else if (kod == 401 || kod == 403) {
    kayitReddedildi = true;
    Serial.println("Kayit reddedildi: bu kimlikle daha once kayit yapilmis.");
    Serial.println("Uygulamadan cihazi kaldirin, sonra karti yeniden baslatin.");
  }
}

void olcumYaz() {
  DynamicJsonDocument d(512);
  for (int s = 1; s <= 2; s++) {
    JsonObject o = d.createNestedObject("s" + String(s));
    o["nem"] = round(readMoisture(s));
    o["vana"] = (bool)vanaAcik[s];
    o["esik"] = esik[s];
  }
  d["pompa"] = (bool)(pompaElle || vanaAcik[1] || vanaAcik[2]);
  d["kalanSn"] = pompaElle ? (long)((MAX_WATERING_MS - (millis() - pompaBaslangic)) / 1000) : 0;
  d["rssi"] = WiFi.RSSI();
  d["uptime"] = millis() / 1000;
  d["ts"][".sv"] = "timestamp";
  String govde;
  serializeJson(d, govde);
  dbIstek("PUT", "devices/" + cihazId + "/latest", govde);
}

void gecmisYaz() {
  DynamicJsonDocument d(256);
  d["m1"] = round(readMoisture(1));
  d["m2"] = round(readMoisture(2));
  d["ts"][".sv"] = "timestamp";
  String govde;
  serializeJson(d, govde);
  dbIstek("POST", "devices/" + cihazId + "/history", govde);
}

// Komut biçimi: commands/{anahtar} = {type: "water"|"pump"|"threshold"|"stop", sensor, action, value, at}
void komutlariIsle() {
  String cevap;
  if (dbIstek("GET", "devices/" + cihazId + "/commands", "", &cevap) != 200 || cevap == "null") return;
  DynamicJsonDocument d(2048);
  if (deserializeJson(d, cevap)) return;

  time_t simdi = time(nullptr);
  bool saatVar = simdi > 1700000000;
  for (JsonPair p : d.as<JsonObject>()) {
    JsonObject k = p.value().as<JsonObject>();
    String tip = k["type"] | "";
    int sensor = k["sensor"] | 0;
    double at = k["at"] | 0.0;
    if (saatVar && at > 0 && (double)simdi * 1000.0 - at > KOMUT_GECERLILIK_MS) {
      Serial.println("Eski komut atlandi: " + tip);
    } else if (tip == "water") {
      String islem = k["action"] | "";
      if (islem == "open") manuelSula(sensor);
      else vanaAyarla(sensor, false);
      Serial.printf("Komut: vana %d %s\n", sensor, islem.c_str());
    } else if (tip == "pump") {
      pompaAyarla(String(k["action"] | "") == "on");
    } else if (tip == "threshold") {
      esikAyarla(sensor, k["value"] | esik[sensor]);
      Serial.printf("Komut: esik %d = %.0f\n", sensor, esik[sensor]);
    } else if (tip == "stop") {
      pompaElle = false;
      vanaAyarla(1, false);
      vanaAyarla(2, false);
      Serial.println("Komut: tum sulama durduruldu");
    }
    dbIstek("DELETE", "devices/" + cihazId + "/commands/" + String(p.key().c_str()), "");
  }
  olcumYaz();  // uygulama değişikliği hemen görsün
}

// ─────────────── Yerel ağ API'si (aynı Wi-Fi'dan erişim) ───────────────

// GET /sensors
void handleSensors() {
  DynamicJsonDocument doc(512);
  for (int s = 1; s <= 2; s++) {
    JsonObject o = doc.createNestedObject("sensor" + String(s));
    o["moisture"] = readMoisture(s);
    o["valve"] = vanaAcik[s] ? "open" : "closed";
    o["threshold"] = esik[s];
  }
  String response;
  serializeJson(doc, response);
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "application/json", response);
}

// POST /water  {"sensor": 1, "action": "open"}
void handleWater() {
  if (!server.hasArg("plain")) {
    server.send(400, "application/json", "{\"error\":\"No body\"}");
    return;
  }
  DynamicJsonDocument doc(256);
  deserializeJson(doc, server.arg("plain"));
  int sensorId = doc["sensor"];
  String action = doc["action"];
  if (action == "open") manuelSula(sensorId);
  else vanaAyarla(sensorId, false);
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "application/json", "{\"status\":\"ok\"}");
}

// POST /threshold  {"sensor": 1, "threshold": 45.0}
void handleThreshold() {
  if (!server.hasArg("plain")) {
    server.send(400, "application/json", "{\"error\":\"No body\"}");
    return;
  }
  DynamicJsonDocument doc(256);
  deserializeJson(doc, server.arg("plain"));
  esikAyarla(doc["sensor"], doc["threshold"]);
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "application/json", "{\"status\":\"ok\"}");
}

// POST /stop
void handleStop() {
  vanaAyarla(1, false);
  vanaAyarla(2, false);
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "application/json", "{\"status\":\"stopped\"}");
}

// ─────────────── Kurulum ───────────────

void setup() {
  Serial.begin(115200);

  // Röleler açılışta kapalı başlar
  for (int s = 1; s <= 2; s++) {
    role(VANA_PIN[s], false);
    pinMode(VANA_PIN[s], OUTPUT);
    role(VANA_PIN[s], false);
  }
  role(POMPA_PIN, false);
  pinMode(POMPA_PIN, OUTPUT);
  role(POMPA_PIN, false);
  pinMode(BOOT_PIN, INPUT_PULLUP);

  prefs.begin("bitki", false);
  esik[1] = prefs.getFloat("e1", 40.0);
  esik[2] = prefs.getFloat("e2", 40.0);
  yenilemeToken = prefs.getString("rt", "");
  kayitli = prefs.getBool("kayit", false);

  WiFi.mode(WIFI_STA);
  cihazId = WiFi.macAddress();
  cihazId.replace(":", "");
  // Kod, Wi-Fi radyosu açıldıktan sonra üretilir: esp_random ancak o zaman gerçekten rastgeledir.
  eslesmeKodu = prefs.getString("kod", "");
  if (eslesmeKodu.isEmpty()) {
    eslesmeKodu = kodUret();
    prefs.putString("kod", eslesmeKodu);
  }
  bilgiYaz();

  // Otomatik sulama Wi-Fi'dan bağımsız çalışır; internet yokken de bitkiler sulanır.
  xTaskCreate(autoWaterTask, "AutoWater", 4096, NULL, 1, NULL);

  WiFiManager wm;
  if (digitalRead(BOOT_PIN) == LOW) {
    delay(3000);
    if (digitalRead(BOOT_PIN) == LOW) {
      wm.resetSettings();
      Serial.println("Wi-Fi ayarlari silindi.");
    }
  }
  wm.setConfigPortalTimeout(180);
  wm.setConnectTimeout(20);
  String ap = "AkilliBitki-" + cihazId.substring(8);
  Serial.println("Wi-Fi baglaniyor (kurulum agi: " + ap + ")");
  if (wm.autoConnect(ap.c_str())) {
    Serial.println("Baglandi: " + WiFi.localIP().toString());
  } else {
    Serial.println("Wi-Fi yok, cevrimdisi devam ediliyor. Otomatik sulama calisiyor.");
  }
  WiFi.setAutoReconnect(true);

  // Sertifika doğrulaması kapalı (bitirme projesi için). Ürünleşirken
  // Google kök sertifikaları eklenmeli.
  dbTls.setInsecure();
  authTls.setInsecure();
  dbHttp.setReuse(true);
  configTime(0, 0, "pool.ntp.org", "time.google.com");

  // API endpoint'leri
  server.on("/sensors", HTTP_GET, handleSensors);
  server.on("/water", HTTP_POST, handleWater);
  server.on("/threshold", HTTP_POST, handleThreshold);
  server.on("/stop", HTTP_POST, handleStop);
  server.begin();
}

void loop() {
  server.handleClient();
  unsigned long simdi = millis();

  // Elle açılan vanalar en fazla MAX_WATERING_MS açık kalır
  for (int s = 1; s <= 2; s++) {
    if (manuelAcik[s] && simdi - manuelBaslangic[s] > MAX_WATERING_MS) {
      vanaAyarla(s, false);
      Serial.printf("Bitki %d: elle sulama suresi doldu, vana kapandi.\n", s);
    }
  }
  // Uygulamadan açılan pompa da; internet kopsa bile kapanır.
  if (pompaElle && simdi - pompaBaslangic > MAX_WATERING_MS) {
    pompaAyarla(false);
    sonOlcum = 0;  // bağlantı varsa durum hemen yazılsın
  }

  if (WiFi.status() != WL_CONNECTED) {
    if (simdi - sonWifiDeneme > 30000) {
      sonWifiDeneme = simdi;
      WiFi.reconnect();
    }
    return;
  }

  if (idToken.isEmpty() || (long)(simdi - tokenBitis) > 0) {
    if (simdi - sonGiris < 30000 && sonGiris != 0) return;
    sonGiris = simdi;
    if (!girisYap()) return;
  }
  kaydol();

  if (simdi - sonKomut >= KOMUT_ARALIK) {
    sonKomut = simdi;
    komutlariIsle();
  }
  // Sulama sürerken uygulama nemin yükselişini görsün diye daha sık yazılır.
  unsigned long olcumAralik = (vanaAcik[1] || vanaAcik[2] || pompaElle) ? 3000 : OLCUM_ARALIK;
  if (simdi - sonOlcum >= olcumAralik || sonOlcum == 0) {
    sonOlcum = simdi;
    olcumYaz();
  }
  if (simdi - sonGecmis >= GECMIS_ARALIK || sonGecmis == 0) {
    sonGecmis = simdi;
    gecmisYaz();
  }
}

// ─────────────── Otomatik sulama (FreeRTOS) ───────────────

void waterUntilTarget(int sensor, float target) {
  vanaAyarla(sensor, true);
  Serial.printf("Bitki %d sulanıyor... Hedef: %.1f%%\n", sensor, target);

  unsigned long started = millis();
  while (readMoisture(sensor) < target) {
    // Uygulamadan durdurulduysa dur
    if (!vanaAcik[sensor]) break;
    if (millis() - started > MAX_WATERING_MS) {
      Serial.printf("Bitki %d: süre aşıldı, sulama durduruldu. Sensörü ve su deposunu kontrol edin.\n", sensor);
      break;
    }
    vTaskDelay(pdMS_TO_TICKS(500));
  }

  vanaAyarla(sensor, false);
  Serial.printf("Bitki %d sulandı! Nem: %.1f%%\n", sensor, readMoisture(sensor));
}

void autoWaterTask(void* parameter) {
  while (true) {
    float m1 = readMoisture(1);
    float m2 = readMoisture(2);

    bool p1 = m1 < esik[1] && !vanaAcik[1];
    bool p2 = m2 < esik[2] && !vanaAcik[2];

    if (p1 && p2) {
      // İkisi de sulanacak - düşük nem öncelikli
      if (m1 <= m2) {
        waterUntilTarget(1, esik[1] + 20);
        waterUntilTarget(2, esik[2] + 20);
      } else {
        waterUntilTarget(2, esik[2] + 20);
        waterUntilTarget(1, esik[1] + 20);
      }
    } else if (p1) {
      waterUntilTarget(1, esik[1] + 20);
    } else if (p2) {
      waterUntilTarget(2, esik[2] + 20);
    }

    vTaskDelay(pdMS_TO_TICKS(30000)); // 30 saniyede bir kontrol
  }
}
