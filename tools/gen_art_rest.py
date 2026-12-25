#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""UNPLAYED ACT — clean art v2: остальные фоны, VN-спрайты, world-спрайты, портреты, тайлы, UI, манифест.
Использует библиотеку рисования из tools/gen_art_v2.py (фоны entrance/lobby/corridor/archive/foyer/hall/stage/kitchen).
Запуск: python tools/gen_art_rest.py
"""
from __future__ import annotations
import json, math, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_art_v2 as g
from gen_art_v2 import hx, mix, lighten, shade, clamp, lerp, smoothstep, rgba, Canvas, finish_bg, save_rgb, save_rgba, VOID, NIGHT, COLD_AIR, AMBIENT, FLOOR, WALL_SIDE, WALL_TOP, WOOD_DESK, WOOD_DARK, METAL, METAL_D, BOX, BOX_D, PAPER, PAPER_D, INK, GOLD, GOLD_D, CREAM, ICE, FROST, LAMP, RED, BURGUNDY, VELVET, TEAL, GREEN, WHITE, SNOW, DEEP, OCHRE, OLIVE, NAVY, BRASS, CONCRETE, TEAL_D, TEAL_L, PLUM, SLATE

ROOT = g.ROOT
OUT = g.OUT
VN = g.DIR_VN
VN_CHARS = g.DIR_VN_CHARS
WORLD = g.DIR_WORLD
PORTRAITS = g.DIR_PORTRAITS
TILES = g.DIR_TILES
UI = g.DIR_UI
REVIEW = g.REVIEW
for d in (VN, VN_CHARS, WORLD, PORTRAITS, TILES, UI, REVIEW):
    os.makedirs(d, exist_ok=True)

FONT_CANDIDATES = [r"C:\Windows\Fonts\georgiab.ttf", r"C:\Windows\Fonts\timesbd.ttf", r"C:\Windows\Fonts\arialbd.ttf"]
def font(px):
    for p in FONT_CANDIDATES:
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, px)
            except Exception:
                pass
    return ImageFont.load_default()

BG_FUNCS = ["entrance", "lobby", "corridor", "archive", "foyer", "hall", "stage", "kitchen"]

def generate_artist_bgs():
    for name in BG_FUNCS:
        im = getattr(g, "bg_" + name)()
        save_rgb(im, os.path.join(VN, "bg_%s.png" % name))
        print("bg", name, im.size)

# =====================================================================
# 5 недостающих фонов
# =====================================================================
def _wall_band(c, color, y0, y1, lit=None):
    c.rect(0, y0, 1280, y1 - y0, fill=color)
    if lit:
        c.soft_poly([(0, y1 - 60), (1280, y1 - 60), (1280, y1), (0, y1)], lit, 0.25, 20)

def bg_yard():
    c = Canvas(1280, 720, ss=2)
    c.vgrad(0, 0, 1280, 720, hx("0a1020"), hx("2a3446"), mid=hx("172233"))
    # дальний забор и силуэт театра
    c.rect(0, 300, 1280, 240, fill=hx("141c2a"))
    c.poly([(0, 330), (280, 300), (420, 310), (420, 540), (0, 540)], fill=hx("1a2230"))
    c.poly([(760, 318), (1040, 290), (1040, 540), (760, 540)], fill=hx("192130"))
    c.poly([(420, 250), (760, 220), (760, 540), (420, 540)], fill=hx("202a3a"))
    # служебная дверь с лампой
    c.rect(560, 350, 120, 190, fill=hx("2c2620"), outline=hx("0e0c0a"), width=4)
    c.rect(572, 362, 96, 166, fill=hx("40342a"), outline=hx("160f0b"), width=3)
    c.rect(600, 372, 40, 54, fill=hx("ffcf8a"), alpha=0.22)
    c.circle(648, 448, 5, fill=hx("d9a441"))
    c.glow(620, 400, 190, 170, LAMP, 0.55, 1.9)
    c.rect(606, 318, 28, 18, fill=hx("2a2622"), outline=hx("0c0b0a"), width=3)
    c.glow(620, 340, 70, 60, LAMP, 0.8, 2.0)
    # фонарь слева
    c.rect(196, 300, 12, 260, fill=hx("20242c"), outline=hx("0a0c10"), width=3)
    c.poly([(168, 292), (236, 292), (224, 264), (180, 264)], fill=hx("2a2e36"), outline=hx("0a0c10"), width=3)
    c.poly([(178, 288), (226, 288), (216, 270), (188, 270)], fill=mix(LAMP, WHITE, 0.55))
    c.glow(202, 300, 230, 200, LAMP, 0.5, 1.8)
    # ящики и бочка
    for (bx, by, bw, bh, col) in [(950, 470, 130, 100, hx("6e5a3e")), (1060, 490, 110, 84, hx("7a6547")), (980, 400, 100, 78, hx("7d6848")), (140, 480, 120, 96, hx("5c4c37"))]:
        g.crate(c, bx, by, bw, bh, base=col, dark=shade(col, 0.6), seed=bx)
    # туман
    c.soft_poly([(0, 420), (1280, 380), (1280, 560), (0, 580)], hx("9fb2c8"), 0.22, 30)
    c.soft_poly([(0, 470), (1280, 450), (1280, 600), (0, 620)], hx("b6c6d8"), 0.18, 30)
    # снег на земле
    c.vgrad(0, 540, 1280, 180, hx("7f92aa"), hx("34425a"), mid=hx("a9bacd"))
    c.poly([(0, 560), (160, 546), (340, 560), (540, 548), (760, 564), (980, 548), (1180, 564), (1280, 556), (1280, 720), (0, 720)], fill=hx("aebfd2"))
    c.ellipse(620, 600, 300, 46, fill=hx("ffca80"), alpha=0.2)
    # следы к двери
    for i, (fx, fy) in enumerate([(430, 640), (468, 626), (506, 612), (542, 600)]):
        c.ellipse(fx, fy, 13, 5.5, fill=hx("6f8199"), alpha=0.65)
    g.snowfall(c, 110, seed=31, x0=-10, y0=10, x1=1290, y1=640, size=(0.8, 3.0), alpha=0.75, wind=1.1)
    return finish_bg(c, strength=0.6, start=0.36, end=1.05, top_fade=0.22, bottom_fade=0.3)

def _room_bg(wall_col, wains_col, floor_col, floor_col2):
    c = Canvas(1280, 720, ss=2)
    c.vgrad(0, 0, 1280, 400, lighten(wall_col, 0.1), wall_col)
    c.rect(0, 400, 1280, 320, fill=wains_col)
    c.rect(0, 396, 1280, 10, fill=hx("1c1512"))
    c.rect(0, 388, 1280, 4, fill=GOLD_D, alpha=0.6)
    # доски пола
    c.vgrad(0, 480, 1280, 240, shade(floor_col, 0.9), floor_col2)
    for i in range(9):
        y = 490 + i * 28
        c.line([(0, y), (1280, y)], shade(floor_col, 0.62), 2.4, alpha=0.7)
    for x in range(40, 1280, 120):
        c.line([(x, 480 + (x // 120 % 3) * 20), (x, 720)], shade(floor_col, 0.68), 2.0, alpha=0.5)
    return c

def bg_office():
    c = _room_bg(hx("3e4a48"), hx("2c3a38"), hx("4a4034"), hx("2a231c"))
    # окно справа с инеем
    g.window_view(c, 900, 120, 260, 240, frame=WOOD_DARK, frame_w=10, sky_top=hx("0c1728"), sky_bottom=hx("2a3c56"))
    c.glow(1030, 260, 230, 220, hx("7f9fc0"), 0.25, 1.8)
    # портрет в раме слева
    g.frame_portrait(c, 150, 130, 150, 190, seed=5, bg=hx("2c2620"), tone="warm")
    # шкаф-сейф слева
    c.rect(330, 250, 150, 330, fill=hx("3c3a36"), outline=hx("141310"), width=4, radius=4)
    c.rect(344, 264, 56, 300, fill=hx("47443f"), outline=hx("141310"), width=3)
    c.rect(410, 264, 56, 300, fill=hx("47443f"), outline=hx("141310"), width=3)
    c.circle(400, 430, 8, fill=GOLD, outline=hx("3a2e18"), width=2)
    # стол на переднем плане
    c.poly([(430, 520), (860, 520), (900, 600), (390, 600)], fill=hx("6d5b42"), outline=hx("1a140e"), width=4)
    c.rect(400, 600, 490, 120, fill=hx("4e3f2d"), outline=hx("1a140e"), width=4)
    c.rect(410, 610, 470, 16, fill=hx("7a6548"), alpha=0.7)
    # бумаги на столе
    for (px, py, w, h, rot) in [(470, 540, 150, 44, 1), (650, 548, 170, 40, 2), (540, 500, 140, 38, 0)]:
        g.paper_stack(c, px, py, w, h, seed=px, sheets=6)
    # лампа настольная
    g.table_lamp(c, 780, 512, s=1.1, shade_col=hx("3d6b58"), warm=LAMP, glow_r=220, strength=0.62)
    # стул за столом
    c.rect(590, 430, 100, 90, fill=hx("3a3028"), outline=hx("14100c"), width=4, radius=8)
    # дверь слева за столом
    c.rect(140, 360, 130, 240, fill=hx("3e3024"), outline=hx("120d09"), width=4)
    c.rect(154, 374, 102, 212, fill=hx("4c3a2b"), outline=hx("170f0a"), width=3)
    c.circle(238, 484, 6, fill=GOLD)
    g.pendant_lamp(c, 640, 0, 120, s=1.15, glow_r=260, strength=0.5, shade_col=hx("3f5a4a"))
    c.glow(620, 480, 360, 130, hx("ffc97a"), 0.4, 1.8)
    return finish_bg(c, strength=0.6, start=0.36, end=1.06, top_fade=0.2, bottom_fade=0.3)

def bg_storage():
    c = Canvas(1280, 720, ss=2)
    c.vgrad(0, 0, 1280, 430, hx("3d4856"), hx("2c3642"))
    c.rect(0, 430, 1280, 290, fill=hx("3c424c"))
    # бетонный пол
    c.vgrad(0, 500, 1280, 220, hx("5a6370"), hx("2e343e"))
    for y in (530, 600, 680):
        c.line([(0, y), (1280, y)], hx("262c34"), 2.4, alpha=0.7)
    # ворота-дверь по центру
    c.rect(500, 130, 300, 400, fill=hx("2a313b"), outline=hx("10141a"), width=5)
    for i in range(6):
        c.line([(510, 160 + i * 62), (790, 160 + i * 62)], hx("3a434f"), 4, alpha=0.9)
    c.rect(520, 160, 120, 60, fill=hx("c9a33e"), outline=hx("3a2e14"), width=3)
    c.rect(760, 160, 20, 360, fill=hx("1c222b"), alpha=0.6)
    # стеллажи слева
    for sx in (60, 230):
        c.rect(sx, 120, 140, 420, fill=hx("343c46"), outline=hx("0e1218"), width=4)
        for j in range(4):
            c.rect(sx + 10, 140 + j * 98, 120, 78, fill=hx("232a33"))
            for k in range(3):
                col = [hx("8c7a5c"), hx("9a8a6c"), hx("7c6c50")][(j + k) % 3]
                g.box_front(c, sx + 16 + k * 36, 150 + j * 98, 30, 60, base=col, dark=shade(col, 0.55), tape=False, label=False)
    # стеллаж справа
    c.rect(1040, 120, 180, 420, fill=hx("343c46"), outline=hx("0e1218"), width=4)
    for j in range(3):
        c.rect(1052, 140 + j * 128, 156, 108, fill=hx("232a33"))
        for k in range(4):
            col = [hx("8f7d5f"), hx("7f6e52"), hx("9b8a6a")][(j * 2 + k) % 3]
            g.box_front(c, 1058 + k * 37, 160 + j * 128, 32, 76, base=col, dark=shade(col, 0.55), tape=(k % 2 == 0), label=False)
    # стойка приёмная
    c.rect(600, 430, 360, 150, fill=hx("4a4f58"), outline=hx("12151a"), width=4)
    c.poly([(580, 430), (980, 430), (1000, 456), (560, 456)], fill=hx("6a6f78"), outline=hx("12151a"), width=4)
    c.rect(640, 470, 60, 70, fill=hx("3c414a"), outline=hx("12151a"), width=3)
    for (px, py, w, h) in [(700, 440, 130, 34), (840, 444, 100, 30)]:
        g.paper_stack(c, px, py, w, h, seed=px, sheets=5)
    # коробки на полу
    g.crate(c, 420, 600, 150, 100, base=hx("7a6a4a"), dark=hx("493e2c"), seed=1)
    g.crate(c, 930, 590, 130, 110, base=hx("84724f"), dark=hx("493e2c"), seed=2)
    g.crate(c, 990, 540, 100, 80, base=hx("8a7854"), dark=hx("493e2c"), seed=3)
    # люминесцентные лампы
    for lx in (330, 640, 950):
        c.rect(lx - 90, 60, 180, 14, fill=hx("e8eef2"), outline=hx("2a313b"), width=3, radius=5)
        c.glow(lx, 80, 260, 220, hx("d6e6f2"), 0.34, 1.8)
    c.glow(780, 500, 300, 130, hx("ffd08a"), 0.34, 1.8)
    return finish_bg(c, strength=0.52, start=0.42, end=1.08, top_fade=0.18, bottom_fade=0.28)

def bg_home():
    c = Canvas(1280, 720, ss=2)
    c.vgrad(0, 0, 1280, 470, hx("4a4038"), hx("332b25"))
    c.rect(0, 470, 1280, 250, fill=hx("4a453c"))
    c.vgrad(0, 470, 1280, 250, hx("5a5246"), hx("2c2822"))
    # окно с ночным снегом
    g.window_view(c, 760, 100, 300, 270, frame=WOOD_DARK, frame_w=12, sky_top=hx("0b1526"), sky_bottom=hx("243550"))
    # шторы
    c.poly([(700, 92), (760, 80), (770, 390), (712, 396)], fill=hx("5c3a33"), outline=hx("1e120f"), width=4)
    c.poly([(1060, 80), (1122, 92), (1110, 396), (1052, 390)], fill=hx("5c3a33"), outline=hx("1e120f"), width=4)
    for k in range(3):
        c.line([(716 + k * 14, 100), (724 + k * 14, 386)], hx("3e2520"), 4, alpha=0.8)
        c.line([(1076 + k * 14, 100), (1084 + k * 14, 386)], hx("3e2520"), 4, alpha=0.8)
    c.glow(910, 250, 260, 240, hx("7f9fc0"), 0.22, 1.8)
    # диван слева
    c.rect(50, 390, 430, 150, fill=hx("4a5a52"), outline=hx("141712"), width=5, radius=14)
    c.rect(70, 360, 390, 110, fill=hx("56685e"), outline=hx("141712"), width=5, radius=16)
    c.rect(40, 420, 60, 160, fill=hx("3f4e46"), outline=hx("141712"), width=5, radius=12)
    c.rect(430, 420, 60, 160, fill=hx("3f4e46"), outline=hx("141712"), width=5, radius=12)
    c.rect(90, 380, 150, 80, fill=hx("6d4a3a"), outline=hx("1c120e"), width=4, radius=10)
    c.rect(260, 382, 140, 74, fill=hx("7a5a44"), outline=hx("1c120e"), width=4, radius=10)
    for k in range(3):
        c.line([(120 + k * 12, 404), (156 + k * 12, 450)], hx("8a6650"), 2.6, alpha=0.6)
    # коробки
    g.crate(c, 520, 470, 150, 120, base=hx("8a7452"), dark=hx("4a3d2a"), seed=4)
    g.crate(c, 660, 500, 120, 96, base=hx("7c6848"), dark=hx("4a3d2a"), seed=5)
    c.rect(548, 500, 92, 34, fill=hx("c9b184"), outline=hx("5a4a30"), width=3)
    c.line([(578, 504), (578, 530)], hx("5a4a30"), 4)
    c.line([(610, 504), (610, 530)], hx("5a4a30"), 4)
    # торшер
    c.rect(640, 250, 10, 300, fill=hx("2c2622"), outline=hx("0d0b0a"), width=3)
    c.poly([(596, 180), (700, 180), (678, 260), (618, 260)], fill=hx("d9b37a"), outline=hx("3a2c1c"), width=4)
    c.glow(648, 230, 280, 250, LAMP, 0.56, 1.8)
    # столик с телефоном и чашкой
    c.rect(820, 540, 300, 30, fill=hx("6a563d"), outline=hx("1a130d"), width=4, radius=6)
    c.rect(846, 570, 16, 110, fill=hx("4a3c2a"), outline=hx("1a130d"), width=3)
    c.rect(1080, 570, 16, 110, fill=hx("4a3c2a"), outline=hx("1a130d"), width=3)
    c.rect(880, 518, 46, 26, fill=hx("1b232e"), outline=hx("0a0e14"), width=3, radius=5)
    c.rect(884, 522, 38, 16, fill=hx("3d6d92"))
    c.ellipse(1010, 524, 26, 10, fill=hx("e9dfc8"), outline=hx("5c4a33"), width=3)
    c.ellipse(1010, 521, 20, 7, fill=hx("6b3a2a"))
    c.line([(1028, 518), (1046, 512)], hx("5c4a33"), 5)
    # ковёр
    c.poly([(240, 600), (1040, 590), (1120, 700), (140, 700)], fill=hx("6d3a3a"), outline=hx("241212"), width=4)
    c.poly([(300, 618), (990, 610), (1040, 686), (230, 690)], fill=hx("7d4642"), outline=GOLD_D, width=3)
    # гирлянда? просто тёплые блики
    c.glow(648, 560, 420, 140, hx("ffcb82"), 0.36, 1.8)
    g.snowfall(c, 0)
    return finish_bg(c, strength=0.62, start=0.36, end=1.06, top_fade=0.2, bottom_fade=0.32)

def bg_title():
    c = g.bg_entrance()
    # затемняем верх и левую часть под заголовок
    img = c.convert("RGBA")
    ov = Image.new("RGBA", img.size, (4, 6, 10, 0))
    d = ImageDraw.Draw(ov)
    for y in range(720):
        a = int(190 * max(0.0, 1.0 - y / 360.0) ** 1.3)
        d.line([(0, y), (1280, y)], fill=(4, 6, 10, a))
    img = Image.alpha_composite(img, ov).convert("RGB")
    return img

def generate_missing_bgs():
    for name, fn in [("yard", bg_yard), ("office", bg_office), ("storage", bg_storage), ("home", bg_home), ("title", bg_title)]:
        im = fn()
        save_rgb(im, os.path.join(VN, "bg_%s.png" % name))
        print("bg", name, im.size)
