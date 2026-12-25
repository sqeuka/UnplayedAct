#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""UNPLAYED ACT — clean art v2: тайлы полов и материалов (128x128, бесшовные)."""
from __future__ import annotations
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_art_v2 as g
from gen_art_v2 import save_rgb
TILES = g.DIR_TILES
os.makedirs(TILES, exist_ok=True)

def cc(r, g_, b):
    return (max(0, min(255, int(round(r)))), max(0, min(255, int(round(g_)))), max(0, min(255, int(round(b)))))

def make(fn):
    im = Image.new("RGB", (128, 128))
    px = im.load()
    for y in range(128):
        for x in range(128):
            px[x, y] = cc(*fn(x, y))
    return im

from PIL import Image, ImageDraw, ImageFont
def _board(x, y, bh, cols, seam_col, grain=3.5, offset_row=0.0):
    row = y // bh
    period = 128 // bh if 128 % bh == 0 else 1
    off = ((row % period) * period) % 128
    xr = (x + off) % 128
    if y % bh < 2 or xr < 2:
        return seam_col
    base = cols[row % len(cols)]
    gr = math.sin((x + row * 17) * 0.13) * grain + math.sin(x * 0.31 + row) * grain * 0.4
    hi = 7 if y % bh == 2 else 0
    return (base[0] + gr + hi, base[1] + gr + hi, base[2] + gr * 0.8 + hi)

def f_archive(x, y):
    return _board(x, y, 32, [(62, 74, 92), (67, 79, 98)], (32, 40, 52), 3.2, 37)

def f_corridor(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (32, 38, 48)
    sx, sy = x // 64, y // 64
    base = [(59, 69, 84), (65, 75, 91)][(sx + sy) % 2]
    m = math.sin(x * 0.1) * 2.4 + math.cos(y * 0.12) * 2.4
    hi = 8 if (x % 64 == 2 or y % 64 == 2) else 0
    return (base[0] + m + hi, base[1] + m + hi, base[2] + m + hi)

def _checker(x, y, cell, a, b, grout, bevel=8):
    if x % cell < 2 or y % cell < 2:
        return grout
    base = a if ((x // cell + y // cell) % 2 == 0) else b
    hi = bevel if (y % cell == 2 or x % cell == 2) else 0
    m = math.sin(x * 0.13) * 2.0 + math.cos(y * 0.11) * 2.0
    return (base[0] + m + hi, base[1] + m + hi, base[2] + m + hi)

def f_kitchen(x, y):
    return _checker(x, y, 32, (212, 200, 172), (152, 120, 86), (98, 82, 62), 7)

def f_vestibule(x, y):
    return _checker(x, y, 32, (196, 186, 166), (48, 68, 78), (30, 42, 48), 7)

def f_lobby(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (40, 44, 46)
    base = (48, 68, 76) if ((x // 64 + y // 64) % 2 == 0) else (198, 188, 168)
    hi = 10 if (y % 64 == 2 or x % 64 == 2) else 0
    cx, cy = x % 64, y % 64
    if 26 <= cx <= 38 and 26 <= cy <= 38:
        base = (176, 146, 84) if (cx + cy) % 6 < 3 else (150, 120, 62)
    m = math.sin(x * 0.1) * 2 + math.cos(y * 0.1) * 2
    return (base[0] + m + hi, base[1] + m + hi, base[2] + m + hi)

def f_entrance(x, y):
    return f_lobby(x, y)

def f_foyer(x, y):
    cx, cy = x % 64, y % 64
    base = (92, 38, 46)
    if cx < 3 or cy < 3:
        base = (62, 25, 31)
    dx, dy = abs(cx - 32), abs(cy - 32)
    if dx + dy < 20:
        base = (118, 50, 56)
    if dx + dy < 10:
        base = (150, 66, 66)
    if dx + dy < 4:
        base = (176, 144, 84)
    m = math.sin(x * 0.15) * 3 + math.cos(y * 0.13) * 3
    return (base[0] + m, base[1] + m, base[2] + m)

def f_hall(x, y):
    return _board(x, y, 16, [(44, 53, 66), (49, 59, 73), (46, 56, 69)], (26, 32, 42), 2.6, 29)

def f_stage(x, y):
    v = _board(x, y, 64, [(76, 84, 99), (82, 90, 106)], (44, 50, 62), 3.4, 64)
    cx, cy = x % 128, y % 128
    if 26 <= cx <= 42 and 58 <= cy <= 74 and 6 < abs(cx - 34) + abs(cy - 66) < 10:
        return (168, 162, 148)
    if 90 <= cx <= 106 and 94 <= cy <= 110 and (abs(cx - 98) < 2 or abs(cy - 102) < 2):
        return (160, 154, 140)
    return v

def f_props(x, y):
    v = _board(x, y, 32, [(56, 62, 72), (60, 66, 77)], (28, 32, 40), 2.8, 41)
    cx, cy = x % 128, y % 128
    if 24 <= cx <= 40 and 76 <= cy <= 92 and (abs((cx - 32) - (cy - 84)) < 2 or abs((cx - 32) + (cy - 84)) < 2):
        return (176, 172, 160)
    if 92 <= cx <= 106 and 30 <= cy <= 44 and 5 < abs(cx - 99) + abs(cy - 37) < 8:
        return (168, 164, 152)
    return v

def f_workshop(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (72, 76, 80)
    m = math.sin(x * 0.07) * 6 + math.cos(y * 0.09) * 6 + math.sin((x + y) * 0.11) * 3
    base = (104, 108, 112)
    if 16 < x % 128 < 52 and 76 < y % 128 < 108:
        base = (94, 98, 102)
    return (base[0] + m, base[1] + m, base[2] + m)

def f_dressing(x, y):
    if x % 32 < 2:
        return (58, 52, 42)
    col = x // 32
    base = [(106, 98, 82), (112, 103, 86)][col % 2]
    m = math.sin(y * 0.12 + col * 2.1) * 3.2
    hi = 7 if x % 32 == 2 else 0
    return (base[0] + m + hi, base[1] + m + hi, base[2] + m * 0.8 + hi)

def f_tech(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (40, 46, 56)
    base = (72, 80, 92)
    for (rx, ry) in ((10, 10), (54, 10), (10, 54), (54, 54)):
        for (ox, oy) in ((0, 0), (64, 0), (0, 64), (64, 64)):
            dd = (x - rx - ox) ** 2 + (y - ry - oy) ** 2
            if dd <= 16:
                return (152, 160, 172)
            if dd <= 36:
                return (44, 50, 60)
    m = math.sin(y * 0.4) * 2.4
    return (base[0] + m, base[1] + m, base[2] + m)

def f_backstage(x, y):
    return _board(x, y, 32, [(50, 58, 71), (54, 62, 76)], (26, 32, 42), 2.8, 43)

def f_worker(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (66, 58, 46)
    m = math.sin(x * 0.05) * 4 + math.cos(y * 0.06) * 4 + math.sin((x - y) * 0.04) * 2
    return (94 + m, 84 + m, 67 + m)

def f_home(x, y):
    return _board(x, y, 32, [(112, 86, 58), (120, 93, 64), (116, 89, 61), (110, 85, 57)], (70, 52, 32), 3.2, 32)

def f_canteen(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (58, 62, 54)
    m = math.sin(x * 0.06) * 4 + math.cos(y * 0.07) * 4
    return (88 + m, 94 + m, 81 + m)

def f_studio(x, y):
    return _board(x, y, 32, [(74, 72, 64), (79, 77, 69)], (42, 40, 34), 3.0, 31)

def f_storage(x, y):
    if x % 128 < 2 or y % 128 < 2 or x % 64 < 2 or y % 64 < 2:
        return (64, 68, 74)
    m = math.sin(x * 0.06) * 5 + math.cos(y * 0.08) * 5
    return (98 + m, 102 + m, 107 + m)

FLOORS = {
 "floor_archive": f_archive, "floor_corridor": f_corridor, "floor_kitchen": f_kitchen, "floor_vestibule": f_vestibule,
 "floor_lobby": f_lobby, "floor_entrance": f_entrance, "floor_foyer": f_foyer, "floor_hall": f_hall,
 "floor_stage": f_stage, "floor_props": f_props, "floor_workshop": f_workshop, "floor_dressing": f_dressing,
 "floor_tech": f_tech, "floor_backstage": f_backstage, "floor_worker": f_worker, "floor_home": f_home,
 "floor_canteen": f_canteen, "floor_studio": f_studio, "floor_storage": f_storage,
}
# ---------------- materials ----------------
def m_plaster_top(x, y):
    m = math.sin(x * 0.05 + y * 0.04) * 2.2 + math.sin(y * 0.11) * 1.6
    return (184 - (y / 128.0) * 10 + m, 176 - (y / 128.0) * 10 + m, 158 - (y / 128.0) * 9 + m)

def m_plaster_side(x, y):
    if 54 <= y < 60:
        return (150, 116, 62)
    if y < 54:
        m = math.sin(x * 0.06) * 2.5
        return (168 - y * 0.18 + m, 160 - y * 0.18 + m, 142 - y * 0.16 + m)
    if y >= 116:
        return (28, 44, 48)
    if x % 32 < 3:
        return (26, 44, 50)
    base = (46, 72, 78)
    hi = 10 if (y == 60 or x % 32 == 3) else 0
    m = math.sin(x * 0.09 + y * 0.07) * 2.4
    return (base[0] + m + hi, base[1] + m + hi, base[2] + m + hi)

def m_wood_top(x, y):
    return _board(x, y, 32, [(136, 112, 78), (128, 104, 72)], (74, 56, 36), 3.4, 37)

def m_wood_side(x, y):
    if x % 32 < 2:
        return (56, 42, 26)
    col = x // 32
    base = [(104, 84, 56), (96, 78, 52)][col % 2]
    m = math.sin(y * 0.1 + col * 2.0) * 3
    hi = 6 if x % 32 == 2 else 0
    return (base[0] + m + hi, base[1] + m + hi, base[2] + m + hi)

def m_desk_top(x, y):
    if x < 5 or x > 122 or y < 5 or y > 122:
        return (80, 58, 34)
    if x < 8 or x > 119 or y < 8 or y > 119:
        return (160, 126, 68)
    base = (140, 108, 68)
    sheen = math.sin((x + y) * 0.05) * 6
    if y == 64:
        return (92, 68, 40)
    return (base[0] + sheen, base[1] + sheen, base[2] + sheen * 0.8)

def m_desk_side(x, y):
    if y >= 116:
        return (58, 42, 26)
    base = (96, 72, 46)
    if 12 <= x <= 116 and 14 <= y <= 106:
        if x < 17 or x > 111 or y < 19 or y > 101:
            return (58, 42, 26)
        base = (84, 62, 38)
        m = math.sin(x * 0.1 + y * 0.06) * 2.5
        base = (base[0] + m, base[1] + m, base[2] + m)
    if 54 <= x <= 74 and 52 <= y <= 68:
        if 56 <= x <= 72 and 54 <= y <= 66:
            return (196, 160, 84) if y < 60 else (160, 126, 62)
        return (50, 36, 22)
    return base

def m_shelf_top(x, y):
    return _board(x, y, 64, [(122, 100, 66), (116, 95, 62)], (66, 52, 34), 3.0, 37)

def _spine_colors():
    return [(214, 202, 176), (86, 120, 126), (108, 56, 60), (110, 104, 66), (168, 128, 70), (84, 96, 112), (150, 92, 56), (200, 190, 166)]

def m_shelf_side(x, y):
    for (sy, sh) in ((0, 8), (40, 8), (80, 8), (120, 8)):
        if sy <= y < sy + sh:
            hi = 14 if y == sy else 0
            m = math.sin(x * 0.16) * 3
            return (112 + m + hi, 90 + m + hi, 60 + m + hi)
    band = (y - 8) // 40
    by = (y - 8) % 40
    cols = _spine_colors()
    cur = 0
    idx = band * 7
    while cur < 128:
        w = 8 + ((idx * 5 + band * 3) % 7) + 4
        top = 4 + ((idx * 3 + band) % 12)
        if cur <= x < cur + w:
            if by < top:
                return (34, 28, 22)
            col = cols[(idx * 3 + band) % len(cols)]
            if x == cur or x == cur + w - 1:
                return (36, 30, 24)
            if by == 26 and 20 <= x - cur <= 42:
                return (232, 224, 204)
            sh = 10 if x == cur + 1 else 0
            return (col[0] + sh, col[1] + sh, col[2] + sh)
        cur += w
        idx += 1
    return (36, 28, 22)

def m_metal_top(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (64, 72, 84)
    base = (120, 128, 140)
    for (rx, ry) in ((10, 10), (54, 10), (10, 54), (54, 54)):
        for (ox, oy) in ((0, 0), (64, 0), (0, 64), (64, 64)):
            dd = (x - rx - ox) ** 2 + (y - ry - oy) ** 2
            if dd <= 14:
                return (178, 186, 198)
            if dd <= 30:
                return (74, 82, 94)
    m = math.sin(y * 0.36) * 3 + math.sin(x * 0.1) * 1.5
    return (base[0] + m, base[1] + m, base[2] + m)

def m_metal_side(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (42, 48, 58)
    if y % 64 == 2:
        return (104, 112, 126)
    base = (78, 86, 100)
    for (rx, ry) in ((10, 10), (54, 10), (10, 54), (54, 54)):
        for (ox, oy) in ((0, 0), (64, 0), (0, 64), (64, 64)):
            dd = (x - rx - ox) ** 2 + (y - ry - oy) ** 2
            if dd <= 12:
                return (148, 156, 168)
            if dd <= 28:
                return (48, 54, 64)
    m = math.sin(y * 0.34) * 2.4
    return (base[0] + m, base[1] + m, base[2] + m)

def m_card_top(x, y):
    base = (160, 140, 102)
    m = math.sin(x * 0.08) * 2 + math.cos(y * 0.09) * 2
    if 48 <= y < 64:
        if y in (48, 63):
            return (126, 108, 76)
        return (198, 180, 140)
    if 74 <= x < 112 and 18 <= y < 46:
        if x in (74, 111) or y in (18, 45):
            return (112, 94, 64)
        if y in (24, 30, 36) and 80 <= x < 106:
            return (120, 104, 78)
        return (228, 218, 196)
    return (base[0] + m, base[1] + m, base[2] + m)

def m_card_side(x, y):
    base = (124, 108, 78)
    m = math.sin(x * 0.07 + y * 0.05) * 2.4
    if 52 <= x < 68:
        return (162, 146, 112) if x not in (52, 67) else (96, 82, 58)
    if 78 <= x < 112 and 20 <= y < 46:
        if x in (78, 111) or y in (20, 45):
            return (86, 72, 50)
        return (216, 206, 184)
    if y == 38:
        return (92, 78, 54)
    return (base[0] + m, base[1] + m, base[2] + m)

def m_fabric_top(x, y):
    m = math.sin((x + y) * 0.07) * 8 + math.sin(x * 0.05) * 3
    return (88 + m, 40 + m * 0.5, 50 + m * 0.5)

def m_fabric_side(x, y):
    if y < 12:
        return (168, 132, 70) if y < 4 else (128, 98, 50)
    f = 0.78 + 0.30 * math.sin(x * 0.24 + 0.4)
    if y >= 118:
        f *= 0.7
    return (92 * f, 42 * f, 52 * f)

def m_paper_top(x, y):
    base = (230, 220, 198)
    if (x + y * 2) // 26 % 2 == 0:
        base = (222, 212, 190)
    if y % 32 < 1:
        base = (196, 186, 162)
    m = math.sin(x * 0.09 + y * 0.07) * 2.4
    return (base[0] + m, base[1] + m, base[2] + m)

def m_paper_side(x, y):
    if y % 8 < 1:
        return (128, 114, 88)
    base = (214, 204, 182) if (y // 8) % 2 == 0 else (198, 188, 166)
    off = int(math.sin(x * 0.2) * 1.2)
    if y % 8 == 1 + off:
        base = (234, 226, 206)
    m = math.sin(x * 0.1) * 2
    return (base[0] + m, base[1] + m, base[2] + m)

def m_curtain_side(x, y):
    f = 0.72 + 0.36 * math.sin(x * 0.22 + 0.7)
    if y < 10:
        return (176, 138, 72)
    if y >= 118:
        f *= 0.62
    m = math.sin(y * 0.1) * 3
    return (94 * f + m, 40 * f + m, 50 * f + m)

def m_stone_top(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (58, 62, 68)
    base = (100, 106, 114)
    f = ((x * 7 + y * 13) % 29)
    m = 6 if f < 3 else (-5 if f > 26 else 0)
    return (base[0] + m, base[1] + m, base[2] + m)

def m_stone_side(x, y):
    if x % 64 < 2 or y % 64 < 2:
        return (42, 46, 52)
    base = (78, 84, 92) if ((x // 64 + y // 64) % 2 == 0) else (84, 90, 98)
    hi = 8 if (x % 64 == 2 or y % 64 == 2) else 0
    return (base[0] + hi, base[1] + hi, base[2] + hi)

MATS = {
 "mat_plaster_top": m_plaster_top, "mat_plaster_side": m_plaster_side, "mat_wood_top": m_wood_top, "mat_wood_side": m_wood_side,
 "mat_desk_top": m_desk_top, "mat_desk_side": m_desk_side, "mat_shelf_top": m_shelf_top, "mat_shelf_side": m_shelf_side,
 "mat_metal_top": m_metal_top, "mat_metal_side": m_metal_side, "mat_card_top": m_card_top, "mat_card_side": m_card_side,
 "mat_fabric_top": m_fabric_top, "mat_fabric_side": m_fabric_side, "mat_paper_top": m_paper_top, "mat_paper_side": m_paper_side,
 "mat_curtain_side": m_curtain_side, "mat_stone_top": m_stone_top, "mat_stone_side": m_stone_side,
}

def generate_tiles():
    n = 0
    for name, fn in list(FLOORS.items()) + list(MATS.items()):
        save_rgb(make(fn), os.path.join(TILES, name + ".png"))
        n += 1
    print("tiles:", n)

if __name__ == "__main__":
    generate_tiles()
