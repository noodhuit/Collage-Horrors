# Attribute icons (16x16) and the Society Member palette swap of the player sheet.
import colorsys
from PIL import Image, ImageDraw
import numpy as np
OUT = '../assets/'
INK = (14, 10, 12, 255)
GOLD, GOLD2, PARCH, BURG, BURG2 = (210, 170, 90, 255), (150, 112, 55, 255), (206, 190, 152, 255), (110, 30, 42, 255), (150, 50, 60, 255)

def icon(name, fn):
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im); fn(d); im.save(OUT + 'ui/icon_' + name + '.png')

def book(d):  # Intelligence: open book
    d.polygon([(1, 4), (7, 3), (8, 4), (8, 13), (7, 12), (1, 13)], fill=PARCH, outline=INK)
    d.polygon([(8, 4), (9, 3), (15, 4), (15, 13), (9, 12), (8, 13)], fill=PARCH, outline=INK)
    for y in (6, 8, 10):
        d.line([3, y, 6, y], fill=GOLD2); d.line([10, y, 13, y], fill=GOLD2)
    d.line([8, 2, 8, 0], fill=GOLD)
def mask(d):  # Charisma: theatre mask
    d.ellipse([2, 2, 13, 14], fill=PARCH, outline=INK)
    d.rectangle([4, 6, 6, 7], fill=INK); d.rectangle([9, 6, 11, 7], fill=INK)
    d.arc([4, 7, 11, 12], 20, 160, fill=BURG2)
    d.line([13, 5, 15, 3], fill=GOLD)
def sword(d):  # Strength: fencing sabre
    d.line([3, 13, 13, 3], fill=PARCH, width=2); d.line([13, 3, 14, 2], fill=(240, 240, 240, 255))
    d.line([2, 10, 6, 14], fill=GOLD, width=2); d.line([1, 15, 3, 13], fill=BURG2, width=2)
def feather(d):  # Speed: quill feather
    d.polygon([(13, 1), (15, 2), (9, 10), (5, 13), (7, 9)], fill=PARCH, outline=INK)
    d.line([14, 2, 3, 14], fill=GOLD2); d.line([3, 14, 1, 15], fill=GOLD)
    for i in range(3): d.line([10 - i * 2, 5 + i * 2, 12 - i * 2, 6 + i * 2], fill=(160, 150, 120, 255))
for n, f in [('intelligence', book), ('charisma', mask), ('strength', sword), ('speed', feather)]:
    icon(n, f)

# Society Member: platinum hair, oxblood blazer, gold hair-clip, leather satchel.
for dirn in ['down', 'left', 'right', 'up']:
    im = Image.open(OUT + 'sprites/player_%s.png' % dirn).convert('RGBA')
    a = np.array(im).astype(float) / 255.0
    H, W = a.shape[:2]
    out = a.copy()
    for y in range(H):
        for x in range(W):
            r, g, b, al = a[y, x]
            if al == 0: continue
            h, s, v = colorsys.rgb_to_hsv(r, g, b)
            hd = h * 360
            if (hd > 290 or hd < 15) and s > 0.35 and v > 0.25 and y < 30:      # magenta hair -> platinum
                nv = min(1, 0.45 + v * 0.75); out[y, x, :3] = colorsys.hsv_to_rgb(45 / 360, 0.22 * s, nv)
            elif 150 < hd < 210 and s > 0.25:                                  # teal clip / bag
                if y < 30: out[y, x, :3] = colorsys.hsv_to_rgb(42 / 360, 0.6, min(1, v + 0.25))
                else: out[y, x, :3] = colorsys.hsv_to_rgb(25 / 360, 0.55, v * 0.8)
            elif v < 0.3 and s < 0.45 and 26 < y < 50:                         # black blazer -> oxblood
                out[y, x, :3] = colorsys.hsv_to_rgb(352 / 360, 0.6, min(1, v * 1.5 + 0.04))
    Image.fromarray((out * 255).astype('uint8')).save(OUT + 'sprites/society_%s.png' % dirn)
print('ok')
