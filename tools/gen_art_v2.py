#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""UNPLAYED ACT - clean procedural art v2 (VN backgrounds, portraits, sprites, tiles, UI).

Everything is drawn from code with Python + PIL.  No external images, no photo
textures, no random pixel grain.  Deterministic: fixed seeds only.

Outputs (all NEW, old assets/gen/*.png are intentionally left untouched):
    assets/gen/v2/vn/bg_<name>.png          1280x720 RGB   (13 backgrounds)
    assets/gen/v2/vn/chars/<id>_<emo>.png   440x640 RGBA   (13 x 3)
    assets/gen/v2/chars/<id>.png             40x88 RGBA    (15 world sprites)
    assets/gen/v2/portraits/<id>.png         96x96 RGBA    (15)
    assets/gen/v2/tiles/<name>.png          128x128 RGB   (37 seamless tiles)
    assets/gen/v2/ui/panel.png paper.png key.png
    assets/gen/v2/manifest.json
    _review/art_v2_contact.png

Usage:
    python tools/gen_art_v2.py                 # generate everything
    python tools/gen_art_v2.py --only bgs      # bgs|vn|world|portraits|tiles|ui|manifest
    python tools/gen_art_v2.py --only bg:entrance
"""
from __future__ import annotations

import json
import math
import os
import random
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "assets", "gen", "v2")
DIR_VN = os.path.join(OUT, "vn")
DIR_VN_CHARS = os.path.join(DIR_VN, "chars")
DIR_WORLD = os.path.join(OUT, "chars")
DIR_PORTRAITS = os.path.join(OUT, "portraits")
DIR_TILES = os.path.join(OUT, "tiles")
DIR_UI = os.path.join(OUT, "ui")
REVIEW = os.path.join(ROOT, "_review")

SEED = 20261225


# ----------------------------------------------------------------------------
# Palette (cold northern theatre + warm lamps + gold paper)
# ----------------------------------------------------------------------------
def hx(s):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


VOID = hx("04060a")
NIGHT = hx("0c1420")
COLD_AIR = hx("62799c")
AMBIENT = hx("8ea6c8")
FLOOR = hx("3a4351")
WALL_SIDE = hx("525b6a")
WALL_TOP = hx("939cae")
WOOD_DESK = hx("93856a")
WOOD_DARK = hx("524a37")
METAL = hx("8f99ab")
METAL_D = hx("535b68")
BOX = hx("a08e6d")
BOX_D = hx("5b503c")
PAPER = hx("e9dfc8")
PAPER_D = hx("c7bba0")
INK = hx("2a2118")
GOLD = hx("d9a441")
GOLD_D = hx("8b6a2d")
CREAM = hx("e8dcc4")
ICE = hx("8fb3c9")
FROST = hx("cfe3ef")
LAMP = hx("ffcf8a")
RED = hx("c14a4a")
BURGUNDY = hx("7b2b30")
VELVET = hx("6d2a33")
TEAL = hx("2c4a55")
GREEN = hx("3d5a4a")

WHITE = (255, 255, 255)
SNOW = (238, 242, 248)
DEEP = (7, 10, 16)
OCHRE = hx("b98a4a")
OLIVE = hx("6f6b3f")
NAVY = hx("24364f")
BRASS = hx("b08a4c")
CONCRETE = hx("8b9096")
TEAL_D = hx("1e343d")
TEAL_L = hx("3d6470")
PLUM = hx("4c2b3c")
SLATE = hx("2f3947")


# ----------------------------------------------------------------------------
# Small colour / math helpers
# ----------------------------------------------------------------------------
def clamp(v, a=0.0, b=1.0):
    return a if v < a else (b if v > b else v)


def mix(a, b, t):
    t = clamp(t)
    return (int(round(a[0] + (b[0] - a[0]) * t)),
            int(round(a[1] + (b[1] - a[1]) * t)),
            int(round(a[2] + (b[2] - a[2]) * t)))


def shade(c, f):
    """Multiply colour (f<1 darker, f>1 lighter)."""
    return (int(clamp(c[0] * f, 0, 255)), int(clamp(c[1] * f, 0, 255)), int(clamp(c[2] * f, 0, 255)))


def lighten(c, amount):
    return mix(c, WHITE, amount)


def rgba(c, a=1.0):
    return (int(clamp(c[0], 0, 255)), int(clamp(c[1], 0, 255)), int(clamp(c[2], 0, 255)),
            int(round(clamp(a) * 255)))


def smoothstep(a, b, x):
    if a == b:
        return 0.0 if x < a else 1.0
    t = clamp((x - a) / (b - a))
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def lerp2(p, q, t):
    return (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t)


def catmull(points, closed=False, steps=10):
    """Smooth Catmull-Rom curve through points -> list of (x, y)."""
    pts = [(float(x), float(y)) for x, y in points]
    n = len(pts)
    if n < 2:
        return pts
    out = []
    if closed:
        for i in range(n):
            p0, p1, p2, p3 = pts[(i - 1) % n], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
            for s in range(steps):
                t = s / steps
                t2, t3 = t * t, t * t * t
                x = 0.5 * (2 * p1[0] + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
                y = 0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
                out.append((x, y))
    else:
        ext = [pts[0]] + pts + [pts[-1]]
        for i in range(len(ext) - 3):
            p0, p1, p2, p3 = ext[i], ext[i + 1], ext[i + 2], ext[i + 3]
            for s in range(steps):
                t = s / steps
                t2, t3 = t * t, t * t * t
                x = 0.5 * (2 * p1[0] + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
                y = 0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
                out.append((x, y))
        out.append(pts[-1])
    return out


def rounded_pts(x, y, w, h, r):
    r = min(r, w / 2, h / 2)
    return [(x + r, y), (x + w - r, y), (x + w, y + r), (x + w, y + h - r),
            (x + w - r, y + h), (x + r, y + h), (x, y + h - r), (x, y + r)]


# ----------------------------------------------------------------------------
# Fonts
# ----------------------------------------------------------------------------
_FONT_CACHE = {}
_FONT_PATHS = {
    "serif": ["C:/Windows/Fonts/georgiab.ttf", "C:/Windows/Fonts/timesbd.ttf"],
    "serif_reg": ["C:/Windows/Fonts/georgia.ttf", "C:/Windows/Fonts/times.ttf"],
    "sans": ["C:/Windows/Fonts/arialbd.ttf", "C:/Windows/Fonts/segoeuib.ttf"],
    "sans_reg": ["C:/Windows/Fonts/arial.ttf", "C:/Windows/Fonts/segoeui.ttf"],
    "condensed": ["C:/Windows/Fonts/bahnschrift.ttf", "C:/Windows/Fonts/arialbd.ttf"],
    "book": ["C:/Windows/Fonts/bookosb.ttf", "C:/Windows/Fonts/georgiab.ttf"],
}


def get_font(name, px):
    key = (name, int(round(px)))
    if key in _FONT_CACHE:
        return _FONT_CACHE[key]
    font = None
    for p in _FONT_PATHS.get(name, []):
        if os.path.exists(p):
            try:
                font = ImageFont.truetype(p, int(round(px)))
                break
            except Exception:
                pass
    if font is None:
        try:
            font = ImageFont.truetype("DejaVuSans-Bold.ttf", int(round(px)))
        except Exception:
            font = ImageFont.load_default()
    _FONT_CACHE[key] = font
    return font


# ----------------------------------------------------------------------------
# Canvas: design-space drawing at supersampled resolution (no grain, clean AA)
# ----------------------------------------------------------------------------
class Canvas:
    def __init__(self, w, h, ss=2, fill=None):
        self.w, self.h, self.ss = int(w), int(h), int(ss)
        self.pw, self.ph = self.w * self.ss, self.h * self.ss
        self.img = Image.new("RGBA", (self.pw, self.ph), fill if fill is not None else (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self._refresh()

    @property
    def d(self):
        if self._d is None:
            self._d = ImageDraw.Draw(self.img)
        return self._d

    @d.setter
    def d(self, value):
        self._d = value

    def _refresh(self):
        self._d = None

    def _s(self, x, y):
        return (int(round(x * self.ss)), int(round(y * self.ss)))

    def _w(self, w):
        return max(1, int(round(w * self.ss)))

    def comp(self, layer, x, y, alpha=1.0):
        """Alpha-composite a pixel-space layer at pixel-space position."""
        x, y = int(round(x)), int(round(y))
        if alpha < 1.0:
            a = layer.getchannel("A").point(lambda v: int(v * alpha))
            layer = layer.copy()
            layer.putalpha(a)
        x0, y0 = max(0, x), max(0, y)
        x1, y1 = min(self.pw, x + layer.width), min(self.ph, y + layer.height)
        if x1 <= x0 or y1 <= y0:
            return
        crop = layer.crop((x0 - x, y0 - y, x1 - x, y1 - y))
        region = self.img.crop((x0, y0, x1, y1))
        self.img.paste(Image.alpha_composite(region, crop), (x0, y0))
        self._d = None

    def _local(self, x0, y0, x1, y1, fn):
        """Draw a translucent shape on a tight bounding-box layer and blend it."""
        x0 = max(0, int(math.floor(x0))); y0 = max(0, int(math.floor(y0)))
        x1 = min(self.pw, int(math.ceil(x1))); y1 = min(self.ph, int(math.ceil(y1)))
        if x1 <= x0 or y1 <= y0:
            return
        layer = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
        fn(ImageDraw.Draw(layer), x0, y0)
        self.img.paste(Image.alpha_composite(self.img.crop((x0, y0, x1, y1)), layer), (x0, y0))
        self._d = None

    # ---- solid shapes -------------------------------------------------
    def rect(self, x, y, w, h, fill=None, radius=0, outline=None, width=0, alpha=1.0):
        bx0, by0 = int(round(x * self.ss)), int(round(y * self.ss))
        bx1, by1 = int(round((x + w) * self.ss)), int(round((y + h) * self.ss))
        if bx1 <= bx0 or by1 <= by0:
            return
        f = rgba(fill, alpha) if fill is not None else None
        o = rgba(outline, alpha) if outline is not None else None
        wd = self._w(width) if outline is not None else 0
        rad = int(round(radius * self.ss))

        def draw(d, ox, oy):
            box = [bx0 - ox, by0 - oy, bx1 - ox, by1 - oy]
            if rad > 0:
                d.rounded_rectangle(box, radius=rad, fill=f, outline=o, width=wd)
            else:
                d.rectangle(box, fill=f, outline=o, width=wd)
        if alpha >= 0.999:
            draw(self.d, 0, 0)
        else:
            self._local(bx0 - 2, by0 - 2, bx1 + 2, by1 + 2, draw)

    def poly(self, pts, fill=None, outline=None, width=0, alpha=1.0):
        pp = [self._s(x, y) for x, y in pts]
        if len(pp) < 3:
            return
        f = rgba(fill, alpha) if fill is not None else None
        o = rgba(outline, alpha) if outline is not None else None
        wd = self._w(width)
        pad = wd + 3
        x0 = min(p[0] for p in pp) - pad; x1 = max(p[0] for p in pp) + pad
        y0 = min(p[1] for p in pp) - pad; y1 = max(p[1] for p in pp) + pad

        def draw(d, ox, oy):
            q = [(p[0] - ox, p[1] - oy) for p in pp]
            if f is not None:
                d.polygon(q, fill=f)
            if outline is not None:
                d.line(q + [q[0]], fill=o, width=wd, joint="curve")
        if alpha >= 0.999:
            draw(self.d, 0, 0)
        else:
            self._local(x0, y0, x1, y1, draw)

    def ellipse(self, cx, cy, rx, ry, fill=None, outline=None, width=0, alpha=1.0):
        bx0 = int(round((cx - rx) * self.ss)); by0 = int(round((cy - ry) * self.ss))
        bx1 = int(round((cx + rx) * self.ss)); by1 = int(round((cy + ry) * self.ss))
        if bx1 <= bx0 or by1 <= by0:
            return
        f = rgba(fill, alpha) if fill is not None else None
        o = rgba(outline, alpha) if outline is not None else None
        wd = self._w(width) if outline is not None else 0

        def draw(d, ox, oy):
            d.ellipse([bx0 - ox, by0 - oy, bx1 - ox, by1 - oy], fill=f, outline=o, width=wd)
        if alpha >= 0.999:
            draw(self.d, 0, 0)
        else:
            self._local(bx0 - 2, by0 - 2, bx1 + 2, by1 + 2, draw)

    def circle(self, cx, cy, r, fill=None, outline=None, width=0, alpha=1.0):
        self.ellipse(cx, cy, r, r, fill, outline, width, alpha)

    def dot(self, x, y, r, color, alpha=1.0):
        """Small anti-aliased translucent dot with tiny layer (cheap snow / dust)."""
        r = max(0.25, r)
        w = int(math.ceil(r * 2 * self.ss)) + 2
        layer = Image.new("RGBA", (w, w), (0, 0, 0, 0))
        ImageDraw.Draw(layer).ellipse([0, 0, w - 1, w - 1], fill=rgba(color, alpha))
        self.comp(layer, x * self.ss - w / 2.0, y * self.ss - w / 2.0)

    def line(self, pts, fill, width=2.0, alpha=1.0, joint="curve"):
        pp = [self._s(x, y) for x, y in pts]
        if len(pp) < 2:
            return
        wd = self._w(width)
        r = wd / 2.0
        pad = int(math.ceil(r)) + 3
        x0 = min(p[0] for p in pp) - pad; x1 = max(p[0] for p in pp) + pad
        y0 = min(p[1] for p in pp) - pad; y1 = max(p[1] for p in pp) + pad

        def draw(d, ox, oy):
            q = [(p[0] - ox, p[1] - oy) for p in pp]
            d.line(q, fill=rgba(fill, alpha), width=wd, joint=joint)
            if joint == "curve":
                for p in (q[0], q[-1]):
                    d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=rgba(fill, alpha))
        if alpha >= 0.999:
            draw(self.d, 0, 0)
        else:
            self._local(x0, y0, x1, y1, draw)

    def arc(self, cx, cy, rx, ry, start, end, fill, width=2.0, alpha=1.0):
        bx0 = int(round((cx - rx) * self.ss)); by0 = int(round((cy - ry) * self.ss))
        bx1 = int(round((cx + rx) * self.ss)); by1 = int(round((cy + ry) * self.ss))
        wd = self._w(width)

        def draw(d, ox, oy):
            d.arc([bx0 - ox, by0 - oy, bx1 - ox, by1 - oy], start=start, end=end,
                  fill=rgba(fill, alpha), width=wd)
        if alpha >= 0.999:
            draw(self.d, 0, 0)
        else:
            self._local(bx0 - 3, by0 - 3, bx1 + 3, by1 + 3, draw)

    def pie(self, cx, cy, rx, ry, start, end, fill, alpha=1.0):
        bx0 = int(round((cx - rx) * self.ss)); by0 = int(round((cy - ry) * self.ss))
        bx1 = int(round((cx + rx) * self.ss)); by1 = int(round((cy + ry) * self.ss))

        def draw(d, ox, oy):
            d.pieslice([bx0 - ox, by0 - oy, bx1 - ox, by1 - oy], start=start, end=end, fill=rgba(fill, alpha))
        if alpha >= 0.999:
            draw(self.d, 0, 0)
        else:
            self._local(bx0 - 2, by0 - 2, bx1 + 2, by1 + 2, draw)

    def text(self, x, y, s, size, fill, font="serif", anchor="mm", alpha=1.0,
             spacing=0.0, stroke_width=0, stroke_fill=None):
        f = get_font(font, size * self.ss)
        col = rgba(fill, alpha)
        sw = int(round(stroke_width * self.ss))
        sf = rgba(stroke_fill if stroke_fill is not None else fill, alpha)
        target = self.d
        if alpha < 0.999:
            layer = Image.new("RGBA", (self.pw, self.ph), (0, 0, 0, 0))
            target = ImageDraw.Draw(layer)
        if not spacing:
            target.text(self._s(x, y), s, font=f, fill=col, anchor=anchor,
                        stroke_width=sw, stroke_fill=sf if sw else None)
        else:
            widths = [f.getlength(ch) for ch in s]
            total = sum(widths) + spacing * self.ss * (len(s) - 1)
            if anchor[0] == "m":
                cur = x * self.ss - total / 2.0
            elif anchor[0] == "r":
                cur = x * self.ss - total
            else:
                cur = x * self.ss
            for ch, wd in zip(s, widths):
                target.text((cur, y * self.ss), ch, font=f, fill=col, anchor="l" + anchor[1],
                            stroke_width=sw, stroke_fill=sf if sw else None)
                cur += wd + spacing * self.ss
        if alpha < 0.999:
            self.img = Image.alpha_composite(self.img, layer)
            self._d = None

    # ---- gradients & light -------------------------------------------
    def _vgrad_img(self, pw, ph, stops):
        """stops: [(pos0..1, rgb), ...] -> RGBA vertical gradient image."""
        grad = Image.new("RGBA", (1, ph), (0, 0, 0, 0))
        pix = []
        stops = sorted(stops, key=lambda s: s[0])
        for yy in range(ph):
            t = yy / max(1, ph - 1)
            c = stops[-1][1]
            for i in range(len(stops) - 1):
                p0, c0 = stops[i]
                p1, c1 = stops[i + 1]
                if p0 <= t <= p1:
                    c = mix(c0, c1, (t - p0) / max(1e-6, p1 - p0))
                    break
                if t < p0:
                    c = c0
                    break
            pix.append(rgba(c))
        grad.putdata(pix)
        return grad.resize((pw, ph), Image.Resampling.NEAREST)

    def vgrad(self, x, y, w, h, top, bottom, mid=None, radius=0, alpha=1.0):
        pw, ph = max(1, int(round(w * self.ss))), max(1, int(round(h * self.ss)))
        stops = [(0.0, top), (1.0, bottom)]
        if mid is not None:
            stops = [(0.0, top), (0.5, mid), (1.0, bottom)]
        grad = self._vgrad_img(pw, ph, stops)
        if radius > 0:
            mask = Image.new("L", (pw, ph), 0)
            ImageDraw.Draw(mask).rounded_rectangle([0, 0, pw - 1, ph - 1], radius=int(round(radius * self.ss)), fill=255)
            grad.putalpha(ImageChops.multiply(grad.getchannel("A"), mask))
        if alpha < 1.0:
            grad.putalpha(grad.getchannel("A").point(lambda v: int(v * alpha)))
        self.comp(grad, x * self.ss, y * self.ss)
        self._refresh()

    def hgrad(self, x, y, w, h, left, right, alpha=1.0):
        pw, ph = max(1, int(round(w * self.ss))), max(1, int(round(h * self.ss)))
        grad = Image.new("RGBA", (pw, 1), (0, 0, 0, 0))
        vals = []
        for xx in range(pw):
            t = xx / max(1, pw - 1)
            vals.append(rgba(mix(left, right, t), alpha))
        grad.putdata(vals)
        grad = grad.resize((pw, ph), Image.Resampling.NEAREST)
        self.comp(grad, x * self.ss, y * self.ss)
        self._refresh()

    def grad_poly(self, pts, top, bottom, alpha=1.0, mid=None):
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        x0, x1 = int(math.floor(min(xs))), int(math.ceil(max(xs)))
        y0, y1 = int(math.floor(min(ys))), int(math.ceil(max(ys)))
        x0 = max(0, x0); y0 = max(0, y0); x1 = min(self.w, x1); y1 = min(self.h, y1)
        if x1 <= x0 or y1 <= y0:
            return
        pw, ph = (x1 - x0) * self.ss, (y1 - y0) * self.ss
        stops = [(0.0, top), (1.0, bottom)] if mid is None else [(0.0, top), (0.5, mid), (1.0, bottom)]
        grad = self._vgrad_img(pw, ph, stops)
        if alpha < 1.0:
            grad.putalpha(grad.getchannel("A").point(lambda v: int(v * alpha)))
        mask = Image.new("L", (self.pw, self.ph), 0)
        ImageDraw.Draw(mask).polygon([(int(round(px * self.ss)), int(round(py * self.ss))) for px, py in pts], fill=255)
        m = mask.crop((x0 * self.ss, y0 * self.ss, x1 * self.ss, y1 * self.ss))
        grad.putalpha(ImageChops.multiply(grad.getchannel("A"), m))
        self.comp(grad, x0 * self.ss, y0 * self.ss)
        self._refresh()

    def glow(self, cx, cy, rx, ry, color, strength=0.55, power=2.0):
        """Soft clean radial light (alpha-composited, no dithering)."""
        n = 72
        mask = Image.new("L", (n, n), 0)
        data = []
        for yy in range(n):
            ny = (yy + 0.5) / n * 2 - 1
            for xx in range(n):
                nx = (xx + 0.5) / n * 2 - 1
                d = math.sqrt(nx * nx + ny * ny)
                a = clamp(1.0 - d) ** power
                data.append(int(round(a * strength * 255)))
        mask.putdata(data)
        tw, th = max(2, int(round(rx * 2 * self.ss))), max(2, int(round(ry * 2 * self.ss)))
        mask = mask.resize((tw, th), Image.Resampling.BICUBIC)
        layer = Image.new("RGBA", (tw, th), rgba(color, 0))
        layer.putalpha(mask)
        self.comp(layer, (cx - rx) * self.ss, (cy - ry) * self.ss)
        self._refresh()

    def soft_poly(self, pts, color, alpha=0.3, blur=16.0):
        """Blurred polygon (light shaft, shadow, haze)."""
        layer = Image.new("RGBA", (self.pw, self.ph), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.polygon([(int(round(px * self.ss)), int(round(py * self.ss))) for px, py in pts], fill=rgba(color, alpha))
        layer = layer.filter(ImageFilter.GaussianBlur(blur * self.ss))
        self.img = Image.alpha_composite(self.img, layer)
        self._refresh()

    def soft_strip(self, pts, color, alpha=0.3, blur=18.0):
        self.soft_poly(pts, color, alpha, blur)

    def full_layer(self):
        return Image.new("RGBA", (self.pw, self.ph), (0, 0, 0, 0))

    def blur_layer(self, layer, radius):
        return layer.filter(ImageFilter.GaussianBlur(radius * self.ss))

    def finish(self):
        return self.img.resize((self.w, self.h), Image.Resampling.LANCZOS)


# ----------------------------------------------------------------------------
# Final-grade helpers (applied at 1280x720 or any final size)
# ----------------------------------------------------------------------------
def apply_vignette(img, color=VOID, strength=0.58, start=0.36, end=1.06, power=1.7,
                   top_fade=0.18, bottom_fade=0.26, bottom_start=0.62):
    """Clean dark-corner vignette + gentle top/bottom falloff (no grain)."""
    w, h = img.size
    base = img.convert("RGBA")
    nw, nh = 160, 90
    radial = Image.new("L", (nw, nh), 0)
    data = []
    for yy in range(nh):
        ny = (yy + 0.5) / nh - 0.5
        for xx in range(nw):
            nx = (xx + 0.5) / nw - 0.5
            d = math.sqrt(nx * nx + ny * ny * 0.82) / 0.60
            s = smoothstep(start, end, d) ** power
            data.append(int(round(s * strength * 255)))
    radial.putdata(data)
    radial = radial.resize((w, h), Image.Resampling.BICUBIC)
    dark = Image.new("RGBA", (w, h), rgba(color, 1.0))
    dark.putalpha(radial)
    base = Image.alpha_composite(base, dark)
    if top_fade > 0 or bottom_fade > 0:
        lin = Image.new("L", (1, h), 0)
        vals = []
        for yy in range(h):
            t = yy / max(1, h - 1)
            a = 0.0
            if top_fade > 0:
                a = max(a, top_fade * (1.0 - smoothstep(0.0, 0.28, t)))
            if bottom_fade > 0:
                a = max(a, bottom_fade * smoothstep(bottom_start, 1.0, t))
            vals.append(int(round(clamp(a) * 255)))
        lin.putdata(vals)
        lin = lin.resize((w, h), Image.Resampling.NEAREST)
        dark2 = Image.new("RGBA", (w, h), rgba(color, 1.0))
        dark2.putalpha(lin)
        base = Image.alpha_composite(base, dark2)
    return base.convert("RGB")


def finish_bg(canvas, **vk):
    img = canvas.finish()
    return apply_vignette(img, **vk)


def save_rgb(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.convert("RGB").save(path, "PNG", optimize=True)


def save_rgba(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, "PNG", optimize=True)


# ============================================================================
# BACKGROUND SET-PIECE LIBRARY
# ============================================================================
class Room:
    """Symmetric one-point-perspective room, design coords 1280x720.

    t=0 is the camera plane, t=1 is the back wall.  u=0..1 runs left..right.
    f=0..1 runs top..bottom on walls/back wall.
    """

    def __init__(self, vy=360.0, half=220.0):
        self.vx, self.vy = 640.0, float(vy)
        self.half = float(half)
        self.bx0 = 640.0 - half
        self.bx1 = 640.0 + half
        self.t = half / 640.0
        self.by0 = self.vy * self.t
        self.by1 = 720.0 + (self.vy - 720.0) * self.t

    def floor_pt(self, u, t):
        y = 720.0 + (self.by1 - 720.0) * t
        xl = self.bx0 * t
        xr = 1280.0 + (self.bx1 - 1280.0) * t
        return (xl + (xr - xl) * u, y)

    def ceil_pt(self, u, t):
        y = self.by0 * t
        xl = self.bx0 * t
        xr = 1280.0 + (self.bx1 - 1280.0) * t
        return (xl + (xr - xl) * u, y)

    def side_pt(self, side, t, f):
        if side == "L":
            x = self.bx0 * t
        else:
            x = 1280.0 + (self.bx1 - 1280.0) * t
        ytop = self.by0 * t
        ybot = 720.0 + (self.by1 - 720.0) * t
        return (x, ytop + (ybot - ytop) * f)

    def back_pt(self, u, f):
        return (self.bx0 + (self.bx1 - self.bx0) * u, self.by0 + (self.by1 - self.by0) * f)

    def side_quad(self, side, t0, t1, f0, f1):
        return [self.side_pt(side, t0, f0), self.side_pt(side, t1, f0),
                self.side_pt(side, t1, f1), self.side_pt(side, t0, f1)]

    def floor_quad(self, u0, u1, t0, t1):
        return [self.floor_pt(u0, t0), self.floor_pt(u1, t0),
                self.floor_pt(u1, t1), self.floor_pt(u0, t1)]

    def ceil_quad(self, u0, u1, t0, t1):
        return [self.ceil_pt(u0, t0), self.ceil_pt(u1, t0),
                self.ceil_pt(u1, t1), self.ceil_pt(u0, t1)]

    def back_quad(self, u0, u1, f0, f1):
        return [self.back_pt(u0, f0), self.back_pt(u1, f0),
                self.back_pt(u1, f1), self.back_pt(u0, f1)]


def persp_planks(c, room, base, alt=None, seam=None, light=None, boards=7,
                 t0=0.0, t1=1.0, along="depth", u0=0.0, u1=1.0, seed=0, gap=2.2,
                 butt=True, highlight=True):
    """Clean perspective board floor.  along='depth': boards recede; 'across': run sideways."""
    rng = random.Random(seed)
    alt = alt or shade(base, 0.86)
    seam = seam or shade(base, 0.48)
    light = light or lighten(base, 0.22)
    if along == "depth":
        n = boards
        for i in range(n):
            a = u0 + (u1 - u0) * i / n
            b = u0 + (u1 - u0) * (i + 1) / n
            col = base if i % 2 == 0 else alt
            c.poly(room.floor_quad(a, b, t0, t1), fill=col)
            if highlight:
                c.line([room.floor_pt(a + (b - a) * 0.18, t0), room.floor_pt(a + (b - a) * 0.18, t1)],
                       light, 1.6, alpha=0.5)
            c.line([room.floor_pt(a, t0), room.floor_pt(a, t1)], seam, gap)
            if butt:
                for _ in range(rng.randint(1, 2)):
                    tj = rng.uniform(0.18, 0.9)
                    c.line([room.floor_pt(a + 0.015, tj), room.floor_pt(b - 0.015, tj)], seam, gap * 0.9)
                    c.line([room.floor_pt(a + 0.02, tj - 0.007), room.floor_pt(b - 0.02, tj - 0.007)],
                           light, 1.3, alpha=0.45)
        c.line([room.floor_pt(u0, t0), room.floor_pt(u0, t1)], seam, gap)
        c.line([room.floor_pt(u1, t0), room.floor_pt(u1, t1)], seam, gap)
    else:
        n = boards
        for i in range(n):
            a = t0 + (t1 - t0) * i / n
            b = t0 + (t1 - t0) * (i + 1) / n
            col = base if i % 2 == 0 else alt
            c.poly(room.floor_quad(u0, u1, a, b), fill=col)
            c.line([room.floor_pt(u0, a), room.floor_pt(u1, a)], seam, gap)
            if butt:
                for _ in range(rng.randint(1, 2)):
                    uj = rng.uniform(u0 + 0.08, u1 - 0.08)
                    c.line([room.floor_pt(uj, a + 0.01), room.floor_pt(uj, b - 0.01)], seam, gap * 0.9)
            if highlight:
                tm = a + (b - a) * 0.28
                c.line([room.floor_pt(u0 + 0.02, tm), room.floor_pt(u1 - 0.02, tm)], light, 1.4, alpha=0.35)
        c.line([room.floor_pt(u0, t0), room.floor_pt(u1, t0)], seam, gap)
        c.line([room.floor_pt(u0, t1), room.floor_pt(u1, t1)], seam, gap)


def persp_checker(c, room, cols, rows, ca, cb, grout=None, t0=0.0, t1=1.0,
                  u0=0.0, u1=1.0, sheen=None, seed=0, grout_w=2.2):
    """Checker / tile floor in one-point perspective."""
    grout = grout or shade(ca, 0.55)
    for j in range(rows):
        ta = t0 + (t1 - t0) * j / rows
        tb = t0 + (t1 - t0) * (j + 1) / rows
        for i in range(cols):
            ua = u0 + (u1 - u0) * i / cols
            ub = u0 + (u1 - u0) * (i + 1) / cols
            col = ca if (i + j) % 2 == 0 else cb
            c.poly(room.floor_quad(ua, ub, ta, tb), fill=col)
    # grout: longitudinal lines and cross lines
    for i in range(cols + 1):
        u = u0 + (u1 - u0) * i / cols
        c.line([room.floor_pt(u, t0), room.floor_pt(u, t1)], grout, grout_w)
    for j in range(rows + 1):
        t = t0 + (t1 - t0) * j / rows
        c.line([room.floor_pt(u0, t), room.floor_pt(u1, t)], grout, grout_w)
    if sheen:
        # two broad clean polished highlights (no noise)
        p = room.floor_quad(u0 + 0.08, u0 + 0.30, t0 + 0.02, t0 + 0.34)
        c.poly(p, fill=sheen, alpha=0.10)
        p = room.floor_quad(u0 + 0.55, u0 + 0.74, t0 + 0.03, t0 + 0.26)
        c.poly(p, fill=sheen, alpha=0.07)


def snowfall(c, count=110, seed=1, x0=0, y0=0, x1=1280, y1=720, size=(0.8, 3.0),
             alpha=0.82, color=SNOW, wind=0.0):
    rng = random.Random(seed)
    for i in range(count):
        x = rng.uniform(x0, x1)
        y = rng.uniform(y0, y1)
        r = rng.uniform(*size)
        a = alpha * rng.uniform(0.28, 1.0)
        col = mix(color, FROST, rng.uniform(0, 0.4))
        if r > 2.2:
            c.dot(x, y, r * 2.4, col, a * 0.22)
        c.dot(x, y, r, col, a)


def wall_sconce(c, x, y, s=1.0, glow_r=170, strength=0.52, warm=LAMP, plate=True):
    """Art-deco brass sconce with frosted glass cup.  (x, y) = centre of the light."""
    c.glow(x, y, glow_r, glow_r * 0.86, warm, strength, 2.0)
    c.glow(x, y, glow_r * 0.38, glow_r * 0.42, mix(warm, WHITE, 0.45), strength * 0.9, 2.0)
    if plate:
        c.poly([(x - 8 * s, y + 22 * s), (x + 8 * s, y + 22 * s), (x + 6 * s, y + 48 * s),
                (x - 6 * s, y + 48 * s)], fill=BRASS, outline=shade(BRASS, 0.5), width=2 * s)
        c.line([(x, y + 22 * s), (x, y + 12 * s)], BRASS, 6 * s)
        c.dot(x, y + 24 * s, 3.5 * s, GOLD)
    # frosted glass cup
    c.poly([(x - 13 * s, y - 7 * s), (x + 13 * s, y - 7 * s), (x + 10 * s, y + 18 * s),
            (x - 10 * s, y + 18 * s)], fill=mix(CREAM, warm, 0.38), outline=shade(GOLD_D, 0.7), width=2 * s)
    c.ellipse(x, y - 9 * s, 14 * s, 5 * s, fill=BRASS, outline=shade(BRASS, 0.45), width=2 * s)
    c.ellipse(x, y + 1 * s, 6.5 * s, 10 * s, fill=mix(LAMP, WHITE, 0.62))
    c.ellipse(x, y - 1 * s, 3.2 * s, 5.4 * s, fill=WHITE)
    c.ellipse(x, y + 18 * s, 10 * s, 3.2 * s, fill=BRASS, outline=shade(BRASS, 0.45), width=1.6 * s)


def pendant_lamp(c, x, ceil_y, drop, s=1.0, glow_r=190, strength=0.55, warm=LAMP,
                 shade_col=BRASS, cone=True):
    y = ceil_y + drop
    if cone:
        c.soft_poly([(x - 18 * s, y + 10 * s), (x + 18 * s, y + 10 * s),
                     (x + glow_r * 0.62, min(718, y + glow_r * 1.35)), (x - glow_r * 0.62, min(718, y + glow_r * 1.35))],
                    warm, 0.07, 18)
    c.glow(x, y + 12 * s, glow_r, glow_r * 0.82, warm, strength, 2.0)
    c.glow(x, y + 10 * s, glow_r * 0.35, glow_r * 0.36, mix(warm, WHITE, 0.5), strength, 2.0)
    c.line([(x, ceil_y), (x, y - 8 * s)], shade(BRASS, 0.5), 3.0 * s)
    c.ellipse(x, ceil_y + 2 * s, 9 * s, 4.5 * s, fill=shade(BRASS, 0.6))
    c.poly([(x - 10 * s, y - 12 * s), (x + 10 * s, y - 12 * s), (x + 22 * s, y + 8 * s),
            (x - 22 * s, y + 8 * s)], fill=shade(shade_col, 0.8), outline=shade(shade_col, 0.35), width=2.5 * s)
    c.ellipse(x, y + 8 * s, 22 * s, 6 * s, fill=shade(shade_col, 0.52), outline=shade(shade_col, 0.3), width=2 * s)
    c.ellipse(x, y + 9 * s, 13 * s, 4 * s, fill=mix(warm, WHITE, 0.55))
    c.ellipse(x, y + 11 * s, 8 * s, 6 * s, fill=mix(warm, WHITE, 0.82))


def chandelier(c, x, y, s=1.0, arms=6, drop=90, glow_r=240, strength=0.55, warm=LAMP):
    """Ceiling chandelier: brass arms, warm bulbs, crystal drops."""
    top = y
    cy = y + drop
    c.glow(x, cy, glow_r, glow_r * 0.8, warm, strength, 1.9)
    c.line([(x, top), (x, cy - 22 * s)], shade(BRASS, 0.55), 4.0 * s)
    c.ellipse(x, top + 8 * s, 14 * s, 7 * s, fill=shade(BRASS, 0.65), outline=shade(BRASS, 0.35), width=2 * s)
    c.ellipse(x, cy - 26 * s, 10 * s, 8 * s, fill=BRASS, outline=shade(BRASS, 0.4), width=2 * s)
    # arms
    bulb_pts = []
    for i in range(arms):
        ang = math.pi * (i / (arms - 1)) if arms > 1 else 0.0
        bx = x + math.cos(ang) * 62 * s * (1 if arms > 1 else 1)
        by = cy - 6 * s + math.sin(ang) * 16 * s
        if i in (0, arms - 1):
            bx = x - 68 * s if i == 0 else x + 68 * s
        curve = [(x, cy - 20 * s), (x + (bx - x) * 0.35, cy + 8 * s),
                 (x + (bx - x) * 0.72, cy + 6 * s), (bx, by)]
        c.line(catmull(curve, steps=8), BRASS, 4.2 * s)
        c.line(catmull([(p[0], p[1] - 1.5 * s) for p in curve], steps=8), lighten(BRASS, 0.35), 1.4 * s, alpha=0.8)
        bulb_pts.append((bx, by))
    for (bx, by) in bulb_pts:
        c.glow(bx, by - 2 * s, 46 * s, 44 * s, warm, 0.55, 2.0)
        c.ellipse(bx, by - 2 * s, 8 * s, 10 * s, fill=mix(warm, WHITE, 0.55), outline=GOLD_D, width=2 * s)
        c.ellipse(bx, by - 4 * s, 4 * s, 6 * s, fill=WHITE)
        # brass cup
        c.poly([(bx - 7 * s, by + 8 * s), (bx + 7 * s, by + 8 * s), (bx + 3 * s, by + 14 * s),
                (bx - 3 * s, by + 14 * s)], fill=BRASS)
        # crystal drop
        c.line([(bx, by + 14 * s), (bx, by + 26 * s)], lighten(GOLD, 0.25), 1.8 * s)
        c.poly([(bx, by + 24 * s), (bx + 3.4 * s, by + 31 * s), (bx, by + 39 * s), (bx - 3.4 * s, by + 31 * s)],
               fill=lighten(ICE, 0.45), outline=shade(ICE, 0.7), width=1.2 * s, alpha=0.92)
    # central finial
    c.poly([(x, cy + 12 * s), (x + 8 * s, cy + 26 * s), (x, cy + 48 * s), (x - 8 * s, cy + 26 * s)],
           fill=BRASS, outline=shade(BRASS, 0.4), width=2 * s)
    c.poly([(x, cy + 20 * s), (x + 4 * s, cy + 28 * s), (x, cy + 38 * s), (x - 4 * s, cy + 28 * s)],
           fill=lighten(GOLD, 0.35))


def window_view(c, x, y, w, h, arch=0, frame=WOOD_DARK, frame_w=8, sky_top=NIGHT,
                sky_bottom=COLD_AIR, snow=True, city=True, seed=0, mullions=2,
                transoms=1, warm_windows=True, sill=True, sill_col=None, glow_in=None,
                frame_hi=None):
    """Framed night window with snow / distant roofs.  arch>0 gives an arched top."""
    fw = frame_w
    frame_hi = frame_hi or lighten(frame, 0.28)
    # outer frame silhouette
    if arch > 0:
        c.ellipse(x + w / 2, y + arch, w / 2 + fw, arch + fw, fill=frame)
        c.rect(x - fw, y + arch, w + 2 * fw, h - arch + fw, fill=frame)
        if arch > 4:
            c.ellipse(x + w / 2, y + arch, w / 2 - 1, arch - 6, fill=frame_hi)
            c.ellipse(x + w / 2, y + arch, w / 2 - 5, arch - 10, fill=frame)
            c.rect(x + 3, y + arch, w - 6, h - arch - 1, fill=frame)
            c.ellipse(x + w / 2, y + arch, w / 2 - 1, arch - 6, fill=frame_hi)
    else:
        c.rect(x - fw, y - fw, w + 2 * fw, h + 2 * fw, fill=frame, radius=4)
        # re-draw a crisp border highlight
        c.rect(x - fw + 2, y - fw + 2, w + 2 * fw - 4, h + 2 * fw - 4, outline=frame_hi, width=2, radius=3)
    # inner scene on a local canvas, masked to the opening
    local = Canvas(w, h, ss=c.ss, fill=rgba(NIGHT, 1.0))
    local.vgrad(0, 0, w, h, sky_top, sky_bottom)
    rng = random.Random(seed)
    # cold air haze near the horizon
    local.glow(w * 0.5, h * 0.78, w * 0.75, h * 0.42, mix(sky_bottom, ICE, 0.55), 0.55, 1.8)
    if city:
        base_y = h * rng.uniform(0.80, 0.89)
        bx = -6.0
        while bx < w + 8:
            bw = rng.uniform(w * 0.09, w * 0.22)
            bh = rng.uniform(h * 0.12, h * 0.34)
            col = mix(NIGHT, COLD_AIR, rng.uniform(0.12, 0.34))
            # roofs / chimneys
            local.rect(bx, base_y - bh, bw, bh + 4, fill=col)
            if rng.random() < 0.55:
                local.rect(bx + bw * 0.2, base_y - bh - rng.uniform(4, 10), bw * 0.16, 12, fill=col)
            if rng.random() < 0.4:
                local.poly([(bx, base_y - bh), (bx + bw * 0.5, base_y - bh - rng.uniform(7, 15)),
                            (bx + bw, base_y - bh)], fill=col)
            if warm_windows:
                for _ in range(rng.randint(1, 3)):
                    wx = bx + rng.uniform(0.12, 0.8) * bw
                    wy = base_y - bh + rng.uniform(0.25, 0.8) * bh
                    local.rect(wx, wy, rng.uniform(2.5, 5.0), rng.uniform(3.0, 5.5),
                               fill=mix(LAMP, GOLD, rng.uniform(0.1, 0.6)), alpha=0.92)
            bx += bw + rng.uniform(-1, 4)
        local.rect(0, base_y, w, h - base_y, fill=mix(NIGHT, COLD_AIR, 0.32))
        local.rect(0, base_y, w, 4, fill=mix(FROST, COLD_AIR, 0.55), alpha=0.55)
    if snow:
        for _ in range(max(10, int(w * h / 2400))):
            sx, sy = rng.uniform(0, w), rng.uniform(0, h * 0.96)
            if arch > 0:
                # keep flakes within arch top
                if sy < arch and ((sx - w / 2) ** 2 / (w / 2) ** 2 + (sy - arch) ** 2 / arch ** 2) > 0.92:
                    continue
            local.dot(sx, sy, rng.uniform(0.8, 2.2), mix(FROST, SNOW, rng.uniform(0, 0.6)), rng.uniform(0.35, 0.9))
    # mask
    mask = Image.new("L", (w * c.ss, h * c.ss), 0)
    md = ImageDraw.Draw(mask)
    if arch > 0:
        md.ellipse([0, 0, w * c.ss - 1, 2 * arch * c.ss - 1], fill=255)
        md.rectangle([0, int(arch * c.ss), w * c.ss - 1, h * c.ss - 1], fill=255)
    else:
        md.rectangle([0, 0, w * c.ss - 1, h * c.ss - 1], fill=255)
    im = local.img.copy()
    im.putalpha(ImageChops.multiply(im.getchannel("A"), mask))
    c.comp(im, x * c.ss, y * c.ss)
    # mullions
    mcol = shade(frame, 0.72)
    mhi = lighten(frame, 0.18)
    top_y = y + (arch if arch > 0 else 0)
    if arch > 0:
        c.line([(x - 2, y + arch), (x + w + 2, y + arch)], mcol, max(3.0, fw * 0.6))
        c.line([(x, y + arch - 2), (x + w, y + arch - 2)], mhi, 1.6, alpha=0.5)
    if mullions > 0:
        for i in range(1, mullions + 1):
            mx = x + w * i / (mullions + 1)
            c.line([(mx, top_y), (mx, y + h)], mcol, max(3.0, fw * 0.62))
            c.line([(mx - 1.6, top_y + 2), (mx - 1.6, y + h - 2)], mhi, 1.4, alpha=0.5)
    for j in range(1, transoms + 1):
        ty = y + arch + (h - arch) * j / (transoms + 1)
        c.line([(x, ty), (x + w, ty)], mcol, max(2.6, fw * 0.55))
        c.line([(x + 2, ty - 1.6), (x + w - 2, ty - 1.6)], mhi, 1.3, alpha=0.45)
    if sill:
        sc = sill_col or shade(frame, 0.72)
        c.rect(x - fw - 8, y + h + fw - 2, w + 2 * fw + 16, 11, fill=sc, radius=2)
        c.rect(x - fw - 8, y + h + fw - 2, w + 2 * fw + 16, 3, fill=lighten(sc, 0.22))
        c.rect(x - fw - 4, y + h + fw + 9, w + 2 * fw + 8, 5, fill=shade(sc, 0.55), alpha=0.55)
    if glow_in:
        c.glow(x + w / 2, y + h * 0.55, w * 0.8, h * 0.7, glow_in[0], glow_in[1], 1.7)


def curtain(c, x0, y0, x1, y1, base=VELVET, folds=8, trim=GOLD, trim_w=5.0,
            valance=34, bottom_trim=True, top_trim=True, tieback=None, seed=0,
            light_col=None, dark_col=None, wave=0.0, fringe=False):
    """Heavy draped stage curtain / portiere with clean vertical folds."""
    rng = random.Random(seed)
    w = x1 - x0
    h = y1 - y0
    light_col = light_col or lighten(base, 0.34)
    dark_col = dark_col or shade(base, 0.42)
    # base drape, slightly lighter at top
    c.vgrad(x0, y0, w, h, mix(base, light_col, 0.22), shade(base, 0.84), mid=shade(base, 0.95))
    fw = w / folds
    for i in range(folds):
        xc = x0 + (i + 0.5) * fw
        # deep shadow at the fold boundary, highlight on the crest
        sh_pts = []
        for k in range(9):
            yy = y0 + h * k / 8
            sway = math.sin(k * 0.8 + i * 0.7) * wave
            xa = x0 + i * fw + fw * 0.04 + sway
            xb = x0 + i * fw + fw * 0.34 + sway
            sh_pts.append((xa, yy))
            sh_pts.append((xb, yy))
        left = sh_pts[0::2]
        right = sh_pts[1::2]
        c.poly(left + right[::-1], fill=dark_col, alpha=0.72)
        hi = []
        for k in range(9):
            yy = y0 + h * k / 8
            sway = math.sin(k * 0.8 + i * 0.7) * wave
            xa = x0 + i * fw + fw * 0.44 + sway
            xb = x0 + i * fw + fw * 0.66 + sway
            hi.append((xa, yy))
            hi.append((xb, yy))
        c.poly(hi[0::2] + hi[1::2][::-1], fill=light_col, alpha=0.42)
        # crest line
        crest = []
        for k in range(9):
            yy = y0 + h * k / 8
            sway = math.sin(k * 0.8 + i * 0.7) * wave
            crest.append((x0 + i * fw + fw * 0.55 + sway, yy))
        c.line(catmull(crest, steps=4), lighten(base, 0.48), max(1.6, min(3.2, fw * 0.06)), alpha=0.55)
    if tieback is not None:
        ty = y0 + h * tieback
        c.rect(x0 - 3, ty - 7, w + 6, 14, fill=trim, radius=4)
        c.rect(x0 - 3, ty - 7, w + 6, 4, fill=lighten(trim, 0.32), radius=2)
        c.rect(x0 - 3, ty + 3, w + 6, 4, fill=shade(trim, 0.55), radius=2)
    if valance > 0:
        # top valance band with gentle scalloped lower edge
        vh = valance
        pts = [(x0 - 4, y0), (x1 + 4, y0), (x1 + 4, y0 + vh * 0.72)]
        sc = 8
        for i in range(sc + 1):
            xx = x1 + 4 - (x1 - x0 + 8) * i / sc
            yy = y0 + vh * (0.72 + 0.28 * math.sin(math.pi * (i % 2)))
            pts.append((xx, y0 + vh * 0.72 + 0.28 * vh * (0.5 + 0.5 * math.cos(math.pi * i / sc * 2)) * 0.0))
        pts = [(x0 - 4, y0), (x1 + 4, y0), (x1 + 4, y0 + vh * 0.75)]
        for i in range(sc + 1):
            xx = x1 + 4 - (x1 - x0 + 8) * i / sc
            yy = y0 + vh * (0.76 + 0.24 * abs(math.sin(math.pi * i / sc * 2)))
            pts.append((xx, yy))
        pts.append((x0 - 4, y0 + vh * 0.75))
        c.poly(pts, fill=shade(base, 0.78))
        for i in range(folds):
            xc = x0 + (i + 0.5) * fw
            c.poly([(xc - fw * 0.32, y0), (xc + fw * 0.05, y0), (xc - fw * 0.08, y0 + vh * 0.9),
                    (xc - fw * 0.38, y0 + vh * 0.9)], fill=shade(base, 0.55), alpha=0.55)
            c.poly([(xc - fw * 0.06, y0), (xc + fw * 0.2, y0), (xc + fw * 0.14, y0 + vh * 0.84),
                    (xc + fw * 0.02, y0 + vh * 0.84)], fill=light_col, alpha=0.4)
        c.line([(x0 - 4, y0 + vh * 0.96), (x1 + 4, y0 + vh * 0.96)], trim, max(3.0, trim_w * 0.7))
        c.line([(x0 - 4, y0 + vh * 0.96 - 2), (x1 + 4, y0 + vh * 0.96 - 2)], lighten(trim, 0.35), 1.4, alpha=0.7)
    if top_trim:
        c.line([(x0 - 4, y0 + 3), (x1 + 4, y0 + 3)], trim, trim_w)
        c.line([(x0 - 4, y0 + 1), (x1 + 4, y0 + 1)], lighten(trim, 0.35), 1.6, alpha=0.75)
    if bottom_trim:
        c.line([(x0, y1 - 3), (x1, y1 - 3)], trim, trim_w)
        c.line([(x0, y1 - trim_w - 1), (x1, y1 - trim_w - 1)], lighten(trim, 0.35), 1.6, alpha=0.65)
        if fringe:
            for xx in range(int(x0 + 5), int(x1 - 3), 8):
                c.line([(xx, y1 + 2), (xx, y1 + 10)], trim, 2.4)
                c.line([(xx + 1, y1 + 2), (xx + 1, y1 + 8)], lighten(trim, 0.3), 1.0, alpha=0.6)


def box_front(c, x, y, w, h, base=BOX, dark=None, tape=True, label=True, stamp=None,
              label_lines=2, shadow=True, lid=False, alpha=1.0):
    """Clean cardboard archive box, front view."""
    dark = dark or shade(base, 0.62)
    if shadow:
        c.ellipse(x + w / 2, y + h + 2, w * 0.56, max(3, h * 0.07), fill=VOID, alpha=0.35)
    c.vgrad(x, y, w, h, lighten(base, 0.10), mix(base, dark, 0.55), mid=base)
    c.rect(x, y, w, h, outline=shade(base, 0.42), width=2.2)
    c.rect(x + 2, y + 2, w - 4, max(2, h * 0.10), fill=lighten(base, 0.18), alpha=0.7)
    c.line([(x + 2, y + h * 0.16), (x + w - 2, y + h * 0.16)], shade(base, 0.7), 1.8, alpha=0.7)
    if lid:
        c.rect(x - 2, y - h * 0.10, w + 4, h * 0.12, fill=lighten(base, 0.08), outline=shade(base, 0.42), width=2)
    if tape:
        c.rect(x + w * 0.42, y, w * 0.16, h, fill=mix(base, GOLD_D, 0.35), alpha=0.72)
        c.line([(x + w * 0.42, y), (x + w * 0.42, y + h)], lighten(base, 0.35), 1.6, alpha=0.55)
        c.line([(x + w * 0.58, y), (x + w * 0.58, y + h)], shade(base, 0.55), 1.6, alpha=0.55)
    if label:
        lw, lh = w * 0.44, h * 0.40
        lx, ly = x + w * 0.12, y + h * 0.26
        c.rect(lx, ly, lw, lh, fill=PAPER, outline=shade(PAPER_D, 0.7), width=1.6, radius=1)
        c.rect(lx, ly, lw, lh * 0.28, fill=mix(PAPER_D, BURGUNDY, 0.28), radius=1)
        for k in range(label_lines):
            c.line([(lx + lw * 0.12, ly + lh * (0.48 + k * 0.2)), (lx + lw * (0.52 + 0.26 * ((k * 7) % 3) / 2), ly + lh * (0.48 + k * 0.2))],
                   INK, 1.6, alpha=0.6)
    if stamp:
        c.text(x + w * 0.78, y + h * 0.74, stamp, max(8, w * 0.12), RED, font="condensed",
               anchor="mm", alpha=0.78)


def paper_stack(c, x, y, w, h, seed=0, sheets=7, base=PAPER, colored=True, shadow=True,
                text_lines=False):
    """Neat stack of loose documents / folders lying on a surface."""
    rng = random.Random(seed)
    if shadow:
        c.ellipse(x + w / 2 + 2, y + h + 2, w * 0.58, max(3, h * 0.32), fill=VOID, alpha=0.32)
    if colored:
        # a couple of coloured folders at the bottom
        for k, col in enumerate([TEAL, BURGUNDY]):
            off = (k - 1) * w * 0.035
            c.rect(x + off, y + h - (k + 1) * h * 0.16 + 2, w, h * 0.16, fill=shade(col, 0.85),
                   outline=shade(col, 0.46), width=1.8, radius=1.4)
    for i in range(sheets):
        t = i / max(1, sheets - 1)
        sw = w * (0.86 + 0.14 * rng.random())
        sx = x + (w - sw) * rng.uniform(0.1, 0.9)
        sy = y + h * 0.48 * (1 - t) + rng.uniform(-1.5, 1.5)
        col = mix(base, PAPER_D if i % 2 else lighten(base, 0.22), rng.uniform(0.2, 0.75))
        c.rect(sx, sy, sw, max(2.2, h * 0.10), fill=col, outline=shade(PAPER_D, 0.72), width=1.4, radius=0.8)
        if text_lines and i > sheets - 4:
            for k in range(2):
                c.line([(sx + sw * 0.12, sy + h * 0.035 + k * 2.2), (sx + sw * rng.uniform(0.5, 0.86), sy + h * 0.035 + k * 2.2)],
                       INK, 1.1, alpha=0.36)
    # a top sheet
    c.rect(x + w * 0.08, y + h * 0.06, w * 0.84, max(2.6, h * 0.12), fill=lighten(base, 0.15),
           outline=shade(PAPER_D, 0.7), width=1.6, radius=1)


def folder(c, x, y, w, h, col, tab=True, label=True, rot=0.0):
    """A closed folder / document case (front view, slight tab)."""
    dark = shade(col, 0.58)
    c.rect(x + 2, y + 3, w, h, fill=VOID, alpha=0.28, radius=3)
    c.rect(x, y, w, h, fill=col, outline=dark, width=2.2, radius=3)
    c.rect(x + 3, y + 3, w - 6, h * 0.16, fill=lighten(col, 0.18), alpha=0.6, radius=2)
    c.line([(x + 3, y + h * 0.24), (x + w - 3, y + h * 0.24)], dark, 1.6, alpha=0.45)
    if label:
        lw, lh = w * 0.52, h * 0.28
        c.rect(x + w * 0.10, y + h * 0.40, lw, lh, fill=PAPER, radius=1)
        c.line([(x + w * 0.16, y + h * 0.50), (x + w * 0.56, y + h * 0.50)], INK, 1.8, alpha=0.55)
        c.line([(x + w * 0.16, y + h * 0.58), (x + w * 0.44, y + h * 0.58)], INK, 1.6, alpha=0.4)
    if tab:
        c.poly([(x + w * 0.64, y - 1), (x + w * 0.96, y - 1), (x + w * 0.96, y + h * 0.10), (x + w * 0.64, y + h * 0.10)],
               fill=lighten(col, 0.12), outline=dark, width=1.8)


def frame_portrait(c, x, y, w, h, seed=0, bg=None, tone="warm", plaque=True, gold=GOLD):
    """Old painted portrait in a gilded frame."""
    rng = random.Random(seed)
    bg = bg or mix(BURGUNDY, NIGHT, 0.55)
    c.rect(x + 5, y + 7, w, h, fill=VOID, alpha=0.36, radius=3)
    c.rect(x, y, w, h, fill=gold, outline=shade(GOLD_D, 0.55), width=3, radius=3)
    c.rect(x + 4, y + 4, w - 8, h - 8, fill=lighten(gold, 0.32), outline=gold, width=2, radius=2)
    c.rect(x + 9, y + 9, w - 18, h - 18, fill=shade(GOLD_D, 0.8), outline=shade(GOLD_D, 0.5), width=2)
    ix, iy, iw, ih = x + 12, y + 12, w - 24, h - 24
    c.vgrad(ix, iy, iw, ih, lighten(bg, 0.16), shade(bg, 0.55))
    # abstract bust
    skin = hx("d6a884") if tone == "warm" else hx("c5b3a2")
    cloth = mix(bg, TEAL, 0.55)
    cx = ix + iw * 0.5
    c.ellipse(cx, iy + ih * 0.83, iw * 0.40, ih * 0.27, fill=cloth)
    c.poly([(cx - iw * 0.34, iy + ih), (cx - iw * 0.22, iy + ih * 0.66), (cx + iw * 0.22, iy + ih * 0.66),
            (cx + iw * 0.34, iy + ih)], fill=shade(cloth, 0.82))
    c.poly([(cx - iw * 0.07, iy + ih * 0.60), (cx + iw * 0.07, iy + ih * 0.60), (cx + iw * 0.09, iy + ih * 0.74),
            (cx - iw * 0.09, iy + ih * 0.74)], fill=shade(skin, 0.72))
    c.ellipse(cx, iy + ih * 0.43, iw * 0.19, ih * 0.22, fill=skin)
    c.ellipse(cx - iw * 0.02, iy + ih * 0.38, iw * 0.20, ih * 0.18, fill=hx("3a2a22") if tone == "warm" else hx("7d807e"))
    c.ellipse(cx, iy + ih * 0.455, iw * 0.155, ih * 0.17, fill=skin)
    c.ellipse(cx - iw * 0.14, iy + ih * 0.45, iw * 0.04, ih * 0.07, fill=shade(skin, 0.72))
    c.ellipse(cx + iw * 0.14, iy + ih * 0.45, iw * 0.04, ih * 0.07, fill=shade(skin, 0.72))
    c.ellipse(cx - iw * 0.07, iy + ih * 0.45, iw * 0.02, ih * 0.014, fill=INK)
    c.ellipse(cx + iw * 0.07, iy + ih * 0.45, iw * 0.02, ih * 0.014, fill=INK)
    c.line([(cx - iw * 0.05, iy + ih * 0.52), (cx + iw * 0.05, iy + ih * 0.52)], shade(skin, 0.5), 2)
    # a hint of a collar / cravat
    c.poly([(cx - iw * 0.09, iy + ih * 0.66), (cx, iy + ih * 0.74), (cx + iw * 0.09, iy + ih * 0.66),
            (cx + iw * 0.05, iy + ih * 0.79), (cx - iw * 0.05, iy + ih * 0.79)], fill=CREAM, alpha=0.82)
    # glass sheen
    c.poly([(ix, iy), (ix + iw * 0.35, iy), (ix + iw * 0.1, iy + ih), (ix, iy + ih)], fill=WHITE, alpha=0.06)
    if plaque:
        c.rect(x + w * 0.28, y + h - 4, w * 0.44, 12, fill=gold, outline=shade(GOLD_D, 0.6), width=1.8, radius=2)
        c.line([(x + w * 0.34, y + h + 2), (x + w * 0.66, y + h + 2)], shade(GOLD_D, 0.5), 2)


def poster(c, x, y, w, h, variant=0, frame_col=WOOD_DARK, title="ТЕАТР"):
    """Framed playbill / poster with bold mid-century shapes."""
    c.rect(x + 4, y + 5, w, h, fill=VOID, alpha=0.34, radius=2)
    c.rect(x, y, w, h, fill=frame_col, outline=shade(frame_col, 0.5), width=2, radius=2)
    ix, iy, iw, ih = x + 4, y + 4, w - 8, h - 8
    if variant % 3 == 0:
        c.vgrad(ix, iy, iw, ih, hx("d8c7a4"), hx("b89c6e"))
        c.circle(ix + iw * 0.5, iy + ih * 0.42, iw * 0.28, fill=RED)
        c.poly([(ix, iy + ih), (ix, iy + ih * 0.52), (ix + iw * 0.5, iy + ih * 0.34), (ix + iw, iy + ih * 0.52),
                (ix + iw, iy + ih)], fill=shade(BURGUNDY, 0.9))
        c.text(ix + iw * 0.5, iy + ih * 0.16, title, max(9, iw * 0.19), INK, font="serif", spacing=1.0)
        c.text(ix + iw * 0.5, iy + ih * 0.84, "ПРЕМЬЕРА", max(6, iw * 0.10), CREAM, font="sans", spacing=1.2)
    elif variant % 3 == 1:
        c.vgrad(ix, iy, iw, ih, mix(TEAL, NIGHT, 0.25), TEAL_D)
        c.circle(ix + iw * 0.5, iy + ih * 0.40, iw * 0.30, fill=mix(GOLD, LAMP, 0.35))
        c.circle(ix + iw * 0.5, iy + ih * 0.40, iw * 0.20, fill=shade(TEAL, 0.8))
        c.poly([(ix, iy + ih), (ix + iw * 0.22, iy + ih * 0.58), (ix + iw * 0.5, iy + ih * 0.7),
                (ix + iw * 0.8, iy + ih * 0.54), (ix + iw, iy + ih)], fill=shade(BURGUNDY, 0.9))
        c.text(ix + iw * 0.5, iy + ih * 0.14, title, max(9, iw * 0.19), CREAM, font="serif", spacing=1.0)
        c.line([(ix + iw * 0.2, iy + ih * 0.23), (ix + iw * 0.8, iy + ih * 0.23)], GOLD, 2.2)
        c.text(ix + iw * 0.5, iy + ih * 0.9, "СЕЗОН 1957", max(5.5, iw * 0.09), GOLD, font="sans_reg", spacing=0.8)
    else:
        c.vgrad(ix, iy, iw, ih, lighten(CREAM, 0.1), PAPER_D)
        c.poly([(ix + iw * 0.5, iy + ih * 0.08), (ix + iw * 0.84, iy + ih * 0.72), (ix + iw * 0.16, iy + ih * 0.72)],
               fill=shade(BURGUNDY, 1.0))
        c.circle(ix + iw * 0.5, iy + ih * 0.46, iw * 0.12, fill=GOLD)
        c.line([(ix + iw * 0.2, iy + ih * 0.78), (ix + iw * 0.8, iy + ih * 0.78)], INK, 2)
        c.text(ix + iw * 0.5, iy + ih * 0.84, "ПОСЛЕДНИЙ", max(6, iw * 0.105), INK, font="sans", anchor="mm", spacing=0.8)
        c.text(ix + iw * 0.5, iy + ih * 0.93, "СЕАНС", max(6, iw * 0.105), INK, font="sans", anchor="mm", spacing=1.4)
        c.text(ix + iw * 0.5, iy + ih * 0.14, title, max(8, iw * 0.17), INK, font="serif", spacing=1.0)


def radiator(c, x, y, w, h, col=METAL, dark=METAL_D):
    c.rect(x - 4, y + h - 4, w + 8, 8, fill=VOID, alpha=0.28, radius=4)
    n = max(5, int(w / 13))
    step = w / n
    for i in range(n):
        xx = x + i * step
        c.rect(xx + 1, y, step - 3, h, fill=col, outline=dark, width=2, radius=3)
        c.vgrad(xx + 3, y + 3, step * 0.34, h - 8, lighten(col, 0.28), col, alpha=0.85)
        c.line([(xx + step - 3, y + 6), (xx + step - 3, y + h - 6)], shade(dark, 0.72), 2.2)
    c.rect(x - 2, y - 7, w + 4, 9, fill=col, outline=dark, width=2, radius=3)
    c.rect(x - 2, y + h - 2, w + 4, 8, fill=shade(col, 0.72), outline=dark, width=2, radius=3)
    c.rect(x - 8, y + 8, 9, 14, fill=col, outline=dark, width=2, radius=2)
    c.rect(x + w - 1, y + 8, 9, 14, fill=col, outline=dark, width=2, radius=2)


def wall_clock(c, cx, cy, r, face=CREAM, rim=WOOD_DARK, gold=GOLD):
    c.circle(cx + 4, cy + 5, r + 4, fill=VOID, alpha=0.3)
    c.circle(cx, cy, r + 3, fill=rim, outline=shade(rim, 0.5), width=2.5)
    c.circle(cx, cy, r + 1, fill=gold, outline=shade(GOLD_D, 0.6), width=1.8)
    c.circle(cx, cy, r - 3, fill=face, outline=shade(PAPER_D, 0.6), width=2)
    for i in range(12):
        ang = math.pi * 2 * i / 12 - math.pi / 2
        rr = r - (8 if i % 3 == 0 else 10)
        c.line([(cx + math.cos(ang) * (r - 12), cy + math.sin(ang) * (r - 12)),
                (cx + math.cos(ang) * rr, cy + math.sin(ang) * rr)], INK, 2.2 if i % 3 == 0 else 1.4)
    c.line([(cx, cy), (cx + r * 0.42, cy - r * 0.18)], INK, 3.2)
    c.line([(cx, cy), (cx - r * 0.20, cy - r * 0.46)], INK, 2.4)
    c.circle(cx, cy, 3.4, fill=GOLD_D)
    c.circle(cx - r * 0.3, cy - r * 0.35, r * 0.16, fill=WHITE, alpha=0.14)


def crate(c, x, y, w, h, base=hx("8c7350"), dark=None, seed=0):
    """Wooden crate with slats, slightly 3D."""
    rng = random.Random(seed)
    dark = dark or shade(base, 0.55)
    c.rect(x + 6, y + h - 2, w, 9, fill=VOID, alpha=0.36, radius=4)
    # top face
    c.poly([(x, y + h * 0.10), (x + w * 0.16, y), (x + w, y), (x + w * 0.88, y + h * 0.10)], fill=lighten(base, 0.18))
    # side face
    c.poly([(x + w * 0.88, y + h * 0.10), (x + w, y), (x + w, y + h), (x + w * 0.88, y + h)], fill=shade(base, 0.68))
    # front
    c.vgrad(x, y + h * 0.10, w * 0.88, h * 0.9, lighten(base, 0.04), shade(base, 0.82))
    c.rect(x, y + h * 0.10, w * 0.88, h * 0.9, outline=dark, width=2.4)
    c.poly([(x, y + h * 0.10), (x + w * 0.16, y), (x + w, y), (x + w * 0.88, y + h * 0.10)], outline=dark, width=2)
    # slats
    for i in range(1, 3):
        yy = y + h * (0.10 + 0.72 * i / 3)
        c.line([(x + 2, yy), (x + w * 0.88 - 2, yy)], dark, 2.4, alpha=0.82)
        c.line([(x + 2, yy - 2), (x + w * 0.88 - 2, yy - 2)], lighten(base, 0.3), 1.4, alpha=0.55)
    # diagonal brace
    c.poly([(x + w * 0.12, y + h * 0.16), (x + w * 0.24, y + h * 0.16), (x + w * 0.76, y + h * 0.94),
            (x + w * 0.64, y + h * 0.94)], fill=shade(base, 0.84), outline=dark, width=1.8)
    for nx, ny in [(x + w * 0.08, y + h * 0.16), (x + w * 0.8, y + h * 0.16),
                   (x + w * 0.08, y + h * 0.92), (x + w * 0.8, y + h * 0.92)]:
        c.circle(nx, ny, 2.6, fill=shade(METAL, 0.8), outline=shade(INK, 0.8), width=1.2)


def potted_plant(c, x, y, s=1.0, pot=hx("9a5e45"), leaf=GREEN):
    c.ellipse(x + 6 * s, y + 4 * s, 34 * s, 8 * s, fill=VOID, alpha=0.32)
    c.poly([(x - 22 * s, y - 38 * s), (x + 22 * s, y - 38 * s), (x + 16 * s, y + 2 * s), (x - 16 * s, y + 2 * s)],
           fill=pot, outline=shade(pot, 0.5), width=2.4 * s)
    c.rect(x - 26 * s, y - 44 * s, 52 * s, 10 * s, fill=lighten(pot, 0.12), outline=shade(pot, 0.5), width=2.2 * s, radius=3 * s)
    c.line([(x - 25 * s, y - 36 * s), (x + 25 * s, y - 36 * s)], shade(pot, 0.62), 1.8 * s)
    stems = [(-20, -62, -42, -122), (8, -66, 18, -140), (-4, -62, -14, -154), (20, -60, 42, -104)]
    for sx, sy, ex, ey in stems:
        pts = catmull([(x, y - 40 * s), (x + sx * 0.5 * s, y + sy * s), (x + ex * s, y + ey * s)], steps=7)
        c.line(pts, shade(leaf, 0.55), 4.2 * s)
        for k in (3, 5, 7):
            if k < len(pts):
                px, py = pts[k]
                c.ellipse(px + (6 if ex > 0 else -6) * s, py, 15 * s, 7 * s, fill=mix(leaf, TEAL_L, 0.2), outline=shade(leaf, 0.45), width=1.8 * s)
                c.line([(px, py), (px + (16 if ex > 0 else -16) * s, py - 2 * s)], shade(leaf, 0.6), 1.8 * s)




def classical_column(c, cx, y_top, y_bot, w, col, shadow, hi, gold=GOLD, cap_h=30, base_h=22):
    """Simple clean classical column: plinth, torus, fluted shaft, capital with volutes."""
    x0, x1 = cx - w / 2, cx + w / 2
    # shaft with soft round shading
    c.vgrad(x0, y_top + cap_h, w, y_bot - base_h - y_top - cap_h, mix(col, hi, 0.35), mix(col, shadow, 0.55), mid=col)
    c.rect(x0 + w * 0.68, y_top + cap_h, w * 0.32, y_bot - base_h - y_top - cap_h, fill=shadow, alpha=0.55)
    c.rect(x0, y_top + cap_h, w * 0.16, y_bot - base_h - y_top - cap_h, fill=hi, alpha=0.55)
    for k in range(1, 5):
        fx = x0 + w * k / 5
        c.line([(fx, y_top + cap_h + 6), (fx, y_bot - base_h - 6)], shade(col, 0.62), 2.0, alpha=0.52)
        c.line([(fx - 2.2, y_top + cap_h + 6), (fx - 2.2, y_bot - base_h - 6)], lighten(col, 0.3), 1.4, alpha=0.42)
    # capital
    c.rect(x0 - w * 0.16, y_top, w * 1.32, cap_h * 0.36, fill=hi, outline=shade(col, 0.5), width=2.2, radius=2)
    c.rect(x0 - w * 0.08, y_top + cap_h * 0.36, w * 1.16, cap_h * 0.26, fill=col, outline=shade(col, 0.5), width=2)
    c.rect(x0 - 2, y_top + cap_h * 0.62, w + 4, cap_h * 0.38, fill=shade(col, 0.9), outline=shade(col, 0.48), width=2)
    for sx in (-0.62, 0.62):
        c.circle(cx + sx * w, y_top + cap_h * 0.62, w * 0.19, fill=col, outline=shade(col, 0.46), width=2.2)
        c.circle(cx + sx * w, y_top + cap_h * 0.62, w * 0.085, fill=gold, outline=shade(GOLD_D, 0.55), width=1.6)
        c.arc(cx + sx * w, y_top + cap_h * 0.62, w * 0.13, w * 0.13, 190, 340, hi, 2.2)
    # base
    by = y_bot - base_h
    c.rect(x0 - w * 0.14, by, w * 1.28, base_h * 0.42, fill=col, outline=shade(col, 0.48), width=2.2, radius=4)
    c.rect(x0 - w * 0.26, by + base_h * 0.42, w * 1.52, base_h * 0.58, fill=mix(col, shadow, 0.22), outline=shade(col, 0.42), width=2.4, radius=2)
    c.rect(x0 - w * 0.26, by + base_h * 0.42, w * 1.52, base_h * 0.18, fill=hi, alpha=0.5)


def snow_cap(c, pts, thick=7, color=SNOW, shadow=None, alpha=1.0):
    """A soft clean snow cap following a polyline (top edge) with a rounded lower lip."""
    shadow = shadow or mix(COLD_AIR, NIGHT, 0.35)
    top = [(x, y) for x, y in pts]
    bot = []
    for i in range(len(pts) - 1, -1, -1):
        x, y = pts[i]
        bot.append((x, y + thick * (0.7 + 0.25 * math.sin(i * 1.7))))
    c.poly(top + bot, fill=color, alpha=alpha)
    c.line(bot, shadow, 2.0, alpha=0.45)


def bulb_row(c, x0, x1, y, n, r=3.2, warm=LAMP, glow_r=28, strength=0.55):
    for i in range(n):
        x = x0 + (x1 - x0) * (i / max(1, n - 1))
        c.glow(x, y, glow_r, glow_r, warm, strength, 2.0)
        c.circle(x, y, r, fill=mix(warm, WHITE, 0.5))
        c.circle(x, y - r * 0.2, r * 0.5, fill=WHITE)


# ============================================================================
# BACKGROUNDS
# ============================================================================
def bg_entrance():
    """Night theatre entrance from the street: columns, marquee, warm doors, snow, streetlamp."""
    c = Canvas(1280, 720, ss=2)
    c.vgrad(0, 0, 1280, 720, hx("050912"), hx("263a57"), mid=hx("0d1829"))
    c.glow(180, 560, 560, 300, hx("4a6588"), 0.58, 1.5)
    c.glow(1060, 530, 480, 270, hx("3a5272"), 0.46, 1.5)
    c.glow(820, 500, 430, 330, hx("6c5a50"), 0.22, 1.7)
    # stars
    rng = random.Random(101)
    for _ in range(48):
        x, y = rng.uniform(20, 1260), rng.uniform(10, 360)
        c.dot(x, y, rng.uniform(0.6, 1.7), mix(FROST, AMBIENT, rng.uniform(0.1, 0.6)), rng.uniform(0.25, 0.8))
    # distant town silhouette
    far = mix(NIGHT, COLD_AIR, 0.34)
    far_d = mix(NIGHT, COLD_AIR, 0.18)
    for (x, w, h, col) in [(-10, 130, 120, far_d), (100, 86, 86, far), (172, 138, 150, far_d),
                            (290, 82, 104, far), (1150, 96, 116, far_d), (1216, 90, 150, far)]:
        top = 600 - h
        c.rect(x, top, w, h + 20, fill=col)
        c.poly([(x - 4, top), (x + w * 0.5, top - rng.uniform(12, 26)), (x + w + 4, top)], fill=col)
        c.rect(x + w * 0.16, top - 16, w * 0.12, 18, fill=col)
        c.line([(x - 4, top), (x + w * 0.5, top - 14), (x + w + 4, top)], FROST, 3.0, alpha=0.42)
        for k in range(2):
            wx = x + w * rng.uniform(0.2, 0.7)
            wy = top + h * rng.uniform(0.3, 0.72)
            c.rect(wx, wy, 9, 12, fill=mix(LAMP, GOLD, 0.3), alpha=0.76)
    # ground / snow base
    c.vgrad(0, 592, 1280, 128, hx("c3d0de"), hx("7386a0"), mid=hx("97a9bf"))
    c.ellipse(640, 606, 760, 30, fill=hx("d8e2ec"), alpha=0.35)
    # --- side buildings ---
    # left annex
    c.vgrad(258, 160, 160, 446, hx("6c625a"), hx("3c3a40"))
    c.rect(250, 150, 170, 456, fill=hx("514c4a"))
    c.vgrad(250, 150, 170, 456, hx("6b625b"), hx("393940"))
    c.rect(240, 142, 192, 16, fill=hx("92897c"))
    c.rect(240, 142, 192, 5, fill=hx("c9c2b1"))
    for i in range(4):
        c.rect(264 + i * 40, 178, 24, 104, fill=hx("172535"), outline=hx("7b7161"), width=3, radius=2)
        c.vgrad(268 + i * 40, 182, 16, 96, hx("24384f"), hx("101b29"))
        c.line([(276 + i * 40, 180), (276 + i * 40, 282)], hx("7b7161"), 2.4)
        c.line([(266 + i * 40, 230), (286 + i * 40, 230)], hx("7b7161"), 2.4)
        c.rect(266 + i * 40, 284, 22, 4, fill=hx("b8b0a0"))
    # left poster case
    poster(c, 292, 334, 92, 118, variant=1, frame_col=hx("2a2523"))
    # left annex side glow from lamp
    c.glow(150, 380, 300, 340, LAMP, 0.34, 1.8)
    # right annex
    c.rect(1110, 176, 170, 430, fill=hx("39383e"))
    c.vgrad(1110, 176, 170, 430, hx("5f5853"), hx("313138"))
    c.rect(1098, 166, 182, 16, fill=hx("8a8176"))
    c.rect(1098, 166, 182, 5, fill=hx("c2bbab"))
    for i in range(3):
        c.rect(1128 + i * 48, 204, 28, 108, fill=hx("142231"), outline=hx("746b5e"), width=3, radius=2)
        c.vgrad(1132 + i * 48, 208, 20, 100, hx("20344b"), hx("0d1825"))
        c.line([(1142 + i * 48, 206), (1142 + i * 48, 310)], hx("746b5e"), 2.4)
        c.line([(1130 + i * 48, 256), (1154 + i * 48, 256)], hx("746b5e"), 2.4)
    poster(c, 1168, 350, 78, 102, variant=2, frame_col=hx("292422"))
    # --- main facade body ---
    c.rect(390, 146, 746, 456, fill=hx("8d8272"))
    c.vgrad(390, 146, 746, 456, hx("6f665c"), hx("857661"), mid=hx("a2957d"))
    # warm wash from entrance lights
    c.glow(760, 500, 440, 330, hx("ffb968"), 0.34, 1.7)
    c.glow(760, 380, 310, 210, hx("ffc879"), 0.24, 1.8)
    # stone joints (subtle, large, no noise)
    for yy in (250, 330, 420, 510):
        c.line([(400, yy), (1126, yy)], hx("655d52"), 2.0, alpha=0.42)
        c.line([(400, yy + 2.5), (1126, yy + 2.5)], hx("c0b396"), 1.4, alpha=0.25)
    for xx in range(430, 1120, 90):
        c.line([(xx, 212), (xx, 560)], hx("655d52"), 1.8, alpha=0.28)
    # corner pilasters
    for px in (392, 1104):
        c.rect(px, 150, 34, 446, fill=hx("a89a80"), outline=hx("5c554b"), width=2.4)
        c.rect(px + 5, 158, 7, 432, fill=hx("d2c3a3"), alpha=0.6)
        c.rect(px + 24, 158, 8, 432, fill=hx("6e6559"), alpha=0.65)
        for yy in (212, 300, 388, 476, 552):
            c.rect(px - 3, yy, 40, 9, fill=hx("c3b596"), outline=hx("5c554b"), width=1.8)
    # --- pediment ---
    c.poly([(382, 152), (756, 34), (1136, 152)], fill=hx("b7a685"), outline=hx("544d45"), width=3)
    c.poly([(414, 146), (756, 50), (1104, 146)], fill=hx("8e826e"))
    c.poly([(436, 142), (756, 64), (1078, 142)], fill=hx("a5967c"))
    # rake cornice shadow
    c.line([(392, 150), (756, 37), (1130, 150)], hx("d8c7a2"), 7.0)
    c.line([(392, 155), (756, 43), (1130, 155)], hx("5a5249"), 4.0, alpha=0.7)
    # tympanum medallion: gold wreath + star
    c.circle(756, 106, 35, fill=hx("6e6455"), outline=GOLD_D, width=5)
    c.circle(756, 106, 27, fill=hx("4f4a42"), outline=GOLD, width=2.6)
    for k in range(12):
        ang = math.pi * 2 * k / 12 - math.pi / 2
        xx, yy = 756 + math.cos(ang) * 36, 106 + math.sin(ang) * 36
        c.ellipse(xx, yy, 6.5, 3.6, fill=GOLD, outline=GOLD_D, width=1.2)
        c.ellipse(xx, yy, 7.0, 4.0, fill=None, outline=None)
    # simple star
    star = []
    for k in range(10):
        ang = -math.pi / 2 + math.pi * 2 * k / 10
        rr = 14 if k % 2 == 0 else 6.2
        star.append((756 + math.cos(ang) * rr, 106 + math.sin(ang) * rr))
    c.poly(star, fill=mix(GOLD, LAMP, 0.4), outline=GOLD_D, width=1.8)
    # snow on pediment slopes
    snow_cap(c, [(386, 149), (756, 33), (1128, 149)], 9, color=SNOW)
    snow_cap(c, [(386, 149), (756, 33), (1128, 149)], 3, color=WHITE)
    # --- entablature ---
    c.rect(374, 148, 772, 64, fill=hx("a99b80"), outline=hx("544d45"), width=3)
    c.rect(374, 148, 772, 14, fill=hx("cdbd9c"), outline=hx("544d45"), width=2)
    c.rect(374, 162, 772, 5, fill=hx("665d50"))
    c.rect(382, 172, 756, 30, fill=hx("958872"))
    c.text(760, 187, "ДРАМАТИЧЕСКИЙ ТЕАТР", 17, hx("3a332b"), font="serif", spacing=3.4)
    c.line([(474, 191), (510, 191)], GOLD_D, 2)
    c.line([(1010, 191), (1046, 191)], GOLD_D, 2)
    # dentils
    for xx in range(388, 1132, 22):
        c.rect(xx, 202, 12, 9, fill=hx("c5b593"), outline=hx("5c5448"), width=1.4)
    c.rect(360, 208, 800, 14, fill=hx("b6a684"), outline=hx("544d45"), width=2.6)
    c.rect(360, 208, 800, 4, fill=hx("e0cfa9"))
    c.rect(360, 218, 800, 5, fill=hx("5e574d"))
    # --- wall recess behind columns ---
    c.vgrad(410, 222, 700, 342, hx("4c4640"), hx("6c6151"), mid=hx("5a5248"))
    # door surround
    c.rect(676, 372, 168, 200, fill=hx("3f342c"), outline=hx("2a231e"), width=3)
    c.rect(686, 382, 148, 188, fill=hx("2a211b"), outline=GOLD_D, width=3)
    # tall light above door
    c.text(760, 352, "ВХОД", 11, hx("d8b06a"), font="sans", spacing=3.2, alpha=0.85)
    # warm glass door
    c.vgrad(696, 398, 128, 164, hx("ffd591"), hx("c87c32"), mid=hx("f2aa52"))
    c.glow(760, 470, 168, 170, hx("ffc478"), 0.68, 1.8)
    c.glow(760, 470, 70, 100, hx("ffe1ac"), 0.6, 1.8)
    # door mullions / panels
    c.line([(760, 398), (760, 562)], hx("2b2019"), 8)
    c.line([(763.5, 398), (763.5, 562)], hx("d8a85a"), 2.0, alpha=0.7)
    c.line([(696, 432), (824, 432)], hx("2b2019"), 7)
    c.line([(696, 500), (824, 500)], hx("2b2019"), 6)
    c.rect(696, 398, 128, 164, outline=hx("2b2019"), width=7)
    # glass reflections: diagonal clean bands
    c.poly([(704, 406), (728, 406), (708, 556), (696, 556)], fill=hx("fff2d0"), alpha=0.18)
    c.poly([(774, 406), (786, 406), (768, 556), (756, 556)], fill=hx("fff2d0"), alpha=0.13)
    # door handles
    for hx_ in (738, 782):
        c.rect(hx_ - 3, 470, 6, 32, fill=hx("3a2a1e"), radius=3)
        c.circle(hx_, 477, 6, fill=GOLD, outline=GOLD_D, width=1.8)
    # transom
    c.rect(696, 382, 128, 16, fill=hx("3a2c22"), outline=hx("201811"), width=3)
    c.text(760, 390, "ОСНОВНОЙ ВХОД", 7.5, GOLD, font="sans", spacing=1.6)
    # --- columns ---
    colc = hx("b9aa8a")
    for cx_ in (488, 578, 668, 852, 942, 1032):
        classical_column(c, cx_, 218, 562, 42, colc, hx("5f5a55"), hx("e6d5ae"))
        # base snow
        c.ellipse(cx_ - 12, 560, 28, 8, fill=SNOW, alpha=0.92)
    # wall lanterns on outer columns
    wall_sconce(c, 444, 330, s=0.85, glow_r=140, strength=0.42)
    wall_sconce(c, 1076, 330, s=0.85, glow_r=140, strength=0.42)
    # --- marquee canopy ---
    # top slab (snowy)
    c.poly([(540, 332), (980, 332), (1002, 346), (518, 346)], fill=hx("6d665c"), outline=hx("322e29"), width=2.6)
    c.poly([(518, 346), (1002, 346), (982, 360), (538, 360)], fill=hx("c8b791"), outline=hx("4c443a"), width=2.4)
    snow_cap(c, [(540, 334), (980, 334)], 8, color=SNOW)
    snow_cap(c, [(540, 334), (980, 334)], 2.5, color=WHITE)
    # underside warm
    c.vgrad(548, 392, 424, 22, hx("ffc473"), hx("6a4526"))
    c.glow(760, 408, 250, 54, hx("ffc070"), 0.7, 1.6)
    # fascia
    c.rect(530, 352, 460, 44, fill=hx("5b2730"), outline=hx("2a1a1a"), width=3, radius=2)
    c.vgrad(534, 356, 452, 36, hx("7c3440"), hx("4a1f28"))
    c.rect(534, 356, 452, 36, outline=GOLD_D, width=2.2, radius=1)
    c.line([(538, 360), (982, 360)], GOLD, 2.2, alpha=0.85)
    c.line([(538, 388), (982, 388)], GOLD_D, 2.2)
    # sign: shadow then gold letters
    c.text(762, 376, "ТЕАТР", 38, hx("2a1318"), font="serif", spacing=11)
    c.text(760, 373, "ТЕАТР", 38, mix(GOLD, LAMP, 0.46), font="serif", spacing=11)
    c.text(760, 371.5, "ТЕАТР", 38, mix(GOLD, WHITE, 0.35), font="serif", spacing=11, alpha=0.25)
    # star ornaments on fascia
    for sx in (558, 962):
        star = []
        for k in range(10):
            ang = -math.pi / 2 + math.pi * 2 * k / 10
            rr = 9 if k % 2 == 0 else 4.2
            star.append((sx + math.cos(ang) * rr, 374 + math.sin(ang) * rr))
        c.poly(star, fill=mix(GOLD, LAMP, 0.4))
    # bulbs along canopy top and bottom edges
    bulb_row(c, 548, 972, 335, 17, r=2.6, glow_r=22, strength=0.55)
    bulb_row(c, 544, 976, 398, 19, r=3.0, glow_r=26, strength=0.62)
    # hanging globes under the marquee
    for hx_ in (640, 760, 880):
        c.line([(hx_, 398), (hx_, 420)], hx("2b211b"), 3.2)
        c.glow(hx_, 428, 62, 58, LAMP, 0.62, 2.0)
        c.circle(hx_, 426, 10, fill=mix(LAMP, WHITE, 0.55), outline=GOLD_D, width=2)
        c.circle(hx_, 423, 5, fill=WHITE)
    # --- steps ---
    steps = [(574, 566, 948, 580, hx("b3a487")), (560, 580, 962, 598, hx("a5967c")),
             (540, 598, 982, 620, hx("93866f")), (516, 620, 1006, 648, hx("7e7567"))]
    for (x0, y0, x1, y1, col) in steps:
        c.poly([(x0, y0), (x1, y0), (x1 + 10, y1), (x0 - 10, y1)], fill=col, outline=hx("3d3832"), width=2.4)
        c.line([(x0 + 4, y0 + 3), (x1 - 4, y0 + 3)], lighten(col, 0.32), 2.6, alpha=0.75)
        c.line([(x0 - 6, y1 + 2), (x1 + 6, y1 + 2)], hx("3d3832"), 3.0, alpha=0.55)
    # snow on outer steps
    c.poly([(520, 620), (598, 620), (604, 648), (514, 648)], fill=SNOW, alpha=0.86)
    c.poly([(932, 620), (1002, 620), (1010, 648), (930, 648)], fill=SNOW, alpha=0.86)
    c.poly([(548, 600), (598, 600), (602, 620), (542, 620)], fill=SNOW, alpha=0.8)
    c.poly([(936, 600), (986, 600), (994, 620), (934, 620)], fill=SNOW, alpha=0.8)
    c.poly([(580, 582), (612, 582), (616, 598), (574, 598)], fill=SNOW, alpha=0.72)
    c.poly([(920, 582), (952, 582), (958, 598), (918, 598)], fill=SNOW, alpha=0.72)
    # light spill from door onto steps
    c.soft_poly([(696, 566), (824, 566), (936, 700), (584, 700)], hx("ffc172"), 0.20, 16)
    c.glow(760, 640, 250, 92, hx("ffc270"), 0.42, 1.7)
    # --- foreground snow ---
    c.vgrad(0, 642, 1280, 78, hx("aebdcc"), hx("5c6f89"), mid=hx("8496ad"))
    c.poly([(0, 654), (120, 636), (300, 646), (470, 630), (620, 650), (760, 642), (920, 654), (1100, 636),
            (1280, 650), (1280, 720), (0, 720)], fill=hx("c0cdda"))
    c.poly([(0, 672), (190, 658), (360, 676), (540, 664), (700, 686), (860, 672), (1020, 690), (1180, 674),
            (1280, 682), (1280, 720), (0, 720)], fill=hx("d3dde8"))
    c.poly([(0, 700), (260, 688), (500, 704), (760, 696), (1000, 710), (1280, 698), (1280, 720), (0, 720)], fill=hx("8fa2b8"), alpha=0.72)
    # cold snow shadows
    c.ellipse(470, 646, 160, 16, fill=hx("6a7d95"), alpha=0.45)
    c.ellipse(1010, 648, 170, 15, fill=hx("6a7d95"), alpha=0.45)
    # footprints toward the doors
    for i, (fx, fy, ang) in enumerate([(590, 686, -12), (618, 674, -10), (648, 664, -8), (676, 656, -6)]):
        c.ellipse(fx, fy, 12, 5.2, fill=hx("7c8ea3"), alpha=0.62)
        c.ellipse(fx + 3, fy + 1.6, 11, 4.2, fill=hx("e8eef5"), alpha=0.75)
    # --- streetlamp (left) ---
    c.glow(148, 300, 260, 230, LAMP, 0.6, 1.8)
    c.glow(148, 300, 92, 92, mix(LAMP, WHITE, 0.45), 0.62, 2.0)
    # post
    c.rect(142, 330, 12, 320, fill=hx("2e2a28"), outline=hx("161514"), width=2.4, radius=2)
    c.rect(145, 330, 3, 316, fill=hx("7c6d5c"), alpha=0.8)
    c.poly([(128, 642), (168, 642), (158, 670), (138, 670)], fill=hx("35302c"), outline=hx("161514"), width=2.4)
    c.rect(118, 668, 60, 12, fill=hx("3d3732"), outline=hx("161514"), width=2.4, radius=3)
    c.rect(124, 640, 44, 8, fill=hx("4a433c"), outline=hx("161514"), width=2)
    # scroll bracket
    c.arc(148, 344, 20, 18, 0, 180, hx("4a4038"), 5)
    c.arc(148, 332, 12, 10, 0, 180, hx("6d5c48"), 3)
    # lantern
    c.poly([(124, 336), (172, 336), (166, 298), (130, 298)], fill=hx("2b2623"), outline=hx("131211"), width=3)
    c.poly([(128, 332), (168, 332), (161, 304), (135, 304)], fill=mix(LAMP, WHITE, 0.42), outline=GOLD_D, width=2.4)
    c.poly([(131, 318), (165, 318), (161, 304), (135, 304)], fill=mix(LAMP, WHITE, 0.72))
    c.line([(148, 300), (148, 334)], hx("3a2e22"), 3.2)
    c.poly([(120, 298), (176, 298), (164, 286), (132, 286)], fill=hx("2c2724"), outline=hx("131211"), width=2.6)
    c.rect(142, 272, 12, 18, fill=hx("2c2724"), outline=hx("131211"), width=2)
    c.circle(148, 268, 7, fill=hx("3a332e"), outline=hx("131211"), width=2.4)
    snow_cap(c, [(130, 285), (164, 285)], 5, color=SNOW)
    snow_cap(c, [(140, 270), (156, 270)], 4, color=SNOW)
    # warm pool on the snow under lamp
    c.glow(148, 660, 240, 74, LAMP, 0.58, 1.8)
    c.ellipse(148, 690, 150, 22, fill=hx("ffca80"), alpha=0.22)
    # --- bare tree silhouette, far left (kept clear of the lantern) ---
    trunk = [(4, 650), (26, 500), (22, 380), (34, 300)]
    c.line(catmull(trunk, steps=10), hx("171b23"), 14)
    bonds = [[(28, 440), (60, 388), (82, 352), (98, 312)],
             [(24, 400), (48, 336), (64, 290), (74, 244)],
             [(36, 318), (20, 260), (10, 210)],
             [(70, 388), (92, 414), (114, 424)],
             [(30, 500), (58, 474), (86, 466)]]
    for b in bonds:
        c.line(catmull(b, steps=9), hx("191d25"), 6)
        c.line(catmull([(p[0], p[1] - 2) for p in b], steps=9), FROST, 2.2, alpha=0.4)
    c.ellipse(97, 310, 13, 7, fill=SNOW, alpha=0.85)
    c.ellipse(74, 242, 11, 6, fill=SNOW, alpha=0.82)
    # --- snow piles at the facade base ---
    for (px, py, rx, ry) in [(432, 596, 60, 16), (530, 602, 44, 12), (660, 598, 32, 10), (860, 598, 32, 10),
                              (990, 602, 46, 12), (1082, 596, 58, 16)]:
        c.ellipse(px, py, rx, ry, fill=hx("e4ecf4"))
        c.ellipse(px - rx * 0.15, py + ry * 0.35, rx * 0.85, ry * 0.72, fill=hx("a7b9cc"))
    # final snowfall
    snowfall(c, 120, seed=77, x0=-10, y0=20, x1=1290, y1=680, size=(0.8, 3.4), alpha=0.8, wind=1.2)
    c.glow(148, 300, 340, 300, LAMP, 0.18, 1.7)
    return finish_bg(c, strength=0.62, start=0.4, end=1.08, top_fade=0.24, bottom_fade=0.3)




def coat_hanging(c, x, ytop, ybot, w, col, style=0, tag=None):
    """A coat on a hanger (front view), clean flat shapes with two-tone shading."""
    dark = shade(col, 0.55)
    lite = lighten(col, 0.24)
    # hanger hook
    c.arc(x, ytop - 9, 7, 8, 200, 20, hx("8b6a2d"), 3.0)
    c.line([(x - w * 0.34, ytop + 2), (x, ytop - 5), (x + w * 0.34, ytop + 2)], hx("8b6a2d"), 3.0)
    # sleeves/body silhouette
    pts = [(x - w * 0.30, ytop + 4), (x - w * 0.44, ytop + 20), (x - w * 0.54, ytop + 82),
           (x - w * 0.46, ybot - 8), (x - w * 0.40, ybot), (x + w * 0.40, ybot),
           (x + w * 0.46, ybot - 8), (x + w * 0.54, ytop + 82), (x + w * 0.44, ytop + 20),
           (x + w * 0.30, ytop + 4), (x, ytop - 2)]
    c.poly(catmull(pts, closed=True, steps=8), fill=col, outline=shade(col, 0.36), width=2.4)
    # right-side shade
    c.poly([(x + w * 0.1, ytop + 8), (x + w * 0.34, ytop + 8), (x + w * 0.48, ytop + 84),
            (x + w * 0.42, ybot - 2), (x + w * 0.12, ybot - 2)], fill=dark, alpha=0.42)
    # left rim light
    c.line([(x - w * 0.36, ytop + 22), (x - w * 0.46, ytop + 80), (x - w * 0.40, ybot - 8)], lite, 4.0, alpha=0.65)
    # front opening / lapels
    c.line([(x - w * 0.1, ytop + 8), (x, ytop + 52), (x - w * 0.16, ytop + 66)], dark, 3.0, alpha=0.75)
    c.line([(x + w * 0.1, ytop + 8), (x, ytop + 52), (x + w * 0.16, ytop + 66)], dark, 3.0, alpha=0.75)
    c.line([(x, ytop + 52), (x, ybot)], dark, 2.6, alpha=0.65)
    if style % 3 == 0:
        # belt
        c.rect(x - w * 0.42, ytop + 112, w * 0.84, 12, fill=dark, alpha=0.85, radius=3)
        c.rect(x - 7, ytop + 111, 14, 14, fill=GOLD, outline=GOLD_D, width=1.6, radius=2)
    elif style % 3 == 1:
        # big buttons
        for k in range(3):
            c.circle(x, ytop + 82 + k * 26, 4.2, fill=lighten(GOLD, 0.1), outline=shade(GOLD_D, 0.7), width=1.4)
    else:
        # scarf tucked in
        c.poly([(x - w * 0.2, ytop + 8), (x + w * 0.2, ytop + 8), (x + w * 0.08, ytop + 48), (x - w * 0.08, ytop + 48)],
               fill=mix(col, CREAM, 0.55), outline=shade(col, 0.4), width=2)
    # pocket
    c.line([(x - w * 0.32, ytop + 118), (x - w * 0.12, ytop + 118)], dark, 2.2, alpha=0.7)
    if tag is not None:
        c.line([(x + w * 0.28, ytop + 70), (x + w * 0.34, ytop + 88)], GOLD_D, 2.0)
        c.rect(x + w * 0.28, ytop + 86, 22, 28, fill=PAPER, outline=PAPER_D, width=1.6, radius=2)
        c.text(x + w * 0.28 + 11, ytop + 100, str(tag), 13, INK, font="sans", anchor="mm")


def table_lamp(c, x, y, s=1.0, shade_col=hx("4e6b4e"), warm=LAMP, glow_r=170, strength=0.55):
    """Small desk/counter lamp; (x,y) is the base bottom centre."""
    ly = y - 66 * s
    c.glow(x, ly + 8 * s, glow_r, glow_r * 0.8, warm, strength, 1.9)
    c.ellipse(x + 2 * s, y + 2 * s, 26 * s, 7 * s, fill=VOID, alpha=0.32)
    c.ellipse(x, y, 23 * s, 7 * s, fill=BRASS, outline=shade(BRASS, 0.45), width=2.2 * s)
    c.rect(x - 4 * s, y - 32 * s, 8 * s, 32 * s, fill=BRASS, outline=shade(BRASS, 0.45), width=2 * s)
    c.ellipse(x, y - 34 * s, 7 * s, 4 * s, fill=lighten(BRASS, 0.25))
    # shade
    c.poly([(x - 34 * s, ly + 6 * s), (x - 22 * s, ly - 20 * s), (x + 22 * s, ly - 20 * s), (x + 34 * s, ly + 6 * s)],
           fill=shade(shade_col, 0.84), outline=shade(shade_col, 0.42), width=2.6 * s)
    c.poly([(x - 29 * s, ly + 3 * s), (x - 20 * s, ly - 16 * s), (x - 4 * s, ly - 16 * s), (x - 10 * s, ly + 3 * s)],
           fill=lighten(shade_col, 0.32), alpha=0.65)
    c.ellipse(x, ly + 5 * s, 34 * s, 7 * s, fill=mix(warm, WHITE, 0.35), outline=shade(shade_col, 0.45), width=2.4 * s)
    c.ellipse(x, ly + 6 * s, 23 * s, 4 * s, fill=mix(warm, WHITE, 0.72))
    c.line([(x - 24 * s, ly - 20 * s), (x + 24 * s, ly - 20 * s)], lighten(shade_col, 0.44), 2.4 * s)


# ----------------------------------------------------------------------------
# LOBBY / WARDROBE
# ----------------------------------------------------------------------------
def bg_lobby():
    """Vestibule & cloakroom: coat rail, counter, mirror, doors to the foyer."""
    c = Canvas(1280, 720, ss=2)
    room = Room(vy=350, half=210)
    bx0, bx1, by0, by1 = room.bx0, room.bx1, room.by0, room.by1
    # ceiling
    c.grad_poly([(0, 0), (1280, 0), (bx1, by0), (bx0, by0)], hx("2a2620"), hx("6a5a45"), mid=hx("443b30"))
    c.rect(0, 0, 1280, 16, fill=hx("1c1916"))
    for t in (0.22, 0.48, 0.74):
        c.poly(room.ceil_quad(0.0, 1.0, t, t + 0.025), fill=hx("332c25"))
        c.line([room.ceil_pt(0, t), room.ceil_pt(1, t)], hx("7a6a53"), 2.2, alpha=0.5)
    # side walls base
    for side in ("L", "R"):
        c.grad_poly(room.side_quad(side, 0, 1, 0, 1), hx("a8936e"), hx("6f604b"), mid=hx("93805f"))
        c.poly(room.side_quad(side, 0, 1, 0.64, 1.0), fill=hx("294852"))
        c.poly(room.side_quad(side, 0, 1, 0.64, 0.665), fill=GOLD_D)
        c.poly(room.side_quad(side, 0, 1, 0.665, 0.69), fill=hx("4f747c"))
        c.poly(room.side_quad(side, 0, 1, 0.955, 1.0), fill=hx("1d2c30"))
        for t in (0.2, 0.45, 0.7, 0.92):
            c.line([room.side_pt(side, t, 0.69), room.side_pt(side, t, 0.955)], hx("1c343b"), 3.0, alpha=0.8)
            c.line([room.side_pt(side, t + 0.012, 0.69), room.side_pt(side, t + 0.012, 0.955)], hx("4d737b"), 1.6, alpha=0.55)
    # back wall
    c.grad_poly(room.back_quad(0, 1, 0, 0.64), hx("b6a079"), hx("7c6b52"), mid=hx("99845f"))
    c.poly(room.back_quad(0, 1, 0.64, 1.0), fill=hx("2b4b55"))
    c.poly(room.back_quad(0, 1, 0.64, 0.665), fill=GOLD_D)
    c.poly(room.back_quad(0, 1, 0.665, 0.69), fill=hx("51767e"))
    c.poly(room.back_quad(0, 1, 0.955, 1.0), fill=hx("1c2b2f"))
    for u in (0.16, 0.32, 0.68, 0.84):
        c.line([room.back_pt(u, 0.69), room.back_pt(u, 0.955)], hx("1c343b"), 2.6, alpha=0.75)
    # wall moulding frame
    c.rect(bx0 + 16, by0 + 12, bx1 - bx0 - 32, by1 - by0 - 24, outline=hx("c9b487"), width=2.4, alpha=0.35)
    # doors to the foyer (warm)
    dx0, dx1, dy0, dy1 = 566, 714, 300, 572
    c.rect(dx0 - 18, dy0 - 26, dx1 - dx0 + 36, dy1 - dy0 + 40, fill=hx("3a2f25"), outline=hx("1e1813"), width=3)
    c.rect(dx0 - 12, dy0 - 20, dx1 - dx0 + 24, dy1 - dy0 + 30, fill=hx("4a3b2d"), outline=GOLD_D, width=2.4)
    # glowing glass double doors
    c.vgrad(dx0, dy0, dx1 - dx0, dy1 - dy0, hx("ffd79a"), hx("d7873d"), mid=hx("f4ac58"))
    c.glow(640, 440, 200, 200, hx("ffc37a"), 0.62, 1.8)
    c.glow(640, 440, 90, 120, hx("ffe3b0"), 0.62, 1.8)
    c.line([(640, dy0), (640, dy1)], hx("2a2018"), 10)
    c.line([(643.5, dy0), (643.5, dy1)], hx("e3b467"), 2.2, alpha=0.65)
    c.rect(dx0, dy0, dx1 - dx0, 34, fill=hx("33281f"), outline=hx("1d1712"), width=3)
    c.line([(dx0, dy0 + 34), (dx1, dy0 + 34)], hx("1d1712"), 7)
    c.rect(dx0, dy0, dx1 - dx0, dy1 - dy0, outline=hx("30251d"), width=8)
    for k in range(2):
        xx = dx0 + 26 + k * 74
        c.rect(xx, dy0 + 56, 48, 184, outline=hx("3a2b20"), width=5, radius=3)
        c.vgrad(xx + 5, dy0 + 61, 38, 174, hx("ffe0ac"), hx("ef9f49"), alpha=0.55)
    # foyer door glass highlights
    c.poly([(dx0 + 12, dy0 + 44), (dx0 + 38, dy0 + 44), (dx0 + 20, dy1 - 8), (dx0 + 6, dy1 - 8)], fill=WHITE, alpha=0.16)
    c.poly([(dx0 + 86, dy0 + 44), (dx0 + 104, dy0 + 44), (dx0 + 84, dy1 - 8), (dx0 + 68, dy1 - 8)], fill=WHITE, alpha=0.11)
    # brass handles
    for hx_ in (622, 658):
        c.rect(hx_ - 3.5, 458, 7, 38, fill=hx("3a2a1e"), radius=3.5)
        c.circle(hx_, 466, 7, fill=GOLD, outline=GOLD_D, width=2)
    # transom sign
    c.rect(602, 272, 76, 26, fill=hx("1f2f33"), outline=GOLD_D, width=2.4, radius=3)
    c.text(640, 285, "ФОЙЕ", 15, mix(GOLD, LAMP, 0.3), font="sans", spacing=3.0)
    # back wall sconces
    wall_sconce(c, bx0 + 60, 238, s=0.8, glow_r=120, strength=0.36)
    wall_sconce(c, bx1 - 60, 238, s=0.8, glow_r=120, strength=0.36)
    # --- left coat rail + coats ---
    rail_l = [room.side_pt("L", t, 0.35) for t in (0.04, 0.3, 0.6, 0.95)]
    c.line(catmull(rail_l, steps=6), hx("6f542f"), 7.0)
    c.line(catmull([(p[0], p[1] - 2.5) for p in rail_l], steps=6), GOLD, 2.4, alpha=0.8)
    # shelf above rail
    c.poly(room.side_quad("L", 0.05, 0.96, 0.24, 0.27), fill=hx("2f231b"))
    c.poly(room.side_quad("L", 0.05, 0.96, 0.27, 0.285), fill=hx("7e5f3c"))
    c.line([room.side_pt("L", 0.05, 0.24), room.side_pt("L", 0.96, 0.24)], hx("b48c54"), 2.2, alpha=0.7)
    coat_cols = [hx("b08a56"), hx("7b2b30"), hx("5b6647"), hx("2c3f56"), hx("c6b48e"), hx("34545a")]
    for i, t in enumerate((0.16, 0.28, 0.40, 0.53, 0.66, 0.79, 0.9)):
        px, py = room.side_pt("L", t, 0.345)
        sc = 0.46 + (1 - t) * 0.62
        w = 68 * sc
        top = py + 6
        bot = py + 220 * sc
        coat_hanging(c, px + 2, top, bot, w, coat_cols[i % len(coat_cols)], style=i, tag=11 + i)
        # peg
        c.circle(px, py, 5.5 * sc, fill=BRASS, outline=hx("3a2b1c"), width=2)
    # small shelf items above rail (hat boxes / folded umbrellas)
    c.rect(room.side_pt("L", 0.55, 0.24)[0], room.side_pt("L", 0.55, 0.09)[1], 62, 44, fill=hx("7c5b43"), outline=hx("33251c"), width=2.4, radius=4)
    c.rect(room.side_pt("L", 0.72, 0.24)[0], room.side_pt("L", 0.72, 0.12)[1], 46, 33, fill=hx("34545a"), outline=hx("1c2c30"), width=2.2, radius=3)
    c.line([(room.side_pt("L", 0.55, 0.24)[0] + 4, room.side_pt("L", 0.55, 0.2)[1]), (room.side_pt("L", 0.55, 0.24)[0] + 58, room.side_pt("L", 0.55, 0.2)[1])], GOLD, 2.4, alpha=0.6)
    # bench under the coats
    c.ellipse(190, 668, 190, 22, fill=VOID, alpha=0.4)
    c.rect(42, 590, 322, 34, fill=hx("2f241c"), outline=hx("191310"), width=3, radius=8)
    c.rect(52, 570, 300, 30, fill=hx("7a2c33"), outline=hx("3a161a"), width=2.6, radius=10)
    c.rect(58, 573, 288, 12, fill=hx("a3464d"), radius=6, alpha=0.7)
    for bx_ in (72, 310):
        c.rect(bx_, 606, 18, 60, fill=hx("2c2119"), outline=hx("16110d"), width=2.4, radius=3)
    c.rect(48, 646, 310, 9, fill=hx("3a2b20"), outline=hx("17120e"), width=2)
    # --- right side: hanging sign, mirror, counter ---
    # sign chains + board
    c.line([(1030, 0), (1030, 122)], hx("4a3a28"), 3)
    c.line([(1186, 0), (1186, 122)], hx("4a3a28"), 3)
    c.rect(1004, 118, 208, 48, fill=hx("1e3238"), outline=GOLD_D, width=3, radius=4)
    c.rect(1010, 124, 196, 36, outline=GOLD, width=1.8, radius=2)
    c.text(1108, 142, "ГАРДЕРОБ", 21, mix(GOLD, LAMP, 0.35), font="serif", spacing=3.4)
    # oval mirror in gilded frame
    mx, my, mrx, mry = 1112, 286, 94, 112
    c.ellipse(mx + 5, my + 7, mrx + 14, mry + 16, fill=VOID, alpha=0.34)
    c.ellipse(mx, my, mrx + 12, mry + 14, fill=GOLD, outline=hx("5e451e"), width=3.2)
    c.ellipse(mx, my, mrx + 5, mry + 7, fill=lighten(GOLD, 0.32), outline=GOLD_D, width=2.4)
    c.ellipse(mx, my, mrx, mry, fill=hx("5c4a3c"), outline=hx("4a3828"), width=2.4)
    c.ellipse(mx, my + 6, mrx - 6, mry - 8, fill=hx("7c6a56"))
    c.vgrad(mx - mrx + 8, my - mry + 10, 2 * mrx - 16, 2 * mry - 20, hx("bfa77e"), hx("4c3d30"), alpha=0.9)
    # reflection: blurry warm lamps and a coat silhouette
    c.glow(mx - 24, my - 34, 48, 42, LAMP, 0.7, 1.8)
    c.circle(mx - 24, my - 34, 9, fill=mix(LAMP, WHITE, 0.5))
    c.ellipse(mx + 28, my + 38, 34, 58, fill=hx("2f2024"), alpha=0.8)
    c.ellipse(mx + 28, my - 2, 17, 21, fill=hx("3c2c2a"))
    c.ellipse(mx + 28, my + 2, 12, 15, fill=hx("c9a17e"), alpha=0.85)
    c.poly([(mx - 74, my - 82), (mx - 30, my - 94), (mx - 84, my + 42), (mx - 96, my + 20)], fill=WHITE, alpha=0.13)
    c.ellipse(mx - 20, my - 48, 34, 17, fill=GOLD, alpha=0.3, outline=GOLD_D, width=2)
    c.ellipse(mx, my, mrx + 12, mry + 14, outline=hx("ffe1a0"), width=1.8, alpha=0.35)
    # counter shadow
    c.ellipse(1090, 662, 250, 26, fill=VOID, alpha=0.46)
    # counter body (wood panels, brass rail)
    c.rect(896, 486, 420, 176, fill=hx("4a3525"), outline=hx("221811"), width=3.4)
    c.vgrad(896, 486, 420, 176, hx("7a5735"), hx("3d2b1e"))
    for i in range(3):
        px = 910 + i * 134
        c.rect(px, 502, 118, 118, fill=hx("5a4029"), outline=hx("2e2117"), width=2.6, radius=5)
        c.rect(px + 8, 510, 102, 102, outline=hx("8a6740"), width=2.0, radius=3, alpha=0.8)
        c.rect(px + 20, 520, 34, 60, fill=hx("6a4a2e"), alpha=0.5, radius=3)
        c.arc(px + 59, 598, 9, 9, 180, 360, GOLD, 3.0)
    c.rect(906, 626, 400, 28, fill=hx("3a2a1d"), outline=hx("1c140f"), width=2.4)
    c.rect(906, 626, 400, 8, fill=hx("6b4d30"))
    c.line([(906, 644), (1306, 644)], GOLD, 5.0)
    c.line([(906, 641), (1306, 641)], lighten(GOLD, 0.4), 1.8, alpha=0.8)
    # counter top slab
    c.poly([(870, 470), (1310, 470), (1310, 492), (890, 492)], fill=hx("3a2a1c"), outline=hx("1c140f"), width=3)
    c.poly([(872, 464), (1310, 464), (1310, 476), (876, 476)], fill=hx("a17c4f"), outline=hx("4a3525"), width=2.6)
    c.line([(880, 467), (1308, 467)], hx("e0bd83"), 2.6, alpha=0.8)
    c.poly([(886, 476), (1310, 476), (1310, 486), (890, 486)], fill=hx("6b4d30"))
    # receipt stand
    c.ellipse(928, 466, 20, 6, fill=VOID, alpha=0.3)
    c.ellipse(928, 460, 17, 5.5, fill=BRASS, outline=hx("4a3520"), width=2)
    c.rect(925, 420, 6, 40, fill=BRASS, outline=hx("4a3520"), width=1.8)
    c.rect(910, 412, 36, 10, fill=hx("3a2b1d"), outline=hx("1c140f"), width=2, radius=2)
    c.poly([(914, 414), (942, 414), (946, 436), (916, 438)], fill=PAPER, outline=PAPER_D, width=1.8)
    c.line([(919, 420), (939, 420)], INK, 1.5, alpha=0.6)
    c.line([(920, 425), (937, 425)], INK, 1.5, alpha=0.5)
    c.line([(921, 430), (934, 430)], INK, 1.5, alpha=0.4)
    c.text(929, 433, "№ 17", 7.5, BURGUNDY, font="sans", anchor="mm")
    # call bell
    c.ellipse(1000, 466, 17, 7, fill=VOID, alpha=0.32)
    c.ellipse(1000, 459, 16, 7, fill=hx("3a2b1d"), outline=hx("1a130e"), width=2)
    c.pieslice_path = None
    c.poly([(986, 458), (990, 447), (1000, 442), (1010, 447), (1014, 458)], fill=GOLD, outline=GOLD_D, width=2)
    c.circle(1000, 441, 4.4, fill=lighten(GOLD, 0.25), outline=GOLD_D, width=1.6)
    c.ellipse(995, 450, 5, 3, fill=WHITE, alpha=0.5)
    # table lamp on the counter
    table_lamp(c, 1030, 464, s=1.12, shade_col=hx("3f5b4c"), glow_r=170, strength=0.46)
    # stack of tags / forms on counter right
    c.rect(1148, 450, 72, 16, fill=PAPER_D, outline=hx("6e6352"), width=2, radius=1)
    c.rect(1152, 446, 70, 14, fill=PAPER, outline=hx("6e6352"), width=2, radius=1)
    c.rect(1160, 440, 68, 12, fill=lighten(PAPER, 0.2), outline=hx("6e6352"), width=2, radius=1)
    c.line([(1168, 445), (1218, 445)], INK, 1.4, alpha=0.5)
    # floor
    persp_checker(c, room, 11, 7, hx("d6c7a7"), hx("28444e"), grout=hx("8d7d60"), t0=0.02, t1=1.0, sheen=WHITE, grout_w=2.4)
    # chandelier
    chandelier(c, 640, 2, s=1.25, arms=6, drop=84, glow_r=260, strength=0.56)
    # warm pools on floor and counter
    c.glow(640, 600, 260, 80, hx("ffc985"), 0.44, 1.8)
    c.glow(1040, 570, 260, 150, hx("ffc57a"), 0.3, 1.8)
    c.glow(190, 640, 240, 80, hx("ffc985"), 0.24, 1.8)
    # fore-edge shadow
    c.vgrad(0, 650, 1280, 70, VOID, VOID, alpha=0.0)
    return finish_bg(c, strength=0.62, start=0.4, end=1.08, top_fade=0.2, bottom_fade=0.28)


# ----------------------------------------------------------------------------
# SERVICE CORRIDOR
# ----------------------------------------------------------------------------
def bg_corridor():
    """Long service corridor: doors, sconces, radiator, perspective into darkness."""
    c = Canvas(1280, 720, ss=2)
    room = Room(vy=345, half=150)  # bx 490..790, by0=80.9, by1=632.3
    bx0, bx1, by0, by1 = room.bx0, room.bx1, room.by0, room.by1
    # ceiling
    c.grad_poly([(0, 0), (1280, 0), (bx1, by0), (bx0, by0)], hx("121a23"), hx("26333f"), mid=hx("1a2530"))
    c.rect(0, 0, 1280, 10, fill=hx("0b1016"))
    # ceiling beams
    for t in (0.12, 0.34, 0.58, 0.8):
        c.poly(room.ceil_quad(0, 1, t, t + 0.035), fill=hx("0f161d"))
        c.line([room.ceil_pt(0, t + 0.035), room.ceil_pt(1, t + 0.035)], hx("3b4a57"), 2.0, alpha=0.6)
    # side walls: upper warm plaster, lower dark teal panelling
    for side in ("L", "R"):
        c.grad_poly(room.side_quad(side, 0, 1, 0, 0.64), hx("7a6e5d"), hx("4e4a48"), mid=hx("6a6257"))
        # subtle large plaster planes
        c.poly(room.side_quad(side, 0, 1, 0.64, 1.0), fill=hx("24414a"))
        c.poly(room.side_quad(side, 0, 1, 0.64, 0.668), fill=GOLD_D)
        c.poly(room.side_quad(side, 0, 1, 0.668, 0.69), fill=hx("466b72"))
        c.poly(room.side_quad(side, 0, 1, 0.955, 1.0), fill=hx("18262b"))
        c.poly(room.side_quad(side, 0, 1, 0.0, 0.018), fill=hx("2a2c2d"))
        for t in (0.13, 0.31, 0.5, 0.69, 0.86):
            c.line([room.side_pt(side, t, 0.69), room.side_pt(side, t, 0.955)], hx("152a31"), 2.8, alpha=0.85)
            c.line([room.side_pt(side, t + 0.012, 0.69), room.side_pt(side, t + 0.012, 0.955)], hx("4a7078"), 1.6, alpha=0.5)
    # back wall base
    c.grad_poly(room.back_quad(0, 1, 0, 0.64), hx("6e6458"), hx("403e3d"), mid=hx("5c564e"))
    c.poly(room.back_quad(0, 1, 0.64, 1.0), fill=hx("203a42"))
    c.poly(room.back_quad(0, 1, 0.64, 0.668), fill=GOLD_D)
    c.poly(room.back_quad(0, 1, 0.668, 0.69), fill=hx("44676e"))
    c.poly(room.back_quad(0, 1, 0.955, 1.0), fill=hx("152327"))
    # floor
    c.poly([(0, 720), (1280, 720), (bx1, by1), (bx0, by1)], fill=hx("2d343a"))
    persp_planks(c, room, hx("343a3f"), alt=hx("2c3338"), seam=hx("171b1f"), light=hx("6b747b"),
                 boards=7, along="depth", seed=5, highlight=True)
    # side doors: (side, t0, t1, ajar, label)
    doors = [("L", 0.16, 0.34, False, "12"), ("L", 0.50, 0.66, False, "14"),
             ("R", 0.09, 0.27, False, "11"), ("R", 0.40, 0.57, True, "13"), ("R", 0.70, 0.85, False, "15")]
    for (side, t0, t1, ajar, label) in doors:
        f0, f1 = 0.28, 0.88
        # frame
        c.poly(room.side_quad(side, t0 - 0.012, t1 + 0.012, f0 - 0.022, f1 + 0.012), fill=hx("3a2e22"), outline=hx("1c1611"), width=2.6)
        c.poly(room.side_quad(side, t0, t1, f0, f1), fill=hx("5d4a34"), outline=hx("241b13"), width=2.4)
        # panels
        for k in range(2):
            ua, ub = t0 + (t1 - t0) * (0.14 + k * 0.42), t0 + (t1 - t0) * (0.50 + k * 0.42)
            if k == 0:
                c.poly(room.side_quad(side, ua, ub, f0 + 0.07, f0 + 0.30), fill=hx("4e3d2b"), outline=hx("2a2018"), width=2)
            else:
                c.poly(room.side_quad(side, ua, ub, f0 + 0.07, f0 + 0.26), fill=ajar and hx("1b2830") or hx("4e3d2b"), outline=hx("2a2018"), width=2)
            c.poly(room.side_quad(side, ua, ub, f0 + (0.36 if k == 0 else 0.34), f1 - 0.06), fill=hx("4a3928"), outline=hx("2a2018"), width=2)
        # handle
        hx_, hy_ = room.side_pt(side, t1 - (t1 - t0) * 0.13, 0.60)
        c.circle(hx_, hy_, 5.0 + 1.5 * (1 - t1), fill=BRASS, outline=hx("332616"), width=2)
        # number plaque
        nx, ny = room.side_pt(side, (t0 + t1) / 2, 0.34)
        c.rect(nx - 11, ny - 7, 22, 14, fill=hx("d7c6a0"), outline=hx("7a6a4d"), width=1.6, radius=2)
        c.text(nx, ny + 0.5, label, 9, INK, font="sans", anchor="mm")
        # ajar warm strip
        if ajar:
            gx0, gy0 = room.side_pt(side, (t0 + t1) / 2, f0 + 0.04)
            gx1, gy1 = room.side_pt(side, (t0 + t1) / 2, f1 - 0.04)
            c.line([(gx0, gy0), (gx1, gy1)], hx("ffd18a"), 6.0, alpha=0.85)
            c.glow(gx0, (gy0 + gy1) / 2, 80, 140, hx("ffc37a"), 0.42, 1.8)
    # end door with exit sign
    c.rect(594, 350, 92, 238, fill=hx("3a2c20"), outline=hx("1a1410"), width=3)
    c.rect(600, 358, 80, 228, fill=hx("5a4631"), outline=hx("2a2018"), width=2.4)
    c.rect(610, 374, 60, 84, fill=hx("1d2b33"), outline=hx("2a2018"), width=2.4)
    c.vgrad(613, 377, 54, 78, hx("233946"), hx("0f1a22"))
    c.line([(640, 377), (640, 455)], hx("2b2119"), 2.2)
    c.line([(613, 416), (667, 416)], hx("2b2119"), 2.2)
    c.rect(610, 476, 60, 86, fill=hx("4e3c2a"), outline=hx("2a2018"), width=2.2)
    c.rect(657, 472, 6, 22, fill=BRASS, radius=2.5)
    c.circle(656, 482, 5, fill=GOLD, outline=GOLD_D, width=1.8)
    # exit sign
    c.rect(608, 318, 64, 24, fill=hx("2a1517"), outline=hx("5e2225"), width=2.2, radius=3)
    c.glow(640, 330, 70, 48, RED, 0.55, 1.8)
    c.text(640, 330, "ВЫХОД", 12, mix(RED, WHITE, 0.56), font="sans", spacing=2.2)
    # light strip under the exit door
    c.line([(602, 590), (678, 590)], hx("ffcf8a"), 3.0, alpha=0.7)
    c.glow(640, 600, 100, 36, hx("ffc37a"), 0.34, 1.8)
    # sconces on side walls
    sconce_pos = [("L", 0.42, 0.40, 0.95), ("L", 0.78, 0.40, 0.78), ("R", 0.33, 0.40, 0.88), ("R", 0.65, 0.40, 0.75)]
    for (side, t, f, sc) in sconce_pos:
        px, py = room.side_pt(side, t, f)
        wall_sconce(c, px, py, s=sc, glow_r=155 * sc, strength=0.46)
        # light pool on floor below
        fx, fy = room.floor_pt(0.5 if side == "L" else 0.5, t)
    # warm floor pools from sconces
    c.glow(220, 680, 220, 60, hx("ffc37a"), 0.26, 1.8)
    c.glow(1050, 672, 230, 64, hx("ffc37a"), 0.24, 1.8)
    # pendant ceiling lamp mid-corridor
    pendant_lamp(c, 640, 0, 106, s=1.05, glow_r=190, strength=0.5)
    # radiator, right foreground against the wall
    radiator(c, 1022, 500, 190, 112, col=hx("7d8794"), dark=hx("3e4650"))
    c.ellipse(1118, 618, 110, 10, fill=VOID, alpha=0.36)
    # a small stool + bucket, left foreground for life
    c.ellipse(98, 678, 78, 12, fill=VOID, alpha=0.38)
    c.rect(52, 600, 84, 14, fill=hx("5a4530"), outline=hx("241b13"), width=2.4, radius=4)
    c.rect(58, 614, 10, 60, fill=hx("3c2d20"), outline=hx("1a1410"), width=2)
    c.rect(120, 614, 10, 60, fill=hx("3c2d20"), outline=hx("1a1410"), width=2)
    c.rect(66, 634, 60, 8, fill=hx("3c2d20"))
    c.poly([(170, 618), (236, 618), (226, 682), (180, 682)], fill=hx("7d8794"), outline=hx("313842"), width=2.4)
    c.ellipse(203, 618, 33, 8, fill=hx("9aa4ae"), outline=hx("313842"), width=2.2)
    c.ellipse(203, 620, 24, 5, fill=hx("3c4854"))
    c.arc(203, 604, 24, 22, 195, 345, hx("4f5a66"), 4.0)
    c.rect(166, 612, 10, 26, fill=hx("7d8794"), outline=hx("313842"), width=2, radius=3)
    c.rect(230, 612, 10, 26, fill=hx("7d8794"), outline=hx("313842"), width=2, radius=3)
    # dust / depth haze
    c.soft_poly([(500, 350), (780, 350), (900, 720), (380, 720)], hx("0c1118"), 0.32, 30)
    c.glow(640, 370, 160, 180, hx("ffc37a"), 0.14, 2.0)
    return finish_bg(c, strength=0.7, start=0.34, end=1.06, top_fade=0.25, bottom_fade=0.32)


# ----------------------------------------------------------------------------
# ARCHIVE (stuffed 5x5 archive room)
# ----------------------------------------------------------------------------
def bg_archive():
    """Cluttered archive: floor-to-ceiling shelves, paper stacks, boxes, desk lamp."""
    c = Canvas(1280, 720, ss=2)
    room = Room(vy=330, half=170)  # bx 470..810, by0=87.7, by1=616.6
    bx0, bx1, by0, by1 = room.bx0, room.bx1, room.by0, room.by1
    rng = random.Random(505)
    # dark base
    c.rect(0, 0, 1280, 720, fill=hx("141417"))
    # ceiling
    c.grad_poly([(0, 0), (1280, 0), (bx1, by0), (bx0, by0)], hx("0d0f13"), hx("252421"), mid=hx("18191a"))
    c.rect(0, 0, 1280, 12, fill=hx("08090b"))
    # --- side walls: full-height shelving, perspective ---
    f_rows = [0.035, 0.22, 0.405, 0.59, 0.775, 0.965]
    t_cols = [0.02, 0.18, 0.36, 0.54, 0.71, 0.87, 0.995]
    kinds = ["papers", "box", "folders", "papers", "box", "mix"]
    def shelf_cell(side, t0, t1, f0, f1, kind, idx):
        # back shadow
        c.poly(room.side_quad(side, t0, t1, f0, f1), fill=hx("1b1715"))
        ua, ub = t0 + (t1 - t0) * 0.04, t1 - (t1 - t0) * 0.04
        va, vb = f0 + (f1 - f0) * 0.06, f1 - (f1 - f0) * 0.1
        if kind == "papers":
            n = rng.randint(3, 5)
            for k in range(n):
                a = va + (vb - va) * k / n
                b = va + (vb - va) * (k + 1) / n - (vb - va) * 0.06
                off = rng.uniform(0.0, 0.08)
                col = [PAPER, PAPER_D, hx("d8c9a8"), hx("b7a47f"), hx("e2d3b5")][rng.randrange(5)]
                c.poly(room.side_quad(side, ua + off, ub - off * 0.4, a, b), fill=col,
                       outline=shade(col, 0.62), width=max(1.2, 3.0 * (t1 - t0) * 2))
                c.line([room.side_pt(side, ua + off + 0.03, (a + b) / 2), room.side_pt(side, ub - 0.05, (a + b) / 2)],
                       hx("6e6250"), max(1.0, 1.8 * (t1 - t0) * 2), alpha=0.5)
        elif kind == "box":
            col = [hx("a08e6d"), hx("8e7a56"), hx("b09a72"), hx("7e6d50"), hx("958262")][rng.randrange(5)]
            c.poly(room.side_quad(side, ua, ub, va, vb), fill=col, outline=shade(col, 0.45), width=max(1.6, 3.0 * (t1 - t0) * 2))
            um = (ua + ub) / 2
            c.poly(room.side_quad(side, um - 0.02, um + 0.02, va, vb), fill=mix(col, GOLD_D, 0.35), alpha=0.7)
            # label
            lx0, lx1 = ua + (ub - ua) * 0.12, ua + (ub - ua) * 0.46
            ly0, ly1 = va + (vb - va) * 0.34, va + (vb - va) * 0.66
            c.poly(room.side_quad(side, lx0, lx1, ly0, ly1), fill=PAPER, outline=hx("7a6a50"), width=1.4)
            c.poly(room.side_quad(side, lx0, lx1, ly0, ly0 + (ly1 - ly0) * 0.32), fill=hx("9c7a55"))
        elif kind == "folders":
            n = rng.randint(4, 7)
            for k in range(n):
                a = ua + (ub - ua) * k / n
                b = ua + (ub - ua) * (k + 1) / n - (ub - ua) * 0.03
                col = [hx("6d2a33"), hx("2f4b50"), hx("b08a4a"), hx("d5c5a2"), hx("3f4d3a"), hx("7b5a3c")][rng.randrange(6)]
                c.poly(room.side_quad(side, a, b, va + rng.uniform(0, 0.02), vb), fill=col,
                       outline=shade(col, 0.45), width=max(1.2, 2.4 * (t1 - t0) * 2))
                c.poly(room.side_quad(side, a + (b - a) * 0.2, b - (b - a) * 0.2, va + (vb - va) * 0.12, va + (vb - va) * 0.30),
                       fill=PAPER, alpha=0.85)
        else:
            # mix: folder stack + loose papers
            c.poly(room.side_quad(side, ua, ua + (ub - ua) * 0.46, va, vb * 0.99), fill=hx("7b2b30"), outline=hx("2a1416"), width=2)
            for k in range(3):
                a = va + (vb - va) * k / 3
                c.poly(room.side_quad(side, ua + (ub - ua) * 0.5, ub, a + 0.01, a + (vb - va) * 0.3), fill=PAPER if k % 2 else PAPER_D, outline=hx("7a6a50"), width=1.4)
            c.poly(room.side_quad(side, ua + (ub - ua) * 0.08, ua + (ub - ua) * 0.4, va + (vb - va) * 0.2, va + (vb - va) * 0.7), fill=PAPER, alpha=0.9)
    for side in ("L", "R"):
        # shelving back panel
        c.poly(room.side_quad(side, 0, 1, 0, 1), fill=hx("1f1c19"))
        for i in range(len(t_cols) - 1):
            for j in range(len(f_rows) - 1):
                kind = kinds[(i * 3 + j * 2 + (0 if side == "L" else 1)) % len(kinds)]
                shelf_cell(side, t_cols[i], t_cols[i + 1], f_rows[j], f_rows[j + 1], kind, i * 10 + j)
        # shelf boards
        for fb in f_rows:
            c.poly(room.side_quad(side, 0.005, 0.998, max(0.0, fb - 0.018), fb + 0.016), fill=hx("3a2c1f"))
            c.line([room.side_pt(side, 0.005, fb - 0.018), room.side_pt(side, 0.998, fb - 0.018)], hx("a07c4f"), 2.4, alpha=0.7)
            c.line([room.side_pt(side, 0.005, fb + 0.016), room.side_pt(side, 0.998, fb + 0.016)], hx("130f0c"), 3.2, alpha=0.8)
        # vertical uprights
        for tc in t_cols:
            c.poly(room.side_quad(side, max(0.0, tc - 0.008), min(1.0, tc + 0.008), 0.0, 1.0), fill=hx("3c2e21"))
            c.line([room.side_pt(side, tc - 0.005, 0.02), room.side_pt(side, tc - 0.005, 0.96)], hx("947048"), 2.0, alpha=0.65)
        # top boxes overflowing above the top shelf
        for k in range(4):
            a = 0.06 + k * 0.23 + rng.uniform(-0.02, 0.02)
            col = [hx("a08e6d"), hx("8a7857"), hx("b09a72"), hx("7d6d50")][k % 4]
            c.poly(room.side_quad(side, a, a + 0.16, 0.02, 0.10), fill=col, outline=shade(col, 0.45), width=2.4)
            c.line([room.side_pt(side, a + 0.08, 0.02), room.side_pt(side, a + 0.08, 0.10)], hx("d9b064"), 2.2, alpha=0.6)
    # --- back wall shelves ---
    c.rect(bx0, by0, bx1 - bx0, by1 - by0, fill=hx("1b1816"))
    rows_b = 6
    cols_b = 3
    for j in range(rows_b):
        for i in range(cols_b):
            x0 = bx0 + 8 + (bx1 - bx0 - 16) * i / cols_b
            x1 = bx0 + 8 + (bx1 - bx0 - 16) * (i + 1) / cols_b - 4
            y0 = by0 + 14 + (by1 - by0 - 28) * j / rows_b
            y1 = by0 + 14 + (by1 - by0 - 28) * (j + 1) / rows_b - 8
            k = (i + j * 2) % 4
            if k == 0:
                c.rect(x0, y0, x1 - x0, y1 - y0, fill=hx("a08e6d"), outline=hx("4d4130"), width=2)
                c.rect(x0 + 5, y0 + 6, (x1 - x0) * 0.38, (y1 - y0) * 0.42, fill=PAPER, outline=hx("7a6a50"), width=1.2)
                c.rect(x0 + (x1 - x0) * 0.46, y0, (x1 - x0) * 0.12, y1 - y0, fill=hx("c7a05c"), alpha=0.7)
            elif k == 1:
                for q in range(4):
                    yy = y0 + (y1 - y0) * q / 4
                    c.rect(x0 + rng.uniform(0, 5), yy, (x1 - x0) - rng.uniform(2, 8), (y1 - y0) * 0.2,
                           fill=[PAPER, PAPER_D, hx("d8c9a8"), hx("bfae8b")][q % 4], outline=hx("7a6a50"), width=1.2)
            elif k == 2:
                n = 6
                for q in range(n):
                    xx = x0 + (x1 - x0) * q / n
                    col = [hx("6d2a33"), hx("2f4b50"), hx("b08a4a"), hx("d5c5a2"), hx("3f4d3a"), hx("7b5a3c")][q % 6]
                    c.rect(xx, y0 + 2, (x1 - x0) / n - 1.4, y1 - y0 - 3, fill=col, outline=shade(col, 0.45), width=1.2)
                    c.rect(xx + 2, y0 + 7, (x1 - x0) / n - 6, 7, fill=PAPER, alpha=0.85)
            else:
                c.rect(x0, y0, x1 - x0, y1 - y0, fill=hx("8e7a56"), outline=hx("473c2c"), width=2)
                c.rect(x0 + 6, y0 + 8, (x1 - x0) * 0.42, (y1 - y0) * 0.4, fill=hx("e0d0ae"), outline=hx("7a6a50"), width=1.2)
                c.rect(x0 + (x1 - x0) * 0.48, y0, (x1 - x0) * 0.1, y1 - y0, fill=hx("c7a05c"), alpha=0.65)
    for j in range(rows_b + 1):
        yy = by0 + 10 + (by1 - by0 - 24) * j / rows_b
        c.rect(bx0 + 2, yy, bx1 - bx0 - 4, 7, fill=hx("3b2d20"))
        c.rect(bx0 + 2, yy, bx1 - bx0 - 4, 2, fill=hx("a17f52"))
    for i in range(cols_b + 1):
        xx = bx0 + 4 + (bx1 - bx0 - 8) * i / cols_b
        c.rect(xx - 3, by0 + 8, 6, by1 - by0 - 16, fill=hx("3b2d20"))
    # archive sign over the back shelves
    c.rect(584, 56, 112, 30, fill=hx("1d2a2d"), outline=GOLD_D, width=2.6, radius=3)
    c.rect(589, 61, 102, 20, outline=GOLD, width=1.4, radius=2)
    c.text(640, 72, "АРХИВ", 17, mix(GOLD, LAMP, 0.35), font="serif", spacing=4.0)
    # floor: narrow dark aisle
    persp_planks(c, room, hx("3f352b"), alt=hx("372e26"), seam=hx("16120f"), light=hx("7c6548"),
                 boards=6, along="depth", seed=12, highlight=True)
    # rug runner in the aisle
    c.poly([(560, 716), (720, 716), (668, 640), (612, 640)], fill=hx("5a262b"), outline=hx("281316"), width=2.4)
    c.poly([(574, 712), (706, 712), (663, 645), (617, 645)], outline=GOLD_D, width=2.2)
    # --- foreground left: stacked boxes, papers, leaning folders ---
    c.ellipse(140, 688, 190, 26, fill=VOID, alpha=0.45)
    box_front(c, 6, 560, 132, 112, base=hx("a08e6d"), stamp="5×5")
    box_front(c, 122, 586, 120, 100, base=hx("8e7a56"), label_lines=2)
    box_front(c, 24, 464, 118, 98, base=hx("b09a72"), lid=True)
    box_front(c, 58, 368, 100, 98, base=hx("958262"), stamp="АРХ")
    paper_stack(c, 150, 430, 108, 70, seed=31, sheets=8, colored=True, text_lines=True)
    folder(c, 196, 490, 72, 92, hx("7b2b30"), tab=True)
    folder(c, 224, 526, 68, 86, hx("2f4b50"), tab=True)
    # loose papers at the base
    paper_stack(c, 240, 640, 120, 56, seed=33, sheets=6, colored=False)
    # --- ceiling pendant lamp over the aisle ---
    pendant_lamp(c, 640, 0, 100, s=0.95, glow_r=180, strength=0.42)
    # --- desk in the foreground right ---
    # shadow
    c.ellipse(1010, 700, 270, 26, fill=VOID, alpha=0.5)
    # desk top (perspective trapezoid) and front
    c.poly([(806, 548), (1198, 548), (1248, 648), (756, 648)], fill=hx("5e4630"), outline=hx("241a12"), width=3.4)
    c.poly([(812, 554), (1194, 554), (1234, 628), (778, 628)], fill=hx("77603f"))
    c.glow(1010, 590, 240, 100, hx("ffca7f"), 0.36, 1.8)
    c.poly([(756, 648), (1248, 648), (1248, 706), (756, 706)], fill=hx("3f2e1e"), outline=hx("1c140e"), width=3.4)
    c.poly([(770, 660), (1236, 660), (1236, 684), (770, 684)], fill=hx("4f3a26"), outline=hx("241a12"), width=2.2)
    c.line([(778, 692), (1232, 692)], hx("a98553"), 2.2, alpha=0.6)
    # drawers left of desktop
    for dx_ in (800, 876):
        c.rect(dx_, 664, 64, 22, fill=hx("5e4630"), outline=hx("241a12"), width=2.2, radius=2)
        c.circle(dx_ + 32, 675, 4.4, fill=GOLD, outline=GOLD_D, width=1.8)
    # folders and paper stacks on desk
    folder(c, 836, 512, 92, 52, hx("6d2a33"), tab=True)
    folder(c, 852, 494, 86, 48, hx("2f4b50"), tab=True)
    paper_stack(c, 950, 540, 102, 44, seed=41, sheets=7, colored=False, text_lines=True)
    folder(c, 1052, 556, 96, 48, hx("3f4d3a"), tab=True)
    # open ledger in front of lamp
    c.poly([(830, 604), (950, 598), (962, 636), (838, 642)], fill=PAPER, outline=hx("6e6250"), width=2.2)
    c.poly([(950, 598), (1066, 606), (1062, 646), (962, 636)], fill=lighten(PAPER, 0.12), outline=hx("6e6250"), width=2.2)
    c.line([(951, 599), (950, 636)], hx("6e6250"), 2.0)
    for k in range(4):
        c.line([(846 + k * 1.2, 610 + k * 7), (938, 605 + k * 7)], hx("473c2d"), 1.6, alpha=0.58)
        c.line([(962, 607 + k * 7), (1052 - k * 1.0, 612 + k * 7)], hx("473c2d"), 1.6, alpha=0.58)
    c.line([(900, 624), (944, 634)], hx("8a2f36"), 2.4)  # ribbon bookmark
    # pen
    c.line([(1002, 618), (1040, 632)], hx("25211c"), 4.0)
    c.line([(1002, 618), (1008, 620)], GOLD, 2.4)
    # --- banker's desk lamp (main warm source) ---
    lx, ly = 1092, 552
    c.glow(lx - 10, ly - 44, 300, 230, hx("ffc574"), 0.62, 1.8)
    c.glow(lx - 10, ly - 40, 110, 110, hx("ffe0a8"), 0.6, 1.8)
    c.ellipse(lx + 2, ly + 4, 42, 10, fill=VOID, alpha=0.42)
    c.ellipse(lx, ly, 34, 9, fill=hx("8b6a2d"), outline=hx("3a2c17"), width=2.6)
    c.ellipse(lx, ly - 4, 22, 6, fill=GOLD, outline=hx("5a441f"), width=2)
    c.rect(lx - 5, ly - 44, 10, 42, fill=BRASS, outline=hx("3a2c17"), width=2.2)
    c.ellipse(lx, ly - 46, 8, 5, fill=GOLD)
    # green glass shade
    shade_pts = [(lx - 56, ly - 46), (lx - 44, ly - 82), (lx - 10, ly - 94), (lx + 26, ly - 90), (lx + 58, ly - 64), (lx + 62, ly - 46)]
    c.poly(catmull(shade_pts, closed=True, steps=8), fill=hx("315c46"), outline=hx("13291f"), width=3.2)
    c.poly(catmull([(lx - 46, ly - 50), (lx - 38, ly - 76), (lx - 10, ly - 86), (lx + 16, ly - 82), (lx + 40, ly - 66), (lx + 46, ly - 52)], closed=True, steps=8),
           fill=hx("4f8466"), alpha=0.85)
    c.line([(lx - 40, ly - 74), (lx - 12, ly - 84), (lx + 14, ly - 82)], hx("9cc8a8"), 3.2, alpha=0.75)
    # lit underside / bulb
    c.poly([(lx - 52, ly - 46), (lx + 58, ly - 46), (lx + 40, ly - 34), (lx - 34, ly - 34)], fill=hx("ffe3ae"), outline=hx("8b6a2d"), width=2.8)
    c.ellipse(lx + 2, ly - 36, 24, 6, fill=WHITE)
    c.line([(lx - 58, ly - 46), (lx + 64, ly - 46)], GOLD, 3.0)
    c.text(lx + 4, ly + 22, "АРХИВ", 9, hx("d8bd8a"), font="sans", spacing=1.6, alpha=0.7)
    # side box on the floor right
    box_front(c, 1150, 594, 120, 94, base=hx("8a7857"), stamp="1957")
    # stacks of paper atop boxes at the far left edge
    paper_stack(c, 8, 330, 94, 48, seed=45, sheets=7, colored=True)
    # light pools and warm dust
    c.glow(980, 660, 320, 120, hx("ffc37a"), 0.3, 1.8)
    c.glow(1088, 480, 260, 160, hx("ffd190"), 0.24, 1.8)
    # soft haze and vignette
    c.soft_poly([(0, 0), (1280, 0), (1280, 130), (0, 130)], hx("070809"), 0.5, 26)
    return finish_bg(c, strength=0.68, start=0.34, end=1.06, top_fade=0.24, bottom_fade=0.3)




# ----------------------------------------------------------------------------
# FOYER
# ----------------------------------------------------------------------------
def bg_foyer():
    """Grand foyer: tall snowy windows, portraits, chandelier, staircase, playbills."""
    c = Canvas(1280, 720, ss=2)
    # wall
    c.vgrad(0, 0, 1280, 570, hx("6a5b48"), hx("9c8562"), mid=hx("8a7558"))
    # subtle wall panels
    for x in (30, 600, 880):
        c.rect(x, 24, 22, 520, fill=hx("7c6a52"))
        c.rect(x + 4, 30, 5, 508, fill=hx("c0a67c"), alpha=0.65)
        c.rect(x + 14, 30, 5, 508, fill=hx("4f4233"), alpha=0.55)
    c.rect(0, 0, 1280, 22, fill=hx("3a3026"))
    c.rect(0, 22, 1280, 8, fill=hx("b1925f"))
    c.rect(0, 22, 1280, 2, fill=hx("f0d49c"))
    # cornice
    c.rect(0, 52, 1280, 14, fill=hx("4a3c2e"))
    c.rect(0, 52, 1280, 4, fill=hx("d3b27a"))
    # wainscot
    c.vgrad(0, 476, 1280, 94, hx("2f4d56"), hx("1d343b"))
    c.rect(0, 470, 1280, 10, fill=GOLD_D)
    c.rect(0, 470, 1280, 3, fill=GOLD)
    for x in range(40, 1280, 96):
        c.line([(x, 486), (x, 564)], hx("16282e"), 3.0, alpha=0.8)
        c.line([(x + 4, 486), (x + 4, 564)], hx("54777e"), 1.8, alpha=0.5)
    c.rect(0, 564, 1280, 12, fill=hx("1a1713"))
    # --- windows ---
    for i, wx in enumerate((64, 244, 424)):
        window_view(c, wx, 74, 140, 402, arch=68, frame=hx("3c2e21"), frame_w=9,
                    sky_top=hx("07111f"), sky_bottom=hx("3b5473"), snow=True, city=True,
                    seed=30 + i, mullions=1, transoms=3, sill=True, sill_col=hx("7e6440"))
        c.glow(wx + 70, 280, 130, 210, hx("7fa2c4"), 0.18, 1.8)
    # heavy curtains framing the windows
    for (cx0, cw) in ((18, 44), (202, 44), (382, 44), (562, 44)):
        curtain(c, cx0, 46, cx0 + cw, 512, base=hx("6d2a33"), folds=3, valance=24,
                trim=GOLD, trim_w=5.0, tieback=0.63, seed=cx0)
        c.ellipse(cx0 + cw * 0.5, 512, cw * 0.62, 7, fill=VOID, alpha=0.35)
    # gold curtain rods
    c.line([(8, 48), (612, 48)], GOLD_D, 7.0)
    c.line([(8, 45), (612, 45)], GOLD, 2.4)
    for ex in (8, 612):
        c.circle(ex, 48, 9, fill=GOLD, outline=GOLD_D, width=2.4)
    # wall sconces between portraits
    wall_sconce(c, 604, 336, s=0.82, glow_r=145, strength=0.42)
    wall_sconce(c, 862, 336, s=0.82, glow_r=145, strength=0.42)
    # --- portraits ---
    frame_portrait(c, 606, 118, 108, 150, seed=1, bg=hx("3f2e2e"), tone="warm")
    frame_portrait(c, 736, 98, 122, 172, seed=2, bg=hx("2f3c3c"), tone="cool")
    frame_portrait(c, 1004, 96, 106, 148, seed=3, bg=hx("44332b"), tone="warm")
    frame_portrait(c, 1140, 112, 106, 148, seed=4, bg=hx("2e3a3e"), tone="cool")
    # --- framed playbills ---
    poster(c, 600, 372, 76, 102, variant=0, frame_col=hx("3a2d21"))
    poster(c, 700, 388, 76, 98, variant=2, frame_col=hx("3a2d21"))
    poster(c, 800, 404, 64, 84, variant=1, frame_col=hx("3a2d21"))
    # --- floor (marble checker) ---
    rf = Room(vy=330, half=262)
    persp_checker(c, rf, 12, 6, hx("dfd3b9"), hx("3a4a4d"), grout=hx("8d806a"), t0=0.1, t1=1.0,
                  sheen=WHITE, grout_w=2.2)
    # gentle marble veins on the floor
    for k in range(5):
        x = 160 + k * 240
        pts = [(x, 700), (x + 30, 660), (x - 10, 630), (x + 24, 600)]
        c.line(catmull(pts, steps=6), hx("f1ead9"), 2.0, alpha=0.22)
    # --- staircase (right) ---
    stairs = 9
    # under-stair shadow
    c.poly([(880, 700), (900, 672), (1280, 672), (1280, 720), (860, 720)], fill=VOID, alpha=0.42)
    step_list = []
    for i in range(stairs):
        y = 672 - i * 32
        xl = 900 + i * 32
        step_list.append((y, xl))
    for i in range(stairs - 1, -1, -1):
        y, xl = step_list[i]
        # riser
        c.rect(xl, y, 1300 - xl, 32, fill=hx("3a2b1e"), outline=hx("1c140e"), width=2.6)
        c.vgrad(xl, y + 8, 1300 - xl, 24, hx("6e5336"), hx("3f2e20"))
        # tread highlight
        c.rect(xl, y, 1300 - xl, 9, fill=hx("a88150"))
        c.line([(xl, y + 1), (1300, y + 1)], hx("e1bd85"), 2.6, alpha=0.8)
        # runner
        rx0 = xl + 40
        c.rect(rx0, y + 2, 136, 30, fill=hx("742b32"), outline=hx("2e1216"), width=2.2)
        c.vgrad(rx0 + 2, y + 4, 132, 26, hx("9a3f46"), hx("5c2027"))
        c.line([(rx0 + 6, y + 3), (rx0 + 6, y + 31)], GOLD, 2.6)
        c.line([(rx0 + 130, y + 3), (rx0 + 130, y + 31)], GOLD, 2.6)
        # stair rod
        c.circle(rx0 - 2, y + 9, 4.6, fill=GOLD, outline=GOLD_D, width=1.6)
        c.line([(rx0 - 4, y + 9), (rx0 + 12, y + 9)], GOLD, 3.0)
        # baluster
        bx = xl + 6
        rail_y = 618 + (360 - 618) * (bx - 886) / (1156 - 886)
        c.line([(bx, y + 4), (bx, rail_y + 8)], hx("3a2b1d"), 6.0)
        c.line([(bx - 1.5, y + 4), (bx - 1.5, rail_y + 8)], GOLD_D, 2.0)
        c.ellipse(bx, (y + rail_y) / 2 + 12, 5.5, 11, fill=GOLD, outline=GOLD_D, width=1.8)
    # landing fascia
    c.rect(1140, 386, 160, 26, fill=hx("3a2b1e"), outline=hx("1c140e"), width=2.6)
    c.rect(1140, 386, 160, 7, fill=hx("a88150"))
    c.rect(1178, 390, 150, 22, fill=hx("742b32"))
    c.line([(1182, 390), (1182, 412)], GOLD, 2.6)
    # newel post + globe
    c.glow(886, 566, 190, 180, LAMP, 0.55, 1.9)
    c.rect(870, 600, 32, 108, fill=hx("4c3723"), outline=hx("1e160f"), width=3, radius=4)
    c.rect(864, 592, 44, 16, fill=hx("6e5336"), outline=hx("1e160f"), width=2.6, radius=3)
    c.rect(878, 604, 6, 96, fill=hx("b18b55"), alpha=0.65)
    c.ellipse(886, 584, 17, 10, fill=BRASS, outline=hx("3a2b18"), width=2.4)
    c.ellipse(886, 567, 18, 20, fill=mix(LAMP, WHITE, 0.35), outline=GOLD_D, width=2.4)
    c.ellipse(886, 565, 10, 12, fill=WHITE, alpha=0.85)
    c.glow(886, 566, 90, 90, mix(LAMP, WHITE, 0.3), 0.45, 1.9)
    # handrail
    rail_pts = catmull([(888, 612), (960, 552), (1040, 478), (1120, 410), (1156, 382)], steps=8)
    c.line(rail_pts, hx("3c2b1c"), 13.0)
    c.line(rail_pts, hx("8c5f36"), 7.0)
    c.line([(p[0], p[1] - 3) for p in rail_pts], hx("e0b67c"), 2.4, alpha=0.8)
    c.line([(1154, 382), (1280, 382)], hx("3c2b1c"), 13.0)
    c.line([(1154, 380), (1280, 380)], hx("8c5f36"), 7.0)
    c.line([(1154, 377), (1280, 377)], hx("e0b67c"), 2.4, alpha=0.8)
    # posts on landing
    for px in (1200, 1260):
        c.rect(px - 6, 348, 12, 40, fill=hx("4c3723"), outline=hx("1e160f"), width=2)
        c.circle(px, 344, 9, fill=GOLD, outline=GOLD_D, width=2.2)
    # --- chandelier ---
    chandelier(c, 622, 2, s=1.42, arms=7, drop=98, glow_r=310, strength=0.62)
    # light pools
    c.glow(622, 600, 360, 100, hx("ffca82"), 0.46, 1.8)
    c.glow(190, 630, 230, 70, hx("ffcb86"), 0.28, 1.8)
    c.glow(886, 640, 200, 90, hx("ffcb86"), 0.34, 1.8)
    # poster stand at the left foreground
    c.ellipse(98, 690, 78, 12, fill=VOID, alpha=0.42)
    c.rect(86, 620, 10, 66, fill=hx("3c2b1c"), outline=hx("1b130d"), width=2.2)
    c.rect(62, 678, 58, 9, fill=hx("4c3723"), outline=hx("1b130d"), width=2.2, radius=3)
    poster(c, 44, 498, 96, 132, variant=1, frame_col=hx("3a2d21"))
    c.text(92, 476, "АФИША", 10, GOLD, font="sans", spacing=2.4)
    # velvet rope near stairs
    for sx in (808, 838):
        c.rect(sx - 4, 654, 8, 46, fill=BRASS, outline=hx("3a2b18"), width=2)
        c.circle(sx, 650, 8, fill=GOLD, outline=GOLD_D, width=2)
        c.ellipse(sx, 700, 15, 5, fill=GOLD_D, outline=hx("3a2b18"), width=1.8)
    rope = catmull([(808, 652), (820, 674), (838, 652)], steps=8)
    c.line(rope, hx("7b2b30"), 7.0)
    c.line(rope, hx("b54b52"), 2.6, alpha=0.75)
    # soft cold window glow spill on floor
    c.soft_poly([(64, 500), (564, 500), (780, 720), (30, 720)], hx("7fa2c4"), 0.10, 24)
    return finish_bg(c, strength=0.58, start=0.38, end=1.07, top_fade=0.22, bottom_fade=0.3)


# ----------------------------------------------------------------------------
# AUDITORIUM
# ----------------------------------------------------------------------------
def seat_row(c, y, scale, x_from, x_to, aisle_gap=None, rng=None, light=1.0):
    """One row of burgundy velvet seat backs; arc slightly with a centre aisle."""
    rng = rng or random.Random(1)
    sw = 46 * scale
    gap = 6 * scale
    x = x_from
    while x < x_to:
        if aisle_gap and aisle_gap[0] < x + sw * 0.6 < aisle_gap[1]:
            x = aisle_gap[1]
            continue
        w = sw
        h = 74 * scale
        top = y - h * 0.12
        base = mix(hx("5c222b"), hx("8c3a44"), light)
        dark = shade(base, 0.5)
        c.ellipse(x + w / 2, y + 8 * scale, w * 0.54, 8 * scale, fill=VOID, alpha=0.4)
        c.rect(x, top, w, h + 10 * scale, fill=dark, radius=w * 0.36)
        c.rect(x + 3 * scale, top + 3 * scale, w - 6 * scale, h + 2 * scale, fill=base, radius=w * 0.32)
        c.vgrad(x + 5 * scale, top + 4 * scale, w - 10 * scale, h * 0.62, lighten(base, 0.22), base, radius=w * 0.28)
        # padded inner panel
        c.rect(x + w * 0.16, top + h * 0.22, w * 0.68, h * 0.56, fill=shade(base, 0.82), outline=dark, width=max(1.4, 2.2 * scale), radius=w * 0.2)
        c.line([(x + w * 0.22, top + h * 0.28), (x + w * 0.78, top + h * 0.28)], lighten(base, 0.37), max(1.6, 2.6 * scale), alpha=0.65)
        c.line([(x + w * 0.5, top + h * 0.24), (x + w * 0.5, top + h * 0.74)], dark, max(1.2, 1.8 * scale), alpha=0.5)
        # armrest caps at the sides
        for ax in (x - 2 * scale, x + w - 2 * scale):
            c.rect(ax, top + h * 0.46, 6 * scale, h * 0.5, fill=shade(base, 0.62), radius=3 * scale)
            c.ellipse(ax + 3 * scale, top + h * 0.46, 5 * scale, 4 * scale, fill=hx("4a2a20"), outline=hx("1e110d"), width=1.2)
        # tiny brass stud
        c.circle(x + w * 0.5, top + h * 0.86, max(1.0, 1.7 * scale), fill=GOLD)
        x += sw + gap


def bg_hall():
    """Auditorium: rows of burgundy seats, stage with closed curtain and warm footlights."""
    c = Canvas(1280, 720, ss=2)
    rng = random.Random(808)
    # dark room base
    c.vgrad(0, 0, 1280, 720, hx("080d13"), hx("101a22"), mid=hx("0c131b"))
    # ceiling
    c.rect(0, 0, 1280, 104, fill=hx("0a0f15"))
    for k in range(4):
        c.arc(640, 110, 340 + k * 90, 70 + k * 22, 190, 350, hx("2a3944"), 3.0, alpha=0.65)
    # side walls (dark teal panels, gold trim, sconces)
    for side in (-1, 1):
        x0 = 0 if side == -1 else 1036
        c.rect(x0, 70, 244, 520, fill=hx("18252d"))
        c.vgrad(x0, 70, 244, 520, hx("223540"), hx("101b22"))
        # panel frames
        for (py, ph) in ((100, 160), (284, 160)):
            px = x0 + 42 if side == -1 else x0 + 40
            c.rect(px, py, 160, ph, fill=hx("1b2b34"), outline=GOLD_D, width=2.6, radius=4)
            c.rect(px + 8, py + 8, 144, ph - 16, outline=hx("44606b"), width=2, radius=2)
            c.rect(px + 8, py + 8, 144, 10, fill=hx("3a5560"), alpha=0.55)
        # pilasters
        px = x0 + 218 if side == -1 else x0 + 4
        c.rect(px, 70, 22, 536, fill=hx("6d5534"), outline=hx("2a1f13"), width=2.4)
        c.rect(px + 4, 84, 5, 508, fill=hx("c3a065"), alpha=0.6)
        c.rect(px - 4, 70, 30, 16, fill=hx("8b6b3e"), outline=hx("2a1f13"), width=2)
        c.rect(px - 4, 590, 30, 16, fill=hx("8b6b3e"), outline=hx("2a1f13"), width=2)
        # drape at the outer edge
        if side == -1:
            curtain(c, 0, 76, 46, 600, base=hx("4e1f27"), folds=2, valance=0, trim=GOLD, trim_w=3.5, seed=3)
        else:
            curtain(c, 1234, 76, 1280, 600, base=hx("4e1f27"), folds=2, valance=0, trim=GOLD, trim_w=3.5, seed=4)
        # sconces
        wall_sconce(c, x0 + 122, 300 if side == -1 else 300, s=0.92, glow_r=170, strength=0.5)
    # --- stage / proscenium ---
    # outer frame
    c.rect(240, 66, 800, 542, fill=hx("2a2118"), outline=hx("100c08"), width=5, radius=46)
    c.rect(252, 78, 776, 518, fill=hx("6b4e2c"), outline=hx("2a1f13"), width=3, radius=42)
    c.rect(262, 88, 756, 498, fill=hx("8c6a3d"), outline=GOLD_D, width=2.6, radius=38)
    c.rect(274, 100, 732, 474, fill=hx("38271d"), outline=hx("1a120d"), width=4, radius=32)
    # curtain opening
    c.rect(292, 118, 696, 456, fill=hx("1a1116"), radius=26)
    c.vgrad(300, 126, 680, 440, hx("2a161c"), hx("100b0e"))
    # curtain
    curtain(c, 304, 132, 976, 556, base=hx("6d2a33"), folds=12, valance=54, trim=GOLD, trim_w=7.5,
            fringe=True, seed=12, light_col=hx("b9585e"), dark_col=hx("2a1014"))
    # central seam
    c.line([(640, 186), (640, 554)], hx("2a1014"), 5.0, alpha=0.8)
    c.line([(637, 190), (637, 552)], hx("c76a6d"), 2.0, alpha=0.45)
    # gold crest on the valance
    c.circle(640, 160, 34, fill=hx("4a2a1e"), outline=GOLD, width=4)
    c.circle(640, 160, 25, fill=hx("6d2a33"), outline=GOLD_D, width=2.4)
    star = []
    for k in range(10):
        ang = -math.pi / 2 + math.pi * 2 * k / 10
        rr = 15 if k % 2 == 0 else 6.6
        star.append((640 + math.cos(ang) * rr, 160 + math.sin(ang) * rr))
    c.poly(star, fill=mix(GOLD, LAMP, 0.5), outline=GOLD_D, width=1.6)
    # side columns of the proscenium
    for px in (250, 994):
        c.rect(px, 148, 36, 448, fill=hx("7d5c34"), outline=hx("2a1f13"), width=3, radius=4)
        c.rect(px + 5, 162, 7, 420, fill=hx("e0bd83"), alpha=0.65)
        c.rect(px + 24, 162, 7, 420, fill=hx("3f2e1d"), alpha=0.7)
        for k in range(6):
            c.line([(px + 12 + k * 3.2, 170), (px + 12 + k * 3.2, 574)], hx("5b4228"), 1.6, alpha=0.6)
        c.rect(px - 8, 140, 52, 18, fill=hx("a17a45"), outline=hx("2a1f13"), width=2.4, radius=3)
        c.rect(px - 8, 582, 52, 20, fill=hx("8c6a3d"), outline=hx("2a1f13"), width=2.4, radius=3)
    # entablature
    c.rect(236, 30, 808, 40, fill=hx("2e241a"), outline=hx("100c08"), width=3, radius=6)
    c.rect(246, 36, 788, 10, fill=hx("a17a45"))
    c.text(640, 58, "С Ц Е Н А", 17, hx("e0bd83"), font="serif", spacing=6.0)
    for px in (300, 980):
        c.circle(px, 52, 6, fill=GOLD, outline=GOLD_D, width=1.8)
    # stage lip / stage floor
    c.poly([(292, 574), (988, 574), (1012, 606), (268, 606)], fill=hx("2b1e15"), outline=hx("0f0b08"), width=3)
    c.poly([(304, 576), (976, 576), (994, 598), (286, 598)], fill=hx("83603a"))
    c.line([(306, 579), (974, 579)], hx("d8ae72"), 2.6, alpha=0.8)
    # footlights
    for i in range(9):
        fx = 360 + i * 70
        c.glow(fx, 590, 46, 34, LAMP, 0.55, 2.0)
        c.ellipse(fx, 584, 13, 7, fill=hx("3a2b1d"), outline=hx("1a130d"), width=2)
        c.ellipse(fx, 581, 9, 6, fill=mix(LAMP, WHITE, 0.55))
        c.ellipse(fx, 580, 4.5, 3.4, fill=WHITE)
    c.glow(640, 600, 400, 60, hx("ffc47a"), 0.5, 1.8)
    # light beam with dust
    c.soft_poly([(880, 0), (1020, 0), (760, 590), (500, 590)], hx("ffcf8f"), 0.09, 22)
    c.soft_poly([(910, 0), (980, 0), (690, 590), (590, 590)], hx("ffe0b0"), 0.06, 18)
    for _ in range(46):
        t = rng.uniform(0.05, 0.95)
        y = rng.uniform(80, 570)
        x = 900 + (640 - 900) * ((y - 80) / 500) + rng.uniform(-90, 90) * (0.4 + y / 700)
        c.dot(x, y, rng.uniform(0.7, 2.1), mix(LAMP, WHITE, rng.uniform(0.1, 0.7)), rng.uniform(0.22, 0.68))
    # --- center aisle carpet ---
    c.poly([(596, 600), (684, 600), (738, 720), (542, 720)], fill=hx("5a2028"), outline=hx("231015"), width=3)
    c.poly([(604, 604), (676, 604), (722, 720), (558, 720)], fill=hx("712a33"))
    c.line([(608, 606), (564, 720)], GOLD_D, 4.0)
    c.line([(672, 606), (716, 720)], GOLD_D, 4.0)
    c.poly([(618, 650), (660, 650), (668, 678), (610, 678)], outline=GOLD, width=2.4)
    c.glow(640, 660, 110, 60, hx("ffc47a"), 0.22, 1.8)
    # --- seat rows ---
    rows = [(604, 0.72, 0.62), (630, 0.82, 0.76), (660, 0.94, 0.9), (696, 1.08, 1.0)]
    for ri, (y, sc, lt) in enumerate(rows):
        if sc < 0.8:
            seat_row(c, y, sc, -8, 680, aisle_gap=(578, 696), rng=rng, light=lt)
            seat_row(c, y, sc, 696, 1290, aisle_gap=None, rng=rng, light=lt)
        else:
            # closer rows: bigger gap for the aisle
            seat_row(c, y, sc, -14, 575, aisle_gap=None, rng=rng, light=lt)
            seat_row(c, y, sc, 702, 1296, aisle_gap=None, rng=rng, light=lt)
    # aisle carpet over seat rows (keeps the aisle clean)
    c.poly([(588, 606), (692, 606), (744, 720), (536, 720)], fill=hx("5a2028"), outline=hx("231015"), width=3)
    c.poly([(596, 610), (684, 610), (728, 720), (552, 720)], fill=hx("712a33"))
    c.line([(600, 612), (558, 720)], GOLD_D, 4.0)
    c.line([(680, 612), (722, 720)], GOLD_D, 4.0)
    for yy in (640, 680, 716):
        hw = 48 + (yy - 610) * 0.24
        c.poly([(640 - hw + 6, yy), (640 + hw - 6, yy), (640 + hw, yy + 8), (640 - hw, yy + 8)], fill=hx("8f3a43"), alpha=0.7)
        c.line([(640 - hw + 6, yy), (640 + hw - 6, yy)], GOLD, 2.0, alpha=0.75)
    # dark foreground corners
    c.soft_poly([(0, 650), (400, 650), (260, 720), (0, 720)], hx("05070a"), 0.5, 24)
    c.soft_poly([(1280, 650), (880, 650), (1020, 720), (1280, 720)], hx("05070a"), 0.5, 24)
    return finish_bg(c, strength=0.7, start=0.34, end=1.06, top_fade=0.28, bottom_fade=0.34)


# ----------------------------------------------------------------------------
# STAGE / BACKSTAGE
# ----------------------------------------------------------------------------
def bg_stage():
    """Stage boards, wings, rigging ropes, one work light and a painted backdrop."""
    c = Canvas(1280, 720, ss=2)
    room = Room(vy=300, half=500)  # back wall x 140..1140, y 234..378; floor 378..720
    bx0, bx1, by0, by1 = room.bx0, room.bx1, room.by0, room.by1
    # dark backstage air
    c.rect(0, 0, 1280, 720, fill=hx("070b10"))
    # ceiling & upper rigging space
    c.grad_poly([(0, 0), (1280, 0), (bx1, by0), (bx0, by0)], hx("05080c"), hx("16212a"), mid=hx("0b1118"))
    # side walls upper
    for side in ("L", "R"):
        c.poly(room.side_quad(side, 0, 1, 0, 0.5), fill=hx("0e171e"))
        c.poly(room.side_quad(side, 0, 1, 0.5, 1.0), fill=hx("132029"))
    # painted backdrop on the back wall
    c.grad_poly(room.back_quad(0, 1, 0, 1), hx("0d1d2a"), hx("203a46"), mid=hx("152b38"))
    # painted moon / distant hills / tree line
    mx, my = 760, 282
    c.circle(mx, my, 38, fill=hx("cdd4c2"), alpha=0.82)
    c.circle(mx - 8, my - 6, 38, fill=hx("0f1d29"), alpha=0.75)
    c.glow(mx, my, 120, 110, hx("b7c6c2"), 0.25, 1.8)
    hills = [(140, 372), (220, 344), (300, 356), (390, 320), (500, 350), (610, 330), (700, 360), (790, 344), (900, 330), (1000, 352), (1100, 336), (1140, 360), (1140, 378), (140, 378)]
    c.poly(hills, fill=hx("122834"))
    c.poly([(140, 378), (140, 364), (240, 352), (330, 366), (470, 340), (560, 360), (700, 354), (840, 366), (960, 350), (1080, 362), (1140, 352), (1140, 378)], fill=hx("0b1a24"))
    # painted bare trees
    for tx in (300, 420, 980):
        c.line([(tx, 376), (tx + 6, 340), (tx - 4, 320)], hx("08131b"), 4)
        c.line([(tx + 4, 348), (tx + 22, 332)], hx("08131b"), 3)
        c.line([(tx + 2, 356), (tx - 16, 340)], hx("08131b"), 3)
    # back wall frame bottom shadow
    c.rect(bx0, by0, bx1 - bx0, 8, fill=hx("0a1218"))
    # floor
    persp_planks(c, room, hx("6b5238"), alt=hx("5c462f"), seam=hx("241b13"), light=hx("b08a58"),
                 boards=9, along="depth", seed=21, highlight=True)
    # stage marks (tape X / arrows)
    def mark(u, t, col=hx("d9b45c"), s=1.0):
        x, y = room.floor_pt(u, t)
        for dx, dy in [(-1, -1), (-1, 1)]:
            c.line([(x - 13 * s, y + dy * 5 * s), (x + 13 * s, y - dy * 5 * s)], col, 3.0, alpha=0.82)
    mark(0.36, 0.58, s=1.0)
    mark(0.62, 0.4, col=hx("c7c0a8"), s=0.7)
    # chalk / scuff streaks
    c.line([(480, 600), (560, 590), (620, 600)], hx("201812"), 3.2, alpha=0.5)
    c.line([(840, 660), (920, 650)], hx("201812"), 3.4, alpha=0.45)
    # --- wing curtains ---
    curtain(c, -8, 0, 210, 660, base=hx("4e2029"), folds=5, valance=46, trim=GOLD_D, trim_w=5.0,
            tieback=0.58, seed=1, light_col=hx("96434c"), dark_col=hx("1d0b0f"))
    curtain(c, 1090, 0, 1288, 660, base=hx("3f1d26"), folds=4, valance=46, trim=GOLD_D, trim_w=5.0,
            tieback=0.62, seed=2, light_col=hx("8b3d46"), dark_col=hx("180a0d"))
    # a mid leg (dark teal drape) at the right
    curtain(c, 930, 0, 1010, 560, base=hx("233b3f"), folds=3, valance=0, trim=hx("5c7a72"), trim_w=3.0,
            bottom_trim=True, seed=8, light_col=hx("486a68"), dark_col=hx("0d1a1c"))
    # --- rigging: ropes, pulleys, sandbag, batten ---
    c.rect(700, 48, 540, 12, fill=hx("3e3325"), outline=hx("17130e"), width=2.6, radius=3)
    c.rect(700, 48, 540, 4, fill=hx("a08050"), alpha=0.7)
    for i, rx in enumerate((820, 882, 946)):
        c.line([(rx, 12), (rx, 60)], hx("8a7a5e"), 5.0)
        c.circle(rx, 66, 13, fill=hx("6d604a"), outline=hx("1f1a13"), width=3)
        c.circle(rx, 66, 6, fill=hx("2f2a21"), outline=hx("12100c"), width=1.8)
        c.circle(rx, 66, 2.4, fill=hx("b9a478"))
        c.line([(rx + 8, 78), (rx + 8 + (i - 1) * 6, 250)], hx("a8946e"), 4.2)
        c.line([(rx + 10, 80), (rx + 10 + (i - 1) * 6, 248)], hx("d9c69c"), 1.4, alpha=0.65)
    # sandbag on the right rope
    c.line([(966, 250), (1000, 300)], hx("8a7a5e"), 4.0)
    c.poly(catmull([(988, 300), (1034, 306), (1042, 344), (1020, 368), (982, 360), (972, 326)], closed=True, steps=8),
           fill=hx("8a7a5c"), outline=hx("2a231a"), width=3.0)
    c.poly(catmull([(992, 308), (1028, 314), (1032, 342), (1014, 358)], closed=True, steps=8), fill=hx("b6a27b"), alpha=0.55)
    c.line([(1000, 300), (1004, 316)], hx("3a3126"), 6.0)
    # rope coil hanging near left wing
    for k in range(3):
        c.ellipse(232 + k * 2, 430 + k * 9, 24 - k * 3, 34 - k * 3, outline=hx("a8946e"), width=4.0)
    c.line([(232, 380), (232, 414)], hx("a8946e"), 4.0)
    c.line([(232, 380), (250, 340)], hx("8a7a5e"), 3.4)
    # --- work light on a tripod ---
    lx, ly = 366, 372
    c.glow(lx + 8, ly + 10, 320, 270, hx("ffcb7e"), 0.66, 1.8)
    c.glow(lx + 8, ly + 10, 120, 110, hx("ffe6b8"), 0.7, 1.9)
    c.glow(690, 630, 340, 100, hx("ffc47a"), 0.48, 1.8)
    c.soft_poly([(lx - 24, ly - 4), (lx + 42, ly + 2), (960, 680), (430, 700)], hx("ffcf8f"), 0.12, 20)
    # light on backdrop
    c.glow(760, 310, 300, 130, hx("ffcf8f"), 0.25, 1.9)
    # tripod
    c.line([(lx, 420), (lx - 58, 690)], hx("332a20"), 11.0)
    c.line([(lx, 420), (lx + 64, 690)], hx("332a20"), 11.0)
    c.line([(lx, 420), (lx + 4, 660)], hx("2a221a"), 8.0)
    c.line([(lx - 54, 684), (lx + 60, 684)], hx("2a221a"), 9.0)
    c.line([(lx - 3, 420), (lx - 3, 500)], hx("4c3f2e"), 9.0)
    c.line([(lx - 5, 424), (lx - 5, 500)], hx("8c7652"), 2.6, alpha=0.7)
    # lamp head (angled toward the stage)
    c.poly([(lx - 42, ly - 8), (lx - 30, ly - 36), (lx + 26, ly - 30), (lx + 46, ly + 2), (lx + 40, ly + 32), (lx - 22, ly + 32)],
           fill=hx("30343a"), outline=hx("0f1114"), width=3.4)
    c.poly([(lx - 38, ly - 6), (lx - 26, ly - 30), (lx + 22, ly - 25), (lx + 40, ly + 2), (lx + 34, ly + 26), (lx - 18, ly + 26)],
           fill=hx("4c5058"), outline=hx("16181c"), width=2.4)
    c.poly([(lx + 30, ly - 4), (lx + 44, ly + 2), (lx + 38, ly + 34), (lx + 24, ly + 26)], fill=hx("fff0c9"), outline=hx("7a6438"), width=2.4)
    c.ellipse(lx + 36, ly + 16, 8, 16, fill=WHITE)
    # barn doors
    c.poly([(lx + 28, ly - 10), (lx + 62, ly - 26), (lx + 66, ly - 2), (lx + 42, ly + 4)], fill=hx("2a2d32"), outline=hx("0f1114"), width=2.4)
    c.poly([(lx + 24, ly + 28), (lx + 58, ly + 46), (lx + 52, ly + 64), (lx + 22, ly + 42)], fill=hx("2a2d32"), outline=hx("0f1114"), width=2.4)
    # cable
    cable = catmull([(lx - 2, 490), (lx + 26, 560), (lx - 12, 630), (lx + 40, 692), (lx + 110, 688)], steps=9)
    c.line(cable, hx("1a1815"), 5.0)
    c.line([(p[0], p[1] - 1.6) for p in cable], hx("5c5242"), 1.4, alpha=0.6)
    # --- props: a wooden chair, right of the light pool ---
    chx, chy = 792, 548
    c.ellipse(chx + 34, 678, 70, 12, fill=VOID, alpha=0.45)
    # back legs
    c.line([(chx + 12, 580), (chx + 6, 672)], hx("3a2b1e"), 8)
    c.line([(chx + 64, 580), (chx + 72, 672)], hx("3a2b1e"), 8)
    # backrest
    c.rect(chx + 4, chy - 4, 68, 82, fill=hx("6b4c2f"), outline=hx("221910"), width=3.4, radius=6)
    c.rect(chx + 14, chy + 6, 48, 22, fill=hx("4c3521"), outline=hx("221910"), width=2.2, radius=3)
    c.rect(chx + 14, chy + 36, 48, 30, fill=hx("523a24"), outline=hx("221910"), width=2.2, radius=3)
    c.line([(chx + 10, chy - 2), (chx + 10, chy + 74)], hx("c29458"), 3.4, alpha=0.65)
    # seat
    c.poly([(chx - 6, 632), (chx + 78, 628), (chx + 86, 648), (chx - 2, 654)], fill=hx("7d5a38"), outline=hx("221910"), width=3.2)
    c.poly([(chx + 2, 654), (chx + 82, 648), (chx + 78, 664), (chx + 6, 670)], fill=hx("4c3521"), outline=hx("221910"), width=3.0)
    # front legs
    c.line([(chx + 2, 664), (chx + 2, 688)], hx("3a2b1e"), 9)
    c.line([(chx + 78, 662), (chx + 84, 684)], hx("3a2b1e"), 9)
    # a small crate left foreground
    crate(c, 78, 592, 118, 92, base=hx("7e6847"), seed=3)
    c.ellipse(278, 692, 80, 11, fill=VOID, alpha=0.4)
    # a prop crown / hat on the crate? keep a folded cloth
    c.poly([(96, 586), (166, 584), (176, 604), (88, 606)], fill=hx("7b2b30"), outline=hx("2e1216"), width=2.6)
    c.line([(104, 592), (164, 590)], GOLD, 2.6)
    # dust motes in the work light
    rng = random.Random(44)
    for _ in range(40):
        t = rng.uniform(0, 1)
        x = rng.uniform(360, 860) * (0.35 + t * 0.65) + 60
        y = rng.uniform(350, 670) * (0.35 + t * 0.65)
        c.dot(x, y, rng.uniform(0.7, 2.2), mix(LAMP, WHITE, rng.uniform(0.1, 0.6)), rng.uniform(0.25, 0.7) * (1 - t * 0.4))
    # vignette overlays
    c.soft_poly([(0, 0), (300, 0), (180, 300), (0, 380)], hx("04060a"), 0.55, 30)
    c.soft_poly([(1280, 0), (1040, 0), (1150, 360), (1280, 420)], hx("04060a"), 0.5, 30)
    return finish_bg(c, strength=0.72, start=0.32, end=1.05, top_fade=0.32, bottom_fade=0.34)


# ----------------------------------------------------------------------------
# KITCHEN / CANTEEN
# ----------------------------------------------------------------------------
def bg_kitchen():
    """Warm kitchen: enamel stove with kettle, table with tea, retro fridge, window, pendant lamp."""
    c = Canvas(1280, 720, ss=2)
    # wall
    c.vgrad(0, 0, 1280, 600, hx("d5c19c"), hx("b39a72"), mid=hx("c6b089"))
    # lower green band
    c.rect(0, 468, 1280, 132, fill=hx("5a6b55"))
    c.vgrad(0, 468, 1280, 132, hx("687a61"), hx("475845"))
    c.rect(0, 462, 1280, 10, fill=hx("7a6242"))
    c.rect(0, 462, 1280, 3, fill=hx("d8b77d"))
    # subtle wall panels
    for x in (20, 1000):
        c.rect(x, 20, 18, 440, fill=hx("c2ad86"))
        c.rect(x + 4, 28, 4, 424, fill=hx("ead7b1"), alpha=0.6)
    c.rect(0, 0, 1280, 16, fill=hx("e9d7b2"))
    c.rect(0, 16, 1280, 6, fill=hx("8a7454"))
    # floor
    rf = Room(vy=360, half=292)
    persp_checker(c, rf, 12, 7, hx("decfad"), hx("7a5a3d"), grout=hx("4e3a29"), t0=0.06, t1=1.0,
                  sheen=WHITE, grout_w=2.6)
    # --- window (snowy evening) ---
    window_view(c, 474, 88, 190, 218, arch=0, frame=hx("6b4f33"), frame_w=10,
                sky_top=hx("0a1524"), sky_bottom=hx("3d5878"), snow=True, city=True, seed=7,
                mullions=1, transoms=1, sill=True, sill_col=hx("8a6a45"))
    # checkered café curtains
    for (cx0, cw) in ((452, 34), (650, 34)):
        curtain(c, cx0, 76, cx0 + cw, 292, base=hx("b35a46"), folds=2, valance=0, trim=CREAM, trim_w=3.0,
                top_trim=False, bottom_trim=False, seed=cx0, light_col=hx("e08a6c"), dark_col=hx("5c2a20"))
    # curtain rod
    c.line([(444, 78), (692, 78)], hx("4a3624"), 7.0)
    c.circle(444, 78, 8, fill=BRASS, outline=hx("3a2b18"), width=2)
    c.circle(692, 78, 8, fill=BRASS, outline=hx("3a2b18"), width=2)
    # little herb pot on the sill
    c.poly([(618, 302), (648, 302), (644, 326), (622, 326)], fill=hx("a4603f"), outline=hx("3f2417"), width=2.4)
    c.rect(616, 298, 34, 8, fill=hx("b6704c"), outline=hx("3f2417"), width=2, radius=2)
    for dx, dy in [(-10, -18), (0, -26), (10, -18), (-4, -12), (6, -10)]:
        c.ellipse(633 + dx, 294 + dy, 8, 5, fill=hx("4e7a4e"), outline=hx("25422b"), width=1.8)
    c.line([(633, 298), (633, 282)], hx("35582f"), 2.4)
    # --- range hood & stove (left) ---
    # backsplash tiles
    for i in range(5):
        for j in range(4):
            tx, ty = 64 + i * 52, 240 + j * 38
            c.rect(tx, ty, 48, 34, fill=hx("d9c8a6") if (i + j) % 2 == 0 else hx("cdb994"), outline=hx("a18c6b"), width=1.6, radius=2)
            c.rect(tx + 4, ty + 4, 40, 5, fill=WHITE, alpha=0.24, radius=2)
    # hood chimney + hood
    c.rect(150, 0, 76, 112, fill=hx("8e949c"), outline=hx("3c4148"), width=2.8)
    c.rect(158, 0, 12, 108, fill=hx("c7ccd2"), alpha=0.7)
    c.rect(212, 0, 10, 108, fill=hx("5a6068"), alpha=0.7)
    c.poly([(92, 112), (284, 112), (330, 206), (48, 206)], fill=hx("7e858e"), outline=hx("33373d"), width=3.2)
    c.poly([(100, 120), (276, 120), (310, 190), (70, 190)], fill=hx("a4aab2"))
    c.poly([(100, 120), (276, 120), (282, 134), (94, 134)], fill=hx("d6d9dd"), alpha=0.8)
    c.poly([(48, 206), (330, 206), (322, 224), (56, 224)], fill=hx("4c525a"), outline=hx("23262a"), width=2.6)
    c.glow(190, 250, 150, 80, hx("ffcf8f"), 0.42, 1.8)
    c.rect(74, 220, 230, 12, fill=hx("ffdda1"), alpha=0.75, radius=4)
    # shelf with jars to the right of the hood
    c.rect(344, 246, 88, 8, fill=hx("674b30"), outline=hx("2a1e13"), width=2.2, radius=2)
    for (jx, jw, jh, col) in ((352, 20, 32, hx("7b2b30")), (376, 18, 26, hx("c69a54")), (398, 22, 36, hx("3f5b4a"))):
        c.rect(jx, 246 - jh, jw, jh, fill=col, outline=shade(col, 0.45), width=2, radius=3)
        c.rect(jx - 1, 246 - jh - 5, jw + 2, 7, fill=hx("6b4f33"), outline=hx("2a1e13"), width=1.8, radius=2)
        c.rect(jx + 3, 246 - jh + 6, jw - 6, 5, fill=CREAM, alpha=0.75, radius=1)
    # stove body
    c.rect(48, 404, 274, 210, fill=hx("d8cdb6"), outline=hx("3a3226"), width=3.4, radius=8)
    c.vgrad(52, 408, 266, 202, hx("e6dcc6"), hx("b8ab92"), mid=hx("d5c9b1"), radius=6)
    c.rect(56, 408, 258, 26, fill=hx("2e3136"), outline=hx("131518"), width=2.8, radius=4)
    # burners
    for bx_, by_ in ((108, 421), (172, 421), (242, 421)):
        c.ellipse(bx_, by_, 22, 6.5, fill=hx("15171a"), outline=hx("5b6067"), width=2.2)
        c.ellipse(bx_, by_, 12, 3.6, fill=hx("22252a"), outline=hx("454a50"), width=1.4)
    # oven door
    c.rect(82, 456, 186, 132, fill=hx("e4dac4"), outline=hx("3a3226"), width=3.0, radius=8)
    c.rect(96, 470, 158, 88, fill=hx("1b1c1f"), outline=hx("6b6049"), width=3.0, radius=5)
    c.vgrad(100, 474, 150, 80, hx("2f3237"), hx("141518"), radius=4)
    c.poly([(104, 478), (136, 478), (116, 550), (102, 550)], fill=WHITE, alpha=0.11)
    c.rect(100, 570, 152, 12, fill=hx("3c3a37"), outline=hx("1a1816"), width=2.2, radius=5)
    c.rect(110, 572, 132, 4, fill=hx("9ea3a8"), radius=2)
    # knobs & trim
    for kx in (102, 146, 190, 234):
        c.circle(kx, 444, 7.2, fill=hx("3a3d42"), outline=hx("17191c"), width=2.2)
        c.line([(kx, 444), (kx + 4, 440)], hx("e8dcc4"), 2.2)
    c.rect(56, 420, 18, 5, fill=hx("c8a56a"), alpha=0.8)
    # kettle on the left burner
    kx, ky = 150, 380
    c.glow(kx, ky, 70, 46, hx("ffcf8f"), 0.25, 1.8)
    c.poly(catmull([(kx - 28, ky + 34), (kx - 34, ky + 2), (kx - 20, ky - 18), (kx + 18, ky - 18), (kx + 34, ky + 2), (kx + 30, ky + 34)], closed=True, steps=8),
           fill=hx("8d3a35"), outline=hx("2e1210"), width=3.2)
    c.poly(catmull([(kx - 24, ky + 26), (kx - 27, ky + 2), (kx - 16, ky - 12), (kx - 2, ky - 12), (kx - 6, ky + 24)], closed=True, steps=8), fill=hx("c5655a"), alpha=0.7)
    c.ellipse(kx, ky - 18, 22, 6, fill=hx("6e2a27"), outline=hx("2e1210"), width=2.4)
    c.circle(kx, ky - 24, 5.2, fill=hx("e0b06a"), outline=hx("3a2b17"), width=2)
    c.poly([(kx - 28, ky - 6), (kx - 48, ky - 18), (kx - 44, ky - 26), (kx - 26, ky - 16)], fill=hx("8d3a35"), outline=hx("2e1210"), width=2.6)
    c.arc(kx, ky - 22, 22, 24, 190, 330, hx("3a2b1e"), 6.0)
    c.arc(kx, ky - 22, 22, 24, 190, 330, hx("8a6a45"), 2.4, alpha=0.65)
    # steam from kettle
    for k in range(2):
        pts = catmull([(kx - 10 + k * 20, ky - 40), (kx - 22 + k * 26, ky - 64), (kx - 8 + k * 18, ky - 86), (kx - 18 + k * 22, ky - 108)], steps=8)
        c.line(pts, CREAM, 5.0 - k, alpha=0.3)
    # pot on the right burner
    px_, py_ = 248, 376
    c.rect(px_ - 24, py_ - 12, 48, 36, fill=hx("6b7680"), outline=hx("252b31"), width=3.0, radius=5)
    c.vgrad(px_ - 20, py_ - 9, 16, 30, hx("aab1b8"), hx("737e88"), radius=3)
    c.ellipse(px_, py_ - 12, 26, 7, fill=hx("8a959e"), outline=hx("252b31"), width=2.8)
    c.ellipse(px_, py_ - 12, 20, 4.4, fill=hx("4a3a2c"))
    c.ellipse(px_, py_ - 12, 13, 2.6, fill=hx("7b4a35"))
    c.line([(px_ - 34, py_ - 6), (px_ + 34, py_ - 6)], hx("252b31"), 5.0)
    for dx in (-36, 36):
        c.rect(px_ + dx - 5, py_ - 12, 10, 9, fill=hx("3a4148"), outline=hx("171b1f"), width=2, radius=3)
    # steam from pot
    pts = catmull([(px_ - 4, py_ - 34), (px_ - 16, py_ - 58), (px_ + 2, py_ - 76), (px_ - 10, py_ - 98)], steps=8)
    c.line(pts, CREAM, 5.0, alpha=0.28)
    # --- base cabinets under the window ---
    c.rect(324, 438, 474, 156, fill=hx("7d5a36"), outline=hx("2a1e13"), width=3.2, radius=4)
    c.vgrad(328, 442, 466, 150, hx("8a653d"), hx("654728"))
    c.rect(320, 424, 482, 20, fill=hx("422f1e"), outline=hx("1c130c"), width=2.6, radius=3)
    c.rect(322, 424, 478, 8, fill=hx("b48c58"))
    for i in range(3):
        px = 340 + i * 148
        c.rect(px, 454, 132, 122, fill=hx("765532"), outline=hx("2a1e13"), width=2.6, radius=4)
        c.rect(px + 8, 462, 116, 106, outline=hx("a27c4a"), width=2.0, radius=3, alpha=0.8)
        c.rect(px + 54, 468, 24, 6, fill=hx("3a2c1c"), radius=3)
        c.circle(px + 66, 471, 4.6, fill=GOLD, outline=GOLD_D, width=1.6)
    # canisters on the counter
    for (cx_, cw_, ch_, col) in ((360, 36, 44, hx("b3593f")), (406, 32, 38, hx("d9c8a4")), (446, 30, 50, hx("4e6b54"))):
        c.rect(cx_, 424 - ch_, cw_, ch_, fill=col, outline=shade(col, 0.42), width=2.4, radius=4)
        c.rect(cx_ - 2, 424 - ch_ - 7, cw_ + 4, 9, fill=hx("5a4329"), outline=hx("241a10"), width=2, radius=3)
        c.rect(cx_ + 5, 424 - ch_ + 10, cw_ - 10, 10, fill=CREAM, alpha=0.78, radius=1)
        c.line([(cx_ + 8, 424 - ch_ + 14), (cx_ + cw_ - 8, 424 - ch_ + 14)], INK, 1.6, alpha=0.55)
    # cutting board + bowl
    c.poly([(492, 412), (604, 408), (614, 424), (502, 428)], fill=hx("a37c4a"), outline=hx("3a2a19"), width=2.4)
    c.ellipse(566, 406, 30, 12, fill=hx("d3c6aa"), outline=hx("6e6046"), width=2.6)
    c.ellipse(566, 403, 24, 8, fill=hx("a8b56a"))
    for k in range(4):
        c.circle(556 + k * 7, 400 - (k % 2) * 3, 4.6, fill=hx("c7d17e") if k % 2 else hx("d98a5b"), outline=hx("4c5a2a") if k % 2 else hx("6e3a22"), width=1.4)
    # hanging copper pans on the wall right of window
    c.rect(728, 210, 248, 9, fill=hx("5a4329"), outline=hx("241a10"), width=2.4, radius=3)
    for i, (px, pr) in enumerate(((770, 26), (834, 34), (904, 24), (950, 20))):
        c.line([(px, 214), (px, 232)], hx("3a2b1c"), 4.0)
        c.circle(px, 246 + pr * 0.3, pr, fill=hx("a8643c"), outline=hx("3a2114"), width=3.0)
        c.circle(px, 246 + pr * 0.3, pr * 0.62, fill=hx("c07b4c"), outline=hx("6e4226"), width=2.0)
        c.arc(px, 246 + pr * 0.3, pr * 0.8, pr * 0.8, 200, 310, hx("e6b07a"), 2.6, alpha=0.7)
        c.line([(px + pr * 0.8, 246 + pr * 0.3), (px + pr + 18, 256 + pr * 0.3)], hx("3a2b1c"), 5.0)
    # shelf with plates under the pans
    c.rect(726, 330, 250, 8, fill=hx("5a4329"), outline=hx("241a10"), width=2.4, radius=3)
    for k in range(4):
        c.rect(744 + k * 56, 308, 40, 22, fill=hx("d7c6a6") if k != 2 else hx("b35a46"), outline=hx("7a6547"), width=2.2, radius=3)
        c.rect(748 + k * 56, 312, 32, 6, fill=WHITE, alpha=0.25, radius=2)
    # --- retro fridge (right) ---
    c.ellipse(1118, 664, 140, 20, fill=VOID, alpha=0.42)
    c.rect(994, 238, 242, 424, fill=hx("bcc7b4"), outline=hx("30382f"), width=3.6, radius=26)
    c.vgrad(998, 242, 234, 416, hx("d6decf"), hx("95a593"), mid=hx("bcc7b4"), radius=24)
    c.rect(998, 242, 70, 416, fill=WHITE, alpha=0.16, radius=24)
    c.rect(1006, 248, 18, 400, fill=hx("eef3e7"), alpha=0.55, radius=9)
    c.rect(1196, 260, 22, 388, fill=hx("5f6d5d"), alpha=0.5, radius=10)
    # freezer seam
    c.line([(1002, 362), (1228, 362)], hx("2e382f"), 5.0)
    c.line([(1002, 367), (1228, 367)], hx("e3eadc"), 2.4, alpha=0.65)
    # handles
    for (hy0, hh) in ((292, 46), (398, 84)):
        c.rect(1206, hy0, 12, hh, fill=hx("3a403a"), outline=hx("171b17"), width=2.4, radius=6)
        c.rect(1209, hy0 + 5, 4, hh - 10, fill=hx("b7c2b7"), radius=2)
    # magnets & notes
    c.rect(1040, 392, 48, 54, fill=hx("e9dfc8"), outline=hx("8f8067"), width=2, radius=2)
    c.line([(1048, 404), (1078, 404)], INK, 2.0, alpha=0.6)
    c.line([(1048, 412), (1072, 412)], INK, 2.0, alpha=0.5)
    c.line([(1048, 420), (1078, 420)], INK, 2.0, alpha=0.5)
    c.circle(1064, 394, 5.2, fill=RED, outline=hx("5e1f1f"), width=1.8)
    c.rect(1104, 404, 42, 38, fill=hx("e3cfa4"), outline=hx("8f8067"), width=2, radius=2)
    c.line([(1110, 416), (1138, 416)], INK, 2.0, alpha=0.55)
    c.line([(1110, 424), (1132, 424)], INK, 2.0, alpha=0.5)
    c.circle(1126, 406, 5.0, fill=GOLD, outline=GOLD_D, width=1.8)
    c.rect(1118, 452, 38, 32, fill=hx("7b2b30"), outline=hx("341114"), width=2, radius=2)
    c.text(1137, 468, "ЧАЙ", 11, CREAM, font="sans", spacing=1.0)
    c.circle(1136, 454, 4.6, fill=hx("e6d7aa"), outline=hx("6e6046"), width=1.6)
    # bowl on top of the fridge
    c.ellipse(1090, 238, 52, 12, fill=hx("d3c4a2"), outline=hx("5c4a33"), width=2.8)
    c.ellipse(1090, 232, 46, 8, fill=hx("b9a67f"), outline=hx("5c4a33"), width=2.2)
    for k, col in enumerate((hx("c14a4a"), hx("d9a441"), hx("6f8a4a"))):
        c.circle(1072 + k * 17, 228 - (k % 2) * 4, 9, fill=col, outline=shade(col, 0.45), width=2)
    # --- chairs behind the table ---
    for (cx_, flip) in ((355, 1), (926, -1)):
        c.ellipse(cx_ + 6, 700, 52, 10, fill=VOID, alpha=0.4)
        c.rect(cx_ - 6, 466, 78, 104, fill=hx("6a4b2f"), outline=hx("241a10"), width=3.2, radius=14)
        c.rect(cx_ + 4, 478, 58, 20, fill=hx("4a3320"), outline=hx("241a10"), width=2.2, radius=6)
        c.rect(cx_ + 4, 506, 58, 44, fill=hx("533a24"), outline=hx("241a10"), width=2.2, radius=6)
        c.line([(cx_ + 8, 470), (cx_ + 8, 566)], hx("bd9258"), 3.4, alpha=0.6)
        c.rect(cx_ + 4, 606, 12, 88, fill=hx("3c2c1c"), outline=hx("1a130c"), width=2.2)
        c.rect(cx_ + 58, 606, 12, 88, fill=hx("3c2c1c"), outline=hx("1a130c"), width=2.2)
    # --- table (foreground) ---
    c.ellipse(650, 692, 290, 26, fill=VOID, alpha=0.46)
    # legs
    for lx in (438, 846):
        c.rect(lx, 610, 18, 86, fill=hx("4a3320"), outline=hx("1c130c"), width=2.6, radius=4)
    # tablecloth top
    c.poly([(386, 500), (906, 500), (944, 598), (356, 598)], fill=hx("e8d9bb"), outline=hx("7a6547"), width=3.2)
    c.vgrad(390, 504, 512, 90, hx("f1e5cc"), hx("d8c6a5"))
    # red border lines on cloth
    c.line([(396, 520), (900, 520)], hx("a64a44"), 5.0, alpha=0.85)
    c.line([(388, 542), (906, 542)], hx("a64a44"), 2.4, alpha=0.7)
    # tablecloth drape (scalloped)
    pts = [(356, 598), (944, 598), (950, 632)]
    for k in range(1, 7):
        xx = 944 - (944 - 356) * k / 7
        pts.append((xx, 638 + 12 * abs(math.sin(k * math.pi / 2))))
    pts.append((350, 632))
    c.poly(pts, fill=hx("d6c4a0"), outline=hx("7a6547"), width=2.8)
    # cloth fold hints
    for fx in (440, 560, 700, 820, 890):
        c.line([(fx, 602), (fx + 4, 634)], hx("b7a482"), 2.4, alpha=0.65)
    # teapot
    tx, ty = 636, 502
    c.ellipse(tx + 4, ty + 44, 52, 11, fill=VOID, alpha=0.34)
    c.poly(catmull([(tx - 44, ty + 28), (tx - 48, ty - 4), (tx - 28, ty - 28), (tx + 24, ty - 28), (tx + 46, ty - 2), (tx + 42, ty + 28), (tx, ty + 36)], closed=True, steps=9),
           fill=hx("a94e46"), outline=hx("3a1714"), width=3.4)
    c.poly(catmull([(tx - 38, ty + 20), (tx - 40, ty - 2), (tx - 24, ty - 20), (tx - 8, ty - 20), (tx - 10, ty + 22)], closed=True, steps=8),
           fill=hx("cf7669"), alpha=0.72)
    # spout
    c.poly([(tx - 42, ty - 2), (tx - 68, ty - 28), (tx - 80, ty - 22), (tx - 54, ty + 10)], fill=hx("a94e46"), outline=hx("3a1714"), width=3.0)
    # handle
    c.arc(tx + 44, ty + 2, 28, 30, 275, 100, hx("3a1714"), 9.0)
    c.arc(tx + 44, ty + 2, 28, 30, 275, 100, hx("a94e46"), 4.6)
    c.ellipse(tx, ty - 28, 28, 8, fill=hx("8f3c36"), outline=hx("3a1714"), width=2.6)
    c.ellipse(tx, ty - 34, 10, 7, fill=hx("d9b06a"), outline=hx("4a371d"), width=2.2)
    c.ellipse(tx, ty - 40, 5.2, 4.4, fill=hx("f0d39a"), outline=hx("4a371d"), width=1.8)
    # cream stripe / dots on the teapot
    c.line([(tx - 36, ty + 8), (tx + 36, ty + 8)], CREAM, 3.2, alpha=0.8)
    for k in range(4):
        c.circle(tx - 24 + k * 16, ty + 20, 3.2, fill=CREAM, alpha=0.82)
    # steam from the spout
    steam = catmull([(tx - 76, ty - 36), (tx - 88, ty - 60), (tx - 68, ty - 80), (tx - 82, ty - 104)], steps=9)
    c.line(steam, CREAM, 6.0, alpha=0.32)
    c.line(catmull([(tx - 66, ty - 40), (tx - 60, ty - 62), (tx - 74, ty - 84)], steps=8), CREAM, 4.0, alpha=0.22)
    # cups and saucers
    for (cx_, cy_, flip) in ((512, 532, 1), (760, 530, -1)):
        c.ellipse(cx_, cy_ + 16, 34, 8, fill=VOID, alpha=0.34)
        c.ellipse(cx_, cy_ + 11, 31, 9, fill=hx("d9c9aa"), outline=hx("6e5c40"), width=2.6)
        c.ellipse(cx_, cy_ + 8, 23, 6, fill=hx("c3b18f"), outline=hx("6e5c40"), width=1.8)
        c.poly([(cx_ - 20, cy_ - 10), (cx_ + 20, cy_ - 10), (cx_ + 15, cy_ + 10), (cx_ - 14, cy_ + 10)], fill=hx("e9dcc2"), outline=hx("5c4a33"), width=2.8)
        c.ellipse(cx_, cy_ - 10, 20, 5.6, fill=hx("6b3a2a"), outline=hx("5c4a33"), width=2.2)
        c.ellipse(cx_, cy_ - 10, 15, 3.6, fill=hx("3f2219"))
        c.arc(cx_ + flip * 20, cy_ - 2, 11, 11, 270 if flip > 0 else 90, 90 if flip > 0 else 270, hx("5c4a33"), 5.0)
        c.line([(cx_ - 14, cy_ - 4), (cx_ - 10, cy_ + 6)], hx("fff6e2"), 2.4, alpha=0.6)
        c.line([(cx_ + 6, cy_ - 16), (cx_ + 2, cy_ - 30)], CREAM, 3.6, alpha=0.25)
    # plate with bread
    c.ellipse(836, 534, 46, 14, fill=hx("d5c5a5"), outline=hx("5c4a33"), width=2.8)
    c.ellipse(836, 530, 38, 10, fill=hx("ece0c8"), outline=hx("8b7a5c"), width=2.0)
    for k, (bx, by, rot) in enumerate(((818, 522, -1), (838, 520, 0), (854, 524, 1))):
        c.ellipse(bx, by, 19, 10, fill=hx("c58c4c"), outline=hx("5a3a1c"), width=2.4)
        c.arc(bx, by, 11, 5, 200, 340, hx("e6b577"), 2.6, alpha=0.8)
    c.line([(806, 530), (820, 536)], hx("6e4a26"), 2.0, alpha=0.7)
    c.line([(844, 528), (858, 534)], hx("6e4a26"), 2.0, alpha=0.7)
    # a folded napkin / letter near the front edge
    c.poly([(560, 574), (656, 570), (664, 592), (566, 596)], fill=hx("e6d8bd"), outline=hx("8a7658"), width=2.4)
    c.line([(578, 582), (646, 579)], hx("8a7652"), 2.0, alpha=0.6)
    c.poly([(566, 604), (654, 600), (660, 618), (570, 622)], fill=hx("c14a4a"), outline=hx("5e2222"), width=2.4)
    # --- pendant lamp over the table ---
    pendant_lamp(c, 652, 0, 136, s=1.3, glow_r=270, strength=0.62, shade_col=hx("7a4a30"))
    # warm light pools
    c.glow(652, 510, 300, 110, hx("ffcb82"), 0.46, 1.8)
    c.glow(180, 430, 190, 120, hx("ffcb82"), 0.28, 1.8)
    c.glow(1118, 470, 180, 170, hx("ffe0ad"), 0.16, 1.8)
    return finish_bg(c, strength=0.58, start=0.38, end=1.07, top_fade=0.22, bottom_fade=0.3)


