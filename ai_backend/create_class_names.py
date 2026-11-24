import json
from pathlib import Path

from torchvision import datasets

BASE_DIR = Path(__file__).resolve().parent
TRAIN_PATH = Path(r"C:\Users\ŞEYDA OKCU\Downloads\train")
OUTPUT_PATH = BASE_DIR / "model" / "class_names.json"

if not TRAIN_PATH.exists():
    raise FileNotFoundError(f"Eğitim klasörü bulunamadı: {TRAIN_PATH}")

dataset = datasets.ImageFolder(str(TRAIN_PATH))
class_names = dataset.classes

OUTPUT_PATH.parent.mkdir(parents=True, exist_ok=True)
with OUTPUT_PATH.open("w", encoding="utf-8") as f:
    json.dump(class_names, f, ensure_ascii=False, indent=4)

print("Toplam sınıf:", len(class_names))
print(class_names)
print("class_names.json oluşturuldu.")