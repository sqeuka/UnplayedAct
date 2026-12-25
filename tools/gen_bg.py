#!/usr/bin/env python3
"""UNPLAYED ACT — pixel-art background illustrations (320x180)."""
import os, math, random
from PIL import Image, ImageFont, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
GEN = os.path.join(HERE, "..", "assets", "gen")
FONTS = os.path.join(HERE, "..", "assets", "fonts")
os.makedirs(GEN, exist_ok=True)

W, H = 320, 180


def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def new(w=W, h=H):
    return Image.new("RGBA", (w, h), (0, 0, 0, 255))


def rect(img, x, y, w, h, c):
    if w <= 0 or h <= 0:
        return
    layer = Image.new("RGBA", (w, h), c)
    img.alpha_composite(layer, (int(x), int(y)))


def vgrad(img, x, y, w, h, c1, c2, dither=True):
    for yy in range(h):
        t = yy / max(1, h - 1)
        c = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)) + (255,)
        rect(img, x, y + yy, w, 1, c)
    if dither and h > 8:
        rng = random.Random(11)
        for yy in range(0, h - 1):
            t = yy / max(1, h - 1)
            n = int(30 * t * (1 - t))
            for _ in range(n):
                xx = rng.randrange(w)
                d = 8 if rng.random() < 0.5 else -8
                px = img.getpixel((x + xx, y + yy))
                img.putpixel((x + xx, y + yy), (max(0, min(255, px[0] + d)), max(0, min(255, px[1] + d)), max(0, min(255, px[2] + d)), 255))


def glow(img, cx, cy, radius, color, strength=1.0):
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    pix = overlay.load()
    for y in range(max(0, int(cy - radius)), min(img.height, int(cy + radius))):
        for x in range(max(0, int(cx - radius)), min(img.width, int(cx + radius))):
            d = math.hypot(x - cx, y - cy) / radius
            if d < 1.0:
                a = int((1 - d) ** 2 * 255 * strength)
                if a > 0:
                    pix[x, y] = (color[0], color[1], color[2], a)
    img.alpha_composite(overlay)


def text(img, xy, s, font_path, size, color, anchor=None):
    f = ImageFont.truetype(font_path, size)
    d = ImageDraw.Draw(img)
    d.text(xy, s, font=f, fill=color, anchor=anchor)


def snow_cap(img, x, y, w, h=2, c=None):
    c = c or hx("#e9f1f7")
    rect(img, x, y, w, h, c)
    rect(img, x + 1, y + h, w - 2, 1, hx("#b7c9d6"))


def window_night(img, x, y, w, h, frame=None, glowcol=None):
    frame = frame or hx("#2a1c14")
    rect(img, x - 2, y - 2, w + 4, h + 4, frame)
    vgrad(img, x, y, w, h, hx("#162a44"), hx("#3f5f80"), dither=False)
    # distant warm light
    glow(img, x + w * 0.7, y + h * 0.72, max(w, h) * 0.45, glowcol or hx("#ffcf7a"), 0.5)
    # snow specks
    rng = random.Random(x * 13 + y)
    for _ in range(int(w * h * 0.04)):
        px, py = x + rng.randrange(w), y + rng.randrange(h)
        img.putpixel((px, py), hx("#dfeef8"))
    # mullions
    rect(img, x + w // 2, y, 2, h, frame)
    rect(img, x, y + h // 2, w, 2, frame)
    # frost corners
    for (fx, fy) in [(x, y), (x + w - 6, y), (x, y + h - 4), (x + w - 6, y + h - 4)]:
        rect(img, fx, fy, 6, 4, hx("#cfe3ef40"))
    rect(img, x - 3, y + h + 2, w + 6, 3, hx("#8f6845"))  # sill
    snow_cap(img, x - 3, y + h + 2, w + 6, 1)


# =========================================================== TITLE
def make_title():
    img = new()
    rng = random.Random(2026)
    # sky
    vgrad(img, 0, 0, W, 132, hx("#0a111d"), hx("#243a52"))
    # clouds
    for (cx, cy, cw, ch, c) in [(40, 30, 90, 10, "#1a2a3d"), (150, 18, 120, 9, "#1c2e42"), (240, 44, 90, 10, "#18283a"), (90, 58, 70, 7, "#1b2e42")]:
        rect(img, cx, cy, cw, ch, hx(c))
        rect(img, cx + 8, cy - 2, cw - 30, 2, hx(c))
    # moon halo
    glow(img, 252, 34, 46, hx("#8fb3c9"), 0.35)
    rect(img, 246, 28, 12, 12, hx("#cfe3ef"))
    rect(img, 248, 26, 8, 16, hx("#cfe3ef"))
    rect(img, 244, 30, 16, 8, hx("#dfeef8"))
    rect(img, 248, 32, 4, 4, hx("#b8cbd8"))
    # distant city silhouette
    xs = 0
    rng2 = random.Random(4)
    while xs < W:
        bw = rng2.randint(14, 34)
        bh = rng2.randint(18, 46)
        by = 132 - bh
        rect(img, xs, by, bw, bh + 4, hx("#111c29"))
        # roof snow
        rect(img, xs, by, bw, 2, hx("#33475b"))
        # windows
        for wy in range(by + 6, 128, 9):
            for wx in range(xs + 3, xs + bw - 3, 6):
                if rng2.random() < 0.22:
                    rect(img, wx, wy, 2, 3, hx("#d9a441"))
        xs += bw + rng2.randint(0, 6)
    # snow haze near horizon
    rect(img, 0, 116, W, 18, hx("#4a6480"))
    for i in range(6):
        rect(img, 0, 114 + i * 3, W, 1, hx("#2c4259"))

    # ---- theater building
    bx, by, bw = 62, 42, 196
    # main wall
    rect(img, bx + 14, 82, bw - 28, 62, hx("#3a4a5c"))
    rect(img, bx + 14, 82, bw - 28, 3, hx("#546a80"))
    # brick hints
    for yy in range(90, 142, 8):
        for xx in range(bx + 18 + (yy % 16), bx + bw - 18, 16):
            img.putpixel((xx, yy), hx("#2c3a4a"))
    # pediment
    apex = (bx + bw // 2, by)
    for yy in range(by, 80):
        t = (yy - by) / (80 - by)
        half = int((bw / 2 + 6) * t)
        rect(img, apex[0] - half, yy, half * 2, 1, hx("#4c6076"))
    # pediment inner tympanum
    for yy in range(by + 12, 74):
        t = (yy - (by + 12)) / (74 - (by + 12))
        half = int((bw / 2 - 22) * t)
        rect(img, apex[0] - half, yy, half * 2, 1, hx("#2a3a4c"))
    rect(img, apex[0] - 1, by - 6, 2, 8, hx("#3a4a5c"))
    # medallion
    med = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y in range(16):
        for x in range(16):
            if (x - 7.5) ** 2 + (y - 7.5) ** 2 <= 56:
                med.putpixel((x, y), hx("#d9a441") if (x - 7.5) ** 2 + (y - 7.5) ** 2 <= 44 else hx("#3a2c1c"))
    rect(img, apex[0] - 8, 56, 16, 16, hx("#243444"))
    img.alpha_composite(med, (apex[0] - 8, 54))
    rect(img, apex[0] - 2, 60, 4, 4, hx("#2a1f1a"))

    # entablature / frieze
    rect(img, bx, 80, bw, 10, hx("#5b7086"))
    rect(img, bx, 80, bw, 2, hx("#8fa3b5"))
    rect(img, bx, 88, bw, 2, hx("#2f4052"))
    # sign
    rect(img, apex[0] - 46, 82, 92, 9, hx("#121a24"))
    pulse = hx("#ffd27a")
    text(img, (apex[0] + 1, 82), "ТЕАТР", os.path.join(FONTS, "PressStart2P.ttf"), 7, hx("#7a5a2a"), anchor="ma")
    text(img, (apex[0], 81), "ТЕАТР", os.path.join(FONTS, "PressStart2P.ttf"), 7, pulse, anchor="ma")

    # columns
    col_xs = [bx + 10 + i * 30 for i in range(6)]
    for cx in col_xs:
        rect(img, cx, 90, 10, 52, hx("#6c8094"))
        rect(img, cx, 90, 3, 52, hx("#93a8bb"))
        rect(img, cx + 7, 90, 3, 52, hx("#465a6e"))
        rect(img, cx - 2, 90, 14, 4, hx("#7d92a6"))    # capital
        rect(img, cx - 2, 138, 14, 4, hx("#54687c"))   # base
        for yy in (98, 110, 122):
            rect(img, cx + 1, yy, 8, 1, hx("#5a6e82"))
    # wall panels behind columns (warm glow from windows)
    rect(img, bx + 14, 92, bw - 28, 50, hx("#2a3848"))
    # windows (warm) - two big ones between columns
    for wx in (bx + 48, bx + 128):
        rect(img, wx - 2, 96, 32, 30, hx("#1c2836"))
        vgrad(img, wx, 98, 28, 26, hx("#d9903f"), hx("#f5c06a"), dither=False)
        # curtains hint
        rect(img, wx, 98, 4, 26, hx("#8a3a2a"))
        rect(img, wx + 24, 98, 4, 26, hx("#8a3a2a"))
        rect(img, wx + 13, 98, 2, 26, hx("#3a2a20"))
        rect(img, wx, 110, 28, 2, hx("#3a2a20"))
        glow(img, wx + 14, 111, 34, hx("#ffcf7a"), 0.30)
    # central door
    dx = apex[0] - 15
    rect(img, dx - 4, 98, 38, 44, hx("#1c2836"))
    rect(img, dx, 102, 30, 40, hx("#3a2318"))
    rect(img, dx + 2, 104, 12, 38, hx("#5a3524"))
    rect(img, dx + 16, 104, 12, 38, hx("#5a3524"))
    rect(img, dx + 2, 104, 12, 12, hx("#d9903f"))
    rect(img, dx + 16, 104, 12, 12, hx("#d9903f"))
    rect(img, dx + 14, 118, 2, 22, hx("#22140e"))
    rect(img, dx + 12, 124, 2, 4, hx("#d9a441"))
    rect(img, dx + 18, 124, 2, 4, hx("#d9a441"))
    glow(img, dx + 15, 112, 40, hx("#ffcf7a"), 0.40)
    # steps
    for i, (sw, sx, sy, c) in enumerate([(150, 85, 140, "#8ea2b4"), (162, 79, 144, "#7a8fa2"), (176, 72, 148, "#66798c")]):
        rect(img, sx, sy, sw, 4, hx(c))
        rect(img, sx, sy, sw, 1, hx("#cfe3ef"))
    snow_cap(img, 72, 146, 176, 2)

    # side poster boards
    for px_ in (bx - 6, bx + bw - 8):
        rect(img, px_, 118, 14, 22, hx("#1c2836"))
        rect(img, px_ + 2, 120, 10, 18, hx("#d9c9a3"))
        rect(img, px_ + 3, 121, 8, 8, hx("#7a3a3a"))
        rect(img, px_ + 4, 131, 6, 1, hx("#5a5142"))
        rect(img, px_ + 4, 133, 6, 1, hx("#5a5142"))
    snow_cap(img, bx - 6, 117, 14, 2)
    snow_cap(img, bx + bw - 8, 117, 14, 2)

    # roof snow
    apexx = apex[0]
    for yy in range(by, 80, 3):
        t = (yy - by) / (80 - by)
        half = int((bw / 2 + 6) * t)
        rect(img, apexx - half, yy, half * 2, 1, hx("#dfeaf2"))

    # ---- street lamps
    for lx in (36, 284):
        rect(img, lx, 96, 4, 62, hx("#16202b"))
        rect(img, lx + 1, 96, 1, 62, hx("#2c3c4c"))
        rect(img, lx - 6, 92, 16, 4, hx("#16202b"))
        rect(img, lx - 4, 96, 12, 4, hx("#ffd27a"))
        rect(img, lx - 2, 100, 8, 2, hx("#e8a94a"))
        glow(img, lx + 2, 102, 54, hx("#ffd27a"), 0.42)
        snow_cap(img, lx - 5, 91, 14, 2)

    # ---- foreground snow
    vgrad(img, 0, 150, W, 30, hx("#b9cddc"), hx("#7d9ab2"), dither=True)
    # snow bank waviness
    for xx in range(W):
        hgt = 4 + int(2.5 * math.sin(xx / 23.0) + 2 * math.sin(xx / 9.7))
        rect(img, xx, 150 - hgt, 1, hgt, hx("#c6d8e5"))
        img.putpixel((xx, 150 - hgt), hx("#e8f1f8"))
    # path to the door
    for yy in range(150, 180):
        t = (yy - 150) / 30.0
        half = int(10 + 28 * t)
        for xx in range(160 - half, 160 + half):
            xx2 = int(160 + (xx - 160) * 1.05 + 12 * math.sin(t * 3.0))
            if 0 <= xx2 < W:
                img.putpixel((xx2, yy), hx("#d7e6f0") if (xx2 + yy) % 7 else hx("#c2d5e3"))
    # snow drifts bottom
    rect(img, 0, 168, W, 12, hx("#5f7a92"))
    for i in range(60):
        xx = rng.randrange(W)
        rect(img, xx, 166 + rng.randrange(3), rng.randint(2, 5), 1, hx("#dbe9f2"))

    # ---- Egor silhouette on the path (2x sprite, tinted cold)
    try:
        egor = Image.open(os.path.join(GEN, "char_egor.png")).convert("RGBA")
        frame = egor.crop((0, 0, 16, 24))  # down-facing idle
        frame = frame.resize((32, 48), Image.NEAREST)
        # cold tint
        tint = Image.new("RGBA", frame.size, (30, 50, 75, 90))
        frame.alpha_composite(tint)
        img.alpha_composite(frame, (36, 124))
        # shadow
        rect(img, 40, 170, 24, 3, hx("#4a6782"))
    except Exception as e:
        print("egor silhouette skipped:", e)

    # subtle vignette
    glow(img, 160, 95, 230, hx("#060a10"), 0.55)
    # re-paste? (glow is additive with dark color; alpha comp darkens) fine
    img.save(os.path.join(GEN, "bg_title.png"))


# =========================================================== OFFICE
def make_office():
    img = new()
    # wall
    vgrad(img, 0, 0, W, 126, hx("#6e5e48"), hx("#8a775c"), dither=True)
    # wallpaper stripes
    for x in range(0, W, 10):
        rect(img, x, 0, 2, 100, hx("#7c6b52"))
    # top molding
    rect(img, 0, 0, W, 8, hx("#3a2a1e"))
    rect(img, 0, 8, W, 2, hx("#a9845c"))
    # wainscot
    rect(img, 0, 100, W, 26, hx("#4a3324"))
    rect(img, 0, 100, W, 3, hx("#6b4a32"))
    for x in range(8, W, 28):
        rect(img, x, 108, 22, 14, hx("#3d2a1d"))
        rect(img, x, 108, 22, 1, hx("#6b4a32"))
    # floor
    vgrad(img, 0, 126, W, 54, hx("#6b4a32"), hx("#3d2a1f"), dither=True)
    for y in range(130, 180, 8):
        rect(img, 0, y, W, 1, hx("#4a3324"))
    for i, x in enumerate(range(0, W, 26)):
        off = (i * 13) % 26
        for y in range(128, 180, 8):
            rect(img, x + off, y, 1, 1, hx("#4a3324"))

    # window (left)
    window_night(img, 26, 26, 66, 58, frame=hx("#3d2a1f"))
    # curtains
    for cx, cw in ((14, 14), (90, 14)):
        rect(img, cx, 18, cw, 82, hx("#5e2a2a"))
        for k in range(0, cw, 4):
            rect(img, cx + k, 18, 1, 82, hx("#482020"))
        rect(img, cx, 18, cw, 4, hx("#8a4a3a"))
    rect(img, 10, 16, 98, 4, hx("#2a1c14"))

    # poster "Дом на краю"
    rect(img, 128, 24, 36, 46, hx("#2a1f1a"))
    rect(img, 131, 27, 30, 40, hx("#d9c9a3"))
    rect(img, 133, 29, 26, 16, hx("#5e2626"))
    rect(img, 136, 32, 20, 10, hx("#7a3434"))
    rect(img, 139, 36, 14, 5, hx("#2a1f1a"))
    rect(img, 144, 33, 4, 3, hx("#d9a441"))  # window light in house silhouette
    text(img, (146, 47), "ДОМ", os.path.join(FONTS, "PixelifySans.ttf"), 6, hx("#3a2a1e"), anchor="ma")
    text(img, (146, 53), "НА КРАЮ", os.path.join(FONTS, "PixelifySans.ttf"), 6, hx("#3a2a1e"), anchor="ma")
    rect(img, 137, 60, 18, 2, hx("#a23b3b"))

    # wall clock
    cx, cy = 196, 40
    for y in range(-11, 12):
        for x in range(-11, 12):
            if x * x + y * y <= 110:
                img.putpixel((cx + x, cy + y), hx("#2a1f1a") if x * x + y * y > 84 else hx("#e8dcc4"))
    rect(img, cx, cy - 7, 1, 8, hx("#2a1f1a"))
    rect(img, cx, cy, 5, 1, hx("#2a1f1a"))

    # filing cabinet (right)
    rect(img, 262, 52, 50, 96, hx("#3f4a42"))
    rect(img, 262, 52, 50, 3, hx("#5b6a60"))
    for dy in (58, 84, 110):
        rect(img, 266, dy, 42, 22, hx("#33403a"))
        rect(img, 266, dy, 42, 1, hx("#55645a"))
        rect(img, 284, dy + 9, 6, 2, hx("#c9c9c0"))
    # top of cabinet: box
    rect(img, 268, 36, 26, 16, hx("#a67c4e"))
    rect(img, 268, 36, 26, 3, hx("#c49a68"))
    rect(img, 279, 44, 8, 5, hx("#efe6d0"))
    rect(img, 281, 46, 4, 1, hx("#7a2f2f"))

    # desk (right center)
    rect(img, 150, 112, 116, 8, hx("#8f6845"))
    rect(img, 150, 112, 116, 2, hx("#b08a62"))
    rect(img, 154, 120, 108, 36, hx("#5a3d2a"))
    rect(img, 154, 120, 108, 2, hx("#3d2a1f"))
    rect(img, 162, 126, 36, 24, hx("#4a3324"))
    rect(img, 214, 126, 36, 24, hx("#4a3324"))
    rect(img, 178, 136, 6, 2, hx("#c9a24a"))
    rect(img, 230, 136, 6, 2, hx("#c9a24a"))
    # desk legs
    rect(img, 154, 154, 6, 18, hx("#3d2a1f"))
    rect(img, 256, 154, 6, 18, hx("#3d2a1f"))
    # chair behind desk
    rect(img, 196, 96, 34, 20, hx("#3a2a20"))
    rect(img, 200, 92, 26, 6, hx("#4a3324"))
    rect(img, 204, 116, 18, 4, hx("#2a1c14"))
    # papers on desk
    rect(img, 164, 110, 26, 3, hx("#e8dcc4"))
    rect(img, 167, 108, 20, 2, hx("#d9c9a3"))
    rect(img, 216, 110, 16, 3, hx("#c9b994"))
    rect(img, 220, 108, 10, 2, hx("#e8dcc4"))
    # folder
    rect(img, 236, 106, 20, 6, hx("#7d5a3c"))
    rect(img, 238, 107, 12, 2, hx("#e8dcc4"))
    # lamp
    rect(img, 180, 98, 2, 14, hx("#3a342c"))
    rect(img, 172, 94, 14, 6, hx("#2f5a3f"))
    rect(img, 174, 100, 10, 2, hx("#ffe3a0"))
    rect(img, 176, 112, 10, 2, hx("#2a1c14"))
    glow(img, 179, 106, 62, hx("#ffd27a"), 0.42)
    # mug
    rect(img, 204, 106, 6, 6, hx("#d7d3c8"))
    rect(img, 210, 108, 2, 3, hx("#d7d3c8"))

    # left: door edge + plant stand
    rect(img, 0, 20, 8, 106, hx("#3d2a1f"))
    rect(img, 2, 24, 4, 100, hx("#5a3d2a"))
    # coat rack with coat
    rect(img, 114, 62, 3, 64, hx("#2a1c14"))
    rect(img, 106, 66, 18, 30, hx("#3f5b45"))
    rect(img, 110, 66, 12, 6, hx("#4f7058"))
    rect(img, 112, 96, 10, 18, hx("#2e3a46"))
    rect(img, 108, 62, 16, 4, hx("#2a1c14"))

    # warm lamp overall + vignette
    glow(img, 180, 110, 120, hx("#ffcf7a"), 0.10)
    glow(img, 160, 90, 220, hx("#0a0d14"), 0.45)
    img.save(os.path.join(GEN, "bg_office.png"))


# =========================================================== STORAGE
def make_storage():
    img = new()
    rng = random.Random(77)
    # wall / ceiling cold
    vgrad(img, 0, 0, W, 118, hx("#5b6770"), hx("#6e7b84"), dither=True)
    # ceiling
    rect(img, 0, 0, W, 18, hx("#3c464f"))
    rect(img, 0, 18, W, 3, hx("#2c353d"))
    # fluorescent lamps
    for lx in (60, 190):
        rect(img, lx, 6, 70, 5, hx("#dbe7ee"))
        rect(img, lx + 2, 11, 66, 2, hx("#b9c9d4"))
        glow(img, lx + 35, 12, 80, hx("#cfe3ef"), 0.25)
    # floor concrete
    vgrad(img, 0, 118, W, 62, hx("#59636c"), hx("#39424a"), dither=True)
    for i in range(-3, 12):
        x = i * 40
        rect(img, x, 118, 1, 62, hx("#4a545d"))
    for y in (130, 148, 170):
        rect(img, 0, y, W, 1, hx("#4a545d"))

    # left shelving with boxes
    rect(img, 0, 26, 118, 104, hx("#2a3238"))
    for sy in (30, 58, 86, 112):
        rect(img, 0, sy + 16, 118, 3, hx("#5b6770"))
        x = 4
        while x < 112:
            bw = rng.randint(18, 28)
            bh = rng.randint(10, 15)
            rect(img, x, sy + 16 - bh, bw, bh, hx(rng.choice(["#a67c4e", "#96703f", "#b08657", "#8d6a44"])))
            rect(img, x, sy + 16 - bh, bw, 2, hx("#c49a68"))
            rect(img, x + 2, sy + 16 - bh + 4, 8, 6, hx("#efe6d0"))
            rect(img, x + 3, sy + 16 - bh + 5, 6, 1, hx("#5a5142"))
            rect(img, x + 3, sy + 16 - bh + 7, 4, 1, hx("#5a5142"))
            x += bw + 3
    # right shelving
    rect(img, 226, 26, 94, 104, hx("#2a3238"))
    for sy in (30, 58, 86, 112):
        rect(img, 226, sy + 16, 94, 3, hx("#5b6770"))
        x = 230
        while x < 316:
            bw = rng.randint(16, 26)
            bh = rng.randint(10, 15)
            rect(img, x, sy + 16 - bh, bw, bh, hx(rng.choice(["#a67c4e", "#96703f", "#b08657", "#8d6a44"])))
            rect(img, x, sy + 16 - bh, bw, 2, hx("#c49a68"))
            rect(img, x + 2, sy + 16 - bh + 4, 7, 5, hx("#efe6d0"))
            x += bw + 3

    # counter window (center) with sign ПРИЁМ
    rect(img, 122, 44, 102, 76, hx("#2a3238"))
    rect(img, 126, 48, 94, 44, hx("#2a3c4c"))
    # glass with reflections
    vgrad(img, 128, 50, 90, 40, hx("#32485c"), hx("#1c2c3c"), dither=False)
    for i in range(5):
        rect(img, 134 + i * 16, 50, 3, 40, hx("#8fb3c918"))
    # desk inside
    rect(img, 128, 80, 90, 10, hx("#4a3a2c"))
    rect(img, 140, 72, 14, 8, hx("#d7dbe0"))  # monitor back
    rect(img, 160, 74, 10, 6, hx("#e8dcc4"))
    rect(img, 190, 70, 6, 10, hx("#d7d3c8"))  # mug
    # window frame
    rect(img, 168, 48, 3, 44, hx("#2a3238"))
    rect(img, 122, 92, 102, 5, hx("#4a3a2c"))
    rect(img, 122, 97, 102, 23, hx("#3a4650"))
    rect(img, 122, 97, 102, 2, hx("#5b6770"))
    # sign
    rect(img, 142, 26, 62, 16, hx("#1c2530"))
    rect(img, 144, 28, 58, 12, hx("#2b3a48"))
    text(img, (173, 27), "ПРИЁМ", os.path.join(FONTS, "PixelifySans.ttf"), 10, hx("#d9c9a3"), anchor="ma")

    # exit door left? no; window with winter light right of counter? skip
    # cold overall
    glow(img, 160, 80, 220, hx("#0a0f16"), 0.35)
    img.save(os.path.join(GEN, "bg_storage.png"))


# =========================================================== HOME (Alina's old house)
def make_home():
    img = new()
    # wall
    vgrad(img, 0, 0, W, 124, hx("#6a5c4a"), hx("#84745e"), dither=True)
    for x in range(0, W, 12):
        rect(img, x, 0, 1, 96, hx("#7a6c58"))
    rect(img, 0, 0, W, 7, hx("#3a2c20"))
    rect(img, 0, 7, W, 2, hx("#a9845c"))
    # wainscot
    rect(img, 0, 98, W, 26, hx("#4a3628"))
    rect(img, 0, 98, W, 2, hx("#6b523c"))
    # floor
    vgrad(img, 0, 124, W, 56, hx("#6b4a32"), hx("#3a281d"), dither=True)
    for y in range(128, 180, 9):
        rect(img, 0, y, W, 1, hx("#4a3324"))
    # window with snow
    window_night(img, 26, 24, 60, 56, frame=hx("#3d2a1f"))
    for cx, cw in ((16, 12), (84, 12)):
        rect(img, cx, 16, cw, 78, hx("#7a3a3a"))
        for k in range(0, cw, 4):
            rect(img, cx + k, 16, 1, 78, hx("#5e2a2a"))
    rect(img, 12, 14, 92, 4, hx("#2a1c14"))
    # shelf with boxes on wall right
    rect(img, 200, 46, 96, 4, hx("#3d2a1f"))
    rect(img, 206, 32, 24, 14, hx("#a67c4e"))
    rect(img, 206, 32, 24, 2, hx("#c49a68"))
    rect(img, 234, 36, 20, 10, hx("#8d6a44"))
    rect(img, 258, 34, 16, 12, hx("#b08657"))
    rect(img, 278, 38, 12, 8, hx("#96703f"))
    rect(img, 212, 56, 3, 6, hx("#2a1c14"))
    rect(img, 282, 56, 3, 6, hx("#2a1c14"))
    # stacked boxes on floor (moving)
    rect(img, 214, 100, 34, 30, hx("#a67c4e"))
    rect(img, 214, 100, 34, 3, hx("#c49a68"))
    rect(img, 224, 108, 14, 10, hx("#efe6d0"))
    rect(img, 227, 111, 8, 1, hx("#5a5142"))
    rect(img, 227, 114, 6, 1, hx("#5a5142"))
    rect(img, 250, 110, 28, 20, hx("#8d6a44"))
    rect(img, 250, 110, 28, 2, hx("#b08657"))
    rect(img, 256, 116, 10, 7, hx("#efe6d0"))
    # radiator under window
    for x in range(30, 82, 6):
        rect(img, x, 94, 4, 12, hx("#d7d3c8"))
        rect(img, x, 94, 1, 12, hx("#f0ece1"))
    # small table with tea
    rect(img, 108, 108, 60, 6, hx("#8f6845"))
    rect(img, 108, 108, 60, 2, hx("#b08a62"))
    rect(img, 112, 114, 4, 30, hx("#4a3324"))
    rect(img, 160, 114, 4, 30, hx("#4a3324"))
    rect(img, 124, 100, 10, 8, hx("#d7d3c8"))  # teapot
    rect(img, 134, 102, 3, 4, hx("#d7d3c8"))
    rect(img, 148, 100, 8, 8, hx("#e8dcc4"))  # cup
    rect(img, 156, 102, 2, 4, hx("#e8dcc4"))
    rect(img, 140, 102, 4, 2, hx("#c9a24a"))  # sugar
    # hanging pendant lamp
    rect(img, 150, 0, 2, 26, hx("#1c1612"))
    rect(img, 138, 26, 26, 10, hx("#b8863a"))
    rect(img, 142, 36, 18, 3, hx("#ffe3a0"))
    glow(img, 151, 42, 74, hx("#ffd27a"), 0.48)
    # chair
    rect(img, 176, 108, 4, 38, hx("#3a2a20"))
    rect(img, 176, 108, 26, 6, hx("#5a3d2a"))
    rect(img, 198, 114, 4, 30, hx("#3a2a20"))
    rect(img, 180, 138, 22, 4, hx("#4a3324"))
    glow(img, 160, 90, 220, hx("#0a0d14"), 0.4)
    img.save(os.path.join(GEN, "bg_home.png"))


if __name__ == "__main__":
    make_title()
    make_office()
    make_storage()
    make_home()
    print("backgrounds ok")
