#!/usr/bin/env python3
"""UNPLAYED ACT — procedural pixel-art generator (tiles, props, characters, portraits, light)."""
import os, math, random
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GEN = os.path.join(HERE, "..", "assets", "gen")
os.makedirs(GEN, exist_ok=True)
random.seed(7)

# ---------------------------------------------------------------- palette
def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

INK = hx("#0b1018")
NIGHT = hx("#101826")
COLD = hx("#1c2a3a")
SLATE = hx("#2e4257")
STEEL = hx("#4c6478")
ICE = hx("#8fb3c9")
FROST = hx("#cfe3ef")
SNOW = hx("#eef5fa")
WARM_D = hx("#2a1f1a")
WOOD_D = hx("#3d2a1f")
WOOD = hx("#6b4a32")
WOOD_L = hx("#8f6845")
WOOD_LL = hx("#a9845c")
CREAM = hx("#e8dcc4")
CREAM_D = hx("#c9b994")
GOLD = hx("#d9a441")
LAMP = hx("#ffd27a")
RED = hx("#a23b3b")
RED_D = hx("#6e2727")
GREEN = hx("#3f5b45")
GREEN_L = hx("#6f8f6a")
SKIN = hx("#e0b08c")
SKIN_D = hx("#b98565")
SKIN_L = hx("#f0c8a4")


def new(w, h, fill=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), fill)


def px(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


def rect(img, x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px(img, xx, yy, c)


def dither(img, x, y, w, h, c, density=0.12, seed=1):
    rng = random.Random(seed)
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if rng.random() < density:
                px(img, xx, yy, c)


# ================================================================ TILES
T = 16


def tile_wood(idx):
    img = new(T, T, WOOD)
    # plank rows, 4px each
    for row in range(4):
        y = row * 4
        base = WOOD if (row + idx) % 2 == 0 else (0x62, 0x43, 0x2d, 255)
        rect(img, 0, y, T, 1, (0x4a, 0x33, 0x23, 255))
        rect(img, 0, y + 1, T, 3, base)
        # grain
        g = (0x79, 0x56, 0x3a, 255)
        rect(img, 2, y + 2, 3, 1, g)
        rect(img, 9, y + 1, 2, 1, g)
        # vertical joint
        jx = (row * 5 + idx * 3) % T
        rect(img, jx, y + 1, 1, 3, (0x4a, 0x33, 0x23, 255))
    return img


def tile_lino(idx):
    img = new(T, T, hx("#57605a"))
    rng = random.Random(10 + idx)
    for y in range(T):
        for x in range(T):
            if rng.random() < 0.08:
                px(img, x, y, hx("#626b63"))
            elif rng.random() < 0.05:
                px(img, x, y, hx("#4b544e"))
    rect(img, 0, 0, T, 1, hx("#4b544e"))
    rect(img, 0, 0, 1, T, hx("#4b544e"))
    if idx == 1:
        rect(img, 8, 8, 1, 1, hx("#3e4741"))
    return img


def tile_kitchen(idx):
    img = new(T, T, hx("#c8bd9f"))
    for cy in range(2):
        for cx in range(2):
            if (cx + cy + idx) % 2 == 0:
                rect(img, cx * 8, cy * 8, 8, 8, hx("#3f5652"))
    # thin grout
    for i in range(T):
        px(img, 7, i, hx("#8e8670"))
        px(img, 15, i, hx("#8e8670"))
        px(img, i, 7, hx("#8e8670"))
        px(img, i, 15, hx("#8e8670"))
    return img


def tile_concrete(idx):
    img = new(T, T, hx("#4e5661"))
    rng = random.Random(20 + idx)
    for y in range(T):
        for x in range(T):
            r = rng.random()
            if r < 0.10:
                px(img, x, y, hx("#5a626e"))
            elif r < 0.17:
                px(img, x, y, hx("#444c57"))
    rect(img, 0, 0, T, 1, hx("#3d444e"))
    if idx:
        rect(img, 5, 6, 4, 1, hx("#3d444e"))
        rect(img, 7, 6, 1, 4, hx("#3d444e"))
    return img


def tile_wall():
    img = new(T, T, hx("#b3a17f"))
    # wallpaper with subtle vertical stripes
    for x in range(T):
        if x % 4 == 0:
            rect(img, x, 0, 1, 10, hx("#a8956f"))
    # tiny floral dots
    for yy in (3, 7):
        for xx in (2, 10):
            px(img, xx, yy, hx("#9c8a66"))
            px(img, xx + 1, yy, hx("#9c8a66"))
    # wainscot
    rect(img, 0, 10, T, 1, hx("#3a281c"))
    rect(img, 0, 11, T, 5, hx("#5b3c2a"))
    rect(img, 1, 12, T - 2, 3, hx("#6a4832"))
    rect(img, 0, 15, T, 1, hx("#20150f"))
    return img


def tile_wall_window():
    img = tile_wall().copy()
    # frosted window 12x9 in the wall area
    rect(img, 2, 1, 12, 8, hx("#3e2a1e"))
    rect(img, 3, 2, 10, 6, hx("#1d2b3a"))
    for y in range(2, 8):
        for x in range(3, 13):
            t = (y - 2) / 6.0
            c = (int(0x6c + (0xb5 - 0x6c) * t), int(0x8f + (0xd0 - 0x8f) * t), int(0xa6 + (0xe0 - 0xa6) * t), 255)
            px(img, x, y, c)
    # frost / snow
    for (x, y) in [(4, 3), (6, 4), (9, 3), (11, 5), (5, 6), (8, 7), (10, 6)]:
        px(img, x, y, SNOW)
    # mullions
    rect(img, 7, 2, 1, 6, hx("#3e2a1e"))
    rect(img, 3, 5, 10, 1, hx("#3e2a1e"))
    # sill
    rect(img, 1, 9, 14, 1, hx("#8f6845"))
    return img


def tile_void():
    img = new(T, T, hx("#0a0f16"))
    dither(img, 0, 0, T, T, hx("#0d131c"), 0.12, seed=31)
    return img


def tile_rug():
    img = new(T, T, hx("#5e2626"))
    rect(img, 0, 0, T, 2, hx("#7d3232"))
    rect(img, 0, 14, T, 2, hx("#7d3232"))
    rect(img, 0, 0, 2, T, hx("#7d3232"))
    rect(img, 14, 0, 2, T, hx("#7d3232"))
    rect(img, 2, 2, 12, 12, hx("#8a5a2b"))
    rect(img, 3, 3, 10, 10, hx("#5e2626"))
    for (x, y) in [(6, 6), (9, 9), (6, 9), (9, 6)]:
        px(img, x, y, hx("#c9973f"))
    px(img, 7, 7, hx("#c9973f"))
    px(img, 8, 8, hx("#c9973f"))
    return img


def tile_snow():
    img = new(T, T, hx("#c2d3e0"))
    rng = random.Random(41)
    for y in range(T):
        for x in range(T):
            r = rng.random()
            if r < 0.10:
                px(img, x, y, hx("#dbe8f0"))
            elif r < 0.16:
                px(img, x, y, hx("#a9bccb"))
    return img


def tile_threshold():
    img = new(T, T, hx("#4a3527"))
    rect(img, 0, 0, T, 2, hx("#2f2118"))
    rect(img, 0, 2, T, 11, hx("#5a4130"))
    rect(img, 2, 4, 12, 7, hx("#3d2c20"))
    for x in range(3, 13, 2):
        rect(img, x, 5, 1, 5, hx("#513a2a"))
    rect(img, 0, 13, T, 3, hx("#2f2118"))
    return img


def tile_stage():
    img = tile_wood(3)
    rect(img, 0, 7, T, 2, hx("#7a3d2a"))
    for x in (1, 5, 9, 13):
        px(img, x, 7, hx("#d9a441"))
    return img


TILE_DEFS = [
    lambda: tile_wood(0),        # 0 wood a
    lambda: tile_wood(1),        # 1 wood b
    lambda: tile_lino(0),        # 2 lino a
    lambda: tile_lino(1),        # 3 lino b
    lambda: tile_kitchen(0),     # 4 kitchen a
    lambda: tile_kitchen(1),     # 5 kitchen b
    lambda: tile_concrete(0),    # 6 concrete a
    lambda: tile_concrete(1),    # 7 concrete b
    lambda: tile_wall(),         # 8 wall
    lambda: tile_wall_window(),  # 9 wall window
    lambda: tile_void(),         # 10 void
    lambda: tile_rug(),          # 11 rug
    lambda: tile_snow(),         # 12 snow
    lambda: tile_threshold(),    # 13 threshold
    lambda: tile_stage(),        # 14 stage floor
]


def build_tiles():
    cols = 8
    rows = (len(TILE_DEFS) + cols - 1) // cols
    atlas = new(cols * T, rows * T, (0, 0, 0, 0))
    for i, fn in enumerate(TILE_DEFS):
        tile = fn()
        atlas.paste(tile, ((i % cols) * T, (i // cols) * T))
    atlas.save(os.path.join(GEN, "tiles.png"))
    print("tiles:", len(TILE_DEFS))


# ================================================================ PROPS
def prop_box(label=True):
    img = new(16, 16, (0, 0, 0, 0))
    rect(img, 1, 5, 14, 10, hx("#a67c4e"))
    rect(img, 1, 5, 14, 2, hx("#c49a68"))
    rect(img, 1, 13, 14, 2, hx("#7c5934"))
    rect(img, 7, 5, 1, 10, hx("#d9b07c"))
    rect(img, 1, 9, 14, 1, hx("#8a6540"))
    if label:
        rect(img, 3, 10, 4, 3, hx("#efe6d0"))
        px(img, 4, 11, hx("#7a2f2f")); px(img, 5, 11, hx("#7a2f2f"))
    px(img, 0, 15, hx("#00000055"))
    return img


def prop_box_stack():
    img = new(32, 28, (0, 0, 0, 0))
    b = prop_box()
    img.paste(b, (0, 12), b)
    img.paste(b, (15, 12), b)
    img.paste(b, (7, 1), b)
    img.paste(prop_box(False), (8, -1), prop_box(False)) if False else None
    return img


def prop_shelf():
    img = new(32, 28, (0, 0, 0, 0))
    rect(img, 1, 2, 30, 25, hx("#4b3324"))
    rect(img, 2, 3, 28, 23, hx("#3a281d"))
    for row in range(4):
        y = 5 + row * 6
        rect(img, 2, y + 4, 28, 1, hx("#6b4a32"))
        # folders / boxes
        cols = [hx("#b8a37c"), hx("#7d8f7a"), hx("#b0713e"), hx("#8d5b45"), hx("#c9c0a6"), hx("#6d7f92")]
        x = 3
        rng = random.Random(row * 7 + 3)
        while x < 28:
            w = rng.choice([2, 3, 3, 4])
            h = rng.choice([3, 4])
            c = rng.choice(cols)
            rect(img, x, y + 4 - h, min(w, 29 - x), h, c)
            x += w + 1
    rect(img, 1, 26, 30, 1, hx("#20150f"))
    return img


def prop_desk(w=32):
    img = new(w, 26, (0, 0, 0, 0))
    rect(img, 1, 8, w - 2, 13, hx("#6b4a32"))
    rect(img, 1, 8, w - 2, 3, hx("#8f6845"))
    rect(img, 1, 20, 4, 5, hx("#4a3324"))
    rect(img, w - 5, 20, 4, 5, hx("#4a3324"))
    rect(img, w // 2 - 4, 14, 8, 1, hx("#4a3324"))
    # papers
    rect(img, 4, 10, 7, 1, hx("#e8dcc4"))
    rect(img, 5, 11, 6, 1, hx("#d4c6a8"))
    return img


def prop_office_desk():
    img = prop_desk(36)
    # lamp
    rect(img, 27, 4, 1, 5, hx("#2e2a26"))
    rect(img, 25, 3, 5, 2, hx("#d9a441"))
    rect(img, 26, 5, 3, 1, LAMP)
    # papers + folder
    rect(img, 5, 9, 10, 3, hx("#e8dcc4"))
    rect(img, 6, 10, 8, 1, hx("#9a9282"))
    rect(img, 14, 10, 5, 4, hx("#7d5a3c"))
    return img


def prop_kitchen_table():
    img = new(36, 24, (0, 0, 0, 0))
    rect(img, 1, 8, 34, 10, hx("#8a6540"))
    rect(img, 1, 8, 34, 2, hx("#a9845c"))
    rect(img, 3, 18, 3, 5, hx("#4a3324"))
    rect(img, 30, 18, 3, 5, hx("#4a3324"))
    # plates & bowls
    for cx in (7, 17, 27):
        rect(img, cx - 3, 10, 7, 2, hx("#e8dcc4"))
        rect(img, cx - 2, 11, 5, 1, hx("#c9b994"))
    # soup bowl steam (cold air = steam visible)
    rect(img, 12, 4, 1, 3, hx("#cfe3ef"))
    px(img, 11, 3, hx("#cfe3ef")); px(img, 13, 2, hx("#cfe3ef"))
    return img


def prop_guard_desk():
    img = prop_desk(32)
    # monitor / journal
    rect(img, 21, 3, 8, 6, hx("#2a2f36"))
    rect(img, 22, 4, 6, 4, hx("#55707f"))
    rect(img, 24, 9, 2, 1, hx("#2a2f36"))
    rect(img, 4, 11, 6, 3, hx("#e8dcc4"))
    rect(img, 5, 12, 4, 1, hx("#7a6f5c"))
    return img


def prop_radiator():
    img = new(16, 12, (0, 0, 0, 0))
    for x in range(1, 15, 3):
        rect(img, x, 3, 2, 8, hx("#d7d3c8"))
        rect(img, x, 3, 1, 8, hx("#f0ece1"))
        rect(img, x, 10, 2, 1, hx("#9e9a90"))
    rect(img, 1, 4, 14, 1, hx("#b9b5aa"))
    return img


def prop_fridge():
    img = new(16, 26, (0, 0, 0, 0))
    rect(img, 1, 2, 14, 23, hx("#d7dbe0"))
    rect(img, 1, 2, 14, 2, hx("#eef1f4"))
    rect(img, 1, 11, 14, 1, hx("#9aa2ab"))
    rect(img, 12, 5, 1, 4, hx("#7d858e"))
    rect(img, 12, 14, 1, 4, hx("#7d858e"))
    rect(img, 1, 24, 14, 1, hx("#6c747d"))
    return img


def prop_stove():
    img = new(16, 24, (0, 0, 0, 0))
    rect(img, 1, 2, 14, 21, hx("#d7d3c8"))
    rect(img, 1, 2, 14, 2, hx("#3a3a3a"))
    for cx in (5, 11):
        rect(img, cx - 2, 4, 4, 1, hx("#555555"))
    rect(img, 3, 9, 10, 8, hx("#2f3338"))
    rect(img, 4, 10, 8, 6, hx("#4b5a63"))
    rect(img, 12, 11, 1, 4, hx("#9aa2ab"))
    rect(img, 2, 20, 12, 2, hx("#8f8b80"))
    return img


def prop_stand():
    img = new(36, 34, (0, 0, 0, 0))
    # legs
    rect(img, 5, 26, 2, 8, hx("#3a2a1e"))
    rect(img, 29, 26, 2, 8, hx("#3a2a1e"))
    # board
    rect(img, 2, 3, 32, 24, hx("#3a2a1e"))
    rect(img, 4, 5, 28, 20, hx("#3f5b45"))
    # notices
    rng = random.Random(5)
    spots = [(5, 6, 6, 7), (12, 6, 7, 5), (20, 7, 6, 8), (27, 6, 4, 6), (6, 15, 8, 8), (15, 14, 6, 7), (22, 16, 8, 6)]
    for (x, y, w, h) in spots:
        c = rng.choice([hx("#e8dcc4"), hx("#d9c9a3"), hx("#c9d6dd")])
        rect(img, x, y, w, h, c)
        for yy in range(y + 2, y + h - 1, 2):
            rect(img, x + 1, yy, w - 2, 1, hx("#8a8172"))
    # pins
    for (x, y, w, h) in spots:
        px(img, x + w // 2, y, hx("#a23b3b"))
    return img


def prop_cabinet():
    img = new(16, 26, (0, 0, 0, 0))
    rect(img, 1, 2, 14, 23, hx("#4b5a52"))
    rect(img, 1, 2, 14, 2, hx("#6f8279"))
    for y in (8, 14, 20):
        rect(img, 2, y, 12, 1, hx("#313d38"))
        rect(img, 11, y + 2, 1, 2, hx("#c9c9c0"))
    rect(img, 1, 24, 14, 1, hx("#252e2a"))
    return img


def prop_curtain():
    img = new(48, 40, (0, 0, 0, 0))
    for x in range(48):
        fold = math.sin(x / 3.2) * 0.5 + 0.5
        r = int(0x5a + 0x35 * fold)
        g = int(0x1e + 0x10 * fold)
        b = int(0x22 + 0x12 * fold)
        rect(img, x, 0, 1, 36, (r, g, b, 255))
    # valance
    rect(img, 0, 0, 48, 4, hx("#7d2f33"))
    for x in range(0, 48, 6):
        rect(img, x, 4, 3, 2, hx("#d9a441"))
    rect(img, 0, 36, 48, 4, hx("#3a1518"))
    return img


def prop_bed():
    img = new(24, 40, (0, 0, 0, 0))
    rect(img, 1, 2, 22, 36, hx("#4a3324"))
    rect(img, 2, 3, 20, 8, hx("#d7dee6"))      # pillow
    rect(img, 2, 11, 20, 22, hx("#5e6d7a"))    # blanket
    rect(img, 2, 11, 20, 3, hx("#7d8d9a"))
    rect(img, 2, 30, 20, 3, hx("#46545f"))
    rect(img, 1, 2, 22, 2, hx("#6b4a32"))
    return img


def prop_door_exit():
    img = new(16, 26, (0, 0, 0, 0))
    rect(img, 1, 1, 14, 25, hx("#2f2118"))
    rect(img, 2, 2, 12, 23, hx("#5b3c2a"))
    rect(img, 3, 3, 10, 9, hx("#6a4832"))
    rect(img, 3, 14, 10, 9, hx("#6a4832"))
    rect(img, 11, 13, 1, 2, hx("#d9a441"))
    rect(img, 4, 5, 8, 5, hx("#cfe3ef"))  # window in door
    rect(img, 5, 6, 6, 3, hx("#8fb3c9"))
    return img


def prop_poster():
    img = new(20, 26, (0, 0, 0, 0))
    rect(img, 1, 1, 18, 24, hx("#2a1f1a"))
    rect(img, 2, 2, 16, 22, hx("#e8dcc4"))
    rect(img, 3, 3, 14, 9, hx("#5e2626"))
    rect(img, 5, 5, 10, 5, hx("#8a3a3a"))
    # stage silhouette
    rect(img, 6, 7, 8, 3, hx("#2a1f1a"))
    rect(img, 9, 5, 2, 3, hx("#d9a441"))
    # text lines
    for y in (14, 16, 18):
        rect(img, 4, y, 12, 1, hx("#3a2a1e"))
    rect(img, 5, 20, 10, 2, hx("#a23b3b"))
    return img


def prop_wallclock():
    img = new(14, 14, (0, 0, 0, 0))
    for y in range(14):
        for x in range(14):
            if (x - 7) ** 2 + (y - 7) ** 2 <= 36:
                px(img, x, y, hx("#e8dcc4") if (x - 7) ** 2 + (y - 7) ** 2 <= 25 else hx("#2a1f1a"))
    rect(img, 7, 4, 1, 4, hx("#2a1f1a"))
    rect(img, 7, 7, 3, 1, hx("#2a1f1a"))
    return img


def prop_files():
    img = new(16, 14, (0, 0, 0, 0))
    cols = [hx("#b0713e"), hx("#c9b994"), hx("#7d8f7a"), hx("#8d5b45")]
    for i, c in enumerate(cols):
        rect(img, 2 + i, 3 + i * 2, 12, 4, c)
        rect(img, 3 + i, 4 + i * 2, 9, 1, hx("#f0e7d2"))
    return img


PROPS = {
    "box": prop_box,
    "box_stack": prop_box_stack,
    "shelf": prop_shelf,
    "desk": prop_desk,
    "office_desk": prop_office_desk,
    "kitchen_table": prop_kitchen_table,
    "guard_desk": prop_guard_desk,
    "radiator": prop_radiator,
    "fridge": prop_fridge,
    "stove": prop_stove,
    "stand": prop_stand,
    "cabinet": prop_cabinet,
    "curtain": prop_curtain,
    "bed": prop_bed,
    "door_exit": prop_door_exit,
    "poster": prop_poster,
    "clock": prop_wallclock,
    "files": prop_files,
}


def build_props():
    for name, fn in PROPS.items():
        fn().save(os.path.join(GEN, f"prop_{name}.png"))
    print("props:", len(PROPS))


# ================================================================ CHARS
# 16x24 frames, 4 directions (down, up, left, right) x 4 frames
DIRS = ["down", "up", "left", "right"]


def char_frame(pal, d, frame):
    """pal: dict with skin, hair, hair_style, coat, coat2, pants, shoes, hat, scarf, apron, glasses, beard"""
    img = new(16, 24, (0, 0, 0, 0))
    skin = pal["skin"]; skin_d = pal.get("skin_d") or SKIN_D
    hair = pal["hair"]; coat = pal["coat"]; coat2 = pal.get("coat2", coat); pants = pal["pants"]; shoes = pal.get("shoes", hx("#22201e"))
    bob = 1 if frame in (1, 3) else 0
    step = frame == 1 or frame == 3
    leg_shift = 1 if frame == 1 else (-1 if frame == 3 else 0)

    # shadow
    rect(img, 3, 22, 10, 1, (0, 0, 0, 60))
    # legs
    if d in ("down", "up"):
        if leg_shift == 0:
            rect(img, 5, 17, 2, 5, pants); rect(img, 9, 17, 2, 5, pants)
        elif leg_shift > 0:
            rect(img, 5, 17, 2, 5, pants); rect(img, 9, 17, 2, 4, pants)
        else:
            rect(img, 5, 17, 2, 4, pants); rect(img, 9, 17, 2, 5, pants)
        rect(img, 5, 21, 2, 2, shoes) if leg_shift <= 0 else rect(img, 5, 20, 2, 2, shoes)
        rect(img, 9, 21, 2, 2, shoes) if leg_shift >= 0 else rect(img, 9, 20, 2, 2, shoes)
    else:
        # side view: one leg forward, one back
        off = 1 if frame in (1, 3) else 0
        rect(img, 6 - off, 17, 3, 5, pants)
        rect(img, 7 + off, 17, 3, 5, pants)
        rect(img, 5 - off, 21, 4, 2, shoes)
        rect(img, 7 + off, 21, 4, 2, shoes)

    # torso / coat
    rect(img, 4, 9 + bob, 8, 9 - bob, coat)
    rect(img, 4, 9 + bob, 8, 2, coat2)          # shoulders highlight
    rect(img, 4, 16, 8, 2, coat2)               # hem
    if pal.get("apron"):
        rect(img, 5, 11, 6, 6, pal["apron"])
    if pal.get("scarf"):
        rect(img, 4, 8 + bob, 8, 2, pal["scarf"])
        if d == "down":
            rect(img, 9, 10, 2, 4, pal["scarf"])
    if d == "down" and pal.get("tie"):
        rect(img, 7, 10, 2, 5, pal["tie"])
    if d == "down" and pal.get("badge"):
        rect(img, 10, 11, 1, 1, hx("#d9a441"))
    if d == "down" and pal.get("folder"):
        rect(img, 11, 13, 3, 4, hx("#c9b994"))

    # arms
    if d in ("down", "up"):
        rect(img, 3, 10 + bob, 1, 6, coat2)
        rect(img, 12, 10 + bob, 1, 6, coat2)
        px(img, 3, 16 + bob, skin); px(img, 12, 16 + bob, skin)
    else:
        swing = 1 if frame in (1, 3) else 0
        rect(img, 7, 10 + bob, 3, 1 + 5, coat2)
        rect(img, 5 - swing, 13, 2, 4, coat2)
        px(img, 5 - swing, 16, skin)

    # head
    rect(img, 4, 2 + bob, 8, 8, skin)
    rect(img, 4, 9 + bob, 8, 1, skin_d)      # jaw shading
    rect(img, 3, 4 + bob, 1, 4, skin_d)      # ear
    rect(img, 12, 4 + bob, 1, 4, skin_d)

    hs = pal.get("hair_style", "short")
    # hair
    if hs == "short":
        rect(img, 4, 1 + bob, 8, 3, hair)
        rect(img, 3, 2 + bob, 1, 4, hair); rect(img, 12, 2 + bob, 1, 4, hair)
        if d == "down":
            rect(img, 4, 3 + bob, 1, 1, hair); rect(img, 11, 3 + bob, 1, 1, hair)
    elif hs == "messy":
        rect(img, 3, 1 + bob, 10, 3, hair)
        rect(img, 4, 4 + bob, 2, 1, hair); rect(img, 9, 4 + bob, 2, 1, hair)
        rect(img, 2, 3 + bob, 1, 3, hair); rect(img, 13, 3 + bob, 1, 3, hair)
        px(img, 5, 0 + bob, hair); px(img, 10, 0 + bob, hair)
    elif hs == "bun":
        rect(img, 4, 1 + bob, 8, 3, hair)
        rect(img, 3, 2 + bob, 1, 3, hair); rect(img, 12, 2 + bob, 1, 3, hair)
        rect(img, 6, 0 + bob, 4, 2, hair)     # bun on top
    elif hs == "long":
        rect(img, 4, 1 + bob, 8, 3, hair)
        rect(img, 3, 2 + bob, 1, 8, hair); rect(img, 12, 2 + bob, 1, 8, hair)
        if d == "up":
            rect(img, 4, 3 + bob, 8, 6, hair)
    elif hs == "bald":
        rect(img, 3, 4 + bob, 1, 3, hair); rect(img, 12, 4 + bob, 1, 3, hair)
        rect(img, 4, 2 + bob, 8, 1, skin)
    elif hs == "cap":
        hatc = pal.get("hat", hx("#2e4257"))
        rect(img, 3, 0 + bob, 10, 3, hatc)
        rect(img, 3, 3 + bob, 10, 1, pal.get("hat2", hatc))
        if d == "down":
            rect(img, 4, 4 + bob, 8, 1, pal.get("hat2", hatc))
        if d == "up":
            rect(img, 4, 2 + bob, 8, 1, hatc)
    elif hs == "kerchief":
        kc = pal.get("hat", hx("#8a5a2b"))
        rect(img, 3, 1 + bob, 10, 4, kc)
        rect(img, 3, 5 + bob, 1, 4, kc); rect(img, 12, 5 + bob, 1, 4, kc)
        rect(img, 2, 3 + bob, 1, 3, kc); rect(img, 13, 3 + bob, 1, 3, kc)
        if d == "up":
            rect(img, 4, 5 + bob, 8, 3, kc)
    elif hs == "beanie":
        hc = pal.get("hat", hx("#2e2c2a"))
        rect(img, 3, 0 + bob, 10, 4, hc)
        rect(img, 3, 4 + bob, 10, 1, pal.get("hat2", hx("#44403c")))
    # face details
    if d == "down":
        eye = hx("#231c1a")
        rect(img, 6, 5 + bob, 1, 1, eye); rect(img, 9, 5 + bob, 1, 1, eye)
        if pal.get("glasses"):
            rect(img, 5, 4 + bob, 3, 1, hx("#3a3a3a")); rect(img, 8, 4 + bob, 3, 1, hx("#3a3a3a"))
            rect(img, 5, 5 + bob, 1, 1, hx("#3a3a3a")); rect(img, 10, 5 + bob, 1, 1, hx("#3a3a3a"))
        if pal.get("beard"):
            rect(img, 5, 7 + bob, 6, 1, hair); rect(img, 6, 8 + bob, 4, 1, hair)
        rect(img, 7, 7 + bob, 2, 1, skin_d)  # mouth line subtle
    elif d in ("left", "right"):
        # front face offset based on direction (mirror via x)
        def fx(x):
            return x if d == "right" else 15 - x
        eye = hx("#231c1a")
        rect(img, fx(11), 5 + bob, 1, 1, eye)
        if pal.get("beard"):
            rect(img, fx(10), 7 + bob, 3, 2, hair)
        if pal.get("glasses"):
            rect(img, fx(10), 4 + bob, 4, 1, hx("#3a3a3a"))
        # nose hint
        rect(img, fx(13), 5 + bob, 1, 2, skin_d)
    return img


def make_char_sheet(name, pal):
    sheet = new(16 * 4, 24 * 4, (0, 0, 0, 0))
    for dy, d in enumerate(DIRS):
        for fx in range(4):
            frame = char_frame(pal, d, fx)
            sheet.paste(frame, (fx * 16, dy * 24))
    sheet.save(os.path.join(GEN, f"char_{name}.png"))


P = hx
CHARS_PAL = {
    "egor": dict(skin=P("#e0b08c"), hair=P("#5a3d2a"), hair_style="messy", coat=P("#3f5b45"), coat2=P("#4f7058"), pants=P("#2e3a46"), shoes=P("#26221f"), scarf=P("#b0713e")),
    "marina": dict(skin=P("#e3b493"), hair=P("#7a4a2e"), hair_style="bun", coat=P("#b9a27c"), coat2=P("#cbb68f"), pants=P("#4a3a30"), shoes=P("#2c2622")),
    "vorontsov": dict(skin=P("#d8a98a"), hair=P("#8f8a82"), hair_style="short", coat=P("#2b3340"), coat2=P("#3a4454"), pants=P("#22262e"), shoes=P("#1d1b19"), tie=P("#6e2727")),
    "chistov": dict(skin=P("#d3a282"), hair=P("#3a2a1f"), hair_style="beanie", hat=P("#33383d"), hat2=P("#4a5158"), coat=P("#555a5e"), coat2=P("#6a7075"), pants=P("#33363b"), shoes=P("#1f1d1b"), beard=True),
    "gushchin": dict(skin=P("#d9a888"), hair=P("#4a3a2c"), hair_style="cap", hat=P("#27364a"), hat2=P("#1d2836"), coat=P("#2e4257"), coat2=P("#3c5670"), pants=P("#252e3a"), shoes=P("#191b1f"), badge=True),
    "tamara": dict(skin=P("#e0b08c"), hair=P("#9a8f86"), hair_style="kerchief", hat=P("#8a5a2b"), coat=P("#6f8f6a"), coat2=P("#809f7a"), pants=P("#4a443c"), shoes=P("#2a2622"), apron=P("#d9c9a3")),
    "pavel": dict(skin=P("#d6a585"), hair=P("#4a3b2e"), hair_style="short", coat=P("#4c6478"), coat2=P("#5d7890"), pants=P("#3a3f48"), shoes=P("#211f1d"), beard=True),
    "denis": dict(skin=P("#e1b491"), hair=P("#2e2a26"), hair_style="messy", coat=P("#7a4a3a"), coat2=P("#8d5a46"), pants=P("#3a3a40"), shoes=P("#221f1c"), scarf=P("#c9b994")),
    "elena": dict(skin=P("#e6ba98"), hair=P("#9c9aa0"), hair_style="bun", coat=P("#48533f"), coat2=P("#596649"), pants=P("#3a3a3a"), shoes=P("#242220"), glasses=True),
    "viktor": dict(skin=P("#d8ab8c"), hair=P("#7d7a75"), hair_style="bald", coat=P("#6b5a3e"), coat2=P("#7d6a4b"), pants=P("#3d3830"), shoes=P("#221f1c"), glasses=True),
    "nadezhda": dict(skin=P("#e0b08c"), hair=P("#a59a90"), hair_style="kerchief", hat=P("#5e7a8a"), coat=P("#7a6a5a"), coat2=P("#8a7868"), pants=P("#4a4038"), shoes=P("#2a231e")),
    "alina": dict(skin=P("#e6b896"), hair=P("#6a4226"), hair_style="long", coat=P("#8a3a45"), coat2=P("#9e4a55"), pants=P("#2e3642"), shoes=P("#211d1b"), scarf=P("#e8dcc4")),
    "lvov": dict(skin=P("#d6a687"), hair=P("#8f8a82"), hair_style="short", coat=P("#4a4f58"), coat2=P("#5b626d"), pants=P("#2f3238"), shoes=P("#1f1d1b"), glasses=True),
    "vetrov": dict(skin=P("#dcae8c"), hair=P("#555250"), hair_style="short", coat=P("#3c5566"), coat2=P("#4c6a80"), pants=P("#2f3a44"), shoes=P("#1f2226")),
    "nikita": dict(skin=P("#e0b08c"), hair=P("#4a3a2a"), hair_style="short", coat=P("#5a6f5a"), coat2=P("#6a816a"), pants=P("#2e3a46"), shoes=P("#26221f")),
}


def build_chars():
    for name, pal in CHARS_PAL.items():
        make_char_sheet(name, pal)
    print("chars:", len(CHARS_PAL))


# ================================================================ PORTRAITS
PW, PH = 48, 48


def portrait(spec):
    """spec: bg, skin, skin_d, hair, hair_style, coat, coat2, scarf, tie, glasses, beard, apron, hat, hat2"""
    img = new(PW, PH, hx("#111a26"))
    bg = spec.get("bg", hx("#22303f"))
    rect(img, 1, 1, PW - 2, PH - 2, bg)
    # subtle dither / pattern
    dither(img, 1, 1, PW - 2, PH - 2, hx("#00000030"), 0.10, seed=hash(spec.get("name", "x")) & 0xFFFF)
    skin = spec["skin"]; skin_d = spec.get("skin_d", SKIN_D); skin_l = spec.get("skin_l", SKIN_L)
    hair = spec.get("hair", hx("#3a2a1f")); coat = spec.get("coat", hx("#3f5b45")); coat2 = spec.get("coat2", coat)
    # shoulders / coat (bottom)
    rect(img, 3, 35, 42, 12, coat)
    rect(img, 3, 35, 42, 2, coat2)
    for x in range(6, 44, 6):
        px(img, x, 39, coat2); px(img, x + 1, 40, coat2)
    if spec.get("scarf"):
        rect(img, 15, 33, 18, 6, spec["scarf"])
        rect(img, 20, 39, 8, 6, spec["scarf"])
        rect(img, 15, 33, 18, 1, hx("#ffffff30"))
    if spec.get("tie"):
        rect(img, 22, 35, 4, 2, spec["tie"])
        rect(img, 23, 37, 2, 8, spec["tie"])
        rect(img, 18, 35, 5, 2, hx("#e8dcc4"))
        rect(img, 25, 35, 5, 2, hx("#e8dcc4"))
    if spec.get("apron"):
        rect(img, 12, 38, 24, 9, spec["apron"])
    # neck
    rect(img, 19, 30, 10, 7, skin_d)
    rect(img, 20, 30, 8, 4, skin)
    # head
    rect(img, 14, 10, 20, 22, skin)
    rect(img, 15, 8, 18, 3, skin)
    # ears
    rect(img, 11, 20, 3, 6, skin_d); rect(img, 34, 20, 3, 6, skin_d)
    # cheek shading
    rect(img, 14, 26, 3, 5, skin_d); rect(img, 31, 26, 3, 5, skin_d)
    rect(img, 16, 29, 16, 2, skin_d)
    # eyes
    ex1, ex2, ey = 18, 27, 21
    for ex in (ex1, ex2):
        rect(img, ex, ey, 4, 2, hx("#e8e4dc"))
        rect(img, ex + 1, ey, 2, 2, spec.get("eye", hx("#2a211c")))
        px(img, ex + 1, ey, hx("#e8e4dc"))
        rect(img, ex, ey - 1, 4, 1, hair if not spec.get("glasses") else skin_d)
    # brows
    rect(img, 17, 18, 6, 1, hair); rect(img, 26, 18, 6, 1, hair)
    if spec.get("tired"):
        rect(img, 17, 23, 6, 1, skin_d); rect(img, 26, 23, 6, 1, skin_d)
    # nose
    rect(img, 23, 23, 2, 4, skin_d)
    rect(img, 22, 27, 4, 1, skin_d)
    # mouth
    if spec.get("smile"):
        rect(img, 20, 30, 8, 1, hx("#7a4a3a"))
        px(img, 19, 29, hx("#7a4a3a")); px(img, 28, 29, hx("#7a4a3a"))
    else:
        rect(img, 21, 30, 6, 1, hx("#7a4a3a"))
    # beard / stubble
    if spec.get("beard"):
        rect(img, 15, 27, 18, 2, hair)
        rect(img, 16, 29, 16, 3, hair)
        rect(img, 19, 29, 10, 1, hx("#7a4a3a"))
        rect(img, 21, 30, 6, 1, hx("#7a4a3a"))
    elif spec.get("stubble"):
        dither(img, 15, 27, 18, 5, hx("#3a2a1f70"), 0.5, seed=9)
    # hair
    hs = spec.get("hair_style", "short")
    if hs == "short":
        rect(img, 13, 7, 22, 4, hair)
        rect(img, 12, 10, 3, 8, hair); rect(img, 33, 10, 3, 8, hair)
        rect(img, 14, 11, 2, 2, hair); rect(img, 32, 11, 2, 2, hair)
    elif hs == "messy":
        rect(img, 12, 6, 24, 5, hair)
        rect(img, 11, 9, 4, 8, hair); rect(img, 33, 9, 4, 8, hair)
        rect(img, 15, 11, 5, 3, hair); rect(img, 27, 11, 5, 3, hair)
        rect(img, 20, 9, 8, 2, hair)
        # tufts
        for x in (14, 19, 25, 30):
            rect(img, x, 4, 3, 2, hair)
        px(img, 22, 3, hair); px(img, 27, 3, hair)
    elif hs == "bun":
        rect(img, 13, 7, 22, 4, hair)
        rect(img, 12, 10, 3, 7, hair); rect(img, 33, 10, 3, 7, hair)
        # bun top
        rect(img, 19, 1, 10, 6, hair)
        rect(img, 20, 2, 8, 2, hx("#ffffff20"))
    elif hs == "long":
        rect(img, 12, 6, 24, 5, hair)
        rect(img, 10, 10, 4, 22, hair); rect(img, 34, 10, 4, 22, hair)
        rect(img, 13, 11, 2, 10, hair); rect(img, 33, 11, 2, 10, hair)
        rect(img, 17, 9, 3, 3, hair); rect(img, 28, 9, 3, 3, hair)
    elif hs == "bald":
        rect(img, 11, 14, 3, 8, hair); rect(img, 34, 14, 3, 8, hair)
        rect(img, 14, 9, 20, 1, hx("#ffffff22"))
    elif hs == "cap":
        hatc = spec.get("hat", hx("#27364a")); hat2 = spec.get("hat2", hx("#1d2836"))
        rect(img, 11, 4, 26, 7, hatc)
        rect(img, 10, 10, 28, 2, hat2)
        rect(img, 14, 12, 20, 2, hat2)   # visor
        rect(img, 21, 6, 6, 4, hx("#d9a441"))
        rect(img, 22, 7, 4, 2, hatc)
    elif hs == "kerchief":
        kc = spec.get("hat", hx("#8a5a2b"))
        rect(img, 9, 5, 30, 7, kc)
        rect(img, 9, 11, 4, 14, kc); rect(img, 35, 11, 4, 14, kc)
        rect(img, 13, 8, 4, 2, hx("#ffffff20"))
        dither(img, 10, 6, 28, 5, hx("#00000025"), 0.15, seed=3)
    elif hs == "beanie":
        hc = spec.get("hat", hx("#33383d")); h2 = spec.get("hat2", hx("#4a5158"))
        rect(img, 11, 3, 26, 9, hc)
        rect(img, 11, 10, 26, 3, h2)
        rect(img, 13, 11, 2, 1, hx("#ffffff30")); rect(img, 18, 11, 2, 1, hx("#ffffff30"))
    # glasses
    if spec.get("glasses"):
        rect(img, 16, 19, 8, 1, hx("#2a2a2a"))
        rect(img, 24, 19, 8, 1, hx("#2a2a2a"))
        rect(img, 16, 20, 1, 4, hx("#2a2a2a")); rect(img, 23, 20, 1, 4, hx("#2a2a2a"))
        rect(img, 25, 20, 1, 4, hx("#2a2a2a")); rect(img, 31, 20, 1, 4, hx("#2a2a2a"))
        rect(img, 16, 23, 8, 1, hx("#2a2a2a")); rect(img, 25, 23, 7, 1, hx("#2a2a2a"))
        rect(img, 17, 20, 6, 3, hx("#cfe3ef40")); rect(img, 26, 20, 5, 3, hx("#cfe3ef40"))
    # frame
    rect(img, 0, 0, PW, 1, hx("#3a4a5a")); rect(img, 0, PH - 1, PW, 1, hx("#1a2430"))
    rect(img, 0, 0, 1, PH, hx("#3a4a5a")); rect(img, PW - 1, 0, 1, PH, hx("#1a2430"))
    return img


PORTRAITS = {
    "egor": dict(name="egor", bg=hx("#2b3c34"), skin=P("#e0b08c"), hair=P("#5a3d2a"), hair_style="messy", coat=P("#3f5b45"), coat2=P("#4f7058"), scarf=P("#b0713e")),
    "marina": dict(name="marina", bg=hx("#3a342c"), skin=P("#e3b493"), hair=P("#7a4a2e"), hair_style="bun", coat=P("#b9a27c"), coat2=P("#cbb68f")),
    "vorontsov": dict(name="vorontsov", bg=hx("#26303c"), skin=P("#d8a98a"), hair=P("#8f8a82"), hair_style="short", coat=P("#2b3340"), coat2=P("#3a4454"), tie=P("#6e2727")),
    "chistov": dict(name="chistov", bg=hx("#2a3036"), skin=P("#d3a282"), hair=P("#3a2a1f"), hair_style="beanie", hat=P("#33383d"), hat2=P("#4a5158"), coat=P("#555a5e"), coat2=P("#6a7075"), beard=True, stubble=True),
    "gushchin": dict(name="gushchin", bg=hx("#243244"), skin=P("#d9a888"), hair=P("#4a3a2c"), hair_style="cap", hat=P("#27364a"), hat2=P("#1d2836"), coat=P("#2e4257"), coat2=P("#3c5670")),
    "tamara": dict(name="tamara", bg=hx("#3a352c"), skin=P("#e0b08c"), hair=P("#9a8f86"), hair_style="kerchief", hat=P("#8a5a2b"), coat=P("#6f8f6a"), coat2=P("#809f7a"), apron=P("#d9c9a3"), smile=True),
    "pavel": dict(name="pavel", bg=hx("#2c3640"), skin=P("#d6a585"), hair=P("#4a3b2e"), hair_style="short", coat=P("#4c6478"), coat2=P("#5d7890"), beard=True),
    "denis": dict(name="denis", bg=hx("#3a2e2a"), skin=P("#e1b491"), hair=P("#2e2a26"), hair_style="messy", coat=P("#7a4a3a"), coat2=P("#8d5a46"), scarf=P("#c9b994"), smile=True),
    "elena": dict(name="elena", bg=hx("#30382e"), skin=P("#e6ba98"), hair=P("#9c9aa0"), hair_style="bun", coat=P("#48533f"), coat2=P("#596649"), glasses=True),
    "viktor": dict(name="viktor", bg=hx("#38332a"), skin=P("#d8ab8c"), hair=P("#7d7a75"), hair_style="bald", coat=P("#6b5a3e"), coat2=P("#7d6a4b"), glasses=True),
    "nadezhda": dict(name="nadezhda", bg=hx("#2c3a42"), skin=P("#e0b08c"), hair=P("#a59a90"), hair_style="kerchief", hat=P("#5e7a8a"), coat=P("#7a6a5a"), coat2=P("#8a7868")),
    "alina": dict(name="alina", bg=hx("#3c2a2e"), skin=P("#e6b896"), hair=P("#6a4226"), hair_style="long", coat=P("#8a3a45"), coat2=P("#9e4a55"), scarf=P("#e8dcc4")),
    "lvov": dict(name="lvov", bg=hx("#30343c"), skin=P("#d6a687"), hair=P("#8f8a82"), hair_style="short", coat=P("#4a4f58"), coat2=P("#5b626d"), glasses=True),
    "vetrov": dict(name="vetrov", bg=hx("#2a3a44"), skin=P("#dcae8c"), hair=P("#555250"), hair_style="short", coat=P("#3c5566"), coat2=P("#4c6a80")),
    "unknown": dict(name="unknown", bg=hx("#161d26"), skin=P("#3a4654"), skin_d=hx("#2c3642"), skin_l=hx("#3a4654"), hair=hx("#4c5a6a"), hair_style="short", coat=P("#263240"), coat2=P("#2e3c4c")),
}


def build_portraits():
    for name, spec in PORTRAITS.items():
        portrait(spec).save(os.path.join(GEN, f"portrait_{name}.png"))
    print("portraits:", len(PORTRAITS))


# ================================================================ LIGHT
def build_light():
    size = 256
    img = new(size, size, (0, 0, 0, 0))
    cx = cy = size / 2
    for y in range(size):
        for x in range(size):
            d = math.sqrt((x - cx) ** 2 + (y - cy) ** 2) / (size / 2)
            if d < 1.0:
                a = int(255 * (1.0 - d) ** 1.7)
                img.putpixel((x, y), (255, 255, 255, max(0, a)))
    img.save(os.path.join(GEN, "light_radial.png"))
    # soft red vignette / shadow circle? not needed
    print("light ok")


if __name__ == "__main__":
    build_tiles()
    build_props()
    build_chars()
    build_portraits()
    build_light()
