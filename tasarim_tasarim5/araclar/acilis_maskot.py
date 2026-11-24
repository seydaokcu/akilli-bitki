"""Açılış ekranı maskotu: referanstan ölçülen noktalara göre temiz vektör (390×844 tuval koordinatları).
Göz, göz bebeği ve kaş değerleri acilis_maskot_iz.py ölçümlerinden; gövde/zemin/yaprak noktaları referans
kenarlarından okundu. Çıktı: acilis_maskot.svg, acilis_zemin.svg
"""
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent


def cr(pts, closed=True):
    p = np.array(pts, float)
    n = len(p)
    d = f"M{p[0][0]:.1f} {p[0][1]:.1f}"
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        p0 = p[(i - 1) % n] if closed or i > 0 else p[0]
        p1, p2 = p[i], p[(i + 1) % n]
        p3 = p[(i + 2) % n] if closed or i + 2 < n else p2
        c1 = p1 + (p2 - p0) / 6
        c2 = p2 - (p3 - p1) / 6
        d += f" C{c1[0]:.1f} {c1[1]:.1f} {c2[0]:.1f} {c2[1]:.1f} {p2[0]:.1f} {p2[1]:.1f}"
    return d + (" Z" if closed else "")


def ell(cx, cy, a, b, ang):
    t = np.deg2rad(ang); ct, st = np.cos(t), np.sin(t); k = 0.5523
    P = lambda x, y: (cx + x * ct - y * st, cy + x * st + y * ct)
    q = [P(a, 0), P(a, k * b), P(k * a, b), P(0, b), P(-k * a, b), P(-a, k * b), P(-a, 0), P(-a, -k * b), P(-k * a, -b), P(0, -b), P(k * a, -b), P(a, -k * b), P(a, 0)]
    d = f"M{q[0][0]:.1f} {q[0][1]:.1f}"
    for i in range(1, 13, 3):
        d += " C" + " ".join(f"{x:.1f} {y:.1f}" for x, y in q[i:i + 3])
    return d + " Z"


def leaf(base, tip, width, bend=0.0):
    """Taban→uç yaprak; genişlik ve hafif kavis."""
    b, t = np.array(base, float), np.array(tip, float)
    v = t - b; L = np.linalg.norm(v); u = v / L; n = np.array([-u[1], u[0]])
    m1 = b + v * 0.42 + n * (width / 2 + bend * L)
    m2 = b + v * 0.42 - n * (width / 2 - bend * L)
    c = lambda p: f"{p[0]:.1f} {p[1]:.1f}"
    a1, a2 = b + v * 0.05 + n * width * 0.18, t - v * 0.1 + n * width * 0.22
    b1, b2 = t - v * 0.1 - n * width * 0.22, b + v * 0.05 - n * width * 0.18
    rib_end = b + v * 0.85 + n * bend * L * 0.6
    body = (f"M{c(b)} C{c(a1)} {c(m1 - u * L * 0.18)} {c(m1)} C{c(m1 + u * L * 0.22)} {c(a2)} {c(t)} "
            f"C{c(b1)} {c(m2 + u * L * 0.22)} {c(m2)} C{c(m2 - u * L * 0.18)} {c(b2)} {c(b)} Z")
    rib = f"M{c(b + v * 0.08)} Q{c(b + v * 0.5 + n * bend * L)} {c(rib_end)}"
    return body, rib


# ── Gövde (referans kenar noktaları) ──
body_pts = [(39, 640), (40, 610), (46, 580), (56, 550), (72, 520), (90, 494), (112, 470), (136, 452),
            (165, 438), (196, 431), (226, 429), (256, 432), (286, 442), (316, 460), (346, 486), (366, 520),
            (378, 560), (382, 610), (382, 660), (200, 668)]
body_d = cr(body_pts)

# ── Yüz (ölçüm) ──
eyes = [(273.0, 544.4, 47.5, 51.5, 153.7), (158.9, 576.4, 48.9, 51.5, 172.5)]
pupils = [(259.1, 547.5, 30.0, 32.2, 164.6), (174.1, 572.3, 30.6, 32.4, 168.8)]
hl = [(264.7, 532.1, 7.5), (180.4, 556.6, 7.7)]
brows = ['M222 474 Q240 458 259 471', 'M124 504 Q141 487 160 497']
mouth = 'M218.5 600.5 Q229.5 613 241.5 598.5'

# ── Filiz ──
lL, ribL = leaf((172, 434), (84, 414), 44, bend=-0.04)
lR, ribR = leaf((175, 432), (222, 368), 40, bend=0.05)
stem = 'M175 446 C174 440 174 436 175 430'

# ── Yan yapraklar ──
sR, ribSR = leaf((354, 592), (372, 474), 58, bend=0.06)
sL, ribSL = leaf((104, 640), (38, 590), 34, bend=-0.03)

svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="390" height="844" viewBox="0 0 390 844">
<defs>
<radialGradient id="gb" cx="0.42" cy="0.2" r="0.95"><stop offset="0" stop-color="#CBE85C"/><stop offset="0.55" stop-color="#B5E22D"/><stop offset="1" stop-color="#9CCF24"/></radialGradient>
<linearGradient id="ll" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#C2E356"/><stop offset="1" stop-color="#93C02C"/></linearGradient>
<linearGradient id="lr" x1="0" y1="1" x2="1" y2="0"><stop offset="0" stop-color="#3E8A2B"/><stop offset="1" stop-color="#66AE36"/></linearGradient>
<linearGradient id="ls" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#58A13A"/><stop offset="1" stop-color="#367328"/></linearGradient>
<linearGradient id="pu" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1C2650"/><stop offset="1" stop-color="#0A1028"/></linearGradient>
</defs>
<g id="Filiz">
<path d="{stem}" stroke="#5E9E2E" stroke-width="9" stroke-linecap="round" fill="none"/>
<path d="{lL}" fill="url(#ll)"/><path d="{ribL}" stroke="#7FA82A" stroke-width="2" fill="none" stroke-linecap="round" opacity="0.7"/>
<path d="{lR}" fill="url(#lr)"/><path d="{ribR}" stroke="#2F6F22" stroke-width="2" fill="none" stroke-linecap="round" opacity="0.6"/>
</g>
<path id="Gövde" d="{body_d}" fill="url(#gb)"/>
<g id="Gözler">
{''.join(f'<path d="{ell(*e)}" fill="#FFFFFF"/>' for e in eyes)}
{''.join(f'<path d="{ell(*p)}" fill="url(#pu)"/>' for p in pupils)}
{''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#FFFFFF"/><circle cx="{x + r * 0.5:.1f}" cy="{y + r * 1.9:.1f}" r="{r * 0.3:.1f}" fill="#FFFFFF" opacity="0.85"/>' for x, y, r in hl)}
</g>
<g id="Yüz">
{''.join(f'<path d="{b}" stroke="#121833" stroke-width="9.5" stroke-linecap="round" fill="none"/>' for b in brows)}
<path d="{mouth}" stroke="#151A36" stroke-width="5.6" stroke-linecap="round" fill="none"/>
</g>
</svg>'''
(ROOT / "acilis_maskot.svg").write_text(svg, encoding="utf-8")

ground = cr([(-10, 588), (20, 584), (40, 598), (61, 608), (91, 628), (136, 637), (181, 640), (226, 636), (271, 627),
             (316, 611), (346, 601), (371, 592), (400, 586)], closed=False)
leaves = f'''<path id="Yaprak sağ" d="{sR}" fill="url(#ls)"/><path d="{ribSR}" stroke="#7BBF55" stroke-width="2" fill="none" opacity="0.6"/>
<path id="Yaprak sol alt" d="{sL}" fill="url(#ls)"/>'''
zsvg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="390" height="844" viewBox="0 0 390 844">
<defs><linearGradient id="ls" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#58A13A"/><stop offset="1" stop-color="#367328"/></linearGradient></defs>
<path id="Zemin" d="{ground} L400 844 L-10 844 Z" fill="#FBF4E2"/>
{leaves}
</svg>'''
(ROOT / "acilis_zemin.svg").write_text(zsvg, encoding="utf-8")
print("ok")
