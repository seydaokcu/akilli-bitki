"""Açılış katmanları v2: kesik yaprakları bütün (çizilmiş) yapraklarla değiştirir, arkalarındaki bulut/zemini
tamamlar ve Leafy'nin kafasındaki filizi temiz yeniden çizer.
Katman boyutu 780x1790 (tasarım tuvali 390x895'in 2 katı). katmanlar.py'den SONRA çalıştırılır.
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

K = Path(__file__).resolve().parent.parent / "animasyon" / "katman"
S = 2
SS = 4
W, H = 390 * S, 895 * S
CREAM = (251, 244, 226)


def load(n):
    return np.array(Image.open(K / f"{n}.png").convert("RGBA"))


def save(n, a):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(K / f"{n}.png", optimize=True)


def bez(p0, p1, p2, n=60):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 2 * np.array(p0, float) + 2 * (1 - t) * t * np.array(p1, float) + t * t * np.array(p2, float)


def leaf_poly(base, tip, width, bend=0.0, fat=0.5):
    b, t = np.array(base, float), np.array(tip, float)
    v = t - b
    n = np.array([-v[1], v[0]]) / np.linalg.norm(v)
    m = b + v * fat
    c1 = m + n * (width + bend * width)
    c2 = m - n * (width - bend * width)
    return np.vstack([bez(b, c1, t), bez(t, c2, b)[1:]]), (b, m + n * bend * width * 0.9, t)


def composite(canvas, x0, y0, rgb, alpha):
    reg = canvas[y0:y0 + alpha.shape[0], x0:x0 + alpha.shape[1]]
    a = alpha[..., None]
    ra = reg[..., 3:] / 255
    out_a = a + ra * (1 - a)
    reg[..., :3] = (rgb * a + reg[..., :3] * ra * (1 - a)) / np.maximum(out_a, 1e-6)
    reg[..., 3:] = out_a * 255


def draw_leaf(canvas, base, tip, width, c0, c1, vein=None, bend=0.0, fat=0.5, vein_w=2.2):
    poly, (vb, vm, vt) = leaf_poly(base, tip, width, bend, fat)
    xs, ys = poly[:, 0] * S, poly[:, 1] * S
    x0, y0 = int(max(0, xs.min() - 6)), int(max(0, ys.min() - 6))
    x1, y1 = int(min(W, xs.max() + 6)), int(min(H, ys.max() + 6))
    bw, bh = x1 - x0, y1 - y0
    if bw <= 0 or bh <= 0:
        return
    m = Image.new("L", (bw * SS, bh * SS), 0)
    ImageDraw.Draw(m).polygon([((x - x0) * SS, (y - y0) * SS) for x, y in zip(xs, ys)], fill=255)
    alpha = np.array(m.resize((bw, bh), Image.LANCZOS), float) / 255
    yy, xx = np.mgrid[0:bh, 0:bw].astype(np.float32)
    px, py = (xx + x0) / S, (yy + y0) / S
    d = np.array(tip, float) - np.array(base, float)
    t = np.clip(((px - base[0]) * d[0] + (py - base[1]) * d[1]) / (d @ d), 0, 1)[..., None]
    rgb = np.array(c0, float) * (1 - t) + np.array(c1, float) * t
    nn = np.array([-d[1], d[0]]) / np.linalg.norm(d)
    side = np.clip(((px - base[0]) * nn[0] + (py - base[1]) * nn[1]) / (width * 0.9), -1, 1)[..., None]
    rgb = rgb * (1 + 0.10 * side)
    if vein is not None:
        vm_ = Image.new("L", (bw * SS, bh * SS), 0)
        line = bez(vb, vm, vb + (vt - vb) * 0.86, 40)
        ImageDraw.Draw(vm_).line([((x * S - x0) * SS, (y * S - y0) * SS) for x, y in line], fill=255, width=int(vein_w * S * SS), joint="curve")
        va = (np.array(vm_.resize((bw, bh), Image.LANCZOS), float) / 255)[..., None] * 0.75
        rgb = rgb * (1 - va) + np.array(vein, float) * va
    composite(canvas, x0, y0, np.clip(rgb, 0, 255), alpha)


def blank():
    return np.zeros((H, W, 4), float)


grow = lambda m, k: cv2.dilate(m.astype(np.uint8), np.ones((k, k), np.uint8)) > 0

# 1) Eski kesik yaprakların arkasını tamamla
holeL = grow(load("yaprak_sol")[..., 3] > 8, 7)
holeR = grow(load("yaprak_sag")[..., 3] > 8, 7)


def complete(name, hole):
    a = load(name)
    al = a[..., 3].copy()
    al[hole] = 0
    al = cv2.inpaint(al, hole.astype(np.uint8) * 255, 12, cv2.INPAINT_TELEA)
    a[..., 3] = np.where(hole, al, a[..., 3])
    a[hole, :3] = CREAM
    save(name, a)


complete("bulut_sol", holeL)
complete("bulut_sag", holeR)
z = load("zemin")
z[(holeL | holeR) & (z[..., 3] > 0), :3] = CREAM
save("zemin", z)

# 2) Kenar yaprakları (bütün)
L = blank()
draw_leaf(L, (-30, 520), (42, 446), 22, (52, 102, 42), (98, 150, 70), vein=(46, 86, 36), bend=0.15)
draw_leaf(L, (-24, 548), (70, 530), 20, (60, 112, 48), (104, 156, 74), vein=(46, 86, 36), bend=-0.1)
draw_leaf(L, (-34, 600), (46, 566), 26, (40, 82, 34), (72, 120, 52), vein=(32, 66, 28), bend=0.1)
draw_leaf(L, (-20, 636), (24, 590), 22, (34, 72, 30), (60, 104, 46))
Image.fromarray(np.clip(L, 0, 255).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(3.2 * S)).save(K / "yaprak_sol.png", optimize=True)

R = blank()
draw_leaf(R, (326, 684), (388, 476), 46, (52, 108, 40), (100, 162, 66), vein=(42, 88, 34), bend=0.22, fat=0.48, vein_w=2.6)
save("yaprak_sag", R)

# 3) Leafy'nin filizi
M = load("maskot").astype(float)
alpha = M[..., 3]
# Eski filizi sil: gövde kubbesine elips oturt (filiz bölgesi hariç kenar noktalarından), üstünü sil,
# kubbe içindeki eski filiz/sap artıklarını hemen alttaki gövde rengiyle doldur.
rgbm = M[..., :3]
solid = alpha > 128
cs, _ = cv2.findContours(solid.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
cnt = max(cs, key=cv2.contourArea)[:, 0, :]
keep = [(x, y) for x, y in cnt if y < 560 * S and not (50 * S <= x <= 250 * S and y < 482 * S) and x > 20 * S and x < 340 * S]
keep += [(x, y) for x, y in cnt if 180 * S <= x <= 250 * S and 440 * S <= y < 470 * S and rgbm[y, x, 0] > 150]
(ecx, ecy), (ea, eb), ang = cv2.fitEllipse(np.array(keep, np.float32))
em = np.zeros(alpha.shape, np.uint8)
cv2.ellipse(em, ((ecx, ecy), (ea, eb), ang), 255, -1)
inside = em > 0
reg = np.zeros(alpha.shape, bool); reg[: 500 * S, 118 * S: 248 * S] = True
M[reg & ~inside, 3] = 0
M[: 474 * S, 50 * S: 118 * S, 3] = 0  # eski sol filiz yaprağı
bodyish = (rgbm[..., 0] > 150) & (rgbm[..., 1] > 195) & (rgbm[..., 2] < 120)
band = np.zeros(alpha.shape, bool)
for x in range(118 * S, 248 * S):
    col = np.nonzero(inside[: 520 * S, x])[0]
    if len(col):
        band[col.min(): min(col.min() + 30 * S, 466 * S), x] = True
fix = band & inside & ~bodyish & ~((rgbm[..., 0] < 90) & (rgbm[..., 1] < 90))
fix = grow(fix, 5) & inside
rgb8 = np.clip(M[..., :3], 0, 255).astype(np.uint8)
rgb8 = cv2.inpaint(rgb8, fix.astype(np.uint8) * 255, 9, cv2.INPAINT_TELEA)
M[..., :3] = np.where(fix[..., None], rgb8, M[..., :3])
M[fix & inside, 3] = 255
# kubbe kenarını elipsle yumuşat (filiz bölgesinde)
soft = cv2.GaussianBlur(em.astype(np.float32), (0, 0), 1.0)
M[reg, 3] = np.minimum(M[reg, 3], soft[reg])
print("ellipse", ecx / S, ecy / S, ea / S, eb / S, ang)
co, tops = None, []
sp = blank()
sm = Image.new("L", (W, H), 0)
ImageDraw.Draw(sm).line([(x * S, y * S) for x, y in bez((164, 474), (162, 466), (165, 456), 20)], fill=255, width=int(7 * S), joint="curve")
sm = np.array(sm.filter(ImageFilter.GaussianBlur(0.8)), float) / 255
sp[..., :3] = np.array([84, 150, 48], float)
sp[..., 3] = sm * 255
draw_leaf(sp, (160, 468), (66, 446), 36, (150, 196, 54), (196, 228, 92), vein=(84, 120, 36), bend=-0.18, fat=0.55, vein_w=2.4)
draw_leaf(sp, (166, 462), (226, 392), 34, (58, 120, 42), (104, 168, 68), vein=(40, 90, 32), bend=0.2, fat=0.52, vein_w=2.4)
# dış kenar temizliği: koyu/mavi saçağı at, kenarı 1 px içeri al ve yumuşat, kenar rengini içeriden doldur
solid = (M[..., 3] > 200).astype(np.uint8)
solid = cv2.morphologyEx(solid, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
core = cv2.erode(solid, np.ones((5, 5), np.uint8))
edge = (solid > 0) & (core == 0)
rgb8 = np.clip(M[..., :3], 0, 255).astype(np.uint8)
dark = (rgb8[..., 0] < 120) & edge
rgb8 = cv2.inpaint(rgb8, (dark.astype(np.uint8) * 255), 5, cv2.INPAINT_TELEA)
M[..., :3] = np.where(dark[..., None], rgb8, M[..., :3])
newa = cv2.GaussianBlur(cv2.erode(solid, np.ones((3, 3), np.uint8)).astype(np.float32) * 255, (0, 0), 0.9)
# yalnız dış kontur (gözler/ağız içeride kalır, onlar zaten opak)
M[..., 3] = np.minimum(M[..., 3], np.maximum(newa, (core > 0) * 255.0))
# filiz gövdenin önünde; sapın dibine gövde renginde küçük bir gölge
a_sp = sp[..., 3:] / 255
a_m = M[..., 3:] / 255
out_a = a_sp + a_m * (1 - a_sp)
M[..., :3] = (sp[..., :3] * a_sp + M[..., :3] * a_m * (1 - a_sp)) / np.maximum(out_a, 1e-6)
M[..., 3:] = out_a * 255
# sağ kenardaki eski yaprak artığı (koyu/ara yeşil) temizle
rx = M[:, 330 * S:, :3]
notbody = ~((rx[..., 0] > 150) & (rx[..., 1] > 195))
M[:, 330 * S:, 3] = np.where(notbody, 0, M[:, 330 * S:, 3])
save("maskot", M)
print("ok", co, len(tops))


# 4) Bulut, puf, çalı, zemin ve ışık: kesik kenarlar yerine pürüzsüz vektör şekiller
def smooth_shape(alpha_u8, sigma=6, thresh=128):
    m = (alpha_u8 > thresh).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8))
    cs, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    big = Image.new("L", (W * SS, H * SS), 0)
    dr = ImageDraw.Draw(big)
    for c in cs:
        if cv2.contourArea(c) < 400:
            continue
        p = c[:, 0, :].astype(float)
        k = int(sigma * 3)
        w = np.exp(-0.5 * (np.arange(-k, k + 1) / sigma) ** 2); w /= w.sum()
        ext = np.r_[p[-k:], p, p[:k]]
        sm = np.c_[np.convolve(ext[:, 0], w, "valid"), np.convolve(ext[:, 1], w, "valid")]
        dr.polygon([(x * SS, y * SS) for x, y in sm], fill=255)
    return np.array(big.resize((W, H), Image.LANCZOS), float)


def flat_layer(name, color, sigma=6, grad=None):
    a = load(name)
    al = smooth_shape(a[..., 3], sigma)
    out = np.zeros((H, W, 4), float)
    if grad is not None:
        (y0, c0), (y1, c1) = grad
        t = np.clip((np.arange(H)[:, None] - y0 * S) / ((y1 - y0) * S), 0, 1)[..., None]
        out[..., :3] = np.array(c0, float) * (1 - t) + np.array(c1, float) * t
    else:
        out[..., :3] = color
    out[..., 3] = al
    save(name, out)


flat_layer("bulut_sol", CREAM, 7)
flat_layer("bulut_sag", CREAM, 6)
flat_layer("zemin_astar", CREAM, 4)
flat_layer("puf", None, 5, grad=((70, (122, 148, 250)), (200, (96, 120, 230))))
flat_layer("cali", None, 5, grad=((200, (206, 236, 120)), (306, (178, 220, 82))))

# zemin: üst kenarı pürüzsüz, rengi krem (alt not ayrı katman)
z = load("zemin")
zal = smooth_shape(z[..., 3], 8)
zo = np.zeros((H, W, 4), float)
zo[..., :3] = CREAM
zo[..., 3] = zal
save("zemin", zo)

# ışık çizgileri: iki yuvarlak uçlu kalem darbesi
iz = load("isik")[..., 3] > 100
n, lab, st, _ = cv2.connectedComponentsWithStats(iz.astype(np.uint8))
rays = Image.new("L", (W * SS, H * SS), 0)
dr = ImageDraw.Draw(rays)
for i in range(1, n):
    if st[i, 4] < 150:
        continue
    ys, xs = np.nonzero(lab == i)
    pts = np.c_[xs, ys].astype(float)
    mean = pts.mean(0)
    _, _, vt = np.linalg.svd(pts - mean)
    ax = vt[0]
    t = (pts - mean) @ ax
    nrm = np.array([-ax[1], ax[0]])
    wdt = np.percentile(np.abs((pts - mean) @ nrm), 95) * 2
    a_, b_ = mean + ax * (t.min() + wdt / 2), mean + ax * (t.max() - wdt / 2)
    dr.line([tuple(a_ * SS), tuple(b_ * SS)], fill=255, width=int(wdt * SS))
    for q in (a_, b_):
        r = wdt / 2 * SS
        dr.ellipse([q[0] * SS - r, q[1] * SS - r, q[0] * SS + r, q[1] * SS + r], fill=255)
ra = np.array(rays.resize((W, H), Image.LANCZOS), float)
io = np.zeros((H, W, 4), float)
io[..., :3] = (255, 236, 186)
io[..., 3] = ra
save("isik", io)
print("vektör katmanlar tamam")

# 5) Alt not: yalnız yazı ve dünya simgesi (krem kutu izi kalmasın)
an = load("alt_not").astype(float)
diff = np.abs(an[..., :3] - np.array(CREAM, float)).sum(2)
an[..., 3] = np.clip((diff - 18) * 6, 0, 255) * (an[..., 3] > 0)
save("alt_not", an)
