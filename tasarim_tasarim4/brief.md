# Brief · Tasarım4 · Maskotlu yeni kimlik

```
Ad:                 Akıllı Bitki (çalışma adı; uygulama adı henüz kesinleşmedi)
Platform:           mobil (Flutter, Android öncelikli), tasarım tuvali 390×844
Kullanıcı:          Evinde 3–10 saksı bitkisi olan, bitkisini sık sık unutan ya da
                    hasta bitkisi için ne yapacağını bilmeyen 18–35 yaş arası kişi;
                    akşam işten dönünce telefona 30 sn bakıp "bugün ne yapmalıyım" diyor.
İş (JTBD):          Bitkilerimi canlı tut: ne zaman sulayacağımı, hastalığını ve bakımını
                    bana söylesin; ben de yaptığımı işaretleyeyim.
Birincil eylem:     Bugünkü bakımı yapıp işaretlemek (sulandı / ilaçlandı / fotoğraf).
Duygusal hedef:     sevimli · güven veren · ödüllendirici
Kısıtlar:           Flutter'da gerçekten kodlanabilir olmalı (Lottie/Rive yok varsay;
                    maskot vektör + basit dönüşüm animasyonu). Türkçe arayüz.
Durumlar:           boş (bitki yok) · yükleniyor (yapay zekâ analiz) · hata (sunucu yok) ·
                    başarı (sulandı / iyileşti) · özel: susuz bitki, hasta bitki
Başarı ölçütü:      Kullanıcı 30 sn içinde bugünkü işi görür, maskotu ilk bakışta sever ve
                    ertesi gün uygulamayı maskot için de açar (Duolingo baykuşu etkisi).
```

## Ürünün gerçek özellikleri (uydurma özellik ekleme)

- Bitkilerim listesi; her bitkinin toprak nemi (ESP32 sensöründen %), son sulama, sağlık puanı (0–100).
- Fotoğraftan **bitki tanıma** (47 tür) ve **hastalık teşhisi** (16 sınıf; iki yapay zekâ modeli, % güven).
- **Tedavi takibi**: teşhisten sonra günlük adım ve önce/sonra fotoğrafı.
- **Akıllı sulama**: ESP32 + pompa; nem eşiğin altına düşünce otomatik sulama; elle "Şimdi sula".
- **Bakım takvimi**: hangi gün sulandı, gübrelendi, tedavi yapıldı.
- **Filiz**: yapay zekâ bitki asistanı (sohbet, sesli soru, fotoğraflı soru).
- Haftalık rapor, hava durumu uyarıları, aile paylaşımı, tatil modu.

Gerçek içerik örnekleri: "Aloe Vera · %38 nem · 3 gün önce sulandı", "Pothos · sağlık 82",
"Deve tabanı (Monstera)", "Yaprak lekesi · %81 güven", "Kök çürüklüğü riski", "Salı 14 Ekim".

## Profil sabitleri (üç yönde de aynı)

- **Maskot = Filiz.** Uygulamanın asistanının adı zaten Filiz; maskot onun yüzü olur.
  Çekirdek kimlik (her yönde korunur): **yeşil, tohum/filiz bedenli küçük bir yaratık,
  kocaman yuvarlak gözler, başında tek bir filiz (iki yaprak)**. Yönler bunu kendi
  dilinde çizer (kil, çıkartma, el çizimi…) ve ona farklı **rol ve davranış** verir.
- Maskot **duygusal durum taşır**: bitkiler iyiyse mutlu, biri susuzsa endişeli/susamış,
  hastalık varsa dikkatli/doktor, sulama yapılınca sevinç. Bu, ürünün imza mekaniği.
- Referans: `referans/maskot.png` (başkasının "Plopp" karakteri). **Kopyalanmaz.**
  Alınacak ilke: ekran yüzeyinin kendisinin karakterin yüzü/bedeni olması, karakterin
  kartın kenarından "bakması", kalın kaş + büyük göz ile ifade. Plopp'un lime rengi,
  yüz oranları, iki nokta burnu ve sarı-yeşil tonu birebir alınmaz.
- Diğer referanslar: `referans/img1.png` (sıcak illüstrasyonlu sağlık uygulaması, pastel
  kart ızgarası, takvim noktaları), `referans/img3.png` (her günün bir papatya yüzü olduğu
  ruh hâli takvimi, altta çayır manzarası). Kullanıcı bu takvim fikrini önceden de sevdi.

## Kullanıcının bilinen tercihleri

- Arka plana bulanık fotoğraf + kalın beyaz cam kenar + her yerde yumuşak gölge
  **göz yordu** — bunları kullanma.
- Daha önce reddedilenler: "sevimli Filiz maskotu" ilk denemesi (oransız, sıradan) ve
  sohbet sayfası tasarımları ("inanılmaz kötü"). Bu yüzden maskot gerçekten iyi çizilmeli:
  net silüet, tutarlı oran, ifade sistemi (en az 5 ifade).
- "Yapay zekâ yapımı belli olmasın, 10.000 $'lık profesyonel tasarımcı işi gibi olsun."

## Teslim edilecek ekranlar (her yön)

1. **Tanışma / açılış**: Filiz kendini tanıtır (onboarding'in ilk ekranı).
2. **Ana sayfa · Bugün**: bugünkü işler + bitkiler + Filiz'in o günkü ruh hâli.
3. **Teşhis/tanıma sonucu**: fotoğraf analizi bitince Filiz sonucu "sunar" (hasta bitki örneği).
4. **Bakım takvimi / seri**: ayın günleri + ödül/seri hissi.
5. **Maskot sayfası**: Filiz'in ifade seti (en az 5: mutlu, susamış/endişeli, doktor/dikkatli,
   sevinç/kutlama, uykulu/boş durum) ve kullanım kuralları.
```
