from functools import lru_cache
from pathlib import Path

from predict import _open_image, classify_top5

BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "model"

# Hastalık tespiti modeli: YOLOv8s-cls (ultralytics), "Hastalıkbest.pt".
# 16 sınıf (Aloe_Anthracnose ... Spider_Plant_Leaf_Tip_Necrosis);
# sınıf isimleri modelin içinde (model.names) saklıdır.
MODEL_PATH = MODEL_DIR / "hastalik_best.pt"


@lru_cache(maxsize=1)
def _get_model():
    if not MODEL_PATH.exists():
        raise RuntimeError(f"{MODEL_PATH} bulunamadı.")

    from ultralytics import YOLO

    model = YOLO(str(MODEL_PATH), task="classify")

    print("=" * 60)
    print("HASTALIK MODELİ YÜKLENDİ (YOLOv8-cls)")
    print("Model yolu:", MODEL_PATH)
    print("Sınıf sayısı:", len(model.names))
    print("=" * 60)

    return model


# ============================================================
# TAHMİN
# ============================================================

def predict_disease_image(image_path):
    model = _get_model()
    image = _open_image(image_path)

    top5 = classify_top5(model, image)

    return {
        "class": top5[0]["class"],
        "confidence": top5[0]["confidence"],
        "top5": top5,
        # Eski ResNet50 Grad-CAM ısı haritası YOLO modelinde yok.
        "heatmap": None,
    }
