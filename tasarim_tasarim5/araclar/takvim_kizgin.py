"""Kızgın yüzler: referans stilindeki gün yüzünden (güneş) turuncu-kırmızı kızgın gün yüzü
ve çayırdaki Leafy'nin kızgın hâli. Yüz çizgileri 4x süper örneklemeyle çizilir."""
import math
import cv2
import numpy as np
from PIL import Image, ImageDraw

S = 4
NAVY = (28, 30, 58, 255)
KIRMIZI = (226, 52, 44, 255)


def tuval(w, h):
    im = Image.new('RGBA', (w * S, h * S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def kalin_cizgi(d, pts, w, renk):
    pts = [(x * S, y * S) for x, y in pts]
    d.line(pts, fill=renk, width=round(w * S), joint='curve')
    r = w * S / 2
    for x, y in (pts[0], pts[-1]):
        d.ellipse((x - r, y - r, x + r, y + r), fill=renk)


def yay(cx, cy, rx, ry, a0, a1, n=24):
    return [(cx + rx * math.cos(math.radians(a)), cy + ry * math.sin(math.radians(a))) for a in np.linspace(a0, a1, n)]


def damar(d, cx, cy, s, renk=KIRMIZI, w=None):
    """Öfke işareti: dört köşede içe kıvrık yaylar."""
    w = w or s * .22
    for sx, sy in [(-1, -1), (1, -1), (-1, 1), (1, 1)]:
        ox, oy = cx + sx * s * .55, cy + sy * s * .55
        a = {(-1, -1): 0, (1, -1): 90, (1, 1): 180, (-1, 1): 270}[(sx, sy)]
        kalin_cizgi(d, yay(ox, oy, s * .45, s * .45, a, a + 90), w, renk)


def kucult(im):
    return im.resize((im.width // S, im.height // S), Image.LANCZOS)


def uygula(taban_rgb, overlay):
    o = np.asarray(overlay).astype(np.float32)
    a = o[..., 3:] / 255
    return (taban_rgb * (1 - a) + o[..., :3] * a)


# ── 1) Kızgın gün yüzü ──────────────────────────────────────────────
g = cv2.imread('yuz_gunes.png', cv2.IMREAD_UNCHANGED)
rgb, al = g[..., :3].copy(), g[..., 3]
hsv = cv2.cvtColor(rgb, cv2.COLOR_BGR2HSV)
yy, xx = np.mgrid[0:200, 0:200]
d = np.hypot(xx - 100, yy - 100)
yuzm = ((hsv[..., 2] < 120) | ((hsv[..., 0] < 14) & (hsv[..., 1] > 90))) & (d < 56)
yuzm = cv2.dilate(yuzm.astype(np.uint8) * 255, np.ones((7, 7), np.uint8))
rgb = cv2.inpaint(rgb, yuzm, 6, cv2.INPAINT_TELEA)
hsv = cv2.cvtColor(rgb, cv2.COLOR_BGR2HSV).astype(np.int16)
hsv[..., 0] = np.where(hsv[..., 1] > 40, (hsv[..., 0] - 19) % 180, hsv[..., 0])  # sarı → turuncu-kırmızı
hsv[..., 1] = np.clip(hsv[..., 1] * 1.12, 0, 255)
hsv[..., 2] = np.clip(hsv[..., 2] * .98, 0, 255)
rgb = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR)
ov, dr = tuval(200, 200)
cx, cy = 100, 104
for s in (-1, 1):
    ex = cx + s * 20
    dr.ellipse(((ex - 7.5) * S, (cy - 4) * S, (ex + 7.5) * S, (cy + 11) * S), fill=NAVY)
    dr.ellipse(((ex - s * 2 - 2.6) * S, (cy - 1) * S, (ex - s * 2 + 2.6) * S, (cy + 4.2) * S), fill=(255, 255, 255, 255))
    kalin_cizgi(dr, [(cx + s * 33, cy - 17), (cx + s * 11, cy - 7)], 5.2, NAVY)  # içe çatık kaş
    dr.ellipse(((cx + s * 33 - 9) * S, (cy + 12) * S, (cx + s * 33 + 9) * S, (cy + 20) * S), fill=(235, 60, 50, 110))
kalin_cizgi(dr, yay(cx, cy + 33, 11, 9, 200, 340), 4.2, NAVY)  # aşağı kıvrık ağız
damar(dr, 148, 54, 21, w=4.6)
ov = kucult(ov)
# kırpıntı turuncu-kırmızı buhar: sol üst
bh, bd = tuval(200, 200)
for (x, y, r) in []:
    bd.ellipse(((x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S), fill=(255, 255, 255, 230), outline=(200, 205, 220, 255), width=S)
bh = kucult(bh)
out = uygula(rgb.astype(np.float32)[..., ::-1], ov)  # PIL RGB sırası
out_a = al.astype(np.float32)
ova = np.asarray(ov)[..., 3].astype(np.float32)
out_a = np.maximum(out_a, ova)
bha = np.asarray(bh).astype(np.float32)
a2 = bha[..., 3:] / 255
out = out * (1 - a2) + bha[..., :3] * a2
out_a = np.maximum(out_a, bha[..., 3])
Image.fromarray(np.dstack([out, out_a]).clip(0, 255).astype(np.uint8)).save('yuz_kizgin.png')

# ── 2) Çayırdaki kızgın Leafy ───────────────────────────────────────
sc = cv2.imread('_sahne_bgr.png')
maske = np.zeros(sc.shape[:2], np.uint8)
hsv = cv2.cvtColor(sc, cv2.COLOR_BGR2HSV)
bolge = np.zeros_like(maske); bolge[505:605, 565:840] = 1
maske[(hsv[..., 2] < 110) & (bolge > 0)] = 255
maske = cv2.dilate(maske, np.ones((9, 9), np.uint8))
taban = cv2.inpaint(sc, maske, 9, cv2.INPAINT_TELEA)
W, H = sc.shape[1], sc.shape[0]
ov, dr = tuval(W, H)
C = np.array([704.0, 552.0])
t = math.radians(9.3)
U, V = np.array([math.cos(t), math.sin(t)]), np.array([-math.sin(t), math.cos(t)])
P = lambda u, v: tuple(C + u * U + v * V)
# gözler
for s in (-1, 1):
    ec = P(s * 83, 8)
    pts = [P(s * 83 + 21 * math.cos(a), 8 + 25 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 48)]
    dr.polygon([(x * S, y * S) for x, y in pts], fill=NAVY)
    g1 = P(s * 83 - s * 6, 2)
    dr.ellipse(((g1[0] - 6.5) * S, (g1[1] - 6.5) * S, (g1[0] + 6.5) * S, (g1[1] + 6.5) * S), fill=(255, 255, 255, 255))
ov_goz = kucult(ov)
# göz kapağı: kaşın altındaki üçgeni gövde rengiyle kapat (çatık bakış)
kapak = Image.new('L', (W * S, H * S), 0)
kd = ImageDraw.Draw(kapak)
for s in (-1, 1):
    kd.polygon([tuple(np.array(P(s * 116, -60)) * S), tuple(np.array(P(s * 50, -60)) * S), tuple(np.array(P(s * 52, 2)) * S), tuple(np.array(P(s * 116, -30)) * S)], fill=255)
kapak = np.asarray(kucult(kapak.convert('RGBA').split()[0].convert('RGBA')))[..., 0].astype(np.float32) / 255 if False else np.asarray(kapak.resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
base_rgb = taban[..., ::-1].astype(np.float32)
img = uygula(base_rgb, ov_goz)
img = img * (1 - kapak[..., None]) + base_rgb * kapak[..., None]
ov2, dr2 = tuval(W, H)
for s in (-1, 1):
    kalin_cizgi(dr2, [P(s * 116, -38), P(s * 52, -6)], 14, NAVY)
    yb = P(s * 104, 40)
    dr2.ellipse(((yb[0] - 26) * S, (yb[1] - 12) * S, (yb[0] + 26) * S, (yb[1] + 12) * S), fill=(236, 64, 64, 120))
kalin_cizgi(dr2, [P(-28 + 56 * i / 23, 58 - 16 * math.sin(math.pi * i / 23)) for i in range(24)], 10, NAVY)
damar(dr2, *P(112, -112), 44, w=10)
img = uygula(img, kucult(ov2))
out = np.dstack([img, np.full((H, W), 255.0)])
f = 60
out[:f, :, 3] = (np.linspace(0, 1, f) ** 1.4 * 255)[:, None]
Image.fromarray(out.clip(0, 255).astype(np.uint8)).save('cayir_kizgin.png')
Image.fromarray(img.clip(0, 255).astype(np.uint8)).crop((480, 380, 980, 799)).save('_leafy_kizgin_prev.png')
# önizleme: kızgın gün yüzü diğerleriyle
z = Image.new('RGB', (1000, 220), (162, 215, 254))
for i, ad in enumerate(['gulen', 'uykulu', 'pembe', 'kizgin', 'elma']):
    z.alpha_composite if False else None
    im = Image.open(f'yuz_{ad}.png').convert('RGBA')
    z.paste(im, (i * 200, 10), im)
z.save('_kizgin_prev.png')
