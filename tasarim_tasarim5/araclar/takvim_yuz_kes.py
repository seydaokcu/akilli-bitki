"""Büyütülmüş referans takvimden (ref05_x4.png) gün yüzlerini arka plansız keser."""
import sys
import cv2
import numpy as np

im = cv2.imread('ref05_x4.png').astype(np.float32)
COLS = [137, 289, 437, 590, 741, 891]
ROWS = [660, 915, 1167, 1428]
SEC = {  # ad: (satır, sütun)
    'elma': (2, 1), 'gulen': (0, 0), 'yaprak': (0, 2), 'mavi': (1, 4), 'papatya': (1, 0),
    'uykulu': (1, 1), 'pembe': (1, 3), 'bulut': (2, 4), 'gunes': (0, 5), 'sakin': (1, 5),
}
H = 100  # yarım kutu
out = {}
for ad, (r, c) in SEC.items():
    cx, cy = COLS[c], ROWS[r]
    box = im[cy - H:cy + H, cx - H:cx + H].copy()
    yy, xx = np.mgrid[-H:H, -H:H]
    d = np.hypot(xx, yy)
    # merkez ve yarıçap: yüz dairesini arka plandan ayır
    ring = box[(d > 82) & (d < 96)]
    bg = np.median(ring.reshape(-1, 3), axis=0)
    diff = np.linalg.norm(box - bg, axis=2)
    renk = np.clip((diff - 10) / 28, 0, 1)
    # yüz gövdesi: arka plandan farklı piksellerin dairesel yarıçapı
    m = renk > .5
    rad = np.percentile(d[m & (d < 80)], 97)
    rad -= 2.5
    govde = np.clip((rad - d) / 2.2 + .5, 0, 1)
    disari = (d < rad + 20) | ((xx > 15) & (yy < -35) & (d < 112))  # yaprak/anten + zZ köşesi
    a = np.maximum(govde, renk * (d > rad - 2) * disari)
    a = cv2.GaussianBlur(a, (0, 0), .7)
    fg = (box - (1 - a[..., None]) * bg) / np.maximum(a[..., None], 1e-3)
    fg = np.clip(fg, 0, 255)
    rgba = np.dstack([fg, a * 255]).astype(np.uint8)
    cv2.imwrite(f'yuz_{ad}.png', rgba)
    out[ad] = (round(float(rad), 1), bg.round().tolist())
print(out)
# önizleme: koyu ve açık zeminde
tiles = []
for zemin in [(40, 40, 40), (250, 235, 200)]:
    row = []
    for ad in SEC:
        t = cv2.imread(f'yuz_{ad}.png', cv2.IMREAD_UNCHANGED).astype(np.float32)
        al = t[..., 3:] / 255
        row.append((t[..., :3] * al + np.array(zemin, np.float32) * (1 - al)).astype(np.uint8))
    tiles.append(np.hstack(row))
cv2.imwrite('_yuzler.png', cv2.resize(np.vstack(tiles), None, fx=.6, fy=.6))
