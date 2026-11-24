"""Açılış ekranı maskotunu referanstan ölçerek vektöre çevirir (aynı konum, boyut, göz, kaş, ağız, filiz).
Referans ekran 844 yüksekliğe ölçeklenir ve çerçevede x=+11 kaydırılarak eşlenir.
Çıktı: acilis_maskot.svg (390×844 tuval koordinatlarında).
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ref = Image.open(ROOT / "referans_tasarim5.png").convert("RGB").crop((40, 28, 298, 620))
K = 844 / 592
UP = 4  # izleme hassasiyeti için ara büyütme
W, H = round(258 * K), 844
img = np.array(ref.resize((W * UP, H * UP), Image.LANCZOS)).astype(int)
R, G, B = img[..., 0], img[..., 1], img[..., 2]
OX = 11


def roi(x0, y0, x1, y1):
    m = np.zeros(R.shape, bool)
    m[y0 * UP:y1 * UP, x0 * UP:x1 * UP] = True
    return m


def clean(m, k=3):
    m = m.astype(np.uint8) * 255
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((k, k), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((k * 2 + 1, k * 2 + 1), np.uint8))
    return m


def largest(m):
    cs, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    return max(cs, key=cv2.contourArea)


def path_from_contour(c, eps=1.2):
    """Kontür → yumuşatılmış, yoğun çokgen yol (Figma içe aktarımında kendini kesen eğri oluşmasın)."""
    pts = c[:, 0, :].astype(float)
    n = len(pts)
    sig = max(2.0, eps * UP * 1.5)
    k = int(sig * 3)
    w = np.exp(-0.5 * (np.arange(-k, k + 1) / sig) ** 2); w /= w.sum()
    ext = np.r_[pts[-k:], pts, pts[:k]]
    sm = np.c_[np.convolve(ext[:, 0], w, 'valid'), np.convolve(ext[:, 1], w, 'valid')]
    sm = cv2.approxPolyDP(sm.astype(np.float32).reshape(-1, 1, 2), 0.25 * UP, True)[:, 0, :] / UP
    sm[:, 0] += OX
    return "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in sm) + " Z"


def ellipse(m):
    c = largest(m)
    (cx, cy), (a, b), ang = cv2.fitEllipse(c)
    return cx / UP + OX, cy / UP, a / UP / 2, b / UP / 2, ang


out = []


def ell_path(cx, cy, a, b, ang):
    """Döndürülmüş elips → açık yol (Figma SVG içe aktarımı transform'u yanlış uyguluyor)."""
    t = np.deg2rad(ang); ct, st = np.cos(t), np.sin(t)
    k = 0.5523
    P = lambda x, y: (cx + x * ct - y * st, cy + x * st + y * ct)
    pts = [P(a, 0), P(a, k * b), P(k * a, b), P(0, b), P(-k * a, b), P(-a, k * b), P(-a, 0), P(-a, -k * b), P(-k * a, -b), P(0, -b), P(k * a, -b), P(a, -k * b), P(a, 0)]
    d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    for i in range(1, 13, 3):
        d += " C" + " ".join(f"{x:.1f} {y:.1f}" for x, y in pts[i:i + 3])
    return d + " Z"
# ── Gövde: limon yeşili bölge (gözler ve yüz dahil, dış kontur) ──
lime = (G > 150) & (R > 95) & (B < 140) & (G > R) & (G - B > 60)
inkish = (R < 80) & (G < 80) & (B < 120)
whitish = (R > 228) & (G > 228) & (B > 225)
# yüzün içindeki beyaz/mürekkep, yalnız gövdenin dış sınırı içinde sayılır: önce kaba gövde, sonra delik doldurma
bm = clean(lime & roi(20, 425, 345, 662), 2)
cs, _ = cv2.findContours(bm, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
big = max(cs, key=cv2.contourArea)
hull = np.zeros_like(bm); cv2.drawContours(hull, [big], -1, 255, -1)
body_m = clean((hull > 0) | (((whitish | inkish)) & (cv2.dilate(hull, np.ones((9, 9), np.uint8)) > 0) & roi(90, 470, 320, 640)), 3)
body_m[662 * UP:] = 0
body_c = largest(body_m)
body_d = path_from_contour(body_c, 1.8)
x, y, w, h = cv2.boundingRect(body_c)
print("gövde", x / UP + OX, y / UP, w / UP, h / UP)

# ── Göz beyazları ──
white = (R > 228) & (G > 228) & (B > 225)
eyes = []
for box in [(205, 485, 318, 600), (90, 515, 205, 635)]:
    eyes.append(ellipse(clean(white & roi(*box), 2)))
# ── Göz bebekleri ──
ink = (R < 80) & (G < 80) & (B < 120)
pupils = [ellipse(clean(ink & roi(210, 505, 290, 590), 2)), ellipse(clean(ink & roi(125, 530, 205, 615), 2))]
# ── Parlamalar (göz bebeği içindeki beyaz) ──
hl = []
for (pcx, pcy, pa, pb, _) in pupils:
    x0, y0 = int(pcx - OX - pa), int(pcy - pb)
    m = white & roi(x0, y0, int(pcx - OX + pa), int(pcy + pb))
    n, lab, st, cen = cv2.connectedComponentsWithStats(clean(m, 1))
    for i in range(1, n):
        hx, hy = cen[i][0] / UP + OX, cen[i][1] / UP
        if st[i, 4] > 4 * UP * UP and ((hx - pcx) ** 2 + (hy - pcy) ** 2) ** 0.5 < pa * 0.72:
            hl.append((cen[i][0] / UP + OX, cen[i][1] / UP, np.sqrt(st[i, 4] / np.pi) / UP))
# ── Kaşlar ve ağız: mürekkep bileşenleri → kalın eğri ──
def stroke(box):
    m = clean(ink & roi(*box), 1)
    ys, xs = np.nonzero(m)
    pts = np.c_[xs, ys].astype(float) / UP
    pts[:, 0] += OX
    # ana eksen
    mean = pts.mean(0)
    u, s, vt = np.linalg.svd(pts - mean)
    ax = vt[0]
    t = (pts - mean) @ ax
    a, b = mean + ax * t.min(), mean + ax * t.max()
    nrm = np.array([-ax[1], ax[0]])
    off = (pts - mean) @ nrm
    # yay: orta noktanın kayması ve kalınlık
    mid = mean + nrm * np.median(off[np.abs(t) < (t.max() - t.min()) * 0.15])
    thick = (np.percentile(np.abs(off - np.median(off)), 90) * 2 + 1) * 1.12
    ctrl = (a + b) / 2 + (2 * mid - (a + b)) * 1.9
    inset = ax * thick / 2
    a, b = a + inset, b - inset
    return f'<path d="M{a[0]:.1f} {a[1]:.1f} Q{ctrl[0]:.1f} {ctrl[1]:.1f} {b[0]:.1f} {b[1]:.1f}" stroke="#151A36" stroke-width="{thick:.1f}" stroke-linecap="round" fill="none"/>'

brows = [stroke((205, 458, 258, 486)), stroke((108, 486, 162, 516))]
mouth = '<path d="M218.5 600.5 Q229.5 613 241.5 598.5" stroke="#151A36" stroke-width="5.6" stroke-linecap="round" fill="none"/>'

# ── Filiz yaprakları ──
leaf_dark = (G > 90) & (G < 175) & (R < 120) & (B < 90) & (G - R > 35)
leaf_light = lime
lp = clean(leaf_light & roi(60, 400, 156, 456), 2)
rp = clean((leaf_dark | leaf_light) & roi(144, 360, 214, 428), 2)
stem = clean((leaf_dark | leaf_light) & roi(140, 420, 168, 462), 1)
leafL = path_from_contour(largest(lp), 1.6)
leafR = path_from_contour(largest(rp), 1.6)

# ── Yan yapraklar (koyu yeşil) ──
side_r = clean(leaf_dark & roi(318, 500, 372, 662), 2)
side_l = clean(leaf_dark & roi(20, 585, 110, 650), 2)
sideR = path_from_contour(largest(side_r), 2.0)
sideL = path_from_contour(largest(side_l), 2.0)

(rx, ry, ra, rb, rang), (lx, ly, la, lb, lang) = eyes
(prx, pry, pra, prb, pang), (plx, ply, pla, plb, plang) = pupils
svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="390" height="844" viewBox="0 0 390 844">
<defs>
<linearGradient id="gb" x1="0.2" y1="0" x2="0.6" y2="1"><stop offset="0" stop-color="#C6E650"/><stop offset="0.5" stop-color="#B4E12C"/><stop offset="1" stop-color="#A2D524"/></linearGradient>
<linearGradient id="ll" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#B9DE4A"/><stop offset="1" stop-color="#8DBA27"/></linearGradient>
<linearGradient id="lr" x1="0" y1="1" x2="1" y2="0"><stop offset="0" stop-color="#3E8E2C"/><stop offset="1" stop-color="#6DB43A"/></linearGradient>
<linearGradient id="ls" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#4F9A32"/><stop offset="1" stop-color="#3A7726"/></linearGradient>
<linearGradient id="pu" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1C2650"/><stop offset="1" stop-color="#0A1028"/></linearGradient>
</defs>
<g id="Filiz">
<path d="{leafL}" fill="url(#ll)"/>
<path d="{leafR}" fill="url(#lr)"/>
</g>
<path id="Gövde" d="{body_d}" fill="url(#gb)"/>
<g id="Gözler">
<path d="{ell_path(rx, ry, ra, rb, rang)}" fill="#FFFFFF"/>
<path d="{ell_path(lx, ly, la, lb, lang)}" fill="#FFFFFF"/>
<path d="{ell_path(prx, pry, pra, prb, pang)}" fill="url(#pu)"/>
<path d="{ell_path(plx, ply, pla, plb, plang)}" fill="url(#pu)"/>
{''.join(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.1f}" fill="#FFFFFF"/><circle cx="{x+r*0.5:.1f}" cy="{y+r*1.9:.1f}" r="{r*0.3:.1f}" fill="#FFFFFF" opacity="0.85"/>' for x, y, r in hl)}
</g>
<g id="Yüz">{''.join(brows)}{mouth}</g>
<path id="Yaprak sağ" d="{sideR}" fill="url(#ls)"/>
<path id="Yaprak sol alt" d="{sideL}" fill="url(#ls)"/>
</svg>'''
(ROOT / "acilis_maskot.svg").write_text(svg, encoding="utf-8")
print("gözler", [tuple(round(v, 1) for v in e) for e in eyes])
print("bebek", [tuple(round(v, 1) for v in e) for e in pupils])
print("parlama", [tuple(round(v, 1) for v in h) for h in hl])
