import json
from functools import lru_cache
from pathlib import Path
 
import torch
import torch.nn as nn
from PIL import Image, ImageOps
from torchvision import models, transforms
 
BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "model"
CLASS_NAMES_PATH = MODEL_DIR / "class_names.json"
 
# ÖNEMLİ: Eğer fine-tuning (Aşama 2) yaptıysanız ve Colab'da
# "bitki_model_stage2.pth" ile test edip %94 aldıysanız,
# buraya da mutlaka o dosyayı kopyalayıp adını burada belirtin.
# "bitki_model.pth" adında bir dosyanız varsa ama bu Aşama 1'in
# (fine-tuning öncesi, ~%75) dosyasıysa, sonuçlar tutarsız olur.
MODEL_PATH = MODEL_DIR / "bitki_model_stage2.pth"
 
 
def _read_class_names():
    if not CLASS_NAMES_PATH.exists():
        raise RuntimeError(f"{CLASS_NAMES_PATH} bulunamadı.")
 
    raw = CLASS_NAMES_PATH.read_text(encoding="utf-8").strip()
    if not raw:
        raise RuntimeError(
            f"{CLASS_NAMES_PATH} dosyası boş. Lütfen model sınıf isimlerini doldurun."
        )
 
    return json.loads(raw)
 
 
@lru_cache(maxsize=1)
def _get_model_and_transform():
    if not MODEL_PATH.exists():
        raise RuntimeError(f"{MODEL_PATH} bulunamadı.")
 
    if MODEL_PATH.stat().st_size == 0:
        raise RuntimeError(f"{MODEL_PATH} dosyası boş. Modeli yeniden kaydetmeniz gerekiyor.")
 
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    state_dict = torch.load(MODEL_PATH, map_location=device)
 
    classifier_weight = None
    for key in ("classifier.1.weight", "fc.weight", "head.weight"):
        if key in state_dict:
            classifier_weight = state_dict[key]
            break
 
    if classifier_weight is None:
        raise RuntimeError("Model state_dict içinde sınıf başlığı ağırlığı bulunamadı.")
 
    num_classes = classifier_weight.shape[0]
    model = models.efficientnet_b0(weights=None)
    num_features = model.classifier[1].in_features
    model.classifier = nn.Sequential(
        nn.Dropout(0.2),
        nn.Linear(num_features, num_classes),
    )
    model.load_state_dict(state_dict)
 
    print("=" * 50)
    print("MODEL YÜKLENDİ")
    print("Model yolu:", MODEL_PATH)
 
    weight = model.classifier[1].weight
 
    print("Shape :", weight.shape)
    print("Mean  :", weight.mean().item())
    print("Std   :", weight.std().item())
 
    print("İlk 10 ağırlık:")
    print(weight[0][:10])
    print("=" * 50)
    print("Bu değerleri Colab'daki aynı kodun çıktısıyla karşılaştırın:")
    print('  weight = model.classifier[1].weight')
    print('  print(weight.mean().item(), weight.std().item())')
    print('  print(weight[0][:10])')
    print("=" * 50)
 
    model.to(device)
    model.eval()
 
    transform = transforms.Compose([
        transforms.Resize((224, 224)),
        transforms.ToTensor(),
        transforms.Normalize(
            mean=[0.485, 0.456, 0.406],
            std=[0.229, 0.224, 0.225],
        ),
    ])
 
    return model, transform, device
 
 
_KIRP = transforms.Compose([
    transforms.Resize(256),
    transforms.CenterCrop(224),
    transforms.ToTensor(),
    transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225]),
])


# ==========================
# Tahmin Fonksiyonu
# ==========================
def predict_image(image_path):
    class_names = _read_class_names()
    model, transform, device = _get_model_and_transform()
 
    image = Image.open(image_path)
 
    # KRİTİK DÜZELTME: Telefon kameralarından gelen fotoğraflarda
    # EXIF "orientation" bilgisi olur (örn. "90 derece döndürülmüş
    # çekildi" talikatı). PIL bunu otomatik uygulamaz, ham pikselleri
    # olduğu gibi açar. Eğitim verisi Roboflow'da "Auto Orient" ile
    # bu bilgi kalıcı olarak piksellere işlenmişti; burada da aynı
    # düzeltmeyi manuel yapmamız gerekiyor. Bu satır olmadan, yandan
    # veya baş aşağı gelen fotoğraflar modele tamamen farklı/anlamsız
    # görünüyor ve tahmin güveni rastgele seviyeye (~%2-3) düşüyor.
    image = ImageOps.exif_transpose(image)
 
    image = image.convert("RGB")

    # Test anı çoğaltma (TTA): fotoğrafın kendisi, aynası ve merkezden
    # yakınlaştırılmış hâli (ve onun aynası) birlikte tahmin edilip ortalaması
    # alınır. Veri setinin 1477 test fotoğrafında %84,5 -> %85,6.
    tam = transform(image)
    kirp = _KIRP(image)
    gorunumler = torch.stack([tam, torch.flip(tam, dims=[2]), kirp, torch.flip(kirp, dims=[2])]).to(device)

    with torch.no_grad():
        outputs = model(gorunumler)
        probabilities = torch.softmax(outputs, dim=1).mean(dim=0, keepdim=True)
 
    top5_prob, top5_idx = torch.topk(probabilities, 5)
 
    top5 = []
 
    for i in range(5):
        idx = top5_idx[0][i].item()
        prob = top5_prob[0][i].item()
 
        top5.append({
            "class": class_names[idx],
            "confidence": round(prob * 100, 2)
        })
 
    return {
        "class": top5[0]["class"],
        "confidence": top5[0]["confidence"],
        "top5": top5
        }