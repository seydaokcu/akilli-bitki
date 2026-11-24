"""Açılış katmanlarına doluluk: kesik kenarları yuvarlak bulut/çalı kümeleriyle kapatır.
yapraklar_v2.py'den SONRA çalıştırılır. Opak şekiller aynı yere çizildiği için tekrar çalıştırmak güvenlidir.
Yeni katman: on_bulut (maskotun ve sağ yaprağın önünde, zeminin üstünde).
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

K = Path(__file__).resolve().parent.parent / "animasyon" / "katman"
W, H, SS = 780, 1790, 4
CREAM = (251, 244, 226)


def circles_mask(circles, rects=()):
    m = Image.new("L", (W * SS, H * SS), 0)
    d = ImageDraw.Draw(m)
    for cx, cy, r in circles:
        d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=255)
    for x0, y0, x1, y1 in rects:
        d.rectangle([x0 * SS, y0 * SS, x1 * SS, y1 * SS], fill=255)
    return np.array(m.resize((W, H), Image.LANCZOS), float) / 255


def over(name, alpha, rgb):
    a = np.array(Image.open(K / f"{name}.png").convert("RGBA"), float)
    sa = alpha[..., None]
    da = a[..., 3:] / 255
    oa = sa + da * (1 - sa)
    a[..., :3] = (rgb * sa + a[..., :3] * da * (1 - sa)) / np.maximum(oa, 1e-6)
    a[..., 3:] = oa * 255
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(K / f"{name}.png", optimize=True)


def vgrad(y0, c0, y1, c1):
    t = np.clip((np.arange(H)[:, None] - y0) / (y1 - y0), 0, 1)[..., None]
    return np.broadcast_to(np.array(c0, float) * (1 - t) + np.array(c1, float) * t, (H, W, 3))


# 1) Ön bulut: maskotun düz kesik altını ve sağ yaprağın dibini yuvarlak loblarla örter
lobes = [(-10, 1300, 128), (124, 1340, 116), (250, 1416, 106), (362, 1424, 104), (474, 1428, 104),
         (584, 1404, 92), (690, 1352, 98), (800, 1300, 128)]
front = circles_mask(lobes, [(0, 1400, W, H)])
# loblar maskotun üstüne hafif gölge düşürür
sh = Image.fromarray((circles_mask([(x, y - 10, r + 2) for x, y, r in lobes]) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9))
sh = np.array(sh, float) / 255 * 0.22
out = np.zeros((H, W, 4), float)
out[..., :3] = np.array((40, 60, 40), float) * (1 - front[..., None]) + np.array(CREAM, float) * front[..., None]
out[..., 3] = np.maximum(front, sh) * 255
# lob üst kenarında ince açık ışık, alt boşluklarda hafif krem gölge
hl = circles_mask([(x, y + 5, r - 3) for x, y, r in lobes], [(0, 1405, W, H)])
rim = np.clip(front - hl, 0, 1)
out[..., :3] = out[..., :3] * (1 - rim[..., None]) + np.array((255, 251, 240), float) * rim[..., None]
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(K / "on_bulut.png", optimize=True)

# 2) Sol bulut: bulanık yaprakların arkası mavi kalmasın, zemine kadar insin
over("bulut_sol", circles_mask([(-40, 1010, 140), (30, 1140, 120), (-30, 1240, 130), (150, 1060, 70)]), np.array(CREAM, float))
# 3) Sağ bulut: sağ yaprağın arkası dolu
over("bulut_sag", circles_mask([(790, 1060, 110), (730, 1130, 80), (800, 1180, 110)]), np.array(CREAM, float))
# 4) Puf: yarım leke yerine kenardan taşan bulut kümesi
over("puf", circles_mask([(-34, 262, 104), (34, 214, 46), (-10, 360, 58)]),
     vgrad(140, (122, 148, 250), 440, (92, 116, 226)))
# 5) Çalı: kenardan taşan üç loblu küme
over("cali", circles_mask([(806, 512, 104), (746, 470, 38), (770, 604, 66)]),
     vgrad(400, (206, 236, 120), 700, (170, 214, 76)))
print("doluluk tamam")
