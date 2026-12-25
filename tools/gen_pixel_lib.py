#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""UNPLAYED ACT — pixel-art pack: пикселизация v2-арта, тайлы, UI, иконки, легаси-пропсы."""
from __future__ import annotations
import math, os, re, sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
V2 = os.path.join(ROOT, "assets", "gen", "v2")
GEN = os.path.join(ROOT, "assets", "gen")
OUT = os.path.join(ROOT, "assets", "gen", "pixel")
DIRS = {k: os.path.join(OUT, k) for k in ["bg", "chars", "portraits", "tiles", "ui", "legacy", "icons", "ui"]}

def ensure_dirs():
    for d in DIRS.values():
        os.makedirs(d, exist_ok=True)

def shared_palette(images, colors=48, size=(96, 54)):
    """Общая палитра по монтажу изображений — единый стиль."""
    n = len(images)
    cols = 4
    rows = (n + cols - 1) // cols
    mont = Image.new("RGB", (cols * size[0], rows * size[1]), (12, 18, 28))
    for i, im in enumerate(images):
        rgb = im.convert("RGB").resize(size, Image.LANCZOS)
        mont.paste(rgb, ((i % cols) * size[0], (i // cols) * size[1]))
    pal = mont.quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    pal_img = pal.convert("RGB")
    # палитра как изображение-палитра для quantize(palette=...)
    p = pal.getpalette()[: colors * 3]
    pal_p = Image.new("P", (1, 1))
    pal_p.putpalette(p)
    return pal_p

def quantize_rgb(im, pal_p, dither=Image.Dither.FLOYDSTEINBERG):
    q = im.convert("RGB").quantize(palette=pal_p, dither=dither)
    return q.convert("RGB")

def quantize_rgba(im, pal_p, dither=Image.Dither.NONE, alpha_cut=96):
    rgba = im.convert("RGBA")
    a = rgba.getchannel("A")
    q = quantize_rgb(rgba, pal_p, dither)
    # мягкая альфа -> жёсткая пиксельная (2 уровня: 0/255)
    a2 = a.point(lambda v: 255 if v >= alpha_cut else 0)
    out = q.convert("RGBA")
    out.putalpha(a2)
    return out

def pixelize(im, target_w, target_h, pal_p, scale, dither=Image.Dither.FLOYDSTEINBERG, alpha=False, alpha_cut=96):
    small = im.convert("RGBA" if alpha else "RGB").resize((target_w, target_h), Image.LANCZOS)
    if alpha:
        out = quantize_rgba(small, pal_p, dither, alpha_cut)
    else:
        out = quantize_rgb(small, pal_p, dither)
    return out.resize((target_w * scale, target_h * scale), Image.NEAREST)

def save(im, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)

def pixelize_backgrounds():
    src = os.path.join(V2, "vn")
    names = sorted(f[3:-4] for f in os.listdir(src) if f.startswith("bg_") and f.endswith(".png"))
    imgs = [Image.open(os.path.join(src, "bg_%s.png" % n)) for n in names]
    pal = shared_palette(imgs, colors=56)
    n = 0
    for name, im in zip(names, imgs):
        out = pixelize(im, 320, 180, pal, 4)
        save(out, os.path.join(DIRS["bg"], "%s.png" % name))
        n += 1
    print("pixel bg:", n, "palette 56")
    return pal

def pixelize_chars():
    src = os.path.join(V2, "vn", "chars")
    files = sorted(f for f in os.listdir(src) if f.endswith(".png"))
    imgs = [Image.open(os.path.join(src, f)) for f in files]
    pal = shared_palette(imgs, colors=56, size=(88, 128))
    n = 0
    for f, im in zip(files, imgs):
        out = pixelize(im, 110, 160, pal, 4, dither=Image.Dither.NONE, alpha=True, alpha_cut=80)
        save(out, os.path.join(DIRS["chars"], f))
        n += 1
    print("pixel chars:", n)
    # портреты из v2 (96x96) -> 48x48 x2
    psrc = os.path.join(V2, "portraits")
    pf = sorted(f for f in os.listdir(psrc) if f.endswith(".png"))
    pimgs = [Image.open(os.path.join(psrc, f)) for f in pf]
    ppal = shared_palette(pimgs, colors=40, size=(64, 64))
    for f, im in zip(pf, pimgs):
        out = pixelize(im, 48, 48, ppal, 2, dither=Image.Dither.NONE, alpha=True, alpha_cut=100)
        save(out, os.path.join(DIRS["portraits"], f))
    print("pixel portraits:", len(pf))

def pixelize_tiles():
    src = os.path.join(V2, "tiles")
    files = sorted(f for f in os.listdir(src) if f.endswith(".png"))
    imgs = [Image.open(os.path.join(src, f)) for f in files]
    pal = shared_palette(imgs, colors=40, size=(64, 64))
    n = 0
    for f, im in zip(files, imgs):
        out = pixelize(im, 32, 32, pal, 2, dither=Image.Dither.FLOYDSTEINBERG)
        save(out, os.path.join(DIRS["tiles"], f))
        n += 1
    print("pixel tiles:", n)

def pixelize_legacy():
    """Старые пропсы/предметы (assets/gen/*.png) -> пиксельные версии по слотам UAArt.GENERATED."""
    art = open(os.path.join(ROOT, "scripts", "game", "art.gd"), encoding="utf-8").read()
    m = re.search(r"const GENERATED: Dictionary = \{(.*?)\n\}", art, re.S)
    mapping = {}
    if m:
        for k, v in re.findall(r'"([a-z0-9_]+)": "res://(assets/gen/[^"]+)"', m.group(1)):
            mapping[k] = os.path.join(ROOT, v)
    skip = ("char_", "portrait_", "tile_floor_", "mat_", "bg_", "ui_")
    n = 0
    for slot, path in mapping.items():
        if slot.startswith(skip) or not os.path.isfile(path):
            continue
        if slot.startswith("fx_"):
            continue
        im = Image.open(path).convert("RGBA")
        w, h = im.size
        tw = max(12, min(96, w // 3))
        th = max(12, int(round(tw * h / max(w, 1))))
        small = im.resize((tw, th), Image.LANCZOS)
        # собственная маленькая палитра на каждый спрайт (32 цвета) + жёсткая альфа
        q = small.convert("RGB").quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGBA")
        a = small.getchannel("A").point(lambda v: 255 if v >= 96 else 0)
        q.putalpha(a)
        out = q.resize((w, h), Image.NEAREST)
        save(out, os.path.join(DIRS["legacy"], "%s.png" % slot))
        n += 1
    print("pixel legacy:", n)

def pixel_ui():
    # Панель 96x96 (margin 16): тёмный пиксельный блок с золотой кромкой и «стеклянным» бликом.
    im = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    px = im.load()
    for y in range(96):
        for x in range(96):
            t = y / 95.0
            base = (int(12 - 4 * t), int(23 - 7 * t), int(36 - 10 * t), 252)
            e = min(x, y, 95 - x, 95 - y)
            if e < 2:
                c = (58, 74, 94, 255)
            elif e == 2:
                c = (20, 32, 48, 255)
            elif e < 6:
                c = (139, 106, 45, 210 - (e - 2) * 30)
            elif y < 8 and x > 6 and x < 89:
                c = (34, 52, 74, 235)
            else:
                c = base
            px[x, y] = c
    save(im, os.path.join(DIRS["ui"], "panel.png"))
    # Бумага 128x128 (margin 20): тёплый лист с пиксельной рамкой и волокнами
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    px = im.load()
    for y in range(128):
        for x in range(128):
            e = min(x, y, 127 - x, 127 - y)
            k = 1.0 - 0.14 * max(0.0, 1.0 - e / 14.0)
            fib = 0
            if (x * 3 + y * 5) % 23 == 0: fib = -5
            if (x * 7 + y * 2) % 37 == 0: fib = 4
            c = (int(233 * k) + fib, int(223 * k) + fib, int(200 * k) + fib, 255)
            if e < 2:
                c = (168, 156, 132, 255)
            elif e == 2:
                c = (208, 198, 174, 255)
            elif y == 6 and 8 < x < 120:
                c = (200, 188, 162, 255)
            px[x, y] = c
    save(im, os.path.join(DIRS["ui"], "paper.png"))
    # Клавиша 24x24
    im = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([1, 1, 22, 22], fill=(26, 40, 58, 255), outline=(86, 102, 124, 255), width=2)
    d.rectangle([3, 3, 20, 9], fill=(40, 58, 82, 255))
    d.line([(5, 20), (19, 20)], fill=(10, 16, 24, 255), width=2)
    d.point([(4, 4), (5, 4)], fill=(120, 140, 164, 255))
    save(im, os.path.join(DIRS["ui"], "key.png"))
    # Глоу-спрайт и снежинка для эффектов
    gs = 64
    im = Image.new("RGBA", (gs, gs), (0, 0, 0, 0))
    px = im.load()
    for y in range(gs):
        for x in range(gs):
            dx, dy = (x - gs / 2 + 0.5) / (gs / 2), (y - gs / 2 + 0.5) / (gs / 2)
            r = math.sqrt(dx * dx + dy * dy)
            a = max(0.0, 1.0 - r) ** 2.0
            a = min(1.0, a * 1.35)
            if a > 0.02:
                px[x, y] = (255, 214, 150, int(a * 255))
    save(im, os.path.join(DIRS["ui"], "glow.png"))
    im = Image.new("RGBA", (4, 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([1, 0, 2, 3], fill=(244, 250, 255, 255))
    d.rectangle([0, 1, 3, 2], fill=(244, 250, 255, 255))
    d.point([(1, 1)], fill=(255, 255, 255, 255))
    save(im, os.path.join(DIRS["ui"], "flake.png"))
    print("pixel ui: panel, paper, key, glow, flake")

if __name__ == "__main__":
    ensure_dirs()
    pixelize_backgrounds()
    pixelize_chars()
    pixelize_tiles()
    pixelize_legacy()
    pixel_ui()
