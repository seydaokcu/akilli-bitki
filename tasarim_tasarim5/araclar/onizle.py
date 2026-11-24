"""PNG'leri tek bir karşılaştırma panosunda toplar: python onizle.py <cikti.png> <png...>"""
import sys
from PIL import Image
out, files = sys.argv[1], sys.argv[2:]
ims = [Image.open(f).convert("RGBA") for f in files]
cw = max(i.width for i in ims); ch = max(i.height for i in ims); cols = min(3, len(ims))
W = Image.new("RGBA", (cw * cols, ch * ((len(ims) + cols - 1) // cols)), (250, 247, 238, 255))
for k, im in enumerate(ims):
    W.alpha_composite(im, ((k % cols) * cw, (k // cols) * ch))
W = W.convert("RGB"); W.thumbnail((1400, 1400)); W.save(out)
