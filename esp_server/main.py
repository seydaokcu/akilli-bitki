"""
Akıllı Bitki - ESP32 köprü sunucusu (yerel ağ, ilk sürüm)

Akış:
  1) ESP32 Wi-Fi'a bağlanınca  ws://<bu-bilgisayar>:8000/ws/cihaz  adresine bağlanır ve
     {"tip": "kayit", "cihazKimligi": "...", "eslesmeKodu": "..."} gönderir.
  2) WebSocketManager bunu  (cihazKimligi, eslesmeKodu) -> websocket  olarak tutar.
  3) Mobil uygulama  POST /eslestir  ile kodları doğrular,
     POST /blink  ile karta {"komut": "blink", "sayi": N} gönderir,
     POST /durum  ile kartın son sensör ölçümünü (nem 1, nem 2, depo) alır.
     POST /sula   ile bir bitkiyi elle sular   -> {"komut": "sula", "bitki": 1|2},
     POST /durdur ile sulamayı durdurur        -> {"komut": "durdur"},
     POST /esik   ile sulama eşiğini değiştirir -> {"komut": "esik", "bitki": 1|2, "deger": 5-95}.
     Kart ölçümleri saniyede bir {"tip": "veri", ...} olarak gönderir; sulama
     başlayıp bittiğinde {"tip": "sulama", "olay": "basladi"|"bitti", ...} yollar.
  4) ESP32 LED'i yakıp söndürür ve {"tip": "cevap", "komut": "blink", "durum": "tamam"} döner.

Çalıştırma:
  uvicorn main:app --host 0.0.0.0 --port 8000
"""

import asyncio
import json
import logging
from dataclasses import dataclass, field
from datetime import datetime

from fastapi import FastAPI, HTTPException, WebSocket, WebSocketDisconnect
from pydantic import BaseModel, Field

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("esp_server")


def _kimlik(s: str) -> str:
    """MAC biçimini sadeleştirir: '68:09:47:59:b1:18' -> '68094759B118'."""
    return "".join(ch for ch in s.upper() if ch.isalnum())


def _kod(s: str) -> str:
    return "".join(s.upper().split())


@dataclass
class Baglanti:
    ws: WebSocket
    cihaz_kimligi: str
    eslesme_kodu: str
    ip: str
    baglandi: datetime = field(default_factory=datetime.now)
    # Kartın komutlara verdiği cevaplar bu kuyruğa düşer.
    cevaplar: asyncio.Queue = field(default_factory=asyncio.Queue)
    # Kartın gönderdiği son sensör ölçümü ve zamanı.
    son_veri: dict | None = None
    son_veri_zamani: datetime | None = None
    # Kartın bildirdiği son sulama olayı (başladı / bitti) ve zamanı.
    son_sulama: dict | None = None


class WebSocketManager:
    """cihazKimligi -> Baglanti. Eşleşme kodu da bağlantıda saklanır ve her istekte doğrulanır."""

    def __init__(self) -> None:
        self.cihazlar: dict[str, Baglanti] = {}

    def ekle(self, b: Baglanti) -> None:
        eski = self.cihazlar.get(b.cihaz_kimligi)
        if eski is not None and eski.ws is not b.ws:
            log.info("Cihaz %s yeniden bağlandı; eski bağlantı bırakıldı.", b.cihaz_kimligi)
        self.cihazlar[b.cihaz_kimligi] = b

    def cikar(self, ws: WebSocket) -> None:
        for k, b in list(self.cihazlar.items()):
            if b.ws is ws:
                del self.cihazlar[k]
                log.info("Cihaz ayrıldı: %s", k)

    def bul(self, cihaz_kimligi: str, eslesme_kodu: str) -> Baglanti:
        b = self.cihazlar.get(_kimlik(cihaz_kimligi))
        if b is None:
            raise HTTPException(404, "Cihaz sunucuya bağlı değil. Kart açık ve aynı ağda mı?")
        if b.eslesme_kodu != _kod(eslesme_kodu):
            raise HTTPException(403, "Eşleşme kodu yanlış.")
        return b

    async def gonder(self, b: Baglanti, mesaj: dict, bekle: float = 5.0) -> dict | None:
        """Karta mesaj yollar ve (varsa) cevabını bekler."""
        while not b.cevaplar.empty():
            b.cevaplar.get_nowait()
        await b.ws.send_text(json.dumps(mesaj))
        try:
            return await asyncio.wait_for(b.cevaplar.get(), timeout=bekle)
        except asyncio.TimeoutError:
            return None


manager = WebSocketManager()
app = FastAPI(title="Akıllı Bitki ESP32 Sunucusu")


@app.get("/")
def kok():
    return {"durum": "calisiyor", "bagliCihazSayisi": len(manager.cihazlar)}


@app.get("/cihazlar")
def cihazlar():
    """Test için: bağlı kartlar (eşleşme kodu gösterilmez)."""
    return [
        {"cihazKimligi": b.cihaz_kimligi, "ip": b.ip, "baglandi": b.baglandi.isoformat(timespec="seconds")}
        for b in manager.cihazlar.values()
    ]


class EslesmeIstegi(BaseModel):
    cihazKimligi: str
    eslesmeKodu: str


class BlinkIstegi(EslesmeIstegi):
    sayi: int = 5


class SulaIstegi(EslesmeIstegi):
    bitki: int = Field(ge=1, le=2)


class EsikIstegi(EslesmeIstegi):
    # bitki verilmezse iki bitkinin eşiği birden değişir
    bitki: int | None = Field(default=None, ge=1, le=2)
    deger: int = Field(ge=5, le=95)


@app.post("/eslestir")
def eslestir(istek: EslesmeIstegi):
    b = manager.bul(istek.cihazKimligi, istek.eslesmeKodu)
    log.info("Eşleşme doğrulandı: %s", b.cihaz_kimligi)
    return {"eslesti": True, "cihazKimligi": b.cihaz_kimligi, "ip": b.ip}


@app.post("/blink")
async def blink(istek: BlinkIstegi):
    b = manager.bul(istek.cihazKimligi, istek.eslesmeKodu)
    sayi = max(1, min(istek.sayi, 20))
    log.info("Blink komutu -> %s (%d kez)", b.cihaz_kimligi, sayi)
    try:
        cevap = await manager.gonder(b, {"komut": "blink", "sayi": sayi})
    except Exception as e:  # bağlantı tam o anda koptuysa
        manager.cikar(b.ws)
        raise HTTPException(503, f"Karta gönderilemedi: {e}")
    return {"gonderildi": True, "kartCevabi": cevap}


async def _komut_gonder(b: Baglanti, mesaj: dict) -> dict:
    """Komutu karta yollar; kart cevap vermezse 504, hata dönerse 409 verir."""
    log.info("%s komutu -> %s %s", mesaj.get("komut"), b.cihaz_kimligi, mesaj)
    try:
        cevap = await manager.gonder(b, mesaj)
    except Exception as e:  # bağlantı tam o anda koptuysa
        manager.cikar(b.ws)
        raise HTTPException(503, f"Karta gönderilemedi: {e}")
    if cevap is None:
        raise HTTPException(504, "Komut gönderildi ama kart 5 sn içinde cevap vermedi.")
    if cevap.get("durum") != "tamam":
        raise HTTPException(409, f"Kart komutu reddetti: {cevap.get('mesaj', 'bilinmeyen hata')}")
    return {"gonderildi": True, "kartCevabi": cevap}


@app.post("/sula")
async def sula(istek: SulaIstegi):
    """Bitkiyi hedef neme kadar (en fazla 60 sn) sular."""
    b = manager.bul(istek.cihazKimligi, istek.eslesmeKodu)
    return await _komut_gonder(b, {"komut": "sula", "bitki": istek.bitki})


@app.post("/durdur")
async def durdur(istek: EslesmeIstegi):
    """Vana ve pompayı hemen kapatır."""
    b = manager.bul(istek.cihazKimligi, istek.eslesmeKodu)
    return await _komut_gonder(b, {"komut": "durdur"})


@app.post("/esik")
async def esik(istek: EsikIstegi):
    """Sulama eşiğini (%5-%95) değiştirir; kart kalıcı hafızaya yazar."""
    b = manager.bul(istek.cihazKimligi, istek.eslesmeKodu)
    mesaj: dict = {"komut": "esik", "deger": istek.deger}
    if istek.bitki is not None:
        mesaj["bitki"] = istek.bitki
    return await _komut_gonder(b, mesaj)


@app.post("/durum")
def durum(istek: EslesmeIstegi):
    """Kartın son sensör ölçümü: bitki1Nem, bitki2Nem (%), depoDoluluk (% ya da null)."""
    b = manager.bul(istek.cihazKimligi, istek.eslesmeKodu)
    if b.son_veri is None:
        return {"veriVar": False}
    yas = (datetime.now() - b.son_veri_zamani).total_seconds()
    return {"veriVar": True, "saniyeOnce": round(yas, 1), **b.son_veri, "sonSulama": b.son_sulama}


@app.websocket("/ws/cihaz")
async def cihaz_ws(ws: WebSocket):
    await ws.accept()
    ip = ws.client.host if ws.client else "?"
    log.info("WebSocket açıldı: %s", ip)
    baglanti: Baglanti | None = None
    try:
        while True:
            metin = await ws.receive_text()
            try:
                veri = json.loads(metin)
            except json.JSONDecodeError:
                log.warning("Geçersiz mesaj (%s): %s", ip, metin)
                continue

            tip = veri.get("tip")
            if tip == "kayit":
                kimlik = _kimlik(str(veri.get("cihazKimligi", "")))
                kod = _kod(str(veri.get("eslesmeKodu", "")))
                if not kimlik or not kod:
                    await ws.send_text(json.dumps({"tip": "hata", "mesaj": "cihazKimligi ve eslesmeKodu gerekli"}))
                    continue
                baglanti = Baglanti(ws=ws, cihaz_kimligi=kimlik, eslesme_kodu=kod, ip=str(veri.get("ipAdresi") or ip))
                manager.ekle(baglanti)
                log.info("Cihaz kaydedildi: kimlik=%s kod=%s ip=%s", kimlik, kod, baglanti.ip)
                await ws.send_text(json.dumps({"tip": "kayit_tamam"}))
            elif tip == "veri" and baglanti is not None:
                baglanti.son_veri = {k: v for k, v in veri.items() if k != "tip"}
                baglanti.son_veri_zamani = datetime.now()
            elif tip == "sulama" and baglanti is not None:
                baglanti.son_sulama = {
                    **{k: v for k, v in veri.items() if k != "tip"},
                    "zaman": datetime.now().isoformat(timespec="seconds"),
                }
                log.info("Sulama olayı (%s): %s", baglanti.cihaz_kimligi, baglanti.son_sulama)
            elif tip == "cevap" and baglanti is not None:
                await baglanti.cevaplar.put(veri)
            else:
                log.info("Karttan mesaj (%s): %s", ip, veri)
    except WebSocketDisconnect:
        pass
    finally:
        manager.cikar(ws)
