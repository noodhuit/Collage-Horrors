# Cuts the two NPC sheets into 64x64 per-direction strips that match Isabelle's
# (player_*.png): feet on row 61, about 59 px tall. The source sheets in
# assets/source are only read, never changed.
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = '../assets/source/'
OUT = '../assets/sprites/'
FEET = 61          # bottom opaque row in Isabelle's frames
TARGET_H = 59      # Isabelle's frame height in pixels


def clean(img, thr=110, minpx=6):
    a = np.array(img).copy()
    m = a[..., 3] > thr
    lab, n = ndimage.label(m)
    if n:
        sizes = ndimage.sum(m, lab, range(1, n + 1))
        m = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= minpx])
    a[..., 3] = np.where(m, 255, 0)
    a[~m] = 0
    return Image.fromarray(a)


def save_strip(frames, name):
    sheet = Image.new('RGBA', (64 * len(frames), 64), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        sheet.paste(f, (i * 64, 0), f)
    sheet.save(OUT + name + '.png')


# ---- Journalism Club member: 3 x 4 grid on a white background, ~8x scale
src = Image.open(SRC + 'Journalism Club NPC Sprite Sheet.png').convert('RGBA')
a = np.array(src)
rgb = a[..., :3].astype(int)
# background = light, unsaturated pixels connected to the border (keeps the
# white shirt collar, which is enclosed by the dark outline)
light = (rgb.min(axis=2) > 170) & (rgb.max(axis=2) - rgb.min(axis=2) < 40)
lab, _ = ndimage.label(light)
edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
bg = np.isin(lab, list(edge))
bg = ndimage.binary_dilation(bg, iterations=3)  # eat the soft light fringe
a[bg, 3] = 0
fig = a[..., 3] > 0
# The grid is not even (some hair crosses the cell lines), so assign each
# connected figure to a cell by its centre instead of cutting at fixed lines.
lab, n = ndimage.label(fig)
W, H = src.size
cw, ch = W / 3, H / 4
parts = {}
for i, sl in enumerate(ndimage.find_objects(lab)):
    m = lab[sl] == i + 1
    if m.sum() < 400:
        continue
    cy, cx = ndimage.center_of_mass(m)
    key = (int((sl[0].start + cy) // ch), int((sl[1].start + cx) // cw))
    parts.setdefault(key, []).append(i + 1)
cells = []
for r in range(4):
    row = []
    for c in range(3):
        m = np.isin(lab, parts[(r, c)])
        ys, xs = np.where(m)
        crop = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
        crop[~m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]] = 0
        row.append(Image.fromarray(crop))
    cells.append(row)
tallest = max(f.size[1] for row in cells for f in row)
scale = TARGET_H / tallest
for r, direction in enumerate(['down', 'left', 'right', 'up']):
    frames = []
    for f in cells[r]:
        small = f.resize((round(f.size[0] * scale), round(f.size[1] * scale)), Image.BOX)
        small = clean(small)
        small = small.crop(small.getbbox())
        canvas = Image.new('RGBA', (64, 64), (0, 0, 0, 0))
        canvas.paste(small, ((64 - small.size[0]) // 2, FEET + 1 - small.size[1]), small)
        frames.append(canvas)
    save_strip(frames, 'journalist_' + direction)

# ---- Cricket Team member: already a 64x64 grid, 4 columns x 3 rows
# (front, left, right; the sheet has no back-facing row). Feet already sit on
# row 61, so the frames are copied unchanged.
sheet = Image.open(SRC + 'Cricket Prep NPC Sprite Sheet.png').convert('RGBA')
for r, direction in enumerate(['down', 'left', 'right']):
    save_strip([sheet.crop((c * 64, r * 64, c * 64 + 64, r * 64 + 64)) for c in range(4)], 'cricket_' + direction)
print('scale', round(scale, 4))
