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


# ESP32 kartı artık doğrudan Firebase Realtime Database'e bağlanıyor
# (esp_server köprüsü ve /esp/... uçları kaldırıldı).
