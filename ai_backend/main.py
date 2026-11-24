from pathlib import Path
import shutil
import uuid

from dotenv import load_dotenv
from fastapi import FastAPI, File, HTTPException, UploadFile

# Tanıma/hastalık modelleri (torch) ilk istekte yüklenir; böylece sohbet ucu
# model kütüphaneleri olmadan da çalışabilir ve sunucu daha hızlı açılır.


# GOOGLE_API_KEY gibi gizli ayarlar ai_backend/.env dosyasından okunur (git'e girmez).
load_dotenv(Path(__file__).resolve().parent / ".env")

app = FastAPI()

BASE_DIR = Path(__file__).resolve().parent
TEMP_DIR = BASE_DIR / "temp"
TEMP_DIR.mkdir(exist_ok=True)


def _temp_path(file: UploadFile) -> Path:
    # İstemcinin gönderdiği dosya adı güvenilmez (../ içerebilir) ve
    # eşzamanlı isteklerde çakışabilir; yalnızca uzantıyı koruyup
    # benzersiz bir ad üretiyoruz.
    suffix = Path(file.filename or "").suffix.lower()
    if suffix not in {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".heic"}:
        suffix = ".jpg"
    return TEMP_DIR / f"{uuid.uuid4().hex}{suffix}"


# ============================================================
# ANA SAYFA
# ============================================================

@app.get("/")
def home():
    return {
        "message": "Akıllı Bitki AI Backend Çalışıyor!"
    }


# ============================================================
# 🌿 BİTKİ TANIMA
# MEVCUT SİSTEM - DOKUNMUYORUZ
# ============================================================

@app.post("/predict")
async def predict(file: UploadFile = File(...)):

    image_path = _temp_path(file)

    try:

        with image_path.open("wb") as buffer:
            shutil.copyfileobj(
                file.file,
                buffer
            )

        from predict import predict_image

        result = predict_image(
            str(image_path)
        )

        return result

    except Exception as exc:

        raise HTTPException(
            status_code=500,
            detail=str(exc)
        ) from exc

    finally:

        if image_path.exists():
            image_path.unlink(
                missing_ok=True
            )


# ============================================================
# 🌱 HASTALIK TESPİTİ
# ResNet50 %75 + EfficientNet %25
# ============================================================

@app.post("/predict-disease")
async def predict_disease(
    file: UploadFile = File(...)
):

    image_path = _temp_path(file)

    try:

        with image_path.open("wb") as buffer:
            shutil.copyfileobj(
                file.file,
                buffer
            )

        from disease_predict import predict_disease_image

        result = predict_disease_image(
            str(image_path)
        )

        return result

    except Exception as exc:

        raise HTTPException(
            status_code=500,
            detail=str(exc)
        ) from exc

    finally:

        if image_path.exists():
            image_path.unlink(
                missing_ok=True
            )


# ============================================================
# 💬 FİLİZ SOHBET ASİSTANI
# LangGraph + LangChain + Gemini
# ============================================================

@app.post("/chat")
def filiz_chat(request: dict):

    # Sohbet paketleri ayrı yüklenir; kurulu değilse tanıma/hastalık uçları yine çalışır.
    # .env sunucu açıkken düzenlenmiş olabilir; anahtarı her istekte yeniden oku.
    load_dotenv(BASE_DIR / ".env", override=True)

    try:
        from filiz_chat import ChatRequest, MissingApiKey, chat, is_invalid_api_key
    except ImportError as exc:
        raise HTTPException(
            status_code=503,
            detail=f"Sohbet bileşenleri kurulu değil: {exc.name}"
        ) from exc

    try:
        req = ChatRequest.model_validate(request)
    except Exception as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc

    try:
        return chat(req).model_dump()

    except MissingApiKey as exc:
        raise HTTPException(status_code=503, detail=str(exc)) from exc

    except Exception as exc:
        if is_invalid_api_key(exc):
            raise HTTPException(
                status_code=503,
                detail="Gemini API anahtarı geçersiz (ai_backend/.env içindeki GOOGLE_API_KEY'i kontrol edin)"
            ) from exc
        print(f"[chat] {type(exc).__name__}: {exc}", flush=True)
        raise HTTPException(
            status_code=502,
            detail=f"Çiko yanıt veremedi: {type(exc).__name__}"
        ) from exc



# ============================================================
# 📡 ESP32 KÖPRÜSÜ (ngrok için)
# Uygulama tek bir genel adres (ngrok) kullanır: /esp/eslestir, /esp/durum,
# /esp/blink istekleri bu bilgisayardaki esp_server'a (port 8000) aktarılır.
# Kart esp_server'a yerel ağdan (192.168.137.1:8000) bağlı kalır.
# ============================================================

import httpx
from fastapi import Request
from fastapi.responses import Response

ESP_SUNUCU = "http://127.0.0.1:8000"
_ESP_YOLLARI = {"eslestir", "durum", "blink"}


@app.post("/esp/{yol}")
async def esp_kopru(yol: str, request: Request):
    if yol not in _ESP_YOLLARI:
        raise HTTPException(404, "Bilinmeyen ESP komutu.")
    try:
        async with httpx.AsyncClient(timeout=15) as c:
            r = await c.post(
                f"{ESP_SUNUCU}/{yol}",
                content=await request.body(),
                headers={"Content-Type": "application/json"},
            )
    except httpx.HTTPError:
        raise HTTPException(503, "ESP32 sunucusu (port 8000) çalışmıyor.")
    return Response(r.content, status_code=r.status_code, media_type="application/json")
