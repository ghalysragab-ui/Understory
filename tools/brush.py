"""Rebuild original seamless ink, gouache and grain masks. Requires Pillow."""
from PIL import Image, ImageDraw, ImageFilter
from random import Random
from pathlib import Path

rng = Random(71211)
roll = rng.randint
size = 512
layers = []
for count, width, length, slant in [(1700, 6, 67, 4), (530, 27, 49, 14), (950, 5, 97, 2)]:
    layer = Image.new("L", (size, size), 116)
    pen = ImageDraw.Draw(layer)
    for _ in range(count):
        x, y = roll(0,511), roll(0,511)
        w, h, drift = roll(1,width), roll(4,length), roll(-slant,slant)
        color = roll(0,255)
        for i in (x-size,x,x+size):
            for j in (y-size,y):
                pen.polygon([(i,j), (i+w,j+2), (i+w+drift,j+h-4),
                             (i+drift+w//3,j+h), (i+drift//2,j+h//2)], color)
    layers.append(layer.filter(ImageFilter.GaussianBlur(0.48)))
Image.merge('RGB', layers).save(Path(__file__).resolve().parents[1]/'game/forest/ink.png')
