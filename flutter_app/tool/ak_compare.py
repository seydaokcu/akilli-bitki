"""Seçenek 1: Flutter çıktısını (test/ak_out) Figma referansıyla (test/ak_ref) yan yana koyar."""
import sys
from pathlib import Path
from PIL import Image, ImageChops
R = Path(__file__).resolve().parent.parent / 'test'
names = sys.argv[1:] or sorted(p.stem for p in (R / 'ak_ref').glob('*.png'))
for n in names:
    a = Image.open(R / 'ak_ref' / f'{n}.png').convert('RGB'); b = Image.open(R / 'ak_out' / f'{n}.png').convert('RGB')
    if a.size != b.size: b = b.resize(a.size)
    d = ImageChops.difference(a, b).convert('L'); diff = sum(1 for v in d.getdata() if v > 40) / (a.width * a.height)
    out = Image.new('RGB', (a.width * 2 + 10, a.height), 'white'); out.paste(a, (0, 0)); out.paste(b, (a.width + 10, 0))
    out.save(R / 'ak_diff' / f'{n}.png'); print(f'{n:28s} fark %{diff*100:.1f}')
