// Çip bilgilerini Serial Monitor'e (115200) yazar.
// Dikkat: bunu yüklemek karttaki programı siler. Hiçbir şey silmeden okumak için
// esptool kullanın: python -m esptool --port COM3 read_mac / flash_id
#include <WiFi.h>

void setup() {
  Serial.begin(115200);
  delay(1000);
  WiFi.mode(WIFI_STA);  // MAC ancak Wi-Fi başlatılınca okunur

  String mac = WiFi.macAddress();
  String kimlik = mac;
  kimlik.replace(":", "");

  Serial.println();
  Serial.println("===== Cip bilgileri =====");
  Serial.printf("Model         : %s (revizyon %d)\n", ESP.getChipModel(), ESP.getChipRevision());
  Serial.printf("Cekirdek      : %d, %d MHz\n", ESP.getChipCores(), ESP.getCpuFreqMHz());
  Serial.printf("Flash boyutu  : %u MB\n", ESP.getFlashChipSize() / (1024 * 1024));
  Serial.println("MAC adresi    : " + mac);
  Serial.println("Cihaz kimligi : " + kimlik);
  Serial.println("=========================");
}

void loop() {}
