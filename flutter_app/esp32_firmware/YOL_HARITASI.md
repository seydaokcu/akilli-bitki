# Pompa testi yol haritası

Kartına yeni bir program yükleyip pompayı Erdem'in telefonundan, internet üzerinden açıp kapatacağız. Kablolara dokunmuyorsun; her şey kartındaki mevcut bağlantıyla çalışıyor. Toplam yarım saat kadar sürer.

| Senin işin | Erdem'in işi | Sonunda |
|---|---|---|
| Programı yüklemek, kartı Wi-Fi'a bağlamak, iki bilgiyi Erdem'e göndermek | O iki bilgiyi uygulamaya girip pompayı açıp kapatmak | Kendi programını geri yüklersin; kart aldığın gibi olur |

> [!CAUTION]
> **Bu kartta yalnız `pompa_testi` programını kullan.** Klasördeki `akilli_bitki` programı başka bir kablo düzeni için yazıldı; senin kartında açılır açılmaz pompayı çalıştırabilir.

Kodlar bu klasörde:

| Klasör | Ne işe yarar |
|---|---|
| [`pompa_testi/`](pompa_testi/) | Yükleyeceğin program: [`pompa_testi.ino`](pompa_testi/pompa_testi.ino) ve [`config.h`](pompa_testi/config.h) |
| [`arkadas_role_testi/`](arkadas_role_testi/) | Senin orijinal programın; kartı geri getirmek için |
| [`cip_bilgisi/`](cip_bilgisi/) | İsteğe bağlı; yalnız çip bilgisini yazar |

---

## 0. Önce mevcut programınla pompayı dene · 5 dk

Kartındaki programı değiştirmeden kartı çalıştır. Röleler sırayla tıklamalı, pompa 5'er saniye dönmeli. Bu, kabloların doğru olduğunu gösterir; yeni program da aynı kabloları aynı şekilde kullanacak.

| ESP32 pini | Röle girişi | Ne bağlı |
|---|---|---|
| GPIO26 | IN1 | Pompa |
| GPIO27 | IN2 | Vana 1 |
| GPIO14 | IN3 | Vana 2 |

Röleler HIGH sinyaliyle çeker. Pompa ve vanalar kendi güç kaynağından, röle üzerinden beslenir. **Kablolar aynen kalsın.**

✅ **Doğru gidiyor:** röleler tıklıyor ve pompa dönüyor. Dönmüyorsa önce bunu çöz; yeni program da dönmez.

## 1. Arduino IDE'yi hazırla · 10 dk, bir kez

1. **Tools → Board → Boards Manager**: "esp32" ara, **esp32 by Espressif Systems**'i kur.
2. **Tools → Manage Libraries**: **WiFiManager** (tzapu) ve **ArduinoJson** (Benoit Blanchon) kur.
3. **Tools → Board**: **ESP32 Dev Module**.
4. Kartı USB ile tak, **Tools → Port**'tan beliren portu seç (örneğin COM3).

✅ **Doğru gidiyor:** Port menüsünde kartın portu görünüyor. Görünmüyorsa kablo yalnız şarj ediyordur; başka kablo dene.

## 2. Programı hazırla · 3 dk

1. Bilgisayarında `pompa_testi` adında bir klasör aç. **Klasörün adı tam olarak bu olmalı.**
2. İçine iki dosya koy: [`pompa_testi.ino`](pompa_testi/pompa_testi.ino) ve [`config.h`](pompa_testi/config.h). GitHub'da dosyayı açıp sağ üstteki kopyala düğmesiyle al, Not Defteri'ne yapıştırıp bu adlarla kaydet. (Ya da depoyu indirip `pompa_testi` klasörünü doğrudan kullan.)
3. Arduino IDE'de **File → Open** ile `pompa_testi.ino`'yu aç. Üstte iki sekme görmelisin.

Kendi programın [`arkadas_role_testi.ino`](arkadas_role_testi/arkadas_role_testi.ino) olarak duruyor; kaybolmaz.

## 3. Yükle · 2 dk

Sol üstteki **→ (Upload)** düğmesine bas. Altta açılan Output penceresinde yükleme başında kartın kimliği yazar:

```
Connecting....
Chip is ESP32-D0WD-V3 (revision v3.1)
MAC: 24:6f:28:a1:b2:c3
Writing at 0x00010000... (100 %)
Hard resetting via RTS pin...
```

✅ **Doğru gidiyor:** "Hard resetting" yazdı. "Connecting…" takılırsa kartın **BOOT** düğmesine basılı tut, ilerleyince bırak.

## 4. Kartı Wi-Fi'a bağla · 3 dk

1. Sağ üstteki büyüteçle **Serial Monitor**'ü aç, sağ alttan hızı **115200** yap.
2. Telefonunun Wi-Fi listesinde **AkilliBitki-XXXX** ağına bağlan.
3. Açılan sayfada (açılmazsa tarayıcıya `192.168.4.1` yaz) **Configure WiFi**'a dokun, evinin Wi-Fi'ını seç, şifresini gir, **Save**.

> [!WARNING]
> **ESP32 yalnız 2,4 GHz Wi-Fi'ı görür.** Modemin adı "…_5G" olan ağını listede bulamazsın; 2,4 GHz olanı seç. Hiçbiri görünmüyorsa telefonundan bir hotspot açıp onu seçebilirsin.

✅ **Doğru gidiyor:** Serial Monitor'de sırayla `Baglandi: 192.168.x.x` ve `Cihaz buluta kaydedildi.` yazdı.

## 5. İki bilgiyi Erdem'e gönder · 1 dk

"Cihaz buluta kaydedildi." satırının hemen altında şu kutu var. Bu iki satırı (ya da ekranın fotoğrafını) Erdem'e gönder:

```
========================================
 Akilli Bitki - pompa testi
 Cihaz kimligi : 246F28A1B2C3
 Eslesme kodu  : K7QM4XRP
========================================
```

Kutuyu kaçırdıysan kartın **EN** düğmesine bir kez bas; kart yeniden başlar ve kutuyu tekrar yazar. Kod her açılışta aynıdır. (Yukarıdaki değerler örnek; seninkiler farklı olacak.)

> [!WARNING]
> **Eşleşme kodunu yalnız Erdem'le paylaş.** Kodu bilen, karta ilk sahip çıkan olur.

## 6. Pompayı telefondan dene · 5 dk, Erdem'le birlikte

Erdem uygulamada kartı ekleyip "Pompayı aç"a basacak. Sen Serial Monitor'e ve pompaya bak:

```
Komut geldi: pompa on
>>> POMPA ACILDI (GPIO26 = HIGH)
... en fazla 60 saniye sonra ya da Erdem kapatınca:
Komut geldi: pompa off
>>> POMPA KAPANDI (GPIO26 = LOW)
```

- Basıştan en fazla **2–3 saniye** sonra pompa rölesi tıklar ve pompa döner.
- Pompa en fazla **60 saniye** açık kalır; sonra kart onu kendisi kapatır.
- Bu testte vanalar kapalı kalır, yalnız pompa çalışır. Pompan çıkışı kapalıyken çalışmayı sevmiyorsa `pompa_testi.ino`'da `POMPA_ILE_VANA = 0` satırını `1` yap: pompa 1. vanayla birlikte açılır.

> [!TIP]
> İlk denemede hortumu boş bir kovaya koy.

✅ **Bitti:** Erdem'in telefonundan basınca pompa döndü ve kapattığında durdu.

## 7. Kartını eski hâline getir · 3 dk

1. Erdem uygulamadan **Cihazı kaldır** desin.
2. Wi-Fi şifreni karttan sil: kartı **BOOT** düğmesine basılı tutarak USB'ye tak, 3 saniye bekle. Serial Monitor'de `Wi-Fi ayarlari silindi.`
3. [`arkadas_role_testi`](arkadas_role_testi/arkadas_role_testi.ino) klasörünü aç, kendi programını yükle. Röleler yine 5'er saniyelik sırayla çalışır.

---

## Sorun çıkarsa

| Ne görüyorsun | Ne yapmalı |
|---|---|
| Derlerken "WiFiManager.h: No such file" | 1. adımdaki kütüphaneleri kur. |
| "config.h: No such file" | `config.h`, `pompa_testi.ino` ile aynı klasörde olmalı. |
| Port yok | Başka bir USB kablo dene; olmazsa kartın USB çipine göre CP210x ya da CH340 sürücüsünü kur. |
| AkilliBitki ağı çıkmıyor | Kart daha önce bir Wi-Fi'a bağlandıysa onu dener. 3 dakika bekle ya da BOOT ile açıp ayarları sil. |
| "Firebase giris hatasi" | Kartın bağlandığı Wi-Fi internete çıkmıyor. Başka ağ ya da telefon hotspot'u dene. |
| "Kayit reddedildi" | Bu kart daha önce başka bir kodla kaydedilmiş. Erdem'e yaz; eski kaydı siler. |
| Komut geliyor ama pompa dönmüyor | Serial'da "POMPA ACILDI" varsa sorun kabloda ya da pompanın gücünde: 0. adıma dön. |

Aynı yol haritasının tarayıcıda açılan hâli: [`YOL_HARITASI.html`](YOL_HARITASI.html) (indirip açman gerekir; GitHub HTML'i sayfa olarak göstermez).
