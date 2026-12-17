#!/usr/bin/env python3
"""Generates the game's pixel-art PNGs straight into the Godot project.
Run:  python3 tools/generate_assets.py     (requires Pillow)
Outputs: assets/tiles/tileset.png (8x3 tiles of 16x16), assets/characters/player_sheet.png (4x4 frames of 16x24).
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def hx(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)

OUT, SHADOW, CREAM, WOOD, DWOOD = hx("#302633"), hx("#514557"), hx("#E4D5B7"), hx("#9A684F"), hx("#5C3D3A")
FOLIAGE, ROSE, COOL, LAV, GOLD, CRIM = hx("#819778"), hx("#C77D91"), hx("#647B91"), hx("#A68BE0"), hx("#E6BD67"), hx("#A83F54")

def mix(a, b, t):
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3)) + (255,)

def rect(d, ox, oy, x0, y0, x1, y1, c):
    d.rectangle([ox + x0, oy + y0, ox + x1, oy + y1], fill=c)

# ---------------- Tileset ----------------
# (floor, wall top, wall face) per theme: SAFE, RESTRICTED, SUPERNATURAL
THEMES = [(WOOD, CREAM, DWOOD), (DWOOD, COOL, SHADOW), (SHADOW, LAV, CRIM)]

def floor_tile(d, ox, oy, fl, alt):
    rect(d, ox, oy, 0, 0, 15, 15, fl)
    line = mix(fl, OUT, 0.30)
    for y in (7, 15):
        rect(d, ox, oy, 0, y, 15, y, line)
    for x, y in ([(4, 3), (11, 11)] if alt else [(12, 3), (3, 11)]):
        rect(d, ox, oy, x, y, x, y, mix(fl, OUT, 0.18))

def wall_tile(d, ox, oy, top, face):
    rect(d, ox, oy, 0, 0, 15, 9, top)
    rect(d, ox, oy, 0, 0, 15, 0, OUT)
    rect(d, ox, oy, 0, 1, 15, 1, mix(top, (255, 255, 255, 255), 0.25))
    rect(d, ox, oy, 0, 10, 15, 14, face)
    for x in (4, 12):
        rect(d, ox, oy, x, 11, x, 13, mix(face, OUT, 0.35))
    rect(d, ox, oy, 0, 15, 15, 15, OUT)

def door_tile(d, ox, oy, fl, locked):
    floor_tile(d, ox, oy, fl, False)
    rect(d, ox, oy, 2, 0, 13, 15, OUT)
    rect(d, ox, oy, 3, 1, 12, 15, DWOOD if locked else WOOD)
    rect(d, ox, oy, 4, 2, 11, 7, mix(DWOOD if locked else WOOD, OUT, 0.2))
    if locked:
        rect(d, ox, oy, 6, 8, 9, 12, GOLD)
        rect(d, ox, oy, 7, 6, 8, 7, GOLD)
    else:
        rect(d, ox, oy, 10, 9, 10, 9, GOLD)

def desk_tile(d, ox, oy, fl):
    floor_tile(d, ox, oy, fl, False)
    rect(d, ox, oy, 1, 3, 14, 13, OUT)
    rect(d, ox, oy, 2, 4, 13, 8, mix(WOOD, CREAM, 0.35))
    rect(d, ox, oy, 2, 9, 13, 12, WOOD)
    rect(d, ox, oy, 2, 14, 3, 15, OUT)
    rect(d, ox, oy, 12, 14, 13, 15, OUT)

def bed_tile(d, ox, oy, fl):
    floor_tile(d, ox, oy, fl, False)
    rect(d, ox, oy, 1, 1, 14, 15, OUT)
    rect(d, ox, oy, 2, 2, 13, 14, CREAM)
    rect(d, ox, oy, 2, 8, 13, 14, ROSE)
    rect(d, ox, oy, 3, 3, 8, 6, mix(CREAM, (255, 255, 255, 255), 0.4))
    rect(d, ox, oy, 2, 8, 13, 8, mix(ROSE, OUT, 0.3))

def shelf_tile(d, ox, oy, fl):
    floor_tile(d, ox, oy, fl, False)
    rect(d, ox, oy, 1, 1, 14, 15, OUT)
    rect(d, ox, oy, 2, 2, 13, 14, DWOOD)
    for sy in (2, 7, 12):
        books = [ROSE, FOLIAGE, GOLD, COOL, LAV]
        for i, bx in enumerate(range(3, 13, 2)):
            rect(d, ox, oy, bx, sy, bx + 1, sy + 3, books[(i + sy) % 5])
        rect(d, ox, oy, 2, sy + 4, 13, sy + 4, OUT)

def build_tileset():
    img = Image.new("RGBA", (8 * 16, 3 * 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for row, (fl, top, face) in enumerate(THEMES):
        oy = row * 16
        floor_tile(d, 0, oy, fl, False)
        floor_tile(d, 16, oy, fl, True)
        wall_tile(d, 32, oy, top, face)
        door_tile(d, 48, oy, fl, False)
        door_tile(d, 64, oy, fl, True)
        desk_tile(d, 80, oy, fl)
        bed_tile(d, 96, oy, fl)
        shelf_tile(d, 112, oy, fl)
    p = os.path.join(ROOT, "assets/tiles/tileset.png")
    img.save(p)
    return p

# ---------------- Character sheet ----------------
SKIN = hx("#E8C9A8")

def draw_char(d, ox, oy, direction, frame, hair=DWOOD, cloth=ROSE, legs=SHADOW):
    bob = 1 if frame in (1, 3) else 0
    lift_l = 1 if frame == 1 else 0
    lift_r = 1 if frame == 3 else 0
    R = lambda x0, y0, x1, y1, c: rect(d, ox, oy, x0, y0, x1, y1, c)
    # outline silhouette
    R(3, 1 + bob, 12, 10 + bob, OUT)
    R(3, 9 + bob, 12, 19 + bob, OUT)
    R(4, 18, 7, 23 - lift_l, OUT)
    R(8, 18, 11, 23 - lift_r, OUT)
    # legs, torso, head
    R(5, 19, 6, 22 - lift_l, legs)
    R(9, 19, 10, 22 - lift_r, legs)
    R(4, 10 + bob, 11, 18 + bob, cloth)
    R(4, 14 + bob, 11, 14 + bob, mix(cloth, OUT, 0.25))
    R(4, 2 + bob, 11, 9 + bob, SKIN)
    if direction == "down":
        R(4, 2 + bob, 11, 4 + bob, hair); R(4, 5 + bob, 4, 7 + bob, hair); R(11, 5 + bob, 11, 7 + bob, hair)
        R(6, 6 + bob, 6, 6 + bob, OUT); R(9, 6 + bob, 9, 6 + bob, OUT)
    elif direction == "up":
        R(4, 2 + bob, 11, 9 + bob, hair)
    elif direction == "left":
        R(4, 2 + bob, 11, 4 + bob, hair); R(8, 5 + bob, 11, 9 + bob, hair)
        R(5, 6 + bob, 5, 6 + bob, OUT)
    else:
        R(4, 2 + bob, 11, 4 + bob, hair); R(4, 5 + bob, 7, 9 + bob, hair)
        R(10, 6 + bob, 10, 6 + bob, OUT)

def build_player():
    img = Image.new("RGBA", (4 * 16, 4 * 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for row, direction in enumerate(["down", "left", "right", "up"]):
        for col in range(4):
            draw_char(d, col * 16, row * 24, direction, col)
    p = os.path.join(ROOT, "assets/characters/player_sheet.png")
    img.save(p)
    return p

if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "assets/tiles"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "assets/characters"), exist_ok=True)
    for p in (build_tileset(), build_player()):
        print("wrote", p)
