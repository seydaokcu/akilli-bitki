"""Açılış görselini animasyon katmanlarına ayırır (tam tuval boyutunda, saydam PNG).
Girdi: foto/acilis_arka_plan.png (1170×2685). Çıktı: animasyon/katman/*.png (780×1790, 2x)
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "animasyon" / "katman"
OUT.mkdir(parents=True, exist_ok=True)
img = np.array(Image.open(ROOT / "foto" / "acilis_arka_plan.png").convert("RGB"))
H, W = img.shape[:2]
a = img.astype(int)
R, G, B = a[..., 0], a[..., 1], a[..., 2]
S = 3  # 390 tuval → 1170 piksel

sky = (B > R + 40) & (B > 140)
cream = (R > 222) & (G > 212) & (B > 180) & (B < 250) & (R - B > 6)
lime = (G > 140) & (G - B > 55) & (R > 90) & (G > R - 5)
dark = (G > 55) & (G - R > 18) & (B < 135) & ~sky
white = (R > 228) & (G > 228) & (B > 228)
ink = (R < 90) & (G < 90) & (B < 130)


def box(x0, y0, x1, y1):
    m = np.zeros((H, W), bool)
    m[int(y0 * S):int(y1 * S), int(x0 * S):int(x1 * S)] = True
    return m


def fill_holes(m):
    m8 = m.astype(np.uint8) * 255
    cs, _ = cv2.findContours(m8, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    o = np.zeros_like(m8)
    cv2.drawContours(o, cs, -1, 255, -1)
    return o > 0


def comps(m, min_area):
    n, l, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8))
    return [(l == i) for i in range(1, n) if st[i, 4] >= min_area]


def biggest(m):
    cs = comps(m, 1)
    return max(cs, key=lambda c: c.sum()) if cs else m


def clean(m, k=5):
    m8 = m.astype(np.uint8) * 255
    m8 = cv2.morphologyEx(m8, cv2.MORPH_CLOSE, np.ones((k, k), np.uint8))
    m8 = cv2.morphologyEx(m8, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    return m8 > 0


# ── Maskot: gövde (limon) + yüz + filiz yaprakları + gövde üstündeki sol alt yaprak ──
body_zone = box(20, 440, 362, 668)
body = fill_holes(biggest(clean(lime & body_zone, 9)))
face = (white | ink) & box(60, 480, 340, 650)
body = fill_holes(body | (face & cv2.dilate(body.astype(np.uint8), np.ones((15, 15), np.uint8)).astype(bool)))
sprout = clean((lime | dark) & box(60, 385, 245, 500), 5)
sprout = np.any([c for c in comps(sprout, 400)], axis=0) if comps(sprout, 400) else sprout
leaf_on_body = clean(dark & box(25, 620, 115, 668), 5)
mascot = fill_holes(body | sprout | leaf_on_body)

# Maskotun alt kenarı (zemin çizgisi)
cols = np.where(mascot.any(0))[0]
bottom = np.full(W, -1)
for x in cols:
    bottom[x] = np.nonzero(mascot[:, x])[0].max()
xs = np.arange(W)
valid = bottom > 0
bottom_f = np.interp(xs, xs[valid], bottom[valid])
# maskot dışında zemin çizgisini düzleştir (kenarlarda biraz yükselir)
ground_line = cv2.GaussianBlur(bottom_f.astype(np.float32).reshape(1, -1), (0, 0), 25).ravel()
yy = np.arange(H)[:, None]

# ── Yan yapraklar ──
left_leaves = clean(dark & box(0, 440, 115, 620) & ~mascot, 7)
right_leaf = clean(dark & box(330, 490, 390, 668) & ~mascot, 7)

# ── Krem: zemin ve bulutlar ──
cream_all = clean(cream & ~mascot, 5)
ground = ((yy >= ground_line[None, :] - 2 * S) | box(0, 660, 390, 895)) & ~mascot
# zemin üst kenarındaki maskot kenar piksellerini (limon karışımı) krem rengine çevir
ground_rgb = img.copy()
for x in range(W):
    gl = int(ground_line[x])
    src_y = min(H - 1, gl + 12 * S)
    ground_rgb[max(0, gl - 3 * S):gl + 5 * S, x] = img[src_y, x]
ga = ground_rgb.astype(int)
limey = (ga[..., 1] - ga[..., 2] > 40) & ground
ground_rgb[limey] = [251, 244, 226]
rays = clean(cream & box(115, 340, 175, 415), 3)
left_cloud = cream_all & ~ground & box(0, 230, 120, 680) & ~rays & ~box(60, 245, 340, 305)
right_puff = cream_all & ~ground & box(300, 440, 390, 668)
# sağ yaprağın arkası da krem (yaprak animasyonla kayınca mavi boşluk kalmasın)
rp_fill = right_leaf & box(330, 470, 390, 668)
right_puff = fill_holes(right_puff | rp_fill)
right_puff_rgb = img.copy(); right_puff_rgb[rp_fill] = [251, 244, 226]

# ── Çalı (sağ üst limon) ──
bush = clean(lime & box(340, 200, 390, 310), 5)
bush = biggest(bush)

# ── Gökyüzü: mavi piksellerden yumuşak model ──
yy2, xx2 = np.nonzero(sky[::4, ::4])
yy2 *= 4; xx2 *= 4
Xf = lambda x, y: np.c_[np.ones(len(x)), x, y, x * x, y * y, x * y, x ** 3, y ** 3, x * x * y, x * y * y].astype(np.float64)
sx, sy = xx2 / W, yy2 / H
gy, gx = np.mgrid[0:H, 0:W]
q = Xf(gx.ravel() / W, gy.ravel() / H)
sky_img = np.zeros((H, W, 3), np.float32)
for ch in range(3):
    co, *_ = np.linalg.lstsq(Xf(sx, sy), img[yy2, xx2, ch].astype(np.float64), rcond=None)
    sky_img[..., ch] = (q @ co).reshape(H, W)
sky_img = sky_img.clip(0, 255).astype(np.uint8)


diff = np.abs(img.astype(int) - sky_img.astype(int)).sum(2)
nonsky = diff > 60
title = clean(nonsky & box(40, 100, 360, 240), 3)
subtitle = clean(nonsky & box(60, 245, 340, 305), 3)
footer = box(40, 850, 350, 880)
puff = clean(nonsky & box(0, 60, 48, 200), 5)
lbox = box(0, 438, 82, 622)
left_leaves = clean((nonsky & ~(cream & (diff > 0)) | dark) & lbox, 17) & lbox & ~mascot
left_cloud = left_cloud & ~left_leaves
left_cloud = biggest(clean(left_cloud, 5))
lc_fill = left_leaves & box(0, 430, 76, 622)
left_cloud = fill_holes(left_cloud | lc_fill)
cloud_rgb = img.copy(); cloud_rgb[lc_fill] = [251, 244, 226]
puff = biggest(puff)

def save(name, m, src=img, feather=1.2):
    alpha = (m.astype(np.float32) * 255)
    if feather:
        alpha = cv2.GaussianBlur(alpha, (0, 0), feather)
    rgba = np.dstack([src, alpha.clip(0, 255).astype(np.uint8)])
    Image.fromarray(rgba, "RGBA").resize((780, 1790), Image.LANCZOS).save(OUT / f"{name}.png", optimize=True)
    ys, xs_ = np.nonzero(m)
    return [round(xs_.min() / S), round(ys.min() / S), round(xs_.max() / S), round(ys.max() / S)] if len(xs_) else None


# maskotun arkasında kalacak krem astar (maskot ile zemin arasındaki mavi ince çizgiyi kapatır)
under = (yy >= ground_line[None, :] - 14 * S) & box(0, 0, 390, 895) & (cv2.dilate(mascot.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0)
under_rgb = np.full_like(img, [251, 244, 226])
boxes = {}
boxes["zemin_astar"] = save("zemin_astar", under, src=under_rgb)
Image.fromarray(sky_img).resize((780, 1790), Image.LANCZOS).save(OUT / "gokyuzu.png", optimize=True)
for name, m in [("maskot", mascot), ("zemin", ground), ("bulut_sol", left_cloud), ("bulut_sag", right_puff),
                ("yaprak_sol", left_leaves), ("yaprak_sag", right_leaf), ("isik", rays), ("cali", bush),
                ("baslik", title), ("puf", puff), ("alt_baslik", subtitle), ("alt_not", footer & cream_all | footer & ~sky)]:
    boxes[name] = save(name, m, src=ground_rgb if name == "zemin" else (cloud_rgb if name == "bulut_sol" else (right_puff_rgb if name == "bulut_sag" else img)), feather=4 if name == "yaprak_sol" else 1.2)
print(boxes)
(OUT / "kutular.txt").write_text(repr(boxes), encoding="utf-8")
# kontrol: katmanları üst üste koy
canvas = Image.open(OUT / "gokyuzu.png").convert("RGBA")
for n in ["puf", "bulut_sol", "bulut_sag", "cali", "isik", "baslik", "alt_baslik", "yaprak_sol", "maskot", "yaprak_sag", "zemin", "alt_not"]:
    canvas.alpha_composite(Image.open(OUT / f"{n}.png"))
canvas.save(OUT.parent / "kontrol.png")
