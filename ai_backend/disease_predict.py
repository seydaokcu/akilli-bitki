import base64
import io

import numpy as np
import torch
import torch.nn as nn

from functools import lru_cache
from pathlib import Path
from PIL import Image, ImageOps

from torchvision import models, transforms


BASE_DIR = Path(__file__).resolve().parent
MODEL_DIR = BASE_DIR / "model"


RESNET_PATH = MODEL_DIR / "hastalik_resnet50_stage3_best.pth"
EFFICIENTNET_PATH = MODEL_DIR / "hastalik_model_stage6.pth"


# ============================================================
# HASTALIK SINIFLARI
# ============================================================

CLASS_NAMES = [
    "Aloe_Anthracnose",
    "Aloe_Healthy",
    "Aloe_LeafSpot",
    "Aloe_Rust",
    "Aloe_Sunburn",
    "Cactus_Dactylopius_Opuntia",
    "Cactus_Healthy",
    "Money_Plant_Bacterial_wilt_disease",
    "Money_Plant_Healthy",
    "Money_Plant_Manganese_Toxicity",
    "Snake_Plant_Anthracnose",
    "Snake_Plant_Healthy",
    "Snake_Plant_Leaf_Withering",
    "Spider_Plant_Fungal_leaf_spot",
    "Spider_Plant_Healthy",
    "Spider_Plant_Leaf_Tip_Necrosis",
]


NUM_CLASSES = len(CLASS_NAMES)


# ============================================================
# DEVICE
# ============================================================

DEVICE = torch.device(
    "cuda" if torch.cuda.is_available() else "cpu"
)


# ============================================================
# TRANSFORM
# ============================================================

TRANSFORM = transforms.Compose([
    transforms.Resize((300, 300)),
    transforms.ToTensor(),
    transforms.Normalize(
        mean=[0.485, 0.456, 0.406],
        std=[0.229, 0.224, 0.225],
    ),
])


# ============================================================
# RESNET50
# ============================================================

def create_resnet50():

    model = models.resnet50(
        weights=None
    )

    # ResNet50'nin orijinal giriş özellik sayısı
    in_features = model.fc.in_features

    model.fc = nn.Sequential(
        nn.Dropout(0.3),
        nn.Linear(
            in_features,
            NUM_CLASSES
        )
    )

    state_dict = torch.load(
        RESNET_PATH,
        map_location=DEVICE
    )

    model.load_state_dict(
        state_dict
    )

    model.to(DEVICE)
    model.eval()

    return model

# ============================================================
# EFFICIENTNET
# ============================================================

def create_efficientnet():

    model = models.efficientnet_b0(
        weights=None
    )

    model.classifier[1] = nn.Linear(
        model.classifier[1].in_features,
        NUM_CLASSES
    )

    state_dict = torch.load(
        EFFICIENTNET_PATH,
        map_location=DEVICE
    )

    model.load_state_dict(
        state_dict
    )

    model.to(DEVICE)
    model.eval()

    return model


# ============================================================
# MODELLERİ BİR KEZ YÜKLE (ilk istekte)
# ============================================================

@lru_cache(maxsize=1)
def _get_models():

    print("=" * 60)
    print("HASTALIK MODELLERİ YÜKLENİYOR")
    print("=" * 60)

    print("Device:", DEVICE)

    resnet_model = create_resnet50()

    print("✅ ResNet50 Stage-3 hazır.")

    efficientnet_model = create_efficientnet()

    print("✅ EfficientNet Stage-6 hazır.")

    print("=" * 60)

    return resnet_model, efficientnet_model


# ============================================================
# GRAD-CAM (modelin fotoğrafta nereye baktığı)
# ============================================================
# Modeli yeniden eğitmeden çalışır (Grad-CAM++): ResNet50'nin son evrişim bloğunun (layer4)
# çıktıları, seçilen sınıfın bu çıktılara göre gradyanlarıyla ağırlıklandırılır.

def _gradcam_pp(model, tensor, class_idx):
    """Grad-CAM++ haritası (10x10, 0-1)."""
    activations = {}
    gradients = {}

    def ileri(_, __, output):
        activations["a"] = output
        output.register_hook(lambda grad: gradients.__setitem__("g", grad))

    kanca = model.layer4.register_forward_hook(ileri)
    try:
        with torch.enable_grad():
            x = tensor.clone().requires_grad_(True)
            output = model(x)
            model.zero_grad()
            output[0, class_idx].backward()
    finally:
        kanca.remove()

    a = activations["a"][0].detach()
    g = gradients["g"][0].detach()
    g2 = g ** 2
    g3 = g ** 3
    alpha = g2 / (2 * g2 + a.sum(dim=(1, 2), keepdim=True) * g3 + 1e-8)
    weights = (alpha * torch.relu(g)).sum(dim=(1, 2))
    cam = torch.relu((weights[:, None, None] * a).sum(dim=0))
    return cam / (cam.max() + 1e-8)


def gradcam_heatmap(model, tensor, class_idx, original, max_side=640):
    # Fotoğraf ve aynalanmış hâli için harita; ortalaması daha kararlı.
    cam = _gradcam_pp(model, tensor, class_idx)
    cam_ayna = _gradcam_pp(model, torch.flip(tensor, dims=[3]), class_idx).flip(1)
    cam = (cam + cam_ayna) / 2
    cam = cam / (cam.max() + 1e-8)

    # Fotoğrafı küçült, haritayı aynı boyuta büyüt
    image = original.copy()
    image.thumbnail((max_side, max_side))
    cam_img = Image.fromarray(np.uint8(cam.cpu().numpy() * 255)).resize(image.size, Image.BICUBIC)
    h = np.asarray(cam_img, dtype=np.float32) / 255.0

    # Sarıdan kırmızıya renk, zayıf bölgeler şeffaf
    renk = np.zeros((h.shape[0], h.shape[1], 3), dtype=np.float32)
    renk[..., 0] = 245
    renk[..., 1] = 220 - 180 * h
    renk[..., 2] = 30
    alfa = np.clip((h - 0.2) / 0.6, 0, 1)[..., None] * 0.65

    taban = np.asarray(image.convert("RGB"), dtype=np.float32)
    karisim = taban * (1 - alfa) + renk * alfa
    out = Image.fromarray(np.uint8(np.clip(karisim, 0, 255)))

    buffer = io.BytesIO()
    out.save(buffer, format="JPEG", quality=82)
    return base64.b64encode(buffer.getvalue()).decode("ascii")


# ============================================================
# TAHMİN
# ============================================================

def predict_disease_image(image_path):

    resnet_model, efficientnet_model = _get_models()

    image = Image.open(
        image_path
    )

    # Telefon fotoğraflarındaki EXIF yön bilgisini düzelt
    image = ImageOps.exif_transpose(
        image
    )

    image = image.convert("RGB")

    original = image

    image = TRANSFORM(
        image
    )

    image = image.unsqueeze(
        0
    ).to(DEVICE)


    # ========================================================
    # MODEL TAHMİNLERİ
    # ========================================================

    with torch.no_grad():

        resnet_output = resnet_model(
            image
        )

        efficientnet_output = efficientnet_model(
            image
        )


        resnet_prob = torch.softmax(
            resnet_output,
            dim=1
        )

        efficientnet_prob = torch.softmax(
            efficientnet_output,
            dim=1
        )


        # ====================================================
        # ENSEMBLE
        # ====================================================

        ensemble_prob = (
            0.75 * resnet_prob
            +
            0.25 * efficientnet_prob
        )


    # ========================================================
    # TOP 5
    # ========================================================

    top5_prob, top5_idx = torch.topk(
        ensemble_prob,
        5,
        dim=1
    )


    top5 = []

    for i in range(5):

        idx = top5_idx[0][i].item()

        confidence = top5_prob[
            0,
            i
        ].item() * 100

        top5.append({
            "class": CLASS_NAMES[idx],
            "confidence": round(
                confidence,
                2
            )
        })


    # ========================================================
    # EN İYİ SONUÇ
    # ========================================================

    best_idx = top5_idx[
        0,
        0
    ].item()

    best_confidence = top5_prob[
        0,
        0
    ].item() * 100


    # ========================================================
    # RESNET SONUCU
    # ========================================================

    resnet_idx = torch.argmax(
        resnet_prob,
        dim=1
    ).item()

    resnet_confidence = resnet_prob[
        0,
        resnet_idx
    ].item() * 100


    # ========================================================
    # EFFICIENTNET SONUCU
    # ========================================================

    efficientnet_idx = torch.argmax(
        efficientnet_prob,
        dim=1
    ).item()

    efficientnet_confidence = efficientnet_prob[
        0,
        efficientnet_idx
    ].item() * 100


    # ========================================================
    # GRAD-CAM: ResNet50, nihai (ensemble) sınıf için
    # ========================================================

    try:
        heatmap = gradcam_heatmap(
            resnet_model,
            image,
            best_idx,
            original
        )
    except Exception:
        heatmap = None

    # ========================================================
    # SONUÇ
    # ========================================================

    return {

        "class": CLASS_NAMES[
            best_idx
        ],

        "confidence": round(
            best_confidence,
            2
        ),

        "resnet50": {
            "class": CLASS_NAMES[
                resnet_idx
            ],
            "confidence": round(
                resnet_confidence,
                2
            )
        },

        "efficientnet": {
            "class": CLASS_NAMES[
                efficientnet_idx
            ],
            "confidence": round(
                efficientnet_confidence,
                2
            )
        },

        "ensemble": {
            "resnet50_weight": 0.75,
            "efficientnet_weight": 0.25
        },

        "top5": top5,

        # Modelin karar verirken baktığı bölgeler (JPEG, base64)
        "heatmap": heatmap
    }