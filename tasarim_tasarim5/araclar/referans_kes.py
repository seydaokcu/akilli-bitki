"""Referans görselden (Tasarım5 · image 1, 1387×643) fotoğraf parçalarını keser, üstüne binen arayüzü
siler (inpaint) ve büyütür. Figma yapay zekâ kredisi gelince bunlar üretilmiş fotoğraflarla değiştirilecek.
Kullanım: python referans_kes.py <referans.png>
"""
import sys
from pathlib import Path

import cv2
import numpy as np

src = cv2.imread(sys.argv[1])
OUT = Path(__file__).resolve().parent.parent / "foto"
OUT.mkdir(exist_ok=True)


def up(img, w):
    """LANCZOS ile büyüt + hafif keskinleştir."""
    h = int(img.shape[0] * w / img.shape[1])
    big = cv2.resize(img, (w, h), interpolation=cv2.INTER_LANCZOS4)
    blur = cv2.GaussianBlur(big, (0, 0), 2.2)
    return cv2.addWeighted(big, 1.45, blur, -0.45, 0)


def crop(x0, y0, x1, y1):
    return src[y0:y1, x0:x1].copy()


def save(name, img):
    cv2.imwrite(str(OUT / name), img)
    print(name, img.shape[1], "x", img.shape[0])


# ── Tarama ekranı: arka plan (yaprak) — ekran 3 (x 586–828, y 28–620) ─────────
scr = crop(586, 28, 828, 620)
mask = np.zeros(scr.shape[:2], np.uint8)
for x0, y0, x1, y1 in [
    (0, 0, 242, 28),      # durum çubuğu
    (0, 28, 242, 66),     # geri / flaş
    (0, 52, 205, 142),    # maskot + balon
    (12, 128, 54, 168), (186, 128, 230, 168),   # üst köşeler
    (12, 318, 54, 362), (186, 318, 230, 362),   # alt köşeler
    (0, 372, 242, 412),   # mod sekmeleri
    (0, 418, 242, 494),   # galeri / deklanşör / çevir
    (0, 508, 242, 592),   # ipucu kartı
]:
    mask[y0:y1, x0:x1] = 255
clean = cv2.inpaint(scr, mask, 9, cv2.INPAINT_TELEA)
# arayüzün olduğu yerler zaten bulanık arka plan; yumuşat
soft = cv2.GaussianBlur(clean, (0, 0), 6)
m3 = cv2.GaussianBlur(mask, (0, 0), 6)[..., None] / 255.0
clean = (clean * (1 - m3) + soft * m3).astype(np.uint8)
save("tarama_arka_plan.jpg", up(clean, 1170))
# yaprak yakın plan (galeri küçük resmi ve analiz kartı için)
save("yaprak_yakin.jpg", up(clean[150:330, 20:222], 600))

# ── Ana sayfa bitki fotoğrafları — ekran 2 (x 316) ─────────────────────────────
mon = crop(331, 289, 416, 357)
mm = np.zeros(mon.shape[:2], np.uint8); mm[0:26, 56:85] = 255   # turuncu su rozeti
save("monstera.jpg", up(cv2.inpaint(mon, mm, 7, cv2.INPAINT_TELEA), 480))
save("pothos.jpg", up(crop(430, 289, 500, 357), 480))
save("kaktus.jpg", up(crop(517, 289, 566, 357), 360))
av = crop(337, 72, 364, 99)
am = np.zeros(av.shape[:2], np.uint8); am[17:27, 17:27] = 255   # çevrimiçi rozeti
save("avatar.jpg", up(cv2.inpaint(av, am, 5, cv2.INPAINT_TELEA), 240))

# ── Analiz sonucu — ekran 4 (x 842) ──────────────────────────────────────────
save("analiz_yaprak.jpg", up(crop(866, 169, 927, 238), 420))
save("mantar.png", up(crop(1033, 234, 1083, 284), 360))

# ── Açılış ekranı bulanık yapraklar — ekran 1 (x 40) ─────────────────────────
save("acilis_yaprak_sol.jpg", up(crop(40, 318, 72, 440), 260))
save("acilis_yaprak_sag.jpg", up(crop(262, 358, 298, 466), 260))
