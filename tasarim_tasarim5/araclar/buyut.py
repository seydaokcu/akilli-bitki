"""Görseli Real-ESRGAN ile 4x büyütür (spandrel). Kullanım: python buyut.py <model.pth> <girdi> <çıktı>"""
import sys

import numpy as np
import torch
from PIL import Image
from spandrel import ModelLoader

model = ModelLoader().load_from_file(sys.argv[1]).eval()
dev = "cuda" if torch.cuda.is_available() else "cpu"
model = model.to(dev)
img = np.asarray(Image.open(sys.argv[2]).convert("RGB"), dtype=np.float32) / 255
x = torch.from_numpy(img).permute(2, 0, 1)[None].to(dev)
with torch.no_grad():
    y = model(x).clamp(0, 1)[0].permute(1, 2, 0).cpu().numpy()
Image.fromarray((y * 255).round().astype(np.uint8)).save(sys.argv[3])
print(dev, img.shape, "->", y.shape)
