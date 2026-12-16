# Procedural dark-academia pixel art for Collage Horrors prototype.
import random, math
from PIL import Image, ImageDraw
OUT = '../assets/'
R = random.Random(13)

# palette
INK = (14, 10, 12)
WOOD0, WOOD1, WOOD2, WOOD3, WOOD4 = (30, 19, 15), (46, 30, 22), (64, 42, 30), (86, 57, 39), (112, 76, 50)
BURG0, BURG1, BURG2, BURG3 = (48, 14, 22), (74, 22, 32), (100, 32, 42), (128, 46, 54)
GRN0, GRN1, GRN2, GRN3 = (16, 28, 24), (24, 42, 34), (34, 58, 46), (50, 78, 60)
BRASS0, BRASS1, BRASS2 = (110, 80, 40), (160, 120, 60), (210, 170, 90)
PARCH, PARCH2 = (206, 190, 152), (170, 150, 112)
STONE0, STONE1, STONE2, STONE3 = (30, 29, 34), (44, 42, 48), (60, 57, 64), (80, 76, 84)
NIGHT0, NIGHT1 = (12, 16, 34), (26, 34, 62)
MOON = (226, 222, 196)


def jitter(c, n=6):
    d = R.randint(-n, n)
    return tuple(max(0, min(255, v + d)) for v in c)


def box(d, x0, y0, x1, y1, fill, outline=INK):
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def noise_fill(img, x0, y0, x1, y1, c, n=5, p=0.35):
    px = img.load()
    for y in range(y0, y1):
        for x in range(x0, x1):
            if R.random() < p:
                px[x, y] = jitter(c, n)


def planks(img, x0, y0, x1, y1, h=10):
    d = ImageDraw.Draw(img)
    cols = [WOOD1, WOOD2, (56, 36, 26)]
    y = y0
    row = 0
    while y < y1:
        x = x0 - (row * 37) % 90
        while x < x1:
            w = R.randint(60, 110)
            c = R.choice(cols)
            d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)
            # grain
            for _ in range(w // 8):
                gx = R.randint(x, x + w - 6)
                gy = R.randint(y + 2, y + h - 3)
                d.line([gx, gy, gx + R.randint(3, 10), gy], fill=jitter(WOOD0 if c != WOOD0 else WOOD1, 4))
            d.line([x, y, x, y + h - 1], fill=WOOD0)
            x += w
        d.line([x0, y + h - 1, x1, y + h - 1], fill=WOOD0)
        d.line([x0, y, x1, y], fill=(72, 48, 34))
        y += h
        row += 1


def damask(img, x0, y0, x1, y1, base, motif):
    d = ImageDraw.Draw(img)
    d.rectangle([x0, y0, x1, y1], fill=base)
    noise_fill(img, x0, y0, x1, y1, base, 3, 0.25)
    for yy in range(y0 + 6, y1 - 4, 22):
        off = 0 if ((yy - y0) // 22) % 2 == 0 else 12
        for xx in range(x0 + off, x1, 24):
            # small fleur motif
            d.point([(xx, yy - 4), (xx, yy + 4)], fill=motif)
            d.line([xx - 3, yy, xx + 3, yy], fill=motif)
            d.line([xx - 1, yy - 2, xx + 1, yy - 2], fill=motif)
            d.line([xx - 1, yy + 2, xx + 1, yy + 2], fill=motif)
            d.point([(xx - 4, yy - 1), (xx + 4, yy - 1), (xx - 4, yy + 1), (xx + 4, yy + 1)], fill=motif)
    # vertical stripes
    for xx in range(x0, x1, 48):
        d.line([xx, y0, xx, y1], fill=tuple(max(0, v - 6) for v in base))


def wainscot(img, x0, y0, x1, y1):
    d = ImageDraw.Draw(img)
    d.rectangle([x0, y0, x1, y1], fill=WOOD1)
    d.rectangle([x0, y0, x1, y0 + 3], fill=WOOD3)  # chair rail
    d.line([x0, y0 + 4, x1, y0 + 4], fill=WOOD0)
    pw = 40
    for xx in range(x0 + 4, x1 - pw + 4, pw + 6):
        d.rectangle([xx, y0 + 9, xx + pw, y1 - 8], fill=WOOD2, outline=WOOD0)
        d.line([xx + 1, y0 + 10, xx + pw - 1, y0 + 10], fill=WOOD3)
        d.rectangle([xx + 5, y0 + 14, xx + pw - 5, y1 - 13], fill=WOOD1, outline=(56, 36, 26))
    d.rectangle([x0, y1 - 5, x1, y1], fill=WOOD0)  # baseboard
    d.line([x0, y1 - 5, x1, y1 - 5], fill=WOOD2)


def crown(img, x0, x1, y=0, h=8):
    d = ImageDraw.Draw(img)
    d.rectangle([x0, y, x1, y + h], fill=WOOD1)
    d.line([x0, y + h - 2, x1, y + h - 2], fill=WOOD3)
    d.line([x0, y + h, x1, y + h], fill=WOOD0)
    for xx in range(x0, x1, 6):
        d.point((xx, y + 3), fill=WOOD3)


def arched_window(img, x, y, w, h, moon=True):
    d = ImageDraw.Draw(img)
    r = w // 2
    # frame
    d.rectangle([x - 3, y + r, x + w + 3, y + h + 4], fill=STONE2)
    d.pieslice([x - 3, y - 3, x + w + 3, y + w + 3], 180, 360, fill=STONE2)
    # glass night gradient
    for yy in range(y, y + h):
        t = (yy - y) / h
        c = tuple(int(NIGHT0[i] * (1 - t) + NIGHT1[i] * t) for i in range(3))
        d.line([x, yy, x + w, yy], fill=c)
    mask = Image.new('L', img.size, 0)
    md = ImageDraw.Draw(mask)
    md.rectangle([x, y + r, x + w, y + h], fill=255)
    md.pieslice([x, y, x + w, y + w], 180, 360, fill=255)
    glass = img.copy()
    gd = ImageDraw.Draw(glass)
    for i in range(14):
        gd.point((x + R.randint(0, w), y + R.randint(0, h // 2)), fill=(180, 180, 200))
    if moon:
        mx, my = x + w * 2 // 3, y + r // 2 + 6
        gd.ellipse([mx - 7, my - 7, mx + 7, my + 7], fill=MOON)
        gd.ellipse([mx - 4, my - 6, mx + 8, my + 6], fill=NIGHT0)
    # trees silhouette
    for xx in range(x, x + w + 1):
        th = int(8 + 5 * math.sin(xx * 0.5) + R.randint(0, 3))
        gd.line([xx, y + h - th, xx, y + h], fill=(8, 10, 16))
    bg = img.copy()
    img.paste(glass, (0, 0), mask)
    # mullions
    d.line([x + r, y, x + r, y + h], fill=WOOD0, width=2)
    d.line([x, y + h // 2 + 4, x + w, y + h // 2 + 4], fill=WOOD0, width=2)
    d.rectangle([x - 5, y + h + 2, x + w + 5, y + h + 6], fill=STONE3, outline=INK)  # sill


def door(img, x, y, w, h, plaque=True, color=WOOD2):
    d = ImageDraw.Draw(img)
    d.rectangle([x - 4, y - 4, x + w + 4, y + h], fill=WOOD0, outline=INK)
    d.pieslice([x - 4, y - 14, x + w + 4, y + 6], 180, 360, fill=WOOD0, outline=INK)
    d.rectangle([x, y, x + w, y + h], fill=color, outline=INK)
    hw = w // 2
    for (px0, px1) in ((x + 3, x + hw - 2), (x + hw + 2, x + w - 3)):
        d.rectangle([px0, y + 5, px1, y + h // 2 - 3], fill=WOOD1, outline=WOOD0)
        d.rectangle([px0, y + h // 2 + 3, px1, y + h - 6], fill=WOOD1, outline=WOOD0)
    d.line([x + hw, y, x + hw, y + h], fill=WOOD0)
    d.rectangle([x + w - 9, y + h // 2 - 1, x + w - 6, y + h // 2 + 2], fill=BRASS2, outline=BRASS0)
    if plaque:
        d.rectangle([x + hw - 9, y - 11, x + hw + 9, y - 5], fill=BRASS1, outline=BRASS0)
        d.line([x + hw - 6, y - 8, x + hw + 6, y - 8], fill=BRASS0)


def frame_portrait(img, x, y, w, h, kind=0):
    d = ImageDraw.Draw(img)
    d.rectangle([x - 3, y - 3, x + w + 3, y + h + 3], fill=BRASS0, outline=INK)
    d.rectangle([x - 1, y - 1, x + w + 1, y + h + 1], fill=BRASS1)
    bgc = [(40, 34, 30), (30, 36, 34), (44, 26, 30), (34, 30, 40)][kind % 4]
    d.rectangle([x, y, x + w, y + h], fill=bgc)
    cx = x + w // 2
    # bust silhouette: shoulders + head
    skin = (150, 126, 104)
    d.pieslice([cx - w // 2 + 2, y + h * 2 // 3, cx + w // 2 - 2, y + h + h // 3], 180, 360, fill=(26, 22, 24))
    d.rectangle([cx - w // 2 + 2, y + h * 5 // 6, cx + w // 2 - 2, y + h], fill=(26, 22, 24))
    d.ellipse([cx - 5, y + h // 3 - 4, cx + 5, y + h // 3 + 8], fill=skin)
    d.ellipse([cx - 6, y + h // 3 - 7, cx + 6, y + h // 3 + 1], fill=[(40, 28, 20), (70, 50, 30), (20, 18, 18), (90, 70, 40)][kind % 4])
    d.line([cx, y + h * 2 // 3, cx, y + h - 2], fill=BURG2)  # tie
    if kind == 2:  # scratched-out face
        for i in range(5):
            d.line([cx - 6, y + h // 3 - 4 + i * 2, cx + 6, y + h // 3 + i * 2], fill=(10, 6, 8))
    if kind == 3:  # eyes that follow
        d.point([(cx - 2, y + h // 3 + 2), (cx + 2, y + h // 3 + 2)], fill=(200, 30, 40))
    d.rectangle([cx - 5, y + h + 4, cx + 5, y + h + 6], fill=BRASS1)  # name plate


def sconce(img, x, y):
    d = ImageDraw.Draw(img)
    d.rectangle([x - 2, y, x + 2, y + 10], fill=BRASS1, outline=BRASS0)
    d.line([x - 6, y + 10, x + 6, y + 10], fill=BRASS1)
    d.rectangle([x - 1, y - 8, x + 1, y - 1], fill=PARCH)
    d.point((x, y - 10), fill=(255, 220, 140))
    d.point((x, y - 9), fill=(255, 170, 60))


def vignette(img, edge=8):
    d = ImageDraw.Draw(img)
    w, h = img.size
    d.rectangle([0, h - edge, w, h], fill=INK)
    d.line([0, h - edge, w, h - edge], fill=WOOD0)


def shadow_strip(img, y, h=10, x0=0, x1=None, a=110):
    x1 = x1 or img.size[0]
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(sh)
    for i in range(h):
        d.line([x0, y + i, x1, y + i], fill=(0, 0, 0, int(a * (1 - i / h))))
    img.alpha_composite(sh)


def rug(img, x0, y0, x1, y1):
    d = ImageDraw.Draw(img)
    d.rectangle([x0, y0, x1, y1], fill=BURG1, outline=INK)
    d.rectangle([x0 + 3, y0 + 3, x1 - 3, y1 - 3], outline=BRASS0)
    d.rectangle([x0 + 6, y0 + 6, x1 - 6, y1 - 6], fill=BURG2, outline=BURG0)
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    for k in range(4, 0, -1):
        rw, rh = (x1 - x0) * k // 10, (y1 - y0) * k // 10
        d.polygon([(cx, cy - rh), (cx + rw, cy), (cx, cy + rh), (cx - rw, cy)], outline=[BRASS0, BURG3, BURG0, BRASS1][k % 4])
    for xx in range(x0 + 10, x1 - 8, 8):
        d.point([(xx, y0 + 4), (xx, y1 - 4)], fill=BRASS1)
    noise_fill(img, x0 + 7, y0 + 7, x1 - 7, y1 - 7, BURG2, 4, 0.12)
    for xx in range(x0, x1 + 1, 3):  # fringe
        d.line([xx, y0 - 2, xx, y0], fill=PARCH2)
        d.line([xx, y1, xx, y1 + 2], fill=PARCH2)


# ---------------------------------------------------------------- rooms
def dorm():
    W, H, WALL = 640, 360, 120
    img = Image.new('RGBA', (W, H), INK)
    planks(img, 0, WALL, W, H)
    damask(img, 0, 8, W, 78, GRN1, GRN2)
    wainscot(img, 0, 78, W, WALL)
    crown(img, 0, W)
    arched_window(img, 300, 20, 50, 74)
    door(img, 560, 44, 44, 76)
    frame_portrait(img, 470, 24, 26, 34, 0)
    rug(img, 210, 200, 430, 300)
    shadow_strip(img, WALL, 14)
    vignette(img)
    img.save(OUT + 'rooms/dorm.png')


def hallway():
    W, H, WALL = 1280, 360, 130
    img = Image.new('RGBA', (W, H), INK)
    d = ImageDraw.Draw(img)
    # stone floor checker
    t = 20
    for yy in range(WALL, H, t):
        for xx in range(0, W, t):
            c = STONE1 if ((xx // t + yy // t) % 2) else STONE0
            d.rectangle([xx, yy, xx + t - 1, yy + t - 1], fill=c)
            d.line([xx, yy, xx + t - 1, yy], fill=STONE2 if c == STONE1 else STONE1)
    noise_fill(img, 0, WALL, W, H, STONE1, 4, 0.12)
    # wall: stone upper + wood paneling
    d.rectangle([0, 8, W, 86], fill=STONE1)
    for yy in range(8, 86, 12):
        off = 0 if (yy // 12) % 2 else 14
        for xx in range(-off, W, 28):
            d.rectangle([xx, yy, xx + 27, yy + 11], fill=jitter(STONE1, 4), outline=STONE0)
            d.line([xx + 1, yy + 1, xx + 26, yy + 1], fill=STONE2)
    wainscot(img, 0, 86, W, WALL)
    crown(img, 0, W)
    # runner carpet
    d.rectangle([0, 210, W, 290], fill=BURG1)
    d.line([0, 212, W, 212], fill=BRASS0)
    d.line([0, 288, W, 288], fill=BRASS0)
    d.line([0, 209, W, 209], fill=INK)
    d.line([0, 291, W, 291], fill=INK)
    for xx in range(0, W, 32):
        d.polygon([(xx + 16, 238), (xx + 26, 250), (xx + 16, 262), (xx + 6, 250)], outline=BURG3)
        d.point((xx + 16, 250), fill=BRASS1)
    noise_fill(img, 0, 214, W, 287, BURG1, 4, 0.12)
    # stains near the possessed student
    for _ in range(40):
        x = R.randint(700, 900); y = R.randint(220, 300)
        d.point((x, y), fill=(90, 8, 16))
        if R.random() < 0.4:
            d.line([x, y, x + R.randint(1, 4), y], fill=(70, 6, 12))
    # windows, portraits, sconces
    for i, x in enumerate(range(240, 1100, 210)):
        arched_window(img, x, 20, 40, 64, moon=(i == 1))
    for i, x in enumerate(range(340, 1100, 210)):
        frame_portrait(img, x, 30, 24, 32, i + 1)
    for x in range(190, 1200, 105):
        sconce(img, x, 50)
    door(img, 70, 50, 44, 76)
    door(img, 1160, 50, 48, 76, color=(56, 32, 28))
    # notice board
    d.rectangle([150, 40, 186, 72], fill=(92, 66, 44), outline=INK)
    for k, c in enumerate([PARCH, (180, 60, 60), PARCH2, PARCH]):
        px, py = 153 + (k % 2) * 16, 43 + (k // 2) * 14
        d.rectangle([px, py, px + 13, py + 11], fill=c)
        d.point((px + 6, py + 1), fill=(150, 30, 30))
    shadow_strip(img, WALL, 14)
    vignette(img)
    img.save(OUT + 'rooms/hallway.png')


def classroom():
    W, H, WALL = 640, 360, 130
    img = Image.new('RGBA', (W, H), INK)
    d = ImageDraw.Draw(img)
    planks(img, 0, WALL, W, H, h=12)
    damask(img, 0, 8, W, 90, BURG0, BURG1)
    wainscot(img, 0, 90, W, WALL)
    crown(img, 0, W)
    door(img, 40, 54, 44, 76)
    arched_window(img, 560, 22, 40, 64)
    # map of the campus on the wall (pinned)
    d.rectangle([110, 30, 150, 64], fill=PARCH2, outline=INK)
    for k in range(6):
        d.line([114 + R.randint(0, 30), 34 + R.randint(0, 26), 114 + R.randint(0, 30), 34 + R.randint(0, 26)], fill=(110, 80, 50))
    d.rectangle([128, 44, 134, 50], outline=(150, 30, 30))
    # long rug under desks
    d.rectangle([150, 180, 520, 338], fill=GRN0, outline=INK)
    d.rectangle([154, 184, 516, 334], outline=BRASS0)
    noise_fill(img, 155, 185, 515, 333, GRN0, 3, 0.15)
    shadow_strip(img, WALL, 14)
    vignette(img)
    img.save(OUT + 'rooms/classroom.png')


def battle_bg():
    W, H = 640, 360
    img = Image.new('RGBA', (W, H), INK)
    d = ImageDraw.Draw(img)
    # dim hallway perspective
    d.rectangle([0, 0, W, 150], fill=STONE0)
    for yy in range(0, 150, 14):
        off = 0 if (yy // 14) % 2 else 16
        for xx in range(-off, W, 32):
            d.rectangle([xx, yy, xx + 31, yy + 13], fill=jitter(STONE0, 3), outline=(22, 21, 26))
    arched_window(img, 290, 20, 60, 100)
    frame_portrait(img, 120, 40, 30, 40, 2)
    frame_portrait(img, 480, 40, 30, 40, 3)
    wainscot(img, 0, 150, W, 190)
    for yy in range(190, H):
        t = (yy - 190) / (H - 190)
        c = tuple(int(BURG0[i] * (1 - t) + (20, 8, 12)[i] * t) for i in range(3))
        d.line([0, yy, W, yy], fill=c)
    noise_fill(img, 0, 190, W, H, BURG0, 4, 0.1)
    # platforms (ellipses) like the classic battle layout
    def plat(cx, cy, rx, ry):
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(30, 12, 18), outline=BRASS0)
        d.ellipse([cx - rx + 8, cy - ry + 4, cx + rx - 8, cy + ry - 4], outline=BURG2)
    plat(470, 186, 90, 18)
    plat(150, 290, 110, 22)
    img.save(OUT + 'rooms/battle_bg.png')


# ---------------------------------------------------------------- furniture
def save(img, name):
    img.save(OUT + 'props/' + name + '.png')


def bed():
    img = Image.new('RGBA', (80, 112), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # headboard
    d.rectangle([2, 0, 77, 26], fill=WOOD2, outline=INK)
    d.pieslice([10, -10, 70, 20], 180, 360, fill=WOOD2, outline=INK)
    d.rectangle([8, 6, 71, 22], fill=WOOD1, outline=WOOD0)
    for x in (14, 30, 46, 62):
        d.line([x, 8, x, 20], fill=WOOD3)
    d.rectangle([0, 0, 5, 110], fill=WOOD1, outline=INK)
    d.rectangle([74, 0, 79, 110], fill=WOOD1, outline=INK)
    d.rectangle([1, -1, 4, 2], fill=BRASS1)
    d.rectangle([75, -1, 78, 2], fill=BRASS1)
    # mattress + sheets
    d.rectangle([6, 24, 73, 100], fill=(190, 180, 168), outline=INK)
    d.rectangle([12, 28, 40, 42], fill=(222, 214, 200), outline=(140, 130, 120))  # pillows
    d.rectangle([42, 28, 68, 42], fill=(222, 214, 200), outline=(140, 130, 120))
    # duvet burgundy with quilting
    d.rectangle([6, 48, 73, 100], fill=BURG2, outline=INK)
    d.rectangle([6, 48, 73, 54], fill=(200, 190, 176))  # folded sheet
    for y in range(58, 100, 10):
        d.line([7, y, 72, y], fill=BURG1)
    for x in range(16, 72, 14):
        d.line([x, 55, x, 99], fill=BURG1)
    d.rectangle([6, 96, 73, 103], fill=BURG1, outline=INK)
    # foot board
    d.rectangle([2, 102, 77, 111], fill=WOOD2, outline=INK)
    d.line([3, 104, 76, 104], fill=WOOD3)
    save(img, 'bed')


def bookshelf(w=72, h=112, name='bookshelf'):
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w - 1, h - 1], fill=WOOD1, outline=INK)
    d.rectangle([0, 0, w - 1, 5], fill=WOOD3, outline=INK)
    spines = [BURG2, GRN2, (40, 46, 72), (120, 96, 60), BURG1, (70, 60, 50), GRN3, (90, 40, 40), (60, 52, 80), PARCH2]
    shelves = 4
    sh = (h - 14) // shelves
    for s in range(shelves):
        y0 = 7 + s * sh
        d.rectangle([4, y0, w - 5, y0 + sh - 4], fill=WOOD0)
        x = 5
        while x < w - 7:
            bw = R.randint(3, 6)
            bh = R.randint(sh - 14, sh - 6)
            if R.random() < 0.08 and x < w - 16:  # skull / candle / gap
                if R.random() < 0.5:
                    d.ellipse([x, y0 + sh - 13, x + 8, y0 + sh - 5], fill=PARCH)
                    d.point([(x + 2, y0 + sh - 10), (x + 5, y0 + sh - 10)], fill=INK)
                else:
                    d.rectangle([x + 2, y0 + sh - 14, x + 4, y0 + sh - 5], fill=PARCH)
                    d.point((x + 3, y0 + sh - 16), fill=(255, 190, 80))
                x += 10
                continue
            c = R.choice(spines)
            if R.random() < 0.12:  # leaning book
                d.polygon([(x, y0 + sh - 4), (x + bw, y0 + sh - 4), (x + bw + 4, y0 + sh - 4 - bh), (x + 4, y0 + sh - 4 - bh)], fill=c, outline=INK)
                x += bw + 5
                continue
            d.rectangle([x, y0 + sh - 4 - bh, x + bw - 1, y0 + sh - 5], fill=c)
            d.line([x, y0 + sh - 4 - bh + 3, x + bw - 1, y0 + sh - 4 - bh + 3], fill=BRASS1)
            d.line([x + bw - 1, y0 + sh - 4 - bh, x + bw - 1, y0 + sh - 5], fill=tuple(v // 2 for v in c))
            x += bw
        d.rectangle([2, y0 + sh - 4, w - 3, y0 + sh - 1], fill=WOOD3, outline=WOOD0)
    d.rectangle([0, h - 6, w - 1, h - 1], fill=WOOD0, outline=INK)
    save(img, name)


def desk():
    img = Image.new('RGBA', (108, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # top surface
    d.rectangle([0, 20, 107, 44], fill=WOOD3, outline=INK)
    d.rectangle([3, 23, 104, 41], fill=(28, 52, 40), outline=WOOD2)  # green leather inlay
    # front face with drawers
    d.rectangle([0, 44, 107, 66], fill=WOOD2, outline=INK)
    for x0 in (4, 72):
        d.rectangle([x0, 47, x0 + 31, 55], fill=WOOD1, outline=WOOD0)
        d.rectangle([x0 + 13, 50, x0 + 18, 52], fill=BRASS2)
        d.rectangle([x0, 57, x0 + 31, 64], fill=WOOD1, outline=WOOD0)
        d.rectangle([x0 + 13, 59, x0 + 18, 61], fill=BRASS2)
    d.rectangle([2, 66, 6, 71], fill=WOOD0)
    d.rectangle([101, 66, 105, 71], fill=WOOD0)
    # laptop (open, screen facing viewer at angle)
    d.polygon([(38, 2), (70, 2), (72, 28), (36, 28)], fill=(44, 46, 54), outline=INK)
    d.rectangle([40, 5, 68, 25], fill=(60, 110, 140))
    for i, y in enumerate(range(8, 24, 3)):
        d.line([43, y, 43 + R.randint(8, 22), y], fill=(190, 225, 235) if i else (240, 240, 240))
    d.rectangle([60, 18, 66, 23], fill=(200, 60, 60))  # unread mail badge
    d.polygon([(34, 28), (74, 28), (78, 36), (30, 36)], fill=(70, 72, 82), outline=INK)
    for x in range(36, 72, 4):
        d.line([x, 31, x + 2, 31], fill=(40, 42, 50))
    # banker's lamp
    d.rectangle([88, 26, 98, 30], fill=BRASS1, outline=INK)
    d.line([93, 26, 93, 14], fill=BRASS1, width=2)
    d.pieslice([82, 6, 104, 22], 180, 360, fill=GRN3, outline=INK)
    d.line([84, 14, 102, 14], fill=(255, 230, 150))
    # papers + mug + quill
    d.rectangle([8, 26, 24, 38], fill=PARCH, outline=PARCH2)
    d.rectangle([11, 24, 27, 36], fill=PARCH, outline=PARCH2)
    for y in range(27, 35, 2):
        d.line([13, y, 24, y], fill=(120, 110, 90))
    d.rectangle([76, 30, 82, 38], fill=(200, 196, 186), outline=INK)
    d.line([26, 22, 32, 34], fill=(230, 230, 230))
    save(img, 'desk')


def chair():
    img = Image.new('RGBA', (26, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([3, 0, 22, 18], fill=WOOD2, outline=INK)
    d.rectangle([6, 3, 19, 15], fill=BURG2, outline=BURG0)
    d.rectangle([1, 18, 24, 26], fill=WOOD3, outline=INK)
    d.rectangle([2, 26, 5, 33], fill=WOOD0)
    d.rectangle([20, 26, 23, 33], fill=WOOD0)
    save(img, 'chair')


def nightstand():
    img = Image.new('RGBA', (28, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 18, 27, 26], fill=WOOD3, outline=INK)
    d.rectangle([0, 26, 27, 43], fill=WOOD2, outline=INK)
    d.rectangle([3, 29, 24, 37], fill=WOOD1, outline=WOOD0)
    d.rectangle([12, 32, 15, 34], fill=BRASS2)
    # candle holder
    d.rectangle([8, 18, 18, 20], fill=BRASS1, outline=INK)
    d.rectangle([11, 6, 15, 18], fill=PARCH, outline=PARCH2)
    d.ellipse([11, 0, 15, 6], fill=(255, 200, 90))
    d.point((13, 2), fill=(255, 250, 220))
    save(img, 'nightstand')


def student_desk():
    img = Image.new('RGBA', (56, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([2, 0, 53, 14], fill=WOOD3, outline=INK)
    d.line([3, 2, 52, 2], fill=WOOD4)
    d.rectangle([2, 14, 53, 24], fill=WOOD2, outline=INK)
    d.rectangle([4, 24, 7, 34], fill=WOOD0)
    d.rectangle([48, 24, 51, 34], fill=WOOD0)
    # inkwell + book on desk
    d.rectangle([40, 3, 45, 8], fill=(20, 20, 30), outline=INK)
    k = R.random()
    if k < 0.5:
        d.rectangle([10, 3, 28, 11], fill=R.choice([BURG2, GRN2, (40, 46, 72)]), outline=INK)
        d.line([19, 3, 19, 11], fill=PARCH)
    else:
        d.rectangle([12, 3, 26, 11], fill=PARCH, outline=PARCH2)
    # chair seen from behind (student faces the board)
    d.rectangle([14, 30, 41, 37], fill=WOOD2, outline=INK)
    d.rectangle([12, 36, 43, 47], fill=WOOD2, outline=INK)
    d.line([16, 39, 39, 39], fill=WOOD3)
    d.line([16, 43, 39, 43], fill=WOOD1)
    d.rectangle([14, 47, 17, 51], fill=WOOD0)
    d.rectangle([38, 47, 41, 51], fill=WOOD0)
    save(img, 'student_desk')


def chalkboard():
    img = Image.new('RGBA', (220, 92), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 219, 84], fill=WOOD2, outline=INK)
    d.rectangle([5, 5, 214, 79], fill=(28, 44, 36), outline=WOOD0)
    noise_fill(img, 6, 6, 214, 79, (28, 44, 36), 3, 0.3)
    # chalk smudges
    for _ in range(10):
        x, y = R.randint(10, 200), R.randint(10, 70)
        for i in range(R.randint(6, 16)):
            d.point((x + i, y + R.randint(-1, 1)), fill=(64, 82, 72))
    # tray + chalk + eraser
    d.rectangle([2, 82, 217, 88], fill=WOOD3, outline=INK)
    d.rectangle([30, 80, 38, 82], fill=(235, 235, 225))
    d.rectangle([150, 78, 168, 82], fill=(90, 70, 50), outline=INK)
    save(img, 'chalkboard')


def lectern():
    img = Image.new('RGBA', (36, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(0, 6), (35, 6), (32, 16), (3, 16)], fill=WOOD3, outline=INK)
    d.rectangle([8, 2, 27, 10], fill=PARCH, outline=PARCH2)
    d.line([17, 2, 17, 10], fill=PARCH2)
    d.rectangle([7, 16, 28, 46], fill=WOOD2, outline=INK)
    d.rectangle([11, 20, 24, 40], fill=WOOD1, outline=WOOD0)
    d.rectangle([3, 46, 32, 51], fill=WOOD1, outline=INK)
    save(img, 'lectern')


def clock():
    img = Image.new('RGBA', (30, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.pieslice([0, 0, 29, 24], 180, 360, fill=WOOD2, outline=INK)
    d.rectangle([0, 12, 29, 40], fill=WOOD2, outline=INK)
    d.ellipse([4, 10, 25, 31], fill=PARCH, outline=BRASS0)
    d.line([14, 20, 14, 13], fill=INK); d.line([14, 20, 19, 22], fill=INK)
    d.rectangle([4, 40, 25, 88], fill=WOOD1, outline=INK)
    d.rectangle([8, 44, 21, 80], fill=(20, 14, 12), outline=WOOD0)
    d.line([14, 44, 14, 70], fill=BRASS1)
    d.ellipse([10, 68, 18, 76], fill=BRASS2, outline=BRASS0)
    d.rectangle([1, 88, 28, 95], fill=WOOD2, outline=INK)
    save(img, 'clock')


def bench():
    img = Image.new('RGBA', (84, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 83, 12], fill=WOOD2, outline=INK)
    for x in range(6, 80, 12):
        d.line([x, 2, x, 10], fill=WOOD1)
    d.rectangle([0, 12, 83, 22], fill=BURG2, outline=INK)
    d.line([2, 14, 81, 14], fill=BURG3)
    d.rectangle([2, 22, 6, 33], fill=WOOD0)
    d.rectangle([77, 22, 81, 33], fill=WOOD0)
    save(img, 'bench')


def light_tex():
    s = 128
    img = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    px = img.load()
    for y in range(s):
        for x in range(s):
            r = math.hypot(x - s / 2, y - s / 2) / (s / 2)
            a = max(0.0, 1 - r)
            a = a * a
            # banded falloff for a pixel-art look
            a = round(a * 6) / 6
            px[x, y] = (255, 255, 255, int(255 * a))
    img.save(OUT + 'props/light.png')


import os
os.makedirs(OUT + 'rooms', exist_ok=True)
os.makedirs(OUT + 'props', exist_ok=True)
dorm(); hallway(); classroom(); battle_bg()
bed(); bookshelf(); bookshelf(52, 112, 'bookshelf_small'); desk(); chair(); nightstand(); student_desk(); chalkboard(); lectern(); clock(); bench(); light_tex()
print('ok')
