
#include <WiFi.h>
#include <WebServer.h>
#include <DNSServer.h>
// Firebase Realtime Database'e HTTPS ile baglanmak icin (ESP32 cekirdegiyle gelir)
#include <WiFiClientSecure.h>
#include <HTTPClient.h>
#include <time.h>
#include <esp_mac.h>
// Eslesme kodunu kalici hafizada (NVS) saklamak icin (ESP32 cekirdegiyle gelir)
#include <Preferences.h>

// =====================================
// 1. WIFI BILGILERI
// =====================================

// Varsayilan ag. Kart bu aga baglanamazsa 10 sn'de bir yeniden dener (etkin nokta
// sonradan acilsa da birkac saniyede bulur); bu sirada sensorler ve otomatik sulama
// calismaya devam eder. Baska bir aga gecmek icin BOOT dugmesi 5 sn basili tutulur:
// kart "AkilliBitki-XXXX" agini acar, telefonla o aga baglanip acilan sayfadan
// Wi-Fi secilir ve kalici hafizaya yazilir.
const char* VARSAYILAN_SSID = "";
const char* VARSAYILAN_SIFRE = "";
// Yedek aglar: ana ag (kayitli ya da varsayilan) bulunamazsa sirayla denenir.
// Telefonun kisisel erisim noktasi 2.4 GHz yayin yapmalidir
// (iPhone: Kisisel Erisim Noktasi > Uyumlulugu En Ust Duzeye Cikar).
const char* YEDEK_AGLAR[][2] = {
  {"", ""},  // yedek ag adi, sifresi
};
const int YEDEK_AG_SAYISI = sizeof(YEDEK_AGLAR) / sizeof(YEDEK_AGLAR[0]);
int denenenAg = 0;  // 0: ana ag, 1..: YEDEK_AGLAR

String wifiAdi = "";
String wifiSifresi = "";

// Siradaki agi dener (0 ana ag, sonra yedekler, sonra basa doner)
void agiDene(int sira) {
  denenenAg = sira % (YEDEK_AG_SAYISI + 1);
  const char* ad = denenenAg == 0 ? wifiAdi.c_str() : YEDEK_AGLAR[denenenAg - 1][0];
  const char* sifre = denenenAg == 0 ? wifiSifresi.c_str() : YEDEK_AGLAR[denenenAg - 1][1];
  if (ad[0] == 0) return;  // bos yedek ag atlanir
  Serial.print("Wi-Fi deneniyor: ");
  Serial.println(ad);
  WiFi.begin(ad, sifre);
}

// Wi-Fi kurulum sayfasi en fazla bu kadar acik kalir, sonra kart yeniden dener
const unsigned long PORTAL_SURESI_MS = 180000;

// Baglanti yokken yeniden deneme araligi
const unsigned long WIFI_DENEME_ARALIGI_MS = 10000;

WebServer server(80);

// =====================================
// 1b. FIREBASE (BULUT)
// =====================================

// Kart olcumleri dogrudan Firebase Realtime Database'e yazar, komutlari oradan alir.
// Bilgisayar, kopru sunucusu ya da ngrok gerekmez: internete cikan bir Wi-Fi yeter.
// API anahtari gizli degildir (uygulamadaki google-services.json ile ayni);
// kim neyi okuyup yazabilir, veritabani kurallari belirler.
#define FIREBASE_API_KEY "AIzaSyBCDKYiu-ZJt-JSoOdhSGxHbpqQjXIAY4o"
#define FIREBASE_DB_URL "https://akilli-bitki-default-rtdb.europe-west1.firebasedatabase.app"

const unsigned long VERI_ARALIGI_MS = 5000;        // olcumler 5 sn'de bir yazilir
const unsigned long KOMUT_ARALIGI_MS = 3000;       // komutlara 3 sn'de bir bakilir
const unsigned long KOMUT_ZAMAN_ASIMI_MS = 120000; // 2 dk'dan eski komut uygulanmaz

// Ag islemleri ayri gorevde; loop() ile paylasilan veriler
struct BulutKomutu {
  char id[40];
  char govde[220];
};

QueueHandle_t komutKuyrugu = nullptr;
portMUX_TYPE bulutKilit = portMUX_INITIALIZER_UNLOCKED;
char bulutVerisi[900] = "";
volatile bool hemenGonder = false;
volatile bool bulutBagli = false;

// Son islenen komutun cevabi; uygulama komut sonucunu buradan okur
String sonCevapJson = "";

WiFiClientSecure dbTls;
WiFiClientSecure authTls;
HTTPClient dbHttp;
String bulutUid = "";
String yenilemeToken = "";
String idToken = "";
unsigned long tokenBitis = 0;
bool bulutaKayitli = false;

// Kart uzerindeki gomulu LED (cogu ESP32 DevKit'te GPIO 2)
#ifndef LED_BUILTIN
#define LED_BUILTIN 2
#endif
#define GOMULU_LED LED_BUILTIN

// =====================================
// 2. SENSOR PINLERI
// =====================================

// Ultrasonik sensor
#define TRIG_PIN 13
#define ECHO_PIN 18

// Toprak nem sensorleri
#define NEM_SENSOR_1 34
#define NEM_SENSOR_2 35

// =====================================
// 2b. ROLE PINLERI (VANA VE POMPA)
// =====================================

// Proje kilavuzu Tablo 3'e gore:
// Role 1 -> Bitki 1 selenoid vanasi, Role 2 -> Bitki 2 selenoid vanasi,
// Role 3 -> Su pompasi
#define VANA1_ROLE 26
#define VANA2_ROLE 27
#define POMPA_ROLE 25

// Role modulu tetikleme seviyesi.
// Role HIGH ile cekiyorsa boyle kalir; LOW ile cekiyorsa (cogu optokuplorlu
// modul) iki satiri yer degistir: ROLE_ACIK = LOW, ROLE_KAPALI = HIGH.
const int ROLE_ACIK = HIGH;
const int ROLE_KAPALI = LOW;

// =====================================
// 3. DEPO KALIBRASYONU
// =====================================

const float EMPTY_DISTANCE_CM = 14.95;
const float FULL_DISTANCE_CM = 2.00;

// =====================================
// 4. NEM SENSORU KALIBRASYONU
// =====================================

// KURU: sensorler havadayken olculen ham deger (2026-12-28: 2478 / 2480).
// ISLAK: suda olculmedi, bu kurulum icin tahmini deger; suda olcunce guncelle.

const int NEM1_KURU = 2480;
const int NEM1_ISLAK = 1100;

const int NEM2_KURU = 2480;
const int NEM2_ISLAK = 1100;

// =====================================
// 4b. SULAMA AYARLARI
// =====================================

// Varsayilan sulama esigi (%). Her bitkinin esigi uygulamadan ayri ayri
// %5-%95 arasinda degistirilebilir, kalici hafizada saklanir.
const int VARSAYILAN_ESIK = 40;
const int ESIK_MIN = 5;
const int ESIK_MAX = 95;

// Hedef nem = esik + 20 puan (en fazla %100)
const int HEDEF_FARKI = 20;

// Sulama sirasinda nem olcum araligi
const unsigned long SULAMA_OLCUM_ARALIGI_MS = 500;

// Guvenlik: tek bir sulama en fazla 60 sn surer
const unsigned long MAKS_SULAMA_SURESI_MS = 60000;

// Depo doluluk yuzdesi bunun altindaysa pompa calistirilmaz (kuru calismayi onler).
// Ultrasonik olcum yoksa (sensor hatasi) bu kontrol uygulanmaz.
const float DEPO_BOS_ESIK_YUZDE = 5.0;
// Sulama sirasinda depo bu kadar art arda bos olculurse sulama kesilir
const int DEPO_BOS_ART_ARDA = 3;

// Sure asimi veya kullanici durdurmasindan sonra o bitki icin otomatik
// sulama bu sure boyunca tekrar baslamaz (sensor arizasi / bos depo
// durumunda pompanin surekli acilip kapanmasini onler).
const unsigned long OTOMATIK_BEKLEME_MS = 5UL * 60UL * 1000UL;

// Vana acildiktan sonra pompa calismadan once beklenen sure
// (pompa kapali hatta basmasin)
const unsigned long VANA_ACILMA_GECIKMESI_MS = 200;

// =====================================
// 5. CIHAZ BILGILERI
// =====================================

String cihazKimligi = "";
String eslesmeKodu = "";

const char karakterler[] =
  "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";

const int KOD_UZUNLUGU = 7;

// Kalici hafiza: kod bir kez uretilir, yeniden baslatmada degismez
Preferences hafiza;

// BOOT dugmesine (GPIO 0) 5 sn basili tutunca Wi-Fi kurulum sayfasi acilir
#define SIFIRLAMA_DUGMESI 0
const unsigned long SIFIRLAMA_SURESI_MS = 5000;

// =====================================
// 6. SENSOR VERILERI
// =====================================

float depoMesafe = -1;
unsigned long wifiKopmaZamani = 0;  // 0: bagli
float depoDoluluk = 0;

int nem1HamDeger = 0;
int nem2HamDeger = 0;

// -1: henuz olcum yok (ilk gecerli olcum filtresiz kabul edilir)
float nem1Yuzde = -1;
float nem2Yuzde = -1;

// =====================================
// 6b. SULAMA DURUMU
// =====================================

// Bitki basina sulama esigi (indeks 1 ve 2 kullanilir)
int sulamaEsigi[3] = {VARSAYILAN_ESIK, VARSAYILAN_ESIK, VARSAYILAN_ESIK};

// 0: sulama yok, 1: bitki 1 sulaniyor, 2: bitki 2 sulaniyor
int sulananBitki = 0;

// Sulamayi baslatan: "otomatik" veya "manuel"
String sulamaKaynagi = "";

unsigned long sulamaBaslangicZamani = 0;

bool vana1Acik = false;
bool vana2Acik = false;
bool pompaAcik = false;

// Son bitirilen sulamanin sonucu (sunucuya bildirmek icin)
String sonSulamaSonucu = "";

// Kartin son acilis sebebi (setup'ta esp_reset_reason ile okunur):
// guc_verildi, dusuk_gerilim (brownout), yazilim (kod yeniden baslatti),
// cokme (panic), watchdog, harici_reset (EN dugmesi / USB), diger
String resetSebebi = "bilinmiyor";

String resetSebebiOku() {
  switch (esp_reset_reason()) {
    case ESP_RST_POWERON:  return "guc_verildi";
    case ESP_RST_BROWNOUT: return "dusuk_gerilim";
    case ESP_RST_SW:       return "yazilim";
    case ESP_RST_PANIC:    return "cokme";
    case ESP_RST_INT_WDT:
    case ESP_RST_TASK_WDT:
    case ESP_RST_WDT:      return "watchdog";
    case ESP_RST_EXT:      return "harici_reset";
    case ESP_RST_DEEPSLEEP:return "uyku";
    default:               return "diger";
  }
}

// =====================================
// 7. ESLESME KODU OLUSTURMA
// =====================================

void kodOlustur() {

  eslesmeKodu = "";

  for (int i = 0; i < KOD_UZUNLUGU; i++) {

    int rastgele =
      random(0, sizeof(karakterler) - 1);

    eslesmeKodu += karakterler[rastgele];
  }
}

// Kod gecerli mi? (7 karakter, yalnizca izinli harf/rakamlar)
bool kodGecerli(const String& kod) {

  if (kod.length() != KOD_UZUNLUGU) {
    return false;
  }

  for (int i = 0; i < KOD_UZUNLUGU; i++) {

    if (strchr(karakterler, kod[i]) == nullptr) {
      return false;
    }
  }

  return true;
}

// Sabit eslesme kodu: kartin fabrikada yazilmis MAC adresinden turetilir.
// Ayni kart her zaman ayni kodu verir; hafiza silinse, program yeniden
// yuklense ya da BOOT'a basilsa da degismez.
const char* KOD_TUZU = "AkilliBitki-2026";

String sabitKod() {

  uint64_t mac = ESP.getEfuseMac();

  // FNV-1a (64 bit): tuz + MAC
  uint64_t h = 1469598103934665603ULL;

  for (const char* c = KOD_TUZU; *c; c++) {
    h ^= (uint8_t)*c;
    h *= 1099511628211ULL;
  }

  for (int i = 0; i < 6; i++) {
    h ^= (uint8_t)(mac >> (8 * i));
    h *= 1099511628211ULL;
  }

  String kod = "";
  const int alfabe = sizeof(karakterler) - 1;

  for (int i = 0; i < KOD_UZUNLUGU; i++) {
    kod += karakterler[h % alfabe];
    h /= alfabe;
  }

  return kod;
}

void kodYukleVeyaOlustur() {

  eslesmeKodu = sabitKod();

  // Eski surumlerle uyum icin hafizaya da yazilir (okunmaz)
  hafiza.begin("bitki", false);
  if (hafiza.getString("kod", "") != eslesmeKodu) {
    hafiza.putString("kod", eslesmeKodu);
  }
  hafiza.end();

  Serial.println("Eslesme kodu sabit (karta ozel).");
}

// BOOT 5 sn basili: eslesme kodu sabit oldugu icin degismez. Kart yeniden
// baslar ve Wi-Fi kurulum sayfasini acar (baska bir aga gecmek icin).
void kodSifirla() {

  Serial.println();
  Serial.println("BOOT 5 sn: Wi-Fi kurulum sayfasi aciliyor...");

  // Onay: LED 3 kez hizli yanip soner
  for (int i = 0; i < 3; i++) {
    digitalWrite(GOMULU_LED, HIGH);
    delay(80);
    digitalWrite(GOMULU_LED, LOW);
    delay(80);
  }

  tumunuKapat();

  Preferences p;
  p.begin("wifi", false);
  p.putBool("portal", true);
  p.end();

  delay(300);
  ESP.restart();
}

// BOOT dugmesi 5 sn basili tutulursa kodu sifirlar (dugme birakilana kadar bir kez)
void sifirlamaDugmesiniKontrolEt() {

  static unsigned long basilmaZamani = 0;
  static bool yapildi = false;

  if (digitalRead(SIFIRLAMA_DUGMESI) == LOW) {

    if (basilmaZamani == 0) {
      basilmaZamani = millis();
    }

    if (!yapildi && millis() - basilmaZamani >= SIFIRLAMA_SURESI_MS) {
      yapildi = true;
      kodSifirla();
    }

  } else {

    basilmaZamani = 0;
    yapildi = false;
  }
}

// =====================================
// 8. MESAFE OLCME
// =====================================

// HC-SR04 2 cm'den yakini olcemez; daha kisa degerler sahte yankidir.
const float MIN_GECERLI_MESAFE_CM = 2.0;
const float MAX_GECERLI_MESAFE_CM = 400.0;

float tekMesafeOlc() {

  digitalWrite(TRIG_PIN, LOW);
  delayMicroseconds(2);

  digitalWrite(TRIG_PIN, HIGH);
  delayMicroseconds(10);

  digitalWrite(TRIG_PIN, LOW);

  unsigned long sure =
    pulseIn(ECHO_PIN, HIGH, 30000);

  if (sure == 0) {
    return -1;
  }

  float mesafe = sure * 0.0343 / 2.0;

  if (mesafe < MIN_GECERLI_MESAFE_CM || mesafe > MAX_GECERLI_MESAFE_CM) {
    return -1;
  }

  return mesafe;
}

// 5 olcumun gecerli olanlarinin medyani; en az 3 gecerli olcum yoksa -1.
float mesafeOlc() {

  float olcumler[5];
  int adet = 0;

  for (int i = 0; i < 5; i++) {
    float m = tekMesafeOlc();
    if (m > 0) {
      olcumler[adet++] = m;
    }
    delay(30);
  }

  if (adet < 3) {
    return -1;
  }

  for (int i = 1; i < adet; i++) {
    float k = olcumler[i];
    int j = i - 1;
    while (j >= 0 && olcumler[j] > k) {
      olcumler[j + 1] = olcumler[j];
      j--;
    }
    olcumler[j + 1] = k;
  }

  return olcumler[adet / 2];
}

// =====================================
// 9. DEPO DOLULUK HESAPLAMA
// =====================================

// Gecerli bir olcum varsa ve doluluk esigin altindaysa depo bos sayilir.
bool depoBos() {
  return depoMesafe >= 0 && depoDoluluk < DEPO_BOS_ESIK_YUZDE;
}

float depoDolulukHesapla(float mesafe) {

  float doluluk =
    (EMPTY_DISTANCE_CM - mesafe) /
    (EMPTY_DISTANCE_CM - FULL_DISTANCE_CM) * 100.0;

  return constrain(doluluk, 0, 100);
}

// =====================================
// 10. NEM SENSORU OKUMA
// =====================================

// 15 okumanin medyani: role/pompa anahtarlanirken gelen tek tek sapmalar
// ortalamayi bozmasin.
int nemHamDegerOku(int pin) {

  int olcumler[15];

  for (int i = 0; i < 15; i++) {
    olcumler[i] = analogRead(pin);
    delay(5);
  }

  for (int i = 1; i < 15; i++) {
    int k = olcumler[i];
    int j = i - 1;
    while (j >= 0 && olcumler[j] > k) {
      olcumler[j + 1] = olcumler[j];
      j--;
    }
    olcumler[j + 1] = k;
  }

  return olcumler[7];
}

// =====================================
// 11. NEM YUZDESI HESAPLAMA
// =====================================

// Takili olmayan sensorun pini bos kalir ve 0 civari (ya da 4095) okunur.
// Bu durumda nem "olcum yok" (-1) sayilir; otomatik sulama bu bitkiyi atlar.
// Kapasitif sensor suda bile ~1000 altina inmez; daha dusuk deger kopuk/bosta
// kalan AOUT demektir (pin gurultu toplar). Bunu %100 nem saymamak icin sinir 800.
const int NEM_GECERLI_MIN = 800;
const int NEM_GECERLI_MAX = 3800;

bool nemGecerli(int hamDeger) {
  return hamDeger >= NEM_GECERLI_MIN && hamDeger <= NEM_GECERLI_MAX;
}

// JSON icin: olcum yoksa null
String nemJson(float yuzde) {
  return yuzde < 0 ? String("null") : String(yuzde, 1);
}

float nemYuzdesiHesapla(
  int hamDeger,
  int kuruDeger,
  int islakDeger
) {

  if (!nemGecerli(hamDeger)) {
    return -1;
  }

  if (kuruDeger == islakDeger) {
    return 0;
  }

  float yuzde =
    (float)(kuruDeger - hamDeger) /
    (kuruDeger - islakDeger) * 100.0;

  return constrain(yuzde, 0, 100);
}

// Ani sicrama filtresi: nem bir olcumde 25 puandan fazla degisirse (or. pompa
// calisirken besleme dusup sensor %100 okursa) yeni deger hemen kabul edilmez;
// ayni yonde 3 olcum ust uste gelirse gercek degisim sayilir.
const float NEM_SICRAMA_SINIRI = 25.0;

float nemFiltrele(float yeni, float onceki, int& supheliSayisi) {

  if (yeni < 0 || onceki < 0) {
    supheliSayisi = 0;
    return yeni;
  }

  // Nem dusuyorsa (kuruma) hemen kabul et; filtre yalniz ani artisa uygulanir.
  if (yeni <= onceki || yeni - onceki <= NEM_SICRAMA_SINIRI) {
    supheliSayisi = 0;
    return yeni;
  }

  if (++supheliSayisi >= 3) {
    supheliSayisi = 0;
    return yeni;
  }

  return onceki;
}

// =====================================
// 12. TUM SENSORLERI OKUMA
// =====================================

void sensorleriOku() {

  // Depo mesafesi
  float yeniMesafe = mesafeOlc();

  static int depoHataSayisi = 0;

  if (yeniMesafe >= 0) {

    depoHataSayisi = 0;

    depoMesafe = yeniMesafe;

    depoDoluluk =
      depoDolulukHesapla(depoMesafe);

  } else if (++depoHataSayisi >= 3) {

    // Sensor bagli degil ya da sahte yanki: uygulamada "olcum yok" gorunur
    depoMesafe = -1;
  }

  static int supheli1 = 0;
  static int supheli2 = 0;

  // Birinci nem sensoru
  nem1HamDeger =
    nemHamDegerOku(NEM_SENSOR_1);

  nem1Yuzde = nemFiltrele(
    nemYuzdesiHesapla(nem1HamDeger, NEM1_KURU, NEM1_ISLAK),
    nem1Yuzde,
    supheli1
  );

  // Ikinci nem sensoru
  nem2HamDeger =
    nemHamDegerOku(NEM_SENSOR_2);

  nem2Yuzde = nemFiltrele(
    nemYuzdesiHesapla(nem2HamDeger, NEM2_KURU, NEM2_ISLAK),
    nem2Yuzde,
    supheli2
  );
}

// =====================================
// 12b. ROLE VE SULAMA KONTROLU
// =====================================

void roleYaz(int pin, bool acik) {

  digitalWrite(pin, acik ? ROLE_ACIK : ROLE_KAPALI);
}

// Once pompa, sonra vanalar kapanir: pompa kapali bir hatta basmasin.
void tumunuKapat() {

  roleYaz(POMPA_ROLE, false);
  pompaAcik = false;

  roleYaz(VANA1_ROLE, false);
  vana1Acik = false;

  roleYaz(VANA2_ROLE, false);
  vana2Acik = false;
}

float bitkiNemi(int bitki) {

  return bitki == 1 ? nem1Yuzde : nem2Yuzde;
}

int hedefNem(int bitki) {

  return min(sulamaEsigi[bitki] + HEDEF_FARKI, 100);
}

// Otomatik sulama bekleme suresi (bitki basina). millis() tasmasina dayanikli.
bool beklemeVar[3] = {false, false, false};
unsigned long beklemeBaslangic[3] = {0, 0, 0};

void otomatigiBeklet(int bitki) {

  beklemeVar[bitki] = true;
  beklemeBaslangic[bitki] = millis();
}

bool otomatikBeklemede(int bitki) {

  if (beklemeVar[bitki] &&
      millis() - beklemeBaslangic[bitki] >= OTOMATIK_BEKLEME_MS) {
    beklemeVar[bitki] = false;
  }

  return beklemeVar[bitki];
}

void esikYukle() {

  hafiza.begin("bitki", true);
  int kayitli1 = hafiza.getInt("esik1", VARSAYILAN_ESIK);
  int kayitli2 = hafiza.getInt("esik2", VARSAYILAN_ESIK);
  hafiza.end();

  sulamaEsigi[1] = constrain(kayitli1, ESIK_MIN, ESIK_MAX);
  sulamaEsigi[2] = constrain(kayitli2, ESIK_MIN, ESIK_MAX);
}

void esikKaydet(int bitki, int yeniEsik) {

  sulamaEsigi[bitki] = constrain(yeniEsik, ESIK_MIN, ESIK_MAX);

  hafiza.begin("bitki", false);
  hafiza.putInt(bitki == 1 ? "esik1" : "esik2", sulamaEsigi[bitki]);
  hafiza.end();

  Serial.print("Bitki ");
  Serial.print(bitki);
  Serial.print(" sulama esigi guncellendi: %");
  Serial.print(sulamaEsigi[bitki]);
  Serial.print("  (hedef nem: %");
  Serial.print(hedefNem(bitki));
  Serial.println(")");
}

// Sulama basladi/bitti bilgisini sunucuya iletir
// (Vana/pompa durumu buluta hemen yazilir; uygulama ekrani gecikmeden guncellenir)
void sulamaOlayiniBildir(const char* olay, int bitki, const char* sebep, unsigned long sureMs) {

  bulutVerisiniHazirla();
  hemenGonder = true;
}

// Ayni anda yalnizca bir hat sulanir. Once vana acilir, sonra pompa calisir.
bool sulamayiBaslat(int bitki, const char* kaynak) {

  if (bitki != 1 && bitki != 2) {
    return false;
  }

  if (sulananBitki != 0) {
    return false;
  }

  if (depoBos()) {
    static unsigned long sonUyari = 0;
    if (sonUyari == 0 || millis() - sonUyari > 30000) {
      sonUyari = millis();
      Serial.print("!!! DEPO BOS (%");
      Serial.print(depoDoluluk, 1);
      Serial.println(") - pompa calistirilmadi");
    }
    sonSulamaSonucu = "depo_bos";
    return false;
  }

  tumunuKapat();

  if (bitki == 1) {
    roleYaz(VANA1_ROLE, true);
    vana1Acik = true;
  } else {
    roleYaz(VANA2_ROLE, true);
    vana2Acik = true;
  }

  delay(VANA_ACILMA_GECIKMESI_MS);

  // Guvenlik: hicbir vana acik degilse pompa calistirilmaz
  if (vana1Acik || vana2Acik) {
    roleYaz(POMPA_ROLE, true);
    pompaAcik = true;
  }

  sulananBitki = bitki;
  sulamaKaynagi = kaynak;
  sulamaBaslangicZamani = millis();

  Serial.println();
  Serial.print(">>> SULAMA BASLADI: Bitki ");
  Serial.print(bitki);
  Serial.print(" (");
  Serial.print(kaynak);
  Serial.print(")  nem: %");
  Serial.print(bitkiNemi(bitki), 1);
  Serial.print("  hedef: %");
  Serial.println(hedefNem(bitki));

  sulamaOlayiniBildir("basladi", bitki, "", 0);

  return true;
}

// sebep: "hedef_nem", "sure_asimi", "durduruldu", "depo_bos"
void sulamayiBitir(const char* sebep) {

  if (sulananBitki == 0) {
    tumunuKapat();
    return;
  }

  int bitki = sulananBitki;
  unsigned long sure = millis() - sulamaBaslangicZamani;

  tumunuKapat();

  sulananBitki = 0;

  // Sure asiminda (sensor arizasi / bos depo olabilir) otomatik sulama
  // bir sure tekrar denenmez.
  if (strcmp(sebep, "sure_asimi") == 0) {
    otomatigiBeklet(bitki);
  }

  sonSulamaSonucu = sebep;

  Serial.println();
  Serial.print("<<< SULAMA BITTI: Bitki ");
  Serial.print(bitki);
  Serial.print("  sebep: ");
  Serial.print(sebep);
  Serial.print("  sure: ");
  Serial.print(sure / 1000.0, 1);
  Serial.print(" sn  nem: %");
  Serial.println(bitkiNemi(bitki), 1);

  sulamaOlayiniBildir("bitti", bitki, sebep, sure);

  sulamaKaynagi = "";
}

// Sulama surerken her 500 ms'de nemi olcer.
// Otomatik sulama: hedef neme ulasinca veya 60 sn dolunca kapanir.
// Manuel sulama: uygulamadan "Durdur"a basilinca veya 60 sn dolunca kapanir
// (nem zaten hedefin ustundeyse de hat acik kalir).
void sulamaTakibi() {

  if (sulananBitki == 0) {
    return;
  }

  static unsigned long sonOlcum = 0;

  if (millis() - sonOlcum < SULAMA_OLCUM_ARALIGI_MS) {
    return;
  }

  sonOlcum = millis();

  sensorleriOku();

  // Sulama sirasinda depo biterse pompa kuru calismasin
  static int bosSayaci = 0;
  bosSayaci = depoBos() ? bosSayaci + 1 : 0;
  if (bosSayaci >= DEPO_BOS_ART_ARDA) {
    bosSayaci = 0;
    sulamayiBitir("depo_bos");
    return;
  }

  if (sulamaKaynagi == "otomatik" && bitkiNemi(sulananBitki) < 0) {

    sulamayiBitir("sensor_yok");

  } else if (sulamaKaynagi == "otomatik" &&
      bitkiNemi(sulananBitki) >= hedefNem(sulananBitki)) {

    sulamayiBitir("hedef_nem");

  } else if (millis() - sulamaBaslangicZamani >= MAKS_SULAMA_SURESI_MS) {

    sulamayiBitir("sure_asimi");
  }
}

// Nemi esigin altina dusen bitkiyi sular. Ikisi birden dusukse
// nemi daha dusuk olan once sulanir.
void otomatikSulamaKarari() {

  if (sulananBitki != 0) {
    return;
  }

  bool bitki1Kuru = nem1Yuzde >= 0 && nem1Yuzde < sulamaEsigi[1] && !otomatikBeklemede(1);
  bool bitki2Kuru = nem2Yuzde >= 0 && nem2Yuzde < sulamaEsigi[2] && !otomatikBeklemede(2);

  if (bitki1Kuru && bitki2Kuru) {

    sulamayiBaslat(nem1Yuzde <= nem2Yuzde ? 1 : 2, "otomatik");

  } else if (bitki1Kuru) {

    sulamayiBaslat(1, "otomatik");

  } else if (bitki2Kuru) {

    sulamayiBaslat(2, "otomatik");
  }
}

// =====================================
// 13. CIHAZ BILGILERI
// =====================================

void cihazBilgileriniYazdir() {

  Serial.println();
  Serial.println("================================");
  Serial.println("       CIHAZ BILGILERI");
  Serial.println("================================");

  Serial.print("Cihaz Kimligi: ");
  Serial.println(cihazKimligi);

  Serial.print("Eslesme Kodu: ");
  Serial.println(eslesmeKodu);

  Serial.print("IP Adresi: ");
  Serial.println(WiFi.localIP());

  Serial.print("Wi-Fi Agi: ");
  Serial.println(WiFi.SSID());

  Serial.println("================================");
}

// =====================================
// 14. SENSOR VERILERINI YAZDIRMA
// =====================================

void sensorVerileriniYazdir() {

  Serial.println();
  Serial.println("========== SENSOR VERILERI ==========");
  Serial.print("Eslesme Kodu: ");
  Serial.println(eslesmeKodu);

  if (depoMesafe >= 0) {

    Serial.print("Depo Mesafesi: ");
    Serial.print(depoMesafe, 2);
    Serial.println(" cm");

    Serial.print("Depo Doluluk: %");
    Serial.println(depoDoluluk, 2);

  } else {

    Serial.println("Depo Sensoru: Olcum hatasi");
  }

  Serial.println("-------------------------------------");

  Serial.print("Nem Sensoru 1 Ham Deger: ");
  Serial.println(nem1HamDeger);

  Serial.print("Bitki 1 Toprak Nemi: %");
  Serial.println(nem1Yuzde, 2);

  Serial.println("-------------------------------------");

  Serial.print("Nem Sensoru 2 Ham Deger: ");
  Serial.println(nem2HamDeger);

  Serial.print("Bitki 2 Toprak Nemi: %");
  Serial.println(nem2Yuzde, 2);

  Serial.println("-------------------------------------");

  Serial.print("Esik 1: %");
  Serial.print(sulamaEsigi[1]);
  Serial.print(" (hedef %");
  Serial.print(hedefNem(1));
  Serial.print(")  Esik 2: %");
  Serial.print(sulamaEsigi[2]);
  Serial.print(" (hedef %");
  Serial.print(hedefNem(2));
  Serial.println(")");

  Serial.print("Vana 1: ");
  Serial.print(vana1Acik ? "ACIK" : "kapali");
  Serial.print("  Vana 2: ");
  Serial.print(vana2Acik ? "ACIK" : "kapali");
  Serial.print("  Pompa: ");
  Serial.println(pompaAcik ? "ACIK" : "kapali");

  if (sulananBitki != 0) {
    Serial.print("Sulanan Bitki: ");
    Serial.print(sulananBitki);
    Serial.print("  Gecen sure: ");
    Serial.print((millis() - sulamaBaslangicZamani) / 1000.0, 1);
    Serial.println(" sn");
  }

  Serial.println("=====================================");
}

// =====================================
// 15. HTTP JSON VERISI
// =====================================

// Esik, vana/pompa durumu ve sulanan bitki (basinda/sonunda virgul yok)
String sulamaDurumuJson() {

  String json = "";
  json += "\"esik1\":" + String(sulamaEsigi[1]) + ",";
  json += "\"esik2\":" + String(sulamaEsigi[2]) + ",";
  json += "\"hedefNem1\":" + String(hedefNem(1)) + ",";
  json += "\"hedefNem2\":" + String(hedefNem(2)) + ",";
  json += "\"vana1\":" + String(vana1Acik ? "true" : "false") + ",";
  json += "\"vana2\":" + String(vana2Acik ? "true" : "false") + ",";
  json += "\"pompa\":" + String(pompaAcik ? "true" : "false") + ",";
  json += "\"sulananBitki\":" + String(sulananBitki) + ",";
  json += "\"sonSulamaSonucu\":\"" + sonSulamaSonucu + "\",";
  json += "\"resetSebebi\":\"" + resetSebebi + "\"";
  return json;
}

void veriGonder() {

  String json = "{";

  json += "\"cihazKimligi\":\"" + cihazKimligi + "\",";
  json += "\"eslesmeKodu\":\"" + eslesmeKodu + "\",";
  json += "\"ipAdresi\":\"" + WiFi.localIP().toString() + "\",";

  if (depoMesafe >= 0) {
    json += "\"depoMesafe\":" + String(depoMesafe, 2) + ",";
    json += "\"depoDoluluk\":" + String(depoDoluluk, 2) + ",";
  } else {
    json += "\"depoMesafe\":null,";
    json += "\"depoDoluluk\":null,";
  }

  json += "\"nem1HamDeger\":" + String(nem1HamDeger) + ",";
  json += "\"bitki1Nem\":" + nemJson(nem1Yuzde) + ",";

  json += "\"nem2HamDeger\":" + String(nem2HamDeger) + ",";
  json += "\"bitki2Nem\":" + nemJson(nem2Yuzde) + ",";

  json += sulamaDurumuJson();

  json += "}";

  server.send(200, "application/json", json);
}

// =====================================
// 15b. WEBSOCKET: KAYIT, KOMUT, BLINK
// =====================================

void ledBlink(int sayi) {

  for (int i = 0; i < sayi; i++) {

    digitalWrite(GOMULU_LED, HIGH);
    delay(200);

    digitalWrite(GOMULU_LED, LOW);
    delay(200);
  }
}

// JSON icinde "anahtar" degerinin basladigi konumu dondurur (bulunamazsa -1).
// Python json.dumps ':' sonrasina bosluk koydugu icin bosluklar atlanir.
int jsonDegerKonumu(const String& json, const char* anahtar) {

  String aranan = String("\"") + anahtar + "\"";

  int i = json.indexOf(aranan);

  if (i < 0) {
    return -1;
  }

  i += aranan.length();

  while (i < (int)json.length() && json[i] == ' ') i++;

  if (i >= (int)json.length() || json[i] != ':') {
    return -1;
  }

  i++;

  while (i < (int)json.length() && json[i] == ' ') i++;

  return i;
}

// JSON icinden "anahtar":sayi degerini okur (ArduinoJson gerektirmez)
int jsonSayiOku(const String& json, const char* anahtar, int varsayilan) {

  int i = jsonDegerKonumu(json, anahtar);

  if (i < 0) {
    return varsayilan;
  }

  int deger = json.substring(i).toInt();

  return deger > 0 ? deger : varsayilan;
}

// JSON icinden "anahtar":"metin" degerini okur
String jsonMetinOku(const String& json, const char* anahtar) {

  int i = jsonDegerKonumu(json, anahtar);

  if (i < 0 || json[i] != '"') {
    return "";
  }

  int son = json.indexOf('"', i + 1);

  if (son < 0) {
    return "";
  }

  return json.substring(i + 1, son);
}

// =====================================
// 15b. FIREBASE BULUT BAGLANTISI
// =====================================
// Ag islemleri ayri bir gorevde (cekirdek 0) calisir: yavas internet sulama
// takibini ve 60 sn guvenlik sinirini geciktirmez. loop() olcum JSON'unu hazirlar,
// bulut gorevi gonderir; buluttan gelen komutlar kuyrukla loop()'a iletilir.


// Olcumleri ve sulama durumunu bulut icin hazirlar ("ts" ve kapanis "}" gonderirken eklenir)
void bulutVerisiniHazirla() {

  String json = "{";
  json += "\"bitki1Nem\":" + nemJson(nem1Yuzde) + ",";
  json += "\"bitki2Nem\":" + nemJson(nem2Yuzde) + ",";

  if (depoMesafe >= 0) {
    json += "\"depoDoluluk\":" + String(depoDoluluk, 1) + ",";
    json += "\"depoMesafe\":" + String(depoMesafe, 1) + ",";
  } else {
    json += "\"depoDoluluk\":null,";
    json += "\"depoMesafe\":null,";
  }

  json += "\"nem1HamDeger\":" + String(nem1HamDeger) + ",";
  json += "\"nem2HamDeger\":" + String(nem2HamDeger) + ",";
  json += "\"rssi\":" + String(WiFi.RSSI()) + ",";
  json += "\"uptime\":" + String(millis() / 1000) + ",";

  if (sonCevapJson.length() > 0) {
    json += "\"cevap\":" + sonCevapJson + ",";
  }

  json += sulamaDurumuJson();

  portENTER_CRITICAL(&bulutKilit);
  strlcpy(bulutVerisi, json.c_str(), sizeof(bulutVerisi));
  portEXIT_CRITICAL(&bulutKilit);
}

// Komutun sonucunu kaydeder ve hemen buluta yazdirir
void cevapKaydet(const String& id, const String& komut, bool basarili, const String& aciklama) {

  sonCevapJson = "{";
  sonCevapJson += "\"id\":\"" + id + "\",";
  sonCevapJson += "\"komut\":\"" + komut + "\",";
  sonCevapJson += "\"durum\":\"" + String(basarili ? "tamam" : "hata") + "\",";
  sonCevapJson += "\"mesaj\":\"" + aciklama + "\"";
  sonCevapJson += "}";

  bulutVerisiniHazirla();
  hemenGonder = true;
}

// Buluttan gelen tek bir komutu uygular. Bicim:
// {"komut":"sula","bitki":1} | {"komut":"durdur"} | {"komut":"esik","bitki":1,"deger":45} | {"komut":"blink","sayi":5}
void komutIsle(const String& id, const String& mesaj) {

  Serial.print("Bulut komutu: ");
  Serial.println(mesaj);

  String komut = jsonMetinOku(mesaj, "komut");

  if (komut == "blink") {

    int sayi = jsonSayiOku(mesaj, "sayi", 5);

    Serial.print("BLINK komutu alindi, tekrar: ");
    Serial.println(sayi);

    ledBlink(sayi);

    cevapKaydet(id, komut, true, "led yanip sondu");

  } else if (komut == "sula") {

    // {"komut":"sula","bitki":1}  -> "durdur" gelene kadar (en fazla 60 sn) sular
    int bitki = jsonSayiOku(mesaj, "bitki", 0);

    if (bitki != 1 && bitki != 2) {

      cevapKaydet(id, komut, false, "bitki 1 veya 2 olmali");

    } else if (sulananBitki != 0) {

      cevapKaydet(id, komut, false, "baska bir sulama suruyor");

    } else if (depoBos()) {

      cevapKaydet(id, komut, false, "depo bos, once depoya su ekleyin");

    } else {

      // Kullanici istedi: o bitkinin otomatik beklemesi kalkar
      beklemeVar[bitki] = false;

      sulamayiBaslat(bitki, "manuel");

      cevapKaydet(id, komut, true, "sulama basladi");
    }

  } else if (komut == "durdur") {

    // {"komut":"durdur"} -> vana ve pompayi hemen kapatir.
    // Nem hala esigin altindaysa otomatik sulama hemen tekrar
    // baslamasin diye iki bitki de bir sure bekletilir.
    int bitki = sulananBitki;
    bool otomatikti = bitki != 0 && sulamaKaynagi == "otomatik";
    bool hedefAltinda = otomatikti && bitkiNemi(bitki) >= 0 && bitkiNemi(bitki) < sulamaEsigi[bitki];

    sulamayiBitir(otomatikti ? "otomatik_durduruldu" : "durduruldu");

    otomatigiBeklet(1);
    otomatigiBeklet(2);

    if (hedefAltinda) {
      // Uygulama bu cevabi uyari olarak gosterir: "otomatik_durduruldu:<bitki>:<nem>:<esik>"
      cevapKaydet(id, komut, true,
        "otomatik_durduruldu:" + String(bitki) + ":" + String((int)bitkiNemi(bitki)) + ":" + String(sulamaEsigi[bitki]));
    } else {
      cevapKaydet(id, komut, true, "sulama durduruldu");
    }

  } else if (komut == "esik") {

    // {"komut":"esik","bitki":1,"deger":45}  (%5 - %95)
    // "bitki" yoksa iki bitkinin esigi birden degisir.
    int bitki = jsonSayiOku(mesaj, "bitki", 0);
    int deger = jsonSayiOku(mesaj, "deger", -1);

    if (bitki != 0 && bitki != 1 && bitki != 2) {

      cevapKaydet(id, komut, false, "bitki 1 veya 2 olmali");

    } else if (deger < ESIK_MIN || deger > ESIK_MAX) {

      cevapKaydet(id, komut, false, "esik %5 ile %95 arasinda olmali");

    } else {

      if (bitki == 0 || bitki == 1) esikKaydet(1, deger);
      if (bitki == 0 || bitki == 2) esikKaydet(2, deger);

      // Kullanici esigi degistirdi: o bitkinin otomatik beklemesi kalkar ve
      // nem yeni esigin altindaysa sulama hemen baslar.
      if (bitki == 0 || bitki == 1) beklemeVar[1] = false;
      if (bitki == 0 || bitki == 2) beklemeVar[2] = false;

      otomatikSulamaKarari();

      cevapKaydet(id, komut, true, sulananBitki != 0 ? "esik guncellendi, sulama basladi" : "esik guncellendi");
    }
  }

}

// JSON icinden buyuk sayi okur (komut zamani milisaniye, int'e sigmaz)
double jsonOndalikOku(const String& json, const char* anahtar) {

  int i = jsonDegerKonumu(json, anahtar);

  if (i < 0) {
    return -1;
  }

  return json.substring(i, i + 20).toDouble();
}

int authIstek(const String& url, const String& govde, const char* tip, String& cevap) {

  HTTPClient http;
  http.setTimeout(8000);

  if (!http.begin(authTls, url)) {
    return -1;
  }

  http.addHeader("Content-Type", tip);

  int kod = http.POST(govde);
  cevap = http.getString();
  http.end();

  if (kod != 200) {
    Serial.printf("Bulut: giris hatasi (%d)\n", kod);
  }

  return kod;
}

// Kayitli yenileme anahtariyla, yoksa yeni anonim hesapla giris yapar.
// Anahtar saklandigi surece kartin bulut kimligi (uid) degismez.
bool girisYap() {

  String c;
  Preferences p;

  if (yenilemeToken.length() > 0) {

    int kod = authIstek(
      "https://securetoken.googleapis.com/v1/token?key=" FIREBASE_API_KEY,
      "grant_type=refresh_token&refresh_token=" + yenilemeToken,
      "application/x-www-form-urlencoded",
      c
    );

    if (kod == 200) {
      idToken = jsonMetinOku(c, "id_token");
      yenilemeToken = jsonMetinOku(c, "refresh_token");
      bulutUid = jsonMetinOku(c, "user_id");
      tokenBitis = millis() + (jsonMetinOku(c, "expires_in").toInt() - 300) * 1000UL;

      p.begin("bulut", false);
      p.putString("rt", yenilemeToken);
      p.end();

      return idToken.length() > 0;
    }

    // Ag sorunu: sonra yeniden denenir. 400: anahtar gecersiz, yeni hesap acilir.
    if (kod != 400) {
      return false;
    }

    yenilemeToken = "";
  }

  int kod = authIstek(
    "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=" FIREBASE_API_KEY,
    "{\"returnSecureToken\":true}",
    "application/json",
    c
  );

  if (kod != 200) {
    return false;
  }

  idToken = jsonMetinOku(c, "idToken");
  yenilemeToken = jsonMetinOku(c, "refreshToken");
  bulutUid = jsonMetinOku(c, "localId");
  tokenBitis = millis() + (jsonMetinOku(c, "expiresIn").toInt() - 300) * 1000UL;
  bulutaKayitli = false;

  p.begin("bulut", false);
  p.putString("rt", yenilemeToken);
  p.end();

  return idToken.length() > 0;
}

int dbIstek(const char* yontem, const String& yol, const String& govde, String* cevap) {

  if (idToken.length() == 0) {
    return -1;
  }

  dbHttp.setTimeout(8000);

  if (!dbHttp.begin(dbTls, String(FIREBASE_DB_URL) + "/" + yol + ".json?auth=" + idToken)) {
    return -1;
  }

  dbHttp.addHeader("Content-Type", "application/json");

  int kod = dbHttp.sendRequest(yontem, govde);

  // Baglanti yeniden kullanilsin diye cevap her zaman okunur
  String c = dbHttp.getString();
  dbHttp.end();

  if (cevap != nullptr) {
    *cevap = c;
  }

  if (kod == 401) {
    // Token suresi dolmus: bir sonraki turda yeniden giris yapilir
    idToken = "";
  }

  return kod;
}

// Kart kimligini ve eslesme kodunu buluta yazar. Kodu kimse okuyamaz;
// uygulama eslesirken kurallar yalnizca karsilastirir.
void bulutaKaydol() {

  String govde = "{\"deviceUid\":\"" + bulutUid + "\",\"secret\":\"" + eslesmeKodu + "\"}";

  int kod = dbIstek("PUT", "deviceKeys/" + cihazKimligi, govde, nullptr);

  if (kod == 200) {
    bulutaKayitli = true;
    Serial.println("Bulut: kart kaydedildi.");
  } else {
    Serial.printf("Bulut: kayit reddedildi (%d), 1 dk sonra yeniden denenecek.\n", kod);
  }
}

// devices/{kimlik}/commands altindaki komutlari alir, siler ve loop()'a iletir.
// Bicim: {"-Nabc":{"komut":"sula","bitki":1,"at":1765000000000}, ...}
void komutlariAl() {

  String c;

  if (dbIstek("GET", "devices/" + cihazKimligi + "/commands", "", &c) != 200) {
    return;
  }

  c.trim();

  if (c == "null" || c.length() < 2) {
    return;
  }

  int i = 1;

  while (i < (int)c.length()) {

    int a = c.indexOf('"', i);
    if (a < 0) break;

    int b = c.indexOf('"', a + 1);
    if (b < 0) break;

    String id = c.substring(a + 1, b);

    int bas = c.indexOf('{', b);
    if (bas < 0) break;

    int derinlik = 0;
    int son = -1;
    bool tirnakta = false;

    for (int j = bas; j < (int)c.length(); j++) {

      char ch = c[j];

      if (ch == '"' && c[j - 1] != '\\') {
        tirnakta = !tirnakta;
      }

      if (tirnakta) continue;

      if (ch == '{') {
        derinlik++;
      } else if (ch == '}') {
        derinlik--;
        if (derinlik == 0) {
          son = j;
          break;
        }
      }
    }

    if (son < 0) break;

    String govde = c.substring(bas, son + 1);
    i = son + 1;

    // Once silinir: ayni komut iki kez uygulanmasin
    dbIstek("DELETE", "devices/" + cihazKimligi + "/commands/" + id, "", nullptr);

    // Kart kapaliyken birikmis eski komutlar uygulanmaz (or. saatler once basilan "sula")
    double at = jsonOndalikOku(govde, "at");
    time_t simdi = time(nullptr);

    if (simdi > 1700000000 && at > 0 && (double)simdi * 1000.0 - at > KOMUT_ZAMAN_ASIMI_MS) {
      Serial.println("Bulut: eski komut atlandi.");
      continue;
    }

    BulutKomutu k;
    strlcpy(k.id, id.c_str(), sizeof(k.id));
    strlcpy(k.govde, govde.c_str(), sizeof(k.govde));

    xQueueSend(komutKuyrugu, &k, 0);
  }
}

void veriyiBulutaYaz() {

  char kopya[900];

  portENTER_CRITICAL(&bulutKilit);
  strlcpy(kopya, bulutVerisi, sizeof(kopya));
  portEXIT_CRITICAL(&bulutKilit);

  if (kopya[0] == 0) {
    return;
  }

  // Sunucu zamani: uygulama olcumun ne kadar eski oldugunu buradan hesaplar
  String govde = String(kopya) + ",\"ts\":{\".sv\":\"timestamp\"}}";

  int kod = dbIstek("PUT", "devices/" + cihazKimligi + "/latest", govde, nullptr);

  bool onceki = bulutBagli;
  bulutBagli = (kod == 200);

  if (bulutBagli != onceki) {
    Serial.println(bulutBagli ? "Bulut: veri yaziliyor." : "Bulut: veri yazilamadi.");
  }
}

void bulutGorevi(void* parametre) {

  dbTls.setInsecure();
  authTls.setInsecure();
  dbHttp.setReuse(true);

  Preferences p;
  p.begin("bulut", true);
  yenilemeToken = p.getString("rt", "");
  p.end();

  unsigned long sonVeri = 0;
  unsigned long sonKomut = 0;
  unsigned long sonKayit = 0;
  unsigned long sonGiris = 0;
  unsigned long baglantiZamani = 0;
  bool saatAyarlandi = false;

  for (;;) {

    if (WiFi.status() != WL_CONNECTED) {
      bulutBagli = false;
      baglantiZamani = 0;
      vTaskDelay(pdMS_TO_TICKS(1000));
      continue;
    }

    unsigned long simdi = millis();

    if (baglantiZamani == 0) {
      baglantiZamani = simdi;
    }

    if (!saatAyarlandi) {
      configTime(0, 0, "pool.ntp.org", "time.google.com");
      saatAyarlandi = true;
    }

    if (idToken.length() == 0 || (long)(simdi - tokenBitis) > 0) {

      if (sonGiris != 0 && simdi - sonGiris < 10000) {
        vTaskDelay(pdMS_TO_TICKS(500));
        continue;
      }

      sonGiris = simdi;

      if (!girisYap()) {
        bulutBagli = false;
        continue;
      }

      Serial.println("Bulut: giris yapildi.");
    }

    if (!bulutaKayitli && (sonKayit == 0 || simdi - sonKayit >= 60000)) {
      sonKayit = simdi;
      bulutaKaydol();
    }

    // Saat ayarlanmadan komut alinmaz (eski komutlar ayiklanamaz); en fazla 30 sn beklenir
    bool saatHazir = time(nullptr) > 1700000000 || simdi - baglantiZamani > 30000;

    if (bulutaKayitli && saatHazir && simdi - sonKomut >= KOMUT_ARALIGI_MS) {
      sonKomut = simdi;
      komutlariAl();
    }

    if (bulutaKayitli && (hemenGonder || simdi - sonVeri >= VERI_ARALIGI_MS)) {
      hemenGonder = false;
      sonVeri = millis();
      veriyiBulutaYaz();
    }

    vTaskDelay(pdMS_TO_TICKS(100));
  }
}

// =====================================
// 15c. WI-FI KURULUM SAYFASI
// =====================================
// Kart kayitli aga baglanamazsa "AkilliBitki-XXXX" adli acik bir ag kurar.
// Telefon bu aga baglaninca giris sayfasi kendiliginden acilir (acilmazsa 192.168.4.1).

String htmlKacis(const String& metin) {

  String s = metin;
  s.replace("&", "&amp;");
  s.replace("<", "&lt;");
  s.replace(">", "&gt;");
  s.replace("\"", "&quot;");
  return s;
}

void wifiKurulumPortali() {

  tumunuKapat();

  String apAdi = "AkilliBitki-" + cihazKimligi.substring(cihazKimligi.length() - 4);

  WiFi.disconnect(true);
  delay(200);
  WiFi.mode(WIFI_AP_STA);

  int agSayisi = WiFi.scanNetworks();

  String secenekler = "";

  for (int i = 0; i < agSayisi; i++) {

    String ad = WiFi.SSID(i);

    if (ad.length() == 0 || secenekler.indexOf(">" + htmlKacis(ad) + "<") >= 0) {
      continue;
    }

    secenekler += "<option>" + htmlKacis(ad) + "</option>";
  }

  WiFi.softAP(apAdi.c_str());
  delay(200);

  DNSServer dns;
  dns.start(53, "*", WiFi.softAPIP());

  WebServer portal(80);

  portal.on("/", HTTP_GET, [&]() {

    String sayfa =
      "<!DOCTYPE html><html lang='tr'><head><meta charset='utf-8'>"
      "<meta name='viewport' content='width=device-width,initial-scale=1'>"
      "<title>Akilli Bitki Wi-Fi</title><style>"
      "body{font-family:sans-serif;background:#f6f1e7;color:#2f3b2a;margin:0;padding:24px}"
      "h1{font-size:20px}label{display:block;margin:14px 0 6px;font-weight:600}"
      "input,select{width:100%;padding:12px;font-size:16px;border:1px solid #c9c2b0;border-radius:10px;box-sizing:border-box}"
      "button{margin-top:20px;width:100%;padding:14px;font-size:16px;border:0;border-radius:12px;background:#6b8f5e;color:#fff}"
      "p{color:#6c6a5e;font-size:14px}</style></head><body>"
      "<h1>Akilli Bitki &middot; Wi-Fi kurulumu</h1>"
      "<p>Kartin baglanacagi agi sec ve sifresini yaz. Kart yeniden baslayip bu aga baglanacak.</p>"
      "<form method='POST' action='/kaydet'>"
      "<label>Ag</label><select name='liste' onchange=\"document.getElementById('ad').value=this.value\">"
      "<option value=''>Listeden sec...</option>" + secenekler + "</select>"
      "<label>Ag adi</label><input id='ad' name='ssid' required>"
      "<label>Sifre</label><input name='sifre' type='password'>"
      "<button type='submit'>Kaydet ve baglan</button></form>"
      "<p>Kimlik: " + cihazKimligi + "</p></body></html>";

    portal.send(200, "text/html; charset=utf-8", sayfa);
  });

  portal.on("/kaydet", HTTP_POST, [&]() {

    String ad = portal.arg("ssid");
    String sifre = portal.arg("sifre");

    ad.trim();

    if (ad.length() == 0) {
      portal.send(400, "text/plain; charset=utf-8", "Ag adi bos olamaz.");
      return;
    }

    Preferences p;
    p.begin("wifi", false);
    p.putString("ssid", ad);
    p.putString("sifre", sifre);
    p.end();

    portal.send(
      200,
      "text/html; charset=utf-8",
      "<!DOCTYPE html><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>"
      "<body style='font-family:sans-serif;padding:24px;background:#f6f1e7'>"
      "<h2>Kaydedildi</h2><p>Kart yeniden basliyor ve <b>" + htmlKacis(ad) + "</b> agina baglaniyor. "
      "Telefonunu normal Wi-Fi'ina geri baglayabilirsin.</p></body>"
    );

    Serial.print("Wi-Fi kaydedildi: ");
    Serial.println(ad);

    delay(1500);
    ESP.restart();
  });

  // Telefonlarin "internet var mi" kontrolleri kurulum sayfasina yonlendirilir
  portal.onNotFound([&]() {
    portal.sendHeader("Location", "http://192.168.4.1/", true);
    portal.send(302, "text/plain", "");
  });

  portal.begin();

  Serial.println();
  Serial.println("######## WI-FI KURULUMU ########");
  Serial.print("Telefonla su aga baglan: ");
  Serial.println(apAdi);
  Serial.println("Sayfa acilmazsa: http://192.168.4.1");
  Serial.println("################################");

  unsigned long baslangic = millis();
  unsigned long sonLed = 0;
  bool led = false;

  // Kurulum sayfasi acikken kayitli ag da denenir: etkin nokta bu arada
  // acilirsa kart sayfayi kapatip normal calismaya doner.
  WiFi.begin(wifiAdi.c_str(), wifiSifresi.c_str());
  unsigned long sonStaDeneme = millis();

  while (millis() - baslangic < PORTAL_SURESI_MS) {

    dns.processNextRequest();
    portal.handleClient();

    if (WiFi.status() == WL_CONNECTED) {
      Serial.println("Kayitli aga baglanildi, kurulum sayfasi kapatiliyor...");
      delay(300);
      ESP.restart();
    }

    if (millis() - sonStaDeneme >= 15000) {
      sonStaDeneme = millis();
      WiFi.begin(wifiAdi.c_str(), wifiSifresi.c_str());
    }

    // Kurulum modunda LED yavas yanip soner
    if (millis() - sonLed >= 700) {
      sonLed = millis();
      led = !led;
      digitalWrite(GOMULU_LED, led ? HIGH : LOW);
    }

    delay(2);
  }

  Serial.println("Wi-Fi kurulumu zaman asimi, kart yeniden basliyor...");
  ESP.restart();
}

void mobilUygulamaBilgileriniYazdir() {

  Serial.println();
  Serial.println("######## MOBIL UYGULAMAYA GIRILECEK ########");

  Serial.print("Cihaz Kimligi : ");
  Serial.println(cihazKimligi);

  Serial.print("Eslesme Kodu  : ");
  Serial.println(eslesmeKodu);

  Serial.print("Bulut         : ");
  Serial.println(bulutBagli ? "bagli (Firebase)" : "baglaniyor...");

  Serial.println("############################################");
}

// =====================================
// 16. SETUP
// =====================================

void setup() {

  // Roleler ilk is olarak kapali konuma alinir (once seviye, sonra cikis:
  // acilista vana/pompa anlik tetiklenmesin)
  digitalWrite(POMPA_ROLE, ROLE_KAPALI);
  digitalWrite(VANA1_ROLE, ROLE_KAPALI);
  digitalWrite(VANA2_ROLE, ROLE_KAPALI);

  pinMode(POMPA_ROLE, OUTPUT);
  pinMode(VANA1_ROLE, OUTPUT);
  pinMode(VANA2_ROLE, OUTPUT);

  tumunuKapat();

  Serial.begin(115200);

  delay(1000);

  Serial.println();
  Serial.println("AKILLI BITKI SISTEMI BASLATILIYOR...");

  resetSebebi = resetSebebiOku();
  Serial.print("Son acilis sebebi: ");
  Serial.println(resetSebebi);

  // Sensor pinleri
  pinMode(TRIG_PIN, OUTPUT);
  pinMode(ECHO_PIN, INPUT);

  pinMode(NEM_SENSOR_1, INPUT);
  pinMode(NEM_SENSOR_2, INPUT);

  analogReadResolution(12);

  pinMode(GOMULU_LED, OUTPUT);
  digitalWrite(GOMULU_LED, LOW);

  pinMode(SIFIRLAMA_DUGMESI, INPUT_PULLUP);

  // Rastgele sayi uretimi
  randomSeed(esp_random());

  // Wi-Fi baglantisi
  WiFi.persistent(false);
  WiFi.mode(WIFI_STA);
  // Guc tasarrufu kapali: aciksa baglanti ara ara kopuyordu
  WiFi.setSleep(false);
  WiFi.setAutoReconnect(true);

  // Cihaz kimligi: kartin fabrikada yazilmis Wi-Fi MAC adresi. WiFi.macAddress()
  // Wi-Fi baslamadan 000000000000 dondurdugu icin dogrudan donanimdan okunur.
  uint8_t mac[6];
  esp_read_mac(mac, ESP_MAC_WIFI_STA);
  char macMetni[13];
  snprintf(macMetni, sizeof(macMetni), "%02X%02X%02X%02X%02X%02X", mac[0], mac[1], mac[2], mac[3], mac[4], mac[5]);
  cihazKimligi = macMetni;

  // Kayitli Wi-Fi (kurulum sayfasindan secilen), yoksa varsayilan ag
  Preferences wifiHafiza;
  wifiHafiza.begin("wifi", false);
  wifiAdi = wifiHafiza.getString("ssid", VARSAYILAN_SSID);
  wifiSifresi = wifiHafiza.getString("sifre", VARSAYILAN_SIFRE);
  bool portalIstendi = wifiHafiza.getBool("portal", false);
  if (portalIstendi) {
    wifiHafiza.putBool("portal", false);
  }
  wifiHafiza.end();

  // BOOT 5 sn ile istendiyse ya da hic ag kaydedilmemisse kurulum sayfasi acilir
  if (portalIstendi || wifiAdi.length() == 0) {
    wifiKurulumPortali();
  }

  Serial.println("Wi-Fi baglantisi kuruluyor");

  // Once ana ag, bulunamazsa yedek aglar (her biri en fazla 20 sn)
  for (int ag = 0; ag <= YEDEK_AG_SAYISI && WiFi.status() != WL_CONNECTED; ag++) {
    if (ag > 0) WiFi.disconnect(false);
    agiDene(ag);
    int deneme = 0;
    while (WiFi.status() != WL_CONNECTED && deneme < 40) {
      delay(500);
      Serial.print(".");
      deneme++;
    }
    Serial.println();
  }

  Serial.println();

  if (WiFi.status() == WL_CONNECTED) {

    Serial.println("WI-FI BAGLANTISI BASARILI!");

  } else {

    // Etkin nokta henuz acik degil olabilir: kart beklemeden calismaya baslar,
    // loop() 10 sn'de bir yeniden dener. Baska ag icin BOOT 5 sn.
    Serial.print("Wi-Fi BAGLANTISI YOK (");
    Serial.print(wifiAdi);
    Serial.println("), arka planda denenmeye devam edecek.");
    Serial.println("Baska bir aga gecmek icin BOOT dugmesini 5 sn basili tut.");
  }


  // Eslesme kodu: kalici hafizadan (ilk acilista bir kez uretilir)
  kodYukleVeyaOlustur();

  // Sulama esikleri: kalici hafizadan (yoksa %40)
  esikYukle();

  cihazBilgileriniYazdir();

  // Ilk sensor olcumleri
  sensorleriOku();

  sensorVerileriniYazdir();

  // HTTP sunucusu
  server.on("/veri", HTTP_GET, veriGonder);

  server.begin();

  Serial.println("Web sunucusu baslatildi!");
  Serial.println("Veri adresi: /veri");

  // Firebase bulut baglantisi (ayri gorev, cekirdek 0)
  komutKuyrugu = xQueueCreate(8, sizeof(BulutKomutu));
  bulutVerisiniHazirla();
  xTaskCreatePinnedToCore(bulutGorevi, "bulut", 16384, nullptr, 1, nullptr, 0);

  mobilUygulamaBilgileriniYazdir();
}

// =====================================
// 17. LOOP
// =====================================

void loop() {

  // Sulama Wi-Fi'dan bagimsiz calisir: baglanti koparsa da
  // hedef nem / 60 sn sinirinda vana ve pompa kapanir.
  sulamaTakibi();

  // BOOT 5 sn: Wi-Fi kurulum sayfasi (baglanti yokken de calisir)
  sifirlamaDugmesiniKontrolEt();

  if (WiFi.status() == WL_CONNECTED) {

    if (wifiKopmaZamani != 0) {
      Serial.print("Wi-Fi baglandi. IP: ");
      Serial.println(WiFi.localIP());
    }

    wifiKopmaZamani = 0;

    server.handleClient();

    // Buluttan gelen komutlar (bulut gorevi kuyruga koyar)
    BulutKomutu k;

    while (komutKuyrugu != nullptr && xQueueReceive(komutKuyrugu, &k, 0) == pdTRUE) {
      komutIsle(String(k.id), String(k.govde));
    }

    // Eslesme bilgileri sensor ciktilari arasinda kaybolmasin
    static unsigned long kodYazmaZamani = 0;

    if (millis() - kodYazmaZamani >= 10000) {

      kodYazmaZamani = millis();

      mobilUygulamaBilgileriniYazdir();
    }

  } else {

    // Wi-Fi yok/koptu: 10 sn'de bir bastan baglan (reconnect() etkin nokta
    // kapanip acildiginda takilabiliyor). 10 dk boyunca gelmezse, sulama
    // yoksa kart yeniden baslatilir.
    static unsigned long sonDeneme = 0;

    if (wifiKopmaZamani == 0) {
      wifiKopmaZamani = millis();
      sonDeneme = millis();
      Serial.println("Wi-Fi yok, yeniden baglaniliyor...");
    }

    if (millis() - sonDeneme >= WIFI_DENEME_ARALIGI_MS) {
      sonDeneme = millis();
      WiFi.disconnect(false);
      // Her denemede siradaki aga gecilir: ana ag kapaliysa telefon denenir
      agiDene(denenenAg + 1);
    }

    if (millis() - wifiKopmaZamani >= 600000UL && sulananBitki == 0) {
      ESP.restart();
    }
  }

  static unsigned long oncekiZaman = 0;

  if (millis() - oncekiZaman >= 1000) {

    oncekiZaman = millis();

    // Sulama surerken olcum sulamaTakibi() icinde 500 ms'de bir yapilir
    if (sulananBitki == 0) {

      sensorleriOku();

      otomatikSulamaKarari();
    }

    sensorVerileriniYazdir();

    bulutVerisiniHazirla();
  }
}
