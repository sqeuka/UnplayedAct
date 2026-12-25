#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""UNPLAYED ACT — clean art v2: полный прогон (фоны, VN-спрайты, world, портреты, тайлы, UI, манифест, контакт-лист)."""
from __future__ import annotations
import json, os, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_art_v2 as g
from gen_art_v2 import hx, Canvas, save_rgb, save_rgba
import gen_art_rest as rest
import gen_art_sprites as spr
import gen_art_tiles as til

UI = g.DIR_UI
VN = g.DIR_VN
REVIEW = g.REVIEW
os.makedirs(UI, exist_ok=True)

def _panel():
    im = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    px = im.load()
    for y in range(96):
        for x in range(96):
            t = y / 95.0
            col = (int(14 - 5 * t), int(25 - 8 * t), int(38 - 11 * t), 250)
            edge = min(x, y, 95 - x, 95 - y)
            if edge < 2:
                col = (58, 74, 94, 255)
            elif edge == 2:
                col = (22, 34, 50, 255)
            elif edge < 7:
                col = (139, 106, 45, max(0, 70 - (edge - 2) * 18))
            px[x, y] = col
    return im

def _paper():
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    px = im.load()
    for y in range(128):
        for x in range(128):
            edge = min(x, y, 127 - x, 127 - y)
            k = 1.0 - 0.16 * max(0.0, 1.0 - edge / 14.0)
            fib = 0.0
            if (x * 3 + y * 5) % 23 == 0:
                fib = -4.0
            if (x * 7 + y * 2) % 37 == 0:
                fib = 3.0
            col = (int(233 * k) + int(fib), int(223 * k) + int(fib), int(200 * k) + int(fib), 255)
            if edge < 2:
                col = (170, 158, 134, 255)
            px[x, y] = col
    return im

def _key():
    c = Canvas(24, 24, ss=4)
    c.rect(1.5, 1.5, 21, 21, fill=hx("1c2a3c"), outline=hx("59677c"), width=2.0, radius=5)
    c.rect(3.5, 3.0, 17, 8, fill=hx("2c3e56"), radius=3, alpha=0.9)
    c.line([(5, 20), (19, 20)], hx("0c121b"), 2.0, alpha=0.8)
    return c.finish()

def generate_ui():
    _panel().save(os.path.join(UI, "panel.png"), "PNG")
    _paper().save(os.path.join(UI, "paper.png"), "PNG")
    _key().save(os.path.join(UI, "key.png"), "PNG")
    print("ui: panel, paper, key")

def write_manifest():
    m = {"bg": {}, "vn_chars": {}, "world_chars": {}, "portraits": {}, "tiles": {}, "ui": {}}
    for name in ["entrance", "lobby", "corridor", "archive", "foyer", "hall", "stage", "kitchen", "yard", "office", "storage", "home", "title"]:
        m["bg"][name] = "res://assets/gen/v2/vn/bg_%s.png" % name
    for cid in spr.CH:
        m["vn_chars"][cid] = {emo: "res://assets/gen/v2/vn/chars/%s_%s.png" % (cid, emo) for emo in spr.EMOS}
    for cid in spr.WORLD_IDS:
        m["world_chars"][cid] = "res://assets/gen/v2/chars/%s.png" % cid
    for cid in spr.CH:
        m["portraits"][cid] = "res://assets/gen/v2/portraits/%s.png" % cid
    for name in til.FLOORS:
        m["tiles"]["tile_" + name] = "res://assets/gen/v2/tiles/%s.png" % name
    for name in til.MATS:
        m["tiles"][name] = "res://assets/gen/v2/tiles/%s.png" % name
    m["ui"] = {"panel": "res://assets/gen/v2/ui/panel.png", "paper": "res://assets/gen/v2/ui/paper.png", "key": "res://assets/gen/v2/ui/key.png"}
    with open(os.path.join(g.OUT, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(m, f, ensure_ascii=False, indent=1)
    print("manifest ok")

def contact_sheet():
    W = 1400
    bg_names = list(g_bg_names)
    rows_bg = (len(bg_names) + 3) // 4
    y0 = rows_bg * 196 + 10
    chars = list(spr.CH.keys())
    y1 = y0 + len(chars) * 150 + 10
    tiles = list(til.FLOORS.keys()) + list(til.MATS.keys())
    rows_t = (len(tiles) + 19) // 20
    y2 = y1 + rows_t * 70 + 10
    H = y2 + 110
    sheet = Image.new("RGB", (W, H), (10, 16, 24))
    d = ImageDraw.Draw(sheet)
    f = g.get_font("sans", 12)
    for i, n in enumerate(bg_names):
        p = os.path.join(VN, "bg_%s.png" % n)
        if os.path.exists(p):
            im = Image.open(p).convert("RGB").resize((340, 191), Image.Resampling.LANCZOS)
            sheet.paste(im, (6 + (i % 4) * 348, 6 + (i // 4) * 196))
            d.text((12 + (i % 4) * 348, 8 + (i // 4) * 196), n, font=f, fill=(240, 230, 210))
    for i, cid in enumerate(chars):
        p = os.path.join(g.DIR_VN_CHARS, "%s_neutral.png" % cid)
        im = Image.open(p).convert("RGBA").resize((100, 145), Image.Resampling.LANCZOS)
        sheet.paste(im, (6 + i * 106, y0 + 20), im)
        d.text((6 + i * 106, y0), cid, font=f, fill=(240, 230, 210))
        for j, emo in enumerate(("serious", "soft")):
            p2 = os.path.join(g.DIR_VN_CHARS, "%s_%s.png" % (cid, emo))
            im2 = Image.open(p2).convert("RGBA").resize((100, 145), Image.Resampling.LANCZOS)
            sheet.paste(im2, (6 + i * 106, y0 + 20 + (j + 1) * 150), im2)
    for i, n in enumerate(tiles):
        p = os.path.join(til.TILES, n + ".png")
        im = Image.open(p).convert("RGB").resize((62, 62), Image.Resampling.NEAREST)
        sheet.paste(im, (6 + (i % 20) * 69, y1 + (i // 20) * 68))
    for i, n in enumerate(("panel", "paper", "key")):
        p = os.path.join(UI, n + ".png")
        im = Image.open(p).convert("RGBA")
        im = im.resize((96, 96) if n != "key" else (48, 48), Image.Resampling.LANCZOS)
        sheet.paste(im, (10 + i * 120, H - 100), im)
    os.makedirs(REVIEW, exist_ok=True)
    sheet.save(os.path.join(REVIEW, "art_v2_contact.png"), "PNG")
    print("contact:", sheet.size)

g_bg_names = ["entrance", "lobby", "corridor", "archive", "foyer", "hall", "stage", "kitchen", "yard", "office", "storage", "home", "title"]

def check():
    errs = 0
    def need(path, size, mode=None):
        nonlocal errs
        if not os.path.exists(path):
            print("MISSING", path)
            errs += 1
            return
        im = Image.open(path)
        if im.size != size:
            print("SIZE", path, im.size, "!=", size)
            errs += 1
        if mode and im.mode != mode:
            print("MODE", path, im.mode, "!=", mode)
            errs += 1
    for n in g_bg_names:
        need(os.path.join(VN, "bg_%s.png" % n), (1280, 720))
    for cid in spr.CH:
        for emo in spr.EMOS:
            p = os.path.join(g.DIR_VN_CHARS, "%s_%s.png" % (cid, emo))
            need(p, (440, 640), "RGBA")
            if os.path.exists(p):
                im = Image.open(p).convert("RGBA")
                a = im.getchannel("A")
                data = list(a.getdata())
                cov = sum(1 for v in data if v > 32) / (440.0 * 640.0)
                if not (0.22 <= cov <= 0.82):
                    print("COVERAGE", cid, emo, round(cov, 2))
                    errs += 1
    for cid in spr.WORLD_IDS:
        need(os.path.join(g.DIR_WORLD, "%s.png" % cid), (40, 88), "RGBA")
    for cid in spr.CH:
        need(os.path.join(g.DIR_PORTRAITS, "%s.png" % cid), (96, 96), "RGBA")
    for n in list(til.FLOORS) + list(til.MATS):
        need(os.path.join(til.TILES, n + ".png"), (128, 128))
    for n, sz in (("panel", (96, 96)), ("paper", (128, 128)), ("key", (24, 24))):
        need(os.path.join(UI, n + ".png"), sz, "RGBA")
    # бесшовность: средняя разница левого/правого и верхнего/нижнего краёв
    bad = 0
    for n in list(til.FLOORS) + list(til.MATS):
        p = os.path.join(til.TILES, n + ".png")
        if not os.path.exists(p):
            continue
        im = Image.open(p).convert("RGB")
        px = im.load()
        dl = sum(abs(px[0, y][c] - px[127, y][c]) for y in range(128) for c in range(3)) / (128.0 * 3)
        dt = sum(abs(px[x, 0][c] - px[x, 127][c]) for x in range(128) for c in range(3)) / (128.0 * 3)
        if dl > 60 and dt > 60:
            print("SEAM?", n, round(dl, 1), round(dt, 1))
    if bad:
        errs += bad
    print("CHECK DONE errors=%d" % errs)
    return errs

def main():
    rest.generate_artist_bgs()
    rest.generate_missing_bgs()
    spr.generate_vn_chars()
    spr.generate_world()
    spr.generate_portraits()
    til.generate_tiles()
    generate_ui()
    write_manifest()
    contact_sheet()
    check()

if __name__ == "__main__":
    main()
