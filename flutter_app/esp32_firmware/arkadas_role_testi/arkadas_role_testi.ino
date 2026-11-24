// Arkadaşın kartındaki orijinal program (röle sırası testi).
// Kartı geri verirken bu dosyayı Arduino IDE ile yeniden yükle.
const int POMPA_ROLE = 26;
const int VANA1_ROLE = 27;
const int VANA2_ROLE = 14;

// Röleler HIGH sinyaliyle aktif oluyorsa
const int ROLE_ACIK = HIGH;
const int ROLE_KAPALI = LOW;

void setup() {
  pinMode(POMPA_ROLE, OUTPUT);
  pinMode(VANA1_ROLE, OUTPUT);
  pinMode(VANA2_ROLE, OUTPUT);

  // Başlangıçta hepsi kapalı
  digitalWrite(POMPA_ROLE, ROLE_KAPALI);
  digitalWrite(VANA1_ROLE, ROLE_KAPALI);
  digitalWrite(VANA2_ROLE, ROLE_KAPALI);
}

void loop() {
  // 1. vana açılır, pompa çalışır
  digitalWrite(VANA2_ROLE, ROLE_KAPALI);
  digitalWrite(VANA1_ROLE, ROLE_ACIK);
  digitalWrite(POMPA_ROLE, ROLE_ACIK);

  delay(5000);

  // 1. vana kapanır, 2. vana açılır
  digitalWrite(VANA1_ROLE, ROLE_KAPALI);
  digitalWrite(VANA2_ROLE, ROLE_ACIK);
  digitalWrite(POMPA_ROLE, ROLE_ACIK);

  delay(5000);

  // İkinci vana kapanır, pompa durur
  digitalWrite(VANA2_ROLE, ROLE_KAPALI);
  digitalWrite(POMPA_ROLE, ROLE_KAPALI);

  delay(1000);
}
