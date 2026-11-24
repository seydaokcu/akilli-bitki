/*
 * Akıllı Bitki - Pompa testi (arkadaşın kartı için)
 *
 * Yalnız pompayı uzaktan açıp kapatır. Sensör ve otomatik sulama yok; böylece
 * sensörü olmayan kartta pompa kendiliğinden çalışmaz.
 *
 * Bağlantı (arkadaşın orijinal programıyla aynı):
 *   Pompa rölesi  -> GPIO26
 *   Vana 1 rölesi -> GPIO27  (bu testte kapalı tutulur)
 *   Vana 2 rölesi -> GPIO14  (bu testte kapalı tutulur)
 *   Röleler HIGH sinyaliyle çeker.
 *
 * Kütüphaneler: WiFiManager (tzapu), ArduinoJson. Kart: "ESP32 Dev Module".
 *
 * Akış:
 *   Uygulama "pompayı aç" der -> Firebase'de devices/{kimlik}/commands altına
 *   {type: "pump", action: "on"} yazılır -> bu kart 2 sn'de bir oraya bakar ->
 *   komutu görünce GPIO26'yı HIGH yapar -> röle çeker -> pompa çalışır ->
 *   kart devices/{kimlik}/latest altına {pompa: true} yazar -> uygulama görür.
 *
 * Arkadaşın programına dönmek için ../arkadas_role_testi klasöründekini yükle.
 */

#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <Preferences.h>
#include <WiFiManager.h>
#include <ArduinoJson.h>
#include <time.h>
#include "config.h"

const int POMPA_ROLE = 26;
const int VANA1_ROLE = 27;
const int VANA2_ROLE = 14;
const int BOOT_PIN   = 0;

// Röleler HIGH sinyaliyle aktif oluyor (arkadaşın kodundaki gibi)
const int ROLE_ACIK = HIGH;
const int ROLE_KAPALI = LOW;

// Pompa açıkken hangi vananın da açılacağı: 0 = hiçbiri (yalnız pompa), 1 ya da 2.
// Bazı pompalar çıkışı tamamen kapalıyken uzun çalışmayı sevmez; o durumda 1 yapın.
const int POMPA_ILE_VANA = 0;

// Pompa en fazla bu kadar açık kalır, sonra kendiliğinden kapanır.
const unsigned long POMPA_MAX_MS = 60000;
const unsigned long OLCUM_ARALIK = 15000;
const unsigned long KOMUT_ARALIK = 2000;
const double KOMUT_GECERLILIK_MS = 120000;  // daha eski komutlar uygulanmaz

Preferences prefs;
WiFiClientSecure dbTls, authTls;
HTTPClient dbHttp;

String cihazId, eslesmeKodu, cihazUid, yenilemeToken, idToken;
bool pompaAcik = false, kayitli = false, kayitReddedildi = false;
unsigned long pompaBaslangic = 0, tokenBitis = 0, sonOlcum = 0, sonKomut = 0, sonGiris = 0, sonWifiDeneme = 0;

void durumYaz();

// ─────────────── Pompa ───────────────

void pompaAyarla(bool acik) {
  pompaAcik = acik;
  if (acik) pompaBaslangic = millis();
  digitalWrite(POMPA_ROLE, acik ? ROLE_ACIK : ROLE_KAPALI);
  digitalWrite(VANA1_ROLE, (acik && POMPA_ILE_VANA == 1) ? ROLE_ACIK : ROLE_KAPALI);
  digitalWrite(VANA2_ROLE, (acik && POMPA_ILE_VANA == 2) ? ROLE_ACIK : ROLE_KAPALI);
  Serial.println(acik ? ">>> POMPA ACILDI (GPIO26 = HIGH)" : ">>> POMPA KAPANDI (GPIO26 = LOW)");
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
  Serial.println(" Akilli Bitki - pompa testi");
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
    if (kod != 400) return false;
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
  String c = dbHttp.getString();
  dbHttp.end();
  if (cevap) *cevap = c;
  return kod;
}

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
  }
}

// devices/{kimlik}/latest = {pompa, kalanSn, rssi, uptime, ts}
void durumYaz() {
  DynamicJsonDocument d(256);
  d["pompa"] = pompaAcik;
  d["kalanSn"] = pompaAcik ? (long)((POMPA_MAX_MS - (millis() - pompaBaslangic)) / 1000) : 0;
  d["rssi"] = WiFi.RSSI();
  d["uptime"] = millis() / 1000;
  d["ts"][".sv"] = "timestamp";
  String govde;
  serializeJson(d, govde);
  dbIstek("PUT", "devices/" + cihazId + "/latest", govde);
}

// commands/{anahtar} = {type: "pump", action: "on" | "off", at}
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
    String islem = k["action"] | "";
    double at = k["at"] | 0.0;
    if (saatVar && at > 0 && (double)simdi * 1000.0 - at > KOMUT_GECERLILIK_MS) {
      Serial.println("Eski komut atlandi.");
    } else if (tip == "pump") {
      Serial.println("Komut geldi: pompa " + islem);
      pompaAyarla(islem == "on");
    }
    dbIstek("DELETE", "devices/" + cihazId + "/commands/" + String(p.key().c_str()), "");
  }
  durumYaz();  // uygulama sonucu hemen görsün
}

// ─────────────── Kurulum ───────────────

void setup() {
  Serial.begin(115200);

  pinMode(POMPA_ROLE, OUTPUT);
  pinMode(VANA1_ROLE, OUTPUT);
  pinMode(VANA2_ROLE, OUTPUT);
  // Başlangıçta hepsi kapalı
  digitalWrite(POMPA_ROLE, ROLE_KAPALI);
  digitalWrite(VANA1_ROLE, ROLE_KAPALI);
  digitalWrite(VANA2_ROLE, ROLE_KAPALI);
  pinMode(BOOT_PIN, INPUT_PULLUP);

  prefs.begin("bitki", false);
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
  if (wm.autoConnect(ap.c_str())) Serial.println("Baglandi: " + WiFi.localIP().toString());
  else Serial.println("Wi-Fi yok; baglanti gelince yeniden denenecek.");
  WiFi.setAutoReconnect(true);

  // Sertifika doğrulaması kapalı (test için). Ürünleşirken Google kök sertifikaları eklenmeli.
  dbTls.setInsecure();
  authTls.setInsecure();
  dbHttp.setReuse(true);
  configTime(0, 0, "pool.ntp.org", "time.google.com");
}

void loop() {
  unsigned long simdi = millis();

  // Güvenlik: pompa en fazla POMPA_MAX_MS açık kalır; internet kopsa bile kapanır.
  if (pompaAcik && simdi - pompaBaslangic > POMPA_MAX_MS) {
    Serial.println("Pompa suresi doldu.");
    pompaAyarla(false);
    durumYaz();
  }

  if (WiFi.status() != WL_CONNECTED) {
    if (simdi - sonWifiDeneme > 30000) {
      sonWifiDeneme = simdi;
      WiFi.reconnect();
    }
    return;
  }

  if (idToken.isEmpty() || (long)(simdi - tokenBitis) > 0) {
    if (sonGiris != 0 && simdi - sonGiris < 30000) return;
    sonGiris = simdi;
    if (!girisYap()) return;
  }
  kaydol();

  if (simdi - sonKomut >= KOMUT_ARALIK) {
    sonKomut = simdi;
    komutlariIsle();
  }
  unsigned long aralik = pompaAcik ? 3000 : OLCUM_ARALIK;
  if (simdi - sonOlcum >= aralik || sonOlcum == 0) {
    sonOlcum = simdi;
    durumYaz();
  }
}
