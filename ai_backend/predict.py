from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageOps

BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "model"

# Bitki tanıma modeli: YOLOv8s-cls (ultralytics), "Tanımabest.pt".
# Sınıf isimleri modelin içinde (model.names) saklıdır.
MODEL_PATH = MODEL_DIR / "tanima_best.pt"


@lru_cache(maxsize=1)
def _get_model():
    if not MODEL_PATH.exists():
        raise RuntimeError(f"{MODEL_PATH} bulunamadı.")

    if MODEL_PATH.stat().st_size == 0:
        raise RuntimeError(f"{MODEL_PATH} dosyası boş. Modeli yeniden kaydetmeniz gerekiyor.")

    from ultralytics import YOLO

    model = YOLO(str(MODEL_PATH), task="classify")

    print("=" * 50)
    print("BİTKİ TANIMA MODELİ YÜKLENDİ (YOLOv8-cls)")
    print("Model yolu:", MODEL_PATH)
    print("Sınıf sayısı:", len(model.names))
    print("=" * 50)

    return model


def _open_image(image_path):
    image = Image.open(image_path)
    # Telefon fotoğraflarındaki EXIF yön bilgisini piksellere uygula;
    # aksi hâlde yan/baş aşağı gelen fotoğraflar yanlış tahmin edilir.
    image = ImageOps.exif_transpose(image)
    return image.convert("RGB")


def classify_top5(model, image):
    """YOLO sınıflandırma sonucu -> [{class, confidence}] (ilk 5)."""
    result = model.predict(image, verbose=False)[0]
    probs = result.probs.data.float().cpu()
    k = min(5, probs.numel())
    top_prob, top_idx = probs.topk(k)
    names = result.names
    return [
        {"class": names[int(i)], "confidence": round(float(p) * 100, 2)}
        for p, i in zip(top_prob, top_idx)
    ]


# ==========================
# Tahmin Fonksiyonu
# ==========================
def predict_image(image_path):
    model = _get_model()
    image = _open_image(image_path)

    top5 = classify_top5(model, image)

    return {
        "class": top5[0]["class"],
        "confidence": top5[0]["confidence"],
        "top5": top5,
    }
