"""Generate pixel-art materials, floor tiles and UI textures for UNPLAYED ACT.
Deterministic (seeded). Output: assets/gen/*.png. Run: python tools/gen_textures.py
"""
import os
import random
from PIL import Image, ImageDraw

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(BASE, "assets", "gen")
os.makedirs(OUT, exist_ok=True)

P = {
    "VOID": "#04060a", "NIGHT": "#0c1420", "FLOOR": "#3a4351", "FLOOR_ALT": "#444e5e",
    "FLOOR_SEAM": "#4c5766", "WALL_TOP": "#939cae", "WALL_SIDE": "#525b6a",
    "DIVIDER_TOP": "#7f8898", "DIVIDER_SIDE": "#4a5260", "SHELF_TOP": "#848d9e",
    "SHELF_SIDE": "#4b5361", "DESK_TOP": "#93856a", "DESK_SIDE": "#524a37",
    "METAL_TOP": "#8f99ab", "METAL_SIDE": "#535b68", "BOX_TOP": "#a08e6d",
    "BOX_SIDE": "#5b503c", "BOX_MARK": "#d9a441", "DOOR_TOP": "#a08259",
    "DOOR_SIDE": "#574833", "PAPER": "#e9dfc8", "PAPER_DARK": "#c7bba0",
    "PAPER_INK": "#2a2118", "GOLD": "#d9a441", "GOLD_DIM": "#8b6a2d",
    "CREAM": "#e8dcc4", "CREAM_DIM": "#b9ae95", "ICE": "#8fb3c9", "FROST": "#cfe3ef",
    "WINDOW_NIGHT": "#16283c", "UI_BORDER": "#3a4a5e", "UI_BORDER_WARM": "#8b6a2d",
    "UI_TEXT": "#e8dcc4", "UI_DIM": "#94a2b3", "UI_ACCENT": "#d9a441",
    "RED": "#c14a4a", "RED_DEEP": "#7b2b30",
}

def c(key):
    return hex_rgb(P[key] if key in P else key)

def hex_rgb(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))

def shade(col, f):
    return tuple(max(0, min(255, int(v * f))) for v in col)

def mix(a, b, t):
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))

def new(w, h, col):
    return Image.new("RGB", (w, h), col)

def save(img, name):
    img.save(os.path.join(OUT, name))
    print("wrote", name, img.size)

def put(d, x, y, col, w=1, h=1, wrap=True, W=64, H=64):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if wrap:
                d.point((xx % W, yy % H), fill=col)
            elif 0 <= xx < W and 0 <= yy < H:
                d.point((xx, yy), fill=col)

def hline(d, x, y, ln, col, W=64, wrap=True):
    for i in range(ln):
        put(d, x + i, y, col, wrap=wrap, W=W)

def vline(d, x, y, ln, col, W=64, H=64, wrap=True):
    for i in range(ln):
        put(d, x, y + i, col, wrap=wrap, W=W, H=H)

# ---------------- materials 64x64 ----------------

def mat_wood_top():
    base = c("DESK_TOP")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(101)
    for y in range(0, 64, 16):
        hline(d, 0, y, 64, shade(base, 0.76))
        hline(d, 0, y + 1, 64, shade(base, 1.10))
    for _ in range(110):
        x, y = rnd.randrange(64), rnd.randrange(64)
        if y % 16 in (0, 1):
            continue
        ln = rnd.randrange(3, 14)
        col = shade(base, rnd.choice([0.86, 0.9, 0.94, 1.06, 1.1]))
        hline(d, x, y, ln, col)
    for _ in range(2):
        kx, ky = rnd.randrange(8, 56), rnd.randrange(8, 56)
        put(d, kx, ky, shade(base, 0.7), 3, 2)
        put(d, kx + 1, ky - 1, shade(base, 0.82), 1, 1)
    save(img, "mat_wood_top.png")

def mat_wood_side():
    base = c("DESK_SIDE")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(102)
    hline(d, 0, 0, 64, shade(base, 0.62))
    hline(d, 0, 1, 64, shade(base, 1.28))
    hline(d, 0, 2, 64, shade(base, 1.12))
    hline(d, 0, 62, 64, shade(base, 0.66))
    hline(d, 0, 63, 64, shade(base, 0.55))
    for x in (0, 32):
        vline(d, x, 0, 64, shade(base, 0.62))
        vline(d, x + 1, 0, 64, shade(base, 1.16))
    for _ in range(120):
        x, y = rnd.randrange(64), rnd.randrange(3, 61)
        ln = rnd.randrange(4, 18)
        col = shade(base, rnd.choice([0.84, 0.9, 1.07, 1.13]))
        vline(d, x, y, ln, col)
    save(img, "mat_wood_side.png")

def mat_desk_side():
    base = c("DESK_SIDE")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(103)
    hline(d, 0, 0, 64, shade(base, 0.62))
    hline(d, 0, 1, 64, shade(base, 1.3))
    hline(d, 0, 2, 64, shade(base, 1.12))
    hline(d, 0, 62, 64, shade(base, 0.64))
    hline(d, 0, 63, 64, shade(base, 0.52))
    for x0 in (4, 36):
        put(d, x0, 10, shade(base, 0.6), 24, 44)
        put(d, x0 + 2, 12, shade(base, 1.1), 20, 40)
        put(d, x0 + 2, 12, shade(base, 1.2), 20, 1)
        put(d, x0 + 2, 12, shade(base, 1.16), 1, 40)
        put(d, x0 + 2, 51, shade(base, 0.72), 20, 1)
        put(d, x0 + 21, 12, shade(base, 0.74), 1, 40)
        put(d, x0 + 11, 31, shade(c("GOLD"), 0.72), 2, 2)
        put(d, x0 + 11, 31, shade(c("GOLD"), 1.05), 1, 1)
    for _ in range(40):
        x, y = rnd.randrange(64), rnd.randrange(3, 61)
        put(d, x, y, shade(base, rnd.choice([0.88, 1.08])), 1, rnd.randrange(1, 4))
    save(img, "mat_desk_side.png")

def mat_shelf_top():
    base = c("SHELF_TOP")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(104)
    for y in range(0, 64, 8):
        hline(d, 0, y, 64, shade(base, 0.86))
        hline(d, 0, y + 1, 64, shade(base, 1.06))
    for _ in range(80):
        x, y = rnd.randrange(64), rnd.randrange(64)
        hline(d, x, y, rnd.randrange(2, 8), shade(base, rnd.choice([0.9, 0.95, 1.05, 1.1])))
    save(img, "mat_shelf_top.png")

def mat_shelf_side():
    base = c("SHELF_SIDE")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(105)
    spines = [
        c("GOLD_DIM"), shade(c("RED"), 0.82), shade(c("ICE"), 0.62), c("CREAM_DIM"),
        shade(c("RED_DEEP"), 1.15), shade(c("WALL_TOP"), 0.72), c("DOOR_SIDE"),
        shade(c("GOLD"), 0.66), shade(c("UI_DIM"), 0.78), shade(c("RED"), 0.62),
    ]
    rows = [(0, 21), (21, 42), (42, 64)]
    for (y0, y1) in rows:
        # shelf board
        put(d, 0, y0, shade(base, 1.42), 64, 2)
        put(d, 0, y0 + 2, shade(base, 1.14), 64, 1)
        put(d, 0, y0 + 3, shade(base, 0.58), 64, 1)
        # spines
        x = 0
        while x < 64:
            w = rnd.randrange(3, 7)
            col = rnd.choice(spines)
            h = (y1 - 4) - (y0 + 5) - rnd.randrange(0, 2)
            px0 = x
            px1 = min(64, x + w)
            put(d, px0, y0 + 4, shade(col, 0.72), px1 - px0, 1)
            put(d, px0, y0 + 5, col, px1 - px0, h)
            put(d, px0, y0 + 5, shade(col, 1.28), 1, h)
            put(d, px1 - 1, y0 + 5, shade(col, 0.62), 1, h)
            if rnd.random() < 0.6:
                band_y = y0 + 7 + rnd.randrange(0, 4)
                put(d, px0 + 1, band_y, shade(c("PAPER"), 0.82), max(1, px1 - px0 - 2), 2)
            x += w + rnd.choice([0, 0, 1])
    save(img, "mat_shelf_side.png")

def mat_metal_top():
    base = c("METAL_TOP")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(106)
    for _ in range(160):
        x, y = rnd.randrange(64), rnd.randrange(64)
        col = shade(base, rnd.choice([0.93, 0.97, 1.04, 1.08]))
        for i in range(rnd.randrange(4, 12)):
            put(d, x + i, y - i // 3, col)
    for k in (0, 32):
        hline(d, 0, k, 64, shade(base, 0.72))
        hline(d, 0, k + 1, 64, shade(base, 1.14))
        vline(d, k, 0, 64, shade(base, 0.72))
        vline(d, k + 1, 0, 64, shade(base, 1.14))
    for (x, y) in ((6, 6), (38, 6), (6, 38), (38, 38), (22, 22), (54, 22), (22, 54), (54, 54)):
        put(d, x, y, shade(base, 0.58), 2, 2)
        put(d, x, y, shade(base, 1.34), 1, 1)
    save(img, "mat_metal_top.png")

def mat_metal_side():
    base = c("METAL_SIDE")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(107)
    hline(d, 0, 0, 64, shade(base, 0.6))
    hline(d, 0, 1, 64, shade(base, 1.34))
    hline(d, 0, 2, 64, shade(base, 1.12))
    hline(d, 0, 62, 64, shade(base, 0.62))
    hline(d, 0, 63, 64, shade(base, 0.5))
    for x in (0, 32):
        vline(d, x, 0, 64, shade(base, 0.62))
        vline(d, x + 1, 0, 64, shade(base, 1.2))
    for _ in range(70):
        x, y = rnd.randrange(64), rnd.randrange(3, 61)
        vline(d, x, y, rnd.randrange(3, 10), shade(base, rnd.choice([0.88, 0.94, 1.06, 1.12])))
    for (x, y) in ((7, 7), (39, 7), (7, 39), (39, 39), (23, 23), (55, 23), (23, 55), (55, 55)):
        put(d, x, y, shade(base, 0.55), 2, 2)
        put(d, x, y, shade(base, 1.4), 1, 1)
    save(img, "mat_metal_side.png")

def mat_card_top():
    base = c("BOX_TOP")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(108)
    for x in range(0, 64, 4):
        vline(d, x, 0, 64, shade(base, 0.94))
        vline(d, x + 1, 0, 64, shade(base, 1.04))
    hline(d, 0, 0, 64, shade(base, 0.78))
    hline(d, 0, 63, 64, shade(base, 0.72))
    tape = shade(c("CREAM_DIM"), 1.12)
    put(d, 26, 0, tape, 12, 64)
    put(d, 26, 0, shade(tape, 0.8), 1, 64)
    put(d, 37, 0, shade(tape, 0.8), 1, 64)
    for y in range(0, 64, 4):
        hline(d, 27, y, 10, shade(tape, 0.94))
    label = c("PAPER")
    put(d, 6, 10, label, 16, 12)
    put(d, 6, 10, shade(c("PAPER_DARK"), 0.9), 16, 1)
    for i in range(3):
        hline(d, 8, 13 + i * 3, 12, shade(c("PAPER_INK"), 1.2))
    put(d, 8, 17, shade(c("RED"), 0.9), 5, 1)
    for _ in range(24):
        x, y = rnd.randrange(64), rnd.randrange(64)
        if 26 <= x < 38:
            continue
        put(d, x, y, shade(base, rnd.choice([0.88, 1.08])), rnd.randrange(1, 3), 1)
    save(img, "mat_card_top.png")

def mat_card_side():
    base = c("BOX_SIDE")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    for y in range(0, 64, 4):
        hline(d, 0, y, 64, shade(base, 0.92))
        hline(d, 0, y + 1, 64, shade(base, 1.06))
    hline(d, 0, 0, 64, shade(base, 0.58))
    hline(d, 0, 1, 64, shade(base, 0.78))
    tape = shade(c("CREAM_DIM"), 0.98)
    put(d, 27, 0, tape, 10, 64)
    put(d, 27, 0, shade(tape, 0.78), 1, 64)
    put(d, 36, 0, shade(tape, 0.78), 1, 64)
    label = c("PAPER")
    put(d, 7, 22, label, 16, 13)
    for i in range(3):
        hline(d, 9, 25 + i * 3, 12, shade(c("PAPER_INK"), 1.25))
    put(d, 9, 33, shade(c("RED"), 0.9), 5, 1)
    put(d, 7, 22, shade(c("PAPER_DARK"), 0.9), 16, 1)
    save(img, "mat_card_side.png")

def mat_fabric_top():
    base = c("RED_DEEP")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(109)
    for _ in range(180):
        x, y = rnd.randrange(64), rnd.randrange(64)
        put(d, x, y, shade(base, rnd.choice([0.86, 0.92, 1.08, 1.14])))
    for cy in (0, 32):
        for cx in (0, 32):
            for i in range(5):
                put(d, cx, cy + i, shade(base, 0.68), 1, 1)
                put(d, cx + i, cy, shade(base, 0.68), 1, 1)
                put(d, cx + 31 - i, cy, shade(base, 0.76), 1, 1)
                put(d, cx, cy + 31 - i, shade(base, 0.76), 1, 1)
            put(d, cx + 1, cy + 1, shade(base, 1.32), 2, 2)
            put(d, cx + 1, cy + 1, shade(base, 1.6), 1, 1)
    save(img, "mat_fabric_top.png")

def mat_fabric_side():
    base = shade(c("RED_DEEP"), 0.76)
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(110)
    for x in range(64):
        f = 0.86 + 0.22 * (0.5 + 0.5 * __import__("math").sin(x * 0.42))
        vline(d, x, 0, 64, shade(base, f))
    hline(d, 0, 0, 64, shade(base, 0.55))
    hline(d, 0, 1, 64, shade(base, 1.2))
    hline(d, 0, 2, 64, shade(base, 1.0))
    hline(d, 0, 60, 64, shade(base, 0.7))
    hline(d, 0, 61, 64, shade(base, 0.58))
    for _ in range(30):
        x, y = rnd.randrange(64), rnd.randrange(4, 58)
        put(d, x, y, shade(base, rnd.choice([0.82, 1.12])), 1, rnd.randrange(1, 4))
    save(img, "mat_fabric_side.png")

def mat_paper_top():
    base = c("PAPER")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(111)
    for y in range(0, 64, 8):
        hline(d, 0, y + 6, 64, shade(base, 0.82))
        hline(d, 0, y + 7, 64, shade(base, 1.04))
    for _ in range(50):
        x, y = rnd.randrange(64), rnd.randrange(64)
        col = shade(base, rnd.choice([0.94, 0.97, 1.02]))
        hline(d, x, y, rnd.randrange(2, 9), col)
    for _ in range(14):
        x, y = rnd.randrange(4, 44), rnd.randrange(4, 58)
        hline(d, x, y, rnd.randrange(6, 16), shade(c("PAPER_INK"), 1.4))
    save(img, "mat_paper_top.png")

def mat_paper_side():
    base = c("PAPER_DARK")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(112)
    for y in range(0, 64, 5):
        hline(d, 0, y, 64, shade(base, 0.86))
        hline(d, 0, y + 1, 64, shade(base, 1.08))
    hline(d, 0, 0, 64, shade(base, 0.66))
    hline(d, 0, 1, 64, shade(base, 1.2))
    hline(d, 0, 62, 64, shade(base, 0.7))
    for _ in range(60):
        x, y = rnd.randrange(64), rnd.randrange(64)
        put(d, x, y, shade(base, rnd.choice([0.9, 1.06])), rnd.randrange(2, 8), 1)
    save(img, "mat_paper_side.png")

def mat_plaster_top():
    base = c("WALL_TOP")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(113)
    for _ in range(90):
        x, y = rnd.randrange(64), rnd.randrange(64)
        put(d, x, y, shade(base, rnd.choice([0.93, 0.97, 1.04, 1.07])), rnd.randrange(1, 4), 1)
    hline(d, 0, 0, 64, shade(base, 0.8))
    hline(d, 0, 1, 64, shade(base, 1.1))
    hline(d, 0, 63, 64, shade(base, 0.76))
    save(img, "mat_plaster_top.png")

def mat_plaster_side():
    # wall side rect is thin (28 px tall): pattern lives in rows 0..27.
    base = c("WALL_SIDE")
    img = new(64, 64, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(114)
    for _ in range(120):
        x, y = rnd.randrange(64), rnd.randrange(0, 27)
        put(d, x, y, shade(base, rnd.choice([0.86, 0.92, 1.06, 1.12])), rnd.randrange(1, 3), rnd.randrange(1, 4))
    # stains
    for _ in range(6):
        x, y = rnd.randrange(64), rnd.randrange(2, 18)
        put(d, x, y, shade(base, 0.78), rnd.randrange(4, 10), rnd.randrange(2, 5))
    # dado (wainscot) band at the bottom of the visible strip
    put(d, 0, 20, shade(base, 0.66), 64, 1)
    put(d, 0, 21, shade(base, 1.22), 64, 1)
    put(d, 0, 22, shade(base, 0.82), 64, 6)
    for x in range(0, 64, 16):
        vline(d, x, 22, 6, shade(base, 0.66))
        vline(d, x + 1, 22, 6, shade(base, 0.96))
    # rows 28..63 stay base (unused for thin walls, but safe for thicker caps)
    save(img, "mat_plaster_side.png")

# ---------------- floor tiles 128x128 ----------------

W = 128

def fl_noise(d, rnd, base, count=260, lo=0.9, hi=1.08):
    for _ in range(count):
        x, y = rnd.randrange(W), rnd.randrange(W)
        put(d, x, y, shade(base, rnd.uniform(lo, hi)), rnd.randrange(1, 4), 1, W=W, H=W)

def fl_planks_h(d, rnd, base, row_h=16, joint=True, lo=0.88, hi=1.1):
    for y in range(0, W, row_h):
        hline(d, 0, y, W, shade(base, 0.68), W=W)
        hline(d, 0, y + 1, W, shade(base, 1.12), W=W)
        for _ in range(26):
            x = rnd.randrange(W)
            yy = y + rnd.randrange(2, row_h - 1)
            hline(d, x, yy, rnd.randrange(3, 16), shade(base, rnd.uniform(lo, hi)), W=W)
        if joint:
            jx = (y * 37 + 23) % W
            vline(d, jx, y + 1, row_h - 1, shade(base, 0.7), W=W, H=W)
            vline(d, jx + 1, y + 1, row_h - 1, shade(base, 1.08), W=W, H=W)

def tile_kitchen():
    base = c("FLOOR_ALT")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(201)
    for ty in range(4):
        for tx in range(4):
            col = shade(base, 0.92 if (tx + ty) % 2 == 0 else 1.08)
            put(d, tx * 32, ty * 32, col, 32, 32, W=W, H=W)
    for k in range(0, W, 32):
        hline(d, 0, k, W, shade(base, 0.62), W=W)
        hline(d, 0, k + 1, W, shade(base, 1.14), W=W)
        vline(d, k, 0, W, shade(base, 0.62), W=W, H=W)
        vline(d, k + 1, 0, W, shade(base, 1.14), W=W, H=W)
    fl_noise(d, rnd, base, 220, 0.9, 1.08)
    for _ in range(10):
        x, y = rnd.randrange(W), rnd.randrange(W)
        hline(d, x, y, rnd.randrange(6, 20), shade(base, 0.72), W=W)
    save(img, "tile_floor_kitchen.png")

def tile_studio():
    base = hex_rgb("3f4a5a")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(202)
    fl_planks_h(d, rnd, base, 16)
    fl_noise(d, rnd, base, 200, 0.88, 1.1)
    for _ in range(8):
        x, y = rnd.randrange(W), rnd.randrange(W)
        put(d, x, y, shade(base, 0.7), rnd.randrange(10, 26), rnd.randrange(3, 7), W=W, H=W)
    save(img, "tile_floor_studio.png")

def tile_props():
    base = hex_rgb("39424f")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(203)
    for x in range(0, W, 32):
        vline(d, x, 0, W, shade(base, 0.66), W=W, H=W)
        vline(d, x + 1, 0, W, shade(base, 1.1), W=W, H=W)
        for _ in range(12):
            y = rnd.randrange(W)
            vline(d, x + rnd.randrange(2, 30), y, rnd.randrange(4, 16), shade(base, rnd.uniform(0.88, 1.1)), W=W, H=W)
        jy = (x * 29 + 17) % W
        hline(d, x + 1, jy, 31, shade(base, 0.7), W=W)
        hline(d, x + 1, jy + 1, 31, shade(base, 1.08), W=W)
    fl_noise(d, rnd, base, 220, 0.86, 1.1)
    # faded chalk mark
    for i in range(18):
        put(d, 44 + i, 70 + i // 3, shade(base, 1.26), 2, 2, W=W, H=W)
    save(img, "tile_floor_props.png")

def tile_tech():
    base = hex_rgb("333b47")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(204)
    for ty in range(2):
        for tx in range(2):
            col = shade(base, 1.0 if (tx + ty) % 2 == 0 else 0.94)
            put(d, tx * 64, ty * 64, col, 64, 64, W=W, H=W)
    for k in (0, 64):
        hline(d, 0, k, W, shade(base, 0.62), W=W)
        hline(d, 0, k + 1, W, shade(base, 1.12), W=W)
        vline(d, k, 0, W, shade(base, 0.62), W=W, H=W)
        vline(d, k + 1, 0, W, shade(base, 1.12), W=W, H=W)
    for (x, y) in ((6, 6), (58, 6), (6, 58), (58, 58), (70, 6), (122, 6), (70, 58), (122, 58), (6, 70), (58, 70), (70, 70), (122, 70)):
        put(d, x, y, shade(base, 0.55), 3, 3, W=W, H=W)
        put(d, x, y, shade(base, 1.32), 1, 1, W=W, H=W)
    fl_noise(d, rnd, base, 200, 0.88, 1.1)
    for _ in range(4):
        x, y = rnd.randrange(W), rnd.randrange(W)
        put(d, x, y, shade(base, 0.76), rnd.randrange(8, 18), rnd.randrange(4, 9), W=W, H=W)
    save(img, "tile_floor_tech.png")

def tile_vestibule():
    base = hex_rgb("454f60")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(205)
    for ty in range(4):
        for tx in range(4):
            light = (tx + ty) % 2 == 0
            col = shade(base, 1.24 if light else 0.82)
            put(d, tx * 32, ty * 32, col, 32, 32, W=W, H=W)
    for k in range(0, W, 32):
        hline(d, 0, k, W, shade(base, 0.56), W=W)
        hline(d, 0, k + 1, W, shade(base, 1.16), W=W)
        vline(d, k, 0, W, shade(base, 0.56), W=W, H=W)
        vline(d, k + 1, 0, W, shade(base, 1.16), W=W, H=W)
    fl_noise(d, rnd, base, 240, 0.86, 1.12)
    for _ in range(8):
        x, y = rnd.randrange(W), rnd.randrange(W)
        put(d, x, y, shade(base, 0.7), rnd.randrange(6, 16), rnd.randrange(3, 8), W=W, H=W)
    save(img, "tile_floor_vestibule.png")

def tile_worker():
    base = hex_rgb("3b4452")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(206)
    for y in range(0, W, 32):
        hline(d, 0, y, W, shade(base, 0.86), W=W)
        hline(d, 0, y + 1, W, shade(base, 1.06), W=W)
    for x in range(0, W, 32):
        vline(d, x, 0, W, shade(base, 0.9), W=W, H=W)
    fl_noise(d, rnd, base, 240, 0.9, 1.08)
    put(d, 20, 40, shade(base, 1.14), 44, 22, W=W, H=W)
    put(d, 20, 40, shade(base, 0.8), 44, 1, W=W, H=W)
    save(img, "tile_floor_worker.png")

def tile_foyer():
    base = hex_rgb("56333c")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(207)
    for _ in range(600):
        x, y = rnd.randrange(W), rnd.randrange(W)
        put(d, x, y, shade(base, rnd.uniform(0.86, 1.14)), rnd.randrange(1, 3), 1, W=W, H=W)
    mot = shade(c("GOLD"), 0.52)
    for cy in (0, 64):
        for cx in (0, 64):
            for i in range(12):
                put(d, cx + 32 - i, cy + 20 + i, mot, 2 * i + 1, 2, W=W, H=W)
                put(d, cx + 32 - i, cy + 44 - i, mot, 2 * i + 1, 2, W=W, H=W)
    for k in range(0, W, 64):
        hline(d, 0, k, W, shade(base, 0.78), W=W)
        vline(d, k, 0, W, shade(base, 0.78), W=W, H=W)
    save(img, "tile_floor_foyer.png")

def tile_hall():
    base = hex_rgb("2f3743")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(208)
    for y in range(0, W, 16):
        hline(d, 0, y, W, shade(base, 0.7), W=W)
        hline(d, 0, y + 1, W, shade(base, 1.1), W=W)
        for _ in range(18):
            x = rnd.randrange(W)
            hline(d, x, y + rnd.randrange(2, 15), rnd.randrange(4, 18), shade(base, rnd.uniform(0.86, 1.12)), W=W)
    fl_noise(d, rnd, base, 160, 0.9, 1.1)
    save(img, "tile_floor_hall.png")

def tile_stage():
    base = hex_rgb("665640")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(209)
    for y in range(0, W, 16):
        hline(d, 0, y, W, shade(base, 0.62), W=W)
        hline(d, 0, y + 1, W, shade(base, 1.16), W=W)
        jx = (y * 43 + 11) % W
        vline(d, jx, y + 1, 15, shade(base, 0.66), W=W, H=W)
        vline(d, jx + 1, y + 1, 15, shade(base, 1.1), W=W, H=W)
        for _ in range(14):
            hline(d, rnd.randrange(W), y + rnd.randrange(2, 15), rnd.randrange(3, 14), shade(base, rnd.uniform(0.84, 1.12)), W=W)
    fl_noise(d, rnd, base, 120, 0.9, 1.1)
    save(img, "tile_floor_stage.png")

def tile_home():
    base = hex_rgb("5a4c3f")
    img = new(W, W, base)
    d = ImageDraw.Draw(img)
    rnd = random.Random(210)
    for y in range(0, W, 16):
        hline(d, 0, y, W, shade(base, 0.64), W=W)
        hline(d, 0, y + 1, W, shade(base, 1.14), W=W)
        jx = (y * 31 + 57) % W
        vline(d, jx, y + 1, 15, shade(base, 0.66), W=W, H=W)
        vline(d, jx + 1, y + 1, 15, shade(base, 1.1), W=W, H=W)
        for _ in range(16):
            hline(d, rnd.randrange(W), y + rnd.randrange(2, 15), rnd.randrange(3, 15), shade(base, rnd.uniform(0.86, 1.12)), W=W)
    fl_noise(d, rnd, base, 120, 0.92, 1.08)
    save(img, "tile_floor_home.png")

# ---------------- UI 9-slice textures ----------------

def rounded_mask(size, radius):
    m = Image.new("L", (size, size), 0)
    md = ImageDraw.Draw(m)
    md.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    return m

def ui_panel_tex():
    S = 64
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    base = (11, 19, 29, 247)
    top = (20, 31, 46, 250)
    bot = (7, 12, 20, 250)
    d.rounded_rectangle([0, 0, S - 1, S - 1], radius=5, fill=base)
    # top sheen (rows 0..14) - only in top margin; bottom shade in bottom margin
    for y in range(0, 14):
        a = int(36 * (1 - y / 14.0))
        d.line([(6, y), (S - 7, y)], fill=(120, 150, 190, a))
    for y in range(S - 12, S):
        a = int(40 * ((y - (S - 12)) / 12.0))
        d.line([(6, y), (S - 7, y)], fill=(0, 0, 0, a))
    # tileable subtle noise in center (period 8)
    rnd = random.Random(301)
    for _ in range(70):
        x, y = rnd.randrange(12, 52), rnd.randrange(12, 52)
        d.point((x, y), fill=(120, 150, 190, rnd.randrange(6, 16)))
    # border: warm-gold outer line + cool inner line
    d.rounded_rectangle([0, 0, S - 1, S - 1], radius=5, outline=(139, 106, 45, 255), width=2)
    d.rounded_rectangle([3, 3, S - 4, S - 4], radius=3, outline=(58, 74, 94, 190), width=1)
    mask = rounded_mask(S, 5)
    img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", (S, S), 0), mask))
    save(img, "ui_panel.png")

def ui_paper_tex():
    S = 96
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    base = (233, 223, 200, 255)
    d.rounded_rectangle([0, 0, S - 1, S - 1], radius=4, fill=base)
    rnd = random.Random(302)
    # fibers (tileable period 32 in center)
    for _ in range(160):
        x, y = rnd.randrange(16, 80), rnd.randrange(16, 80)
        col = (199, 187, 160, rnd.randrange(20, 60)) if rnd.random() < 0.6 else (245, 238, 220, rnd.randrange(20, 50))
        d.line([(x, y), (x + rnd.randrange(2, 7), y)], fill=col)
    # edge shading
    for i in range(14):
        a = int(46 * (1 - i / 14.0))
        d.rectangle([3, 3 + i, S - 4, 3 + i], fill=(120, 95, 55, a))
        d.rectangle([3, S - 4 - i, S - 4, S - 4 - i], fill=(90, 70, 40, int(a * 0.7)))
    # border
    d.rounded_rectangle([0, 0, S - 1, S - 1], radius=4, outline=(139, 106, 45, 255), width=2)
    d.rounded_rectangle([3, 3, S - 4, S - 4], radius=2, outline=(199, 187, 160, 255), width=1)
    mask = rounded_mask(S, 4)
    img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", (S, S), 0), mask))
    save(img, "ui_paper.png")

def ui_key_tex():
    S = 24
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([1, 1, S - 2, S - 2], radius=4, fill=(22, 33, 46, 255))
    d.rounded_rectangle([2, 2, S - 3, S - 3], radius=3, outline=(217, 164, 65, 255), width=1)
    d.line([(4, 3), (S - 5, 3)], fill=(255, 240, 200, 120))
    d.line([(4, S - 4), (S - 5, S - 4)], fill=(0, 0, 0, 140))
    save(img, "ui_key.png")


if __name__ == "__main__":
    mat_wood_top(); mat_wood_side(); mat_desk_side(); mat_shelf_top(); mat_shelf_side()
    mat_metal_top(); mat_metal_side(); mat_card_top(); mat_card_side()
    mat_fabric_top(); mat_fabric_side(); mat_paper_top(); mat_paper_side()
    mat_plaster_top(); mat_plaster_side()
    tile_kitchen(); tile_studio(); tile_props(); tile_tech(); tile_vestibule()
    tile_worker(); tile_foyer(); tile_hall(); tile_stage(); tile_home()
    ui_panel_tex(); ui_paper_tex(); ui_key_tex()
    print("done")