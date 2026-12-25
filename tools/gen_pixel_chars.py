#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""UNPLAYED ACT — пиксельные персонажи для мира: 4 направления × (2 idle + 4 walk), 32×44, 6×4 кадров."""
from __future__ import annotations
import os, sys
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "gen", "pixel", "world")
os.makedirs(OUT, exist_ok=True)
CW, CELL_H = 32, 44
INK = (18, 14, 19, 255)

CH = {
 "egor": dict(skin=(232,189,156), skin_d=(201,152,119), hair=(46,38,34), hair_hi=(74,61,53), coat=(47,93,140), coat_d=(33,68,104), coat_hi=(86,140,190), pants=(42,48,58), shoes=(26,24,24), accent=(200,170,90), style="messy", bag=True),
 "marina": dict(skin=(236,199,168), skin_d=(207,159,127), hair=(74,48,37), hair_hi=(109,74,56), coat=(165,133,63), coat_d=(127,100,44), coat_hi=(196,165,88), pants=(60,52,48), shoes=(34,28,26), accent=(233,223,200), style="bun", long=True),
 "pavel": dict(skin=(223,179,146), skin_d=(189,141,108), hair=(142,139,134), hair_hi=(181,178,172), coat=(51,70,92), coat_d=(36,51,69), coat_hi=(74,96,121), pants=(44,48,54), shoes=(28,26,26), accent=(160,120,60), style="short", moustache=True, stubble=True),
 "gushchin": dict(skin=(224,181,147), skin_d=(190,142,109), hair=(150,147,142), hair_hi=(184,181,175), coat=(47,64,88), coat_d=(33,48,66), coat_hi=(70,90,118), pants=(36,42,52), shoes=(24,24,26), accent=(200,160,70), style="cap", cap=(46,63,86), cap_d=(31,44,62), moustache=True, badge=True, plump=True),
 "tamara": dict(skin=(236,194,160), skin_d=(205,156,121), hair=(169,164,157), hair_hi=(196,191,184), coat=(123,48,56), coat_d=(90,32,39), coat_hi=(154,68,75), pants=(70,40,40), shoes=(34,26,24), accent=(230,221,200), style="kerchief", kerchief=(143,138,128), kerchief_d=(111,106,98), apron=True, plump=True),
 "denis": dict(skin=(230,189,156), skin_d=(197,150,117), hair=(154,124,90), hair_hi=(184,152,114), coat=(38,40,46), coat_d=(23,24,28), coat_hi=(58,61,69), pants=(30,32,38), shoes=(22,22,24), accent=(107,74,82), style="swept", scarf=(107,74,82), thin=True),
 "chistov": dict(skin=(220,176,142), skin_d=(185,136,100), hair=(106,90,74), hair_hi=(138,118,96), coat=(90,94,64), coat_d=(61,64,41), coat_hi=(119,123,85), pants=(52,54,44), shoes=(26,26,24), accent=(122,114,96), style="cap", cap=(90,91,62), cap_d=(63,64,42), stubble=True),
 "vorontsov": dict(skin=(227,185,153), skin_d=(194,146,114), hair=(43,42,46), hair_hi=(69,68,74), coat=(42,47,56), coat_d=(27,31,38), coat_hi=(65,72,84), pants=(30,33,40), shoes=(20,20,24), accent=(216,211,198), style="slick", tie=(109,42,51), glasses=True, long=True),
 "alina": dict(skin=(240,201,169), skin_d=(212,165,131), hair=(140,74,52), hair_hi=(181,106,76), coat=(63,94,80), coat_d=(44,68,57), coat_hi=(88,122,104), pants=(44,48,52), shoes=(28,26,26), accent=(163,81,60), style="pony", scarf=(163,81,60), long=True),
 "nadezhda": dict(skin=(228,185,152), skin_d=(195,146,113), hair=(165,160,154), hair_hi=(196,191,184), coat=(77,94,122), coat_d=(55,70,94), coat_hi=(106,125,154), pants=(50,54,64), shoes=(30,28,28), accent=(217,210,194), style="kerchief", kerchief=(111,124,148), kerchief_d=(85,97,122), apron=True, plump=True),
 "viktor": dict(skin=(226,183,149), skin_d=(192,143,109), hair=(138,122,104), hair_hi=(168,152,128), coat=(90,74,58), coat_d=(64,52,39), coat_hi=(118,98,80), pants=(52,46,40), shoes=(28,26,24), accent=(216,205,182), style="swept", tie=(90,58,42), glasses=True, beard=True),
 "elena": dict(skin=(236,197,165), skin_d=(207,159,126), hair=(217,192,142), hair_hi=(239,224,184), coat=(47,74,58), coat_d=(33,52,40), coat_hi=(72,99,79), pants=(36,42,38), shoes=(26,24,24), accent=(230,220,198), style="bob", glasses=True, long=True),
 "lvov": dict(skin=(230,188,155), skin_d=(197,149,114), hair=(176,171,163), hair_hi=(201,196,188), coat=(90,74,56), coat_d=(63,52,39), coat_hi=(118,98,76), pants=(52,46,42), shoes=(28,26,24), accent=(222,214,194), style="bald", tie=(74,90,106), glasses=True, stubble=True),
 "nikita": dict(skin=(230,189,156), skin_d=(197,150,117), hair=(58,53,48), hair_hi=(82,74,66), coat=(74,80,86), coat_d=(52,56,62), coat_hi=(100,106,112), pants=(46,48,52), shoes=(26,26,26), accent=(150,150,148), style="short"),
 "vetrov": dict(skin=(223,179,146), skin_d=(190,142,109), hair=(90,90,88), hair_hi=(122,122,118), coat=(106,110,116), coat_d=(78,82,88), coat_hi=(134,138,144), pants=(52,54,58), shoes=(28,28,28), accent=(84,88,94), style="cap", cap=(106,110,116), cap_d=(78,82,88), glasses=True),
}

def R(d, x, y, w, h, c):
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)

def outlined(d, x, y, w, h, c, ink=INK):
    d.rectangle([x - 1, y - 1, x + w, y + h], fill=ink)
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)

def rgb(c, f):
    return (max(0, min(255, int(c[0] * f))), max(0, min(255, int(c[1] * f))), max(0, min(255, int(c[2] * f))), 255)

def draw_char(cid, direction, phase):
    """phase: 0/1 idle, 2..5 walk. Возвращает Image 32x44."""
    cfg = CH[cid]
    im = Image.new("RGBA", (CW, CELL_H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    skin, skin_d = cfg["skin"] + (255,), cfg["skin_d"] + (255,)
    hair, hair_hi = cfg["hair"] + (255,), cfg["hair_hi"] + (255,)
    coat, coat_d, coat_hi = cfg["coat"] + (255,), cfg["coat_d"] + (255,), cfg["coat_hi"] + (255,)
    pants, shoes = cfg["pants"] + (255,), cfg["shoes"] + (255,)
    acc = cfg.get("accent", (200, 170, 90)) + (255,)
    moving = phase >= 2
    step = (phase - 2) if moving else 0
    bob = 0
    if moving:
        bob = -1 if step in (0, 2) else 0
    else:
        bob = 1 if phase == 1 else 0
    # ---- ноги
    legy = 30
    stride = 0
    if moving:
        if direction in ("down", "up"):
            stride = 1 if step in (0, 2) else 0
        else:
            stride = 2 if step in (0, 2) else 0
    if direction in ("down", "up"):
        lx1, lx2 = 11, 17
        ly1, ly2 = legy, legy
        if moving and stride:
            ly1, ly2 = legy - 1, legy + 1
        outlined(d, lx1, ly1, 5, 9 - (0), pants, INK)
        outlined(d, lx2, ly2, 5, 9, pants, INK)
        # ботинки
        outlined(d, lx1 - 1, ly1 + 8, 7, 3, shoes, INK)
        outlined(d, lx2 - 1, ly2 + 8, 7, 3, shoes, INK)
    else:
        # профиль: ноги с шагом по X
        off1 = -2 if (moving and step in (0, 2)) else (2 if (moving and step in (1, 3)) else 0)
        off2 = 2 if (moving and step in (0, 2)) else (-2 if (moving and step in (1, 3)) else 0)
        o1, o2 = (off1, off2) if direction == "left" else (-off2, -off1)
        outlined(d, 12 + o1, legy, 6, 9, pants, INK)
        outlined(d, 15 + o2, legy, 6, 9, pants, INK)
        outlined(d, 11 + o1, legy + 8, 8, 3, shoes, INK)
        outlined(d, 15 + o2, legy + 8, 8, 3, shoes, INK)
    # ---- корпус
    ty = 18 + bob
    long = bool(cfg.get("long"))
    bottom = 33 + bob if long else 31 + bob
    if cfg.get("plump"):
        outlined(d, 7, ty, 18, bottom - ty, coat, INK)
    else:
        outlined(d, 8, ty, 16, bottom - ty, coat, INK)
    # тень по правому краю и блик слева
    if direction != "left":
        R(d, 22 if cfg.get("plump") else 21, ty + 1, 2, min(bottom - ty - 1, 11), coat_d)
    R(d, 9, ty + 1, 2, min(bottom - ty - 2, 9), coat_hi)
    # ---- руки
    swing = 0
    if moving:
        swing = 1 if step in (0, 2) else -1
    if direction in ("down", "up"):
        ay = 19 + bob
        outlined(d, 4, ay + max(0, swing), 5, 13, coat, INK)
        outlined(d, 23, ay + max(0, -swing), 5, 13, coat, INK)
        outlined(d, 4, ay + 12 + max(0, swing), 5, 4, skin, INK)
        outlined(d, 23, ay + 12 + max(0, -swing), 5, 4, skin, INK)
    else:
        ax = 15 if direction == "left" else 12
        outlined(d, ax + (1 if direction == "left" else -1), 20 + bob, 5, 12, coat, INK)
        outlined(d, ax + (1 if direction == "left" else -1), 31 + bob, 5, 4, skin, INK)
    # ---- аксессуары одежды
    if cfg.get("apron"):
        R(d, 11, ty + 4, 10, bottom - ty - 5, acc)
        R(d, 11, ty + 4, 10, 1, rgb(acc, 0.82))
        R(d, 12, ty + 7, 1, bottom - ty - 9, rgb(acc, 0.86))
    if cfg.get("tie") and direction != "up":
        tie = cfg["tie"] + (255,)
        R(d, 15, ty + 1, 2, 7, tie)
        R(d, 14, ty + 7, 4, 2, tie)
    if cfg.get("scarf"):
        sc = cfg["scarf"] + (255,)
        R(d, 10, ty - 1, 12, 4, sc)
        R(d, 9, ty, 4, 8, sc)
        R(d, 10, ty, 2, 8, rgb(sc, 1.18))
        R(d, 12, ty + 3, 8, 1, rgb(sc, 0.78))
    if cfg.get("badge"):
        R(d, 21, ty + 4, 3, 3, acc)
    if cfg.get("bag"):
        R(d, 7, ty + 6, 3, 9, acc)
        R(d, 10, ty + 1, 10, 2, rgb(acc, 0.72))
    if cid == "egor":
        # рюкзак за спиной (виден сзади/сбоку) и шарф-воротник
        if direction == "up":
            outlined(d, 8, ty + 2, 16, 11, (74, 58, 42, 255), INK)
            R(d, 9, ty + 3, 14, 2, (98, 78, 56, 255))
            R(d, 13, ty + 6, 6, 4, (56, 44, 32, 255))
        R(d, 11, ty - 1, 10, 3, (200, 170, 90, 255))
        R(d, 15, ty, 6, 2, (170, 140, 70, 255))
    # ---- шея и голова
    hy = 3 + bob
    R(d, 14, hy + 11, 4, 3, skin_d)
    if direction == "up":
        outlined(d, 10, hy, 12, 12, skin, INK)
    elif direction == "left":
        outlined(d, 9, hy, 13, 12, skin, INK)
        R(d, 10, hy + 2, 2, 2, rgb(skin, 1.1))
    elif direction == "right":
        outlined(d, 10, hy, 13, 12, skin, INK)
        R(d, 20, hy + 2, 2, 2, rgb(skin, 1.1))
    else:
        outlined(d, 10, hy, 12, 12, skin, INK)
    # ---- волосы / головные уборы (лицо: глаза на hy+5, рот на hy+9 — не перекрываем)
    st = cfg["style"]
    if st == "cap":
        capc = cfg["cap"] + (255,)
        capd = cfg["cap_d"] + (255,)
        if direction == "up":
            outlined(d, 9, hy - 2, 14, 8, capc, INK)
            R(d, 10, hy + 4, 12, 2, capd)
        elif direction == "left":
            outlined(d, 9, hy - 2, 14, 7, capc, INK)
            outlined(d, 3, hy + 3, 9, 3, capd, INK)
        elif direction == "right":
            outlined(d, 9, hy - 2, 14, 7, capc, INK)
            outlined(d, 20, hy + 3, 9, 3, capd, INK)
        else:
            outlined(d, 9, hy - 2, 14, 8, capc, INK)
            outlined(d, 8, hy + 3, 16, 3, capd, INK)
            R(d, 11, hy, 4, 1, rgb(capc, 1.28))
            R(d, 15, hy + 4, 2, 2, acc)
        if direction in ("down", "left"):
            R(d, 9, hy + 5, 2, 4, hair)
        if direction in ("down", "right"):
            R(d, 21, hy + 5, 2, 4, hair)
    elif st == "kerchief":
        kc = cfg["kerchief"] + (255,)
        kd = cfg["kerchief_d"] + (255,)
        if direction == "up":
            outlined(d, 8, hy - 3, 16, 15, kc, INK)
            R(d, 9, hy - 1, 7, 5, rgb(kc, 1.16))
            outlined(d, 12, hy + 9, 8, 6, kd, INK)
        elif direction == "left":
            outlined(d, 8, hy - 3, 15, 10, kc, INK)
            R(d, 9, hy - 1, 6, 4, rgb(kc, 1.16))
            outlined(d, 19, hy + 4, 7, 7, kd, INK)
            R(d, 11, hy + 5, 7, 4, skin)
        elif direction == "right":
            outlined(d, 9, hy - 3, 15, 10, kc, INK)
            R(d, 14, hy - 1, 6, 4, rgb(kc, 1.16))
            outlined(d, 6, hy + 4, 7, 7, kd, INK)
            R(d, 14, hy + 5, 7, 4, skin)
        else:
            outlined(d, 8, hy - 3, 16, 8, kc, INK)
            outlined(d, 7, hy + 3, 4, 8, kc, INK)
            outlined(d, 21, hy + 3, 4, 8, kc, INK)
            R(d, 10, hy - 2, 7, 2, rgb(kc, 1.2))
            R(d, 21, hy + 11, 4, 5, kd)
            R(d, 10, hy + 2, 12, 2, rgb(kc, 0.86))
    elif st == "bun":
        if direction == "up":
            outlined(d, 9, hy - 1, 14, 13, hair, INK)
            outlined(d, 13, hy - 7, 7, 7, hair, INK)
            R(d, 14, hy - 6, 3, 4, hair_hi)
        elif direction == "left":
            outlined(d, 10, hy - 1, 13, 7, hair, INK)
            outlined(d, 17, hy - 7, 7, 7, hair, INK)
            R(d, 11, hy, 7, 2, hair_hi)
            R(d, 19, hy + 4, 4, 7, hair)
        elif direction == "right":
            outlined(d, 9, hy - 1, 13, 7, hair, INK)
            outlined(d, 6, hy - 7, 7, 7, hair, INK)
            R(d, 13, hy, 7, 2, hair_hi)
            R(d, 7, hy + 4, 4, 7, hair)
        else:
            outlined(d, 9, hy - 1, 14, 5, hair, INK)
            R(d, 10, hy, 5, 2, hair_hi)
            R(d, 9, hy + 3, 2, 6, hair)
            R(d, 21, hy + 3, 2, 6, hair)
            outlined(d, 13, hy - 6, 7, 6, hair, INK)
            R(d, 14, hy - 5, 3, 3, hair_hi)
    elif st == "pony":
        if direction == "up":
            outlined(d, 9, hy - 1, 14, 13, hair, INK)
            R(d, 10, hy + 1, 7, 3, hair_hi)
        elif direction == "left":
            outlined(d, 9, hy - 1, 14, 6, hair, INK)
            R(d, 11, hy, 8, 2, hair_hi)
            R(d, 18, hy + 3, 4, 6, hair)
        elif direction == "right":
            outlined(d, 9, hy - 1, 14, 6, hair, INK)
            R(d, 12, hy, 8, 2, hair_hi)
            R(d, 10, hy + 3, 4, 6, hair)
        else:
            outlined(d, 9, hy - 1, 14, 5, hair, INK)
            R(d, 10, hy, 7, 2, hair_hi)
            R(d, 9, hy + 3, 2, 7, hair)
            R(d, 21, hy + 3, 2, 7, hair)
            R(d, 11, hy + 3, 10, 2, hair)
        px_ = 27 if direction != "left" else 2
        outlined(d, px_, hy + 2, 5, 11, hair, INK)
        R(d, px_ + (2 if direction != "left" else 2), hy + 4, 2, 7, hair_hi)
    elif st == "bob":
        if direction == "up":
            outlined(d, 8, hy - 1, 16, 14, hair, INK)
            R(d, 10, hy + 1, 8, 3, hair_hi)
        elif direction == "left":
            outlined(d, 8, hy - 1, 15, 6, hair, INK)
            R(d, 9, hy, 8, 2, hair_hi)
            outlined(d, 7, hy + 4, 4, 10, hair, INK)
            R(d, 21, hy + 2, 3, 8, hair)
        elif direction == "right":
            outlined(d, 9, hy - 1, 15, 6, hair, INK)
            R(d, 13, hy, 8, 2, hair_hi)
            outlined(d, 21, hy + 4, 4, 10, hair, INK)
            R(d, 8, hy + 2, 3, 8, hair)
        else:
            outlined(d, 8, hy - 1, 16, 5, hair, INK)
            R(d, 9, hy, 8, 2, hair_hi)
            R(d, 10, hy + 3, 12, 2, hair)
            outlined(d, 7, hy + 4, 4, 10, hair, INK)
            outlined(d, 21, hy + 4, 4, 10, hair, INK)
    elif st == "bald":
        if direction == "down":
            R(d, 9, hy + 2, 2, 6, hair)
            R(d, 21, hy + 2, 2, 6, hair)
            R(d, 10, hy - 1, 12, 2, hair)
        elif direction == "up":
            R(d, 9, hy + 1, 2, 8, hair)
            R(d, 21, hy + 1, 2, 8, hair)
            R(d, 10, hy + 3, 12, 6, hair)
        elif direction == "left":
            R(d, 19, hy + 1, 3, 8, hair)
            R(d, 11, hy, 7, 2, hair)
        else:
            R(d, 10, hy + 1, 3, 8, hair)
            R(d, 16, hy, 7, 2, hair)
    elif st == "slick":
        if direction == "up":
            outlined(d, 9, hy - 1, 14, 13, hair, INK)
            R(d, 11, hy + 1, 8, 2, hair_hi)
        elif direction == "left":
            outlined(d, 9, hy - 1, 14, 6, hair, INK)
            R(d, 11, hy, 8, 2, hair_hi)
            R(d, 19, hy + 3, 4, 7, hair)
        elif direction == "right":
            outlined(d, 9, hy - 1, 14, 6, hair, INK)
            R(d, 12, hy, 8, 2, hair_hi)
            R(d, 9, hy + 3, 4, 7, hair)
        else:
            outlined(d, 9, hy - 1, 14, 5, hair, INK)
            R(d, 10, hy, 9, 2, hair_hi)
            R(d, 9, hy + 3, 2, 5, hair)
            R(d, 21, hy + 3, 2, 5, hair)
            R(d, 11, hy + 3, 8, 2, hair)
    else:  # short / swept / messy
        if direction == "up":
            outlined(d, 9, hy - 1, 14, 13, hair, INK)
            R(d, 11, hy + 1, 8, 3, hair_hi)
        elif direction == "left":
            outlined(d, 9, hy - 1, 14, 6, hair, INK)
            R(d, 11, hy, 8, 2, hair_hi)
            R(d, 19, hy + 3, 4, 6, hair)
        elif direction == "right":
            outlined(d, 9, hy - 1, 14, 6, hair, INK)
            R(d, 12, hy, 8, 2, hair_hi)
            R(d, 9, hy + 3, 4, 6, hair)
        else:
            outlined(d, 9, hy - 1, 14, 5, hair, INK)
            R(d, 10, hy, 7, 2, hair_hi)
            R(d, 9, hy + 3, 2, 6, hair)
            R(d, 21, hy + 3, 2, 6, hair)
            if cid == "egor":
                R(d, 11, hy + 3, 4, 3, hair)
                R(d, 17, hy + 3, 4, 2, hair)
                R(d, 12, hy + 1, 3, 2, hair_hi)
                R(d, 18, hy + 2, 2, 1, hair_hi)
            elif cid == "pavel":
                R(d, 11, hy + 3, 10, 2, hair)
                R(d, 12, hy + 1, 6, 2, hair_hi)
            else:
                R(d, 11, hy + 3, 10, 2, hair)
                R(d, 12, hy + 1, 6, 2, hair_hi)
    # ---- лицо (только не со спины)

    if direction != "up":
        if direction == "left":
            R(d, 12, hy + 5, 2, 2, INK)
            R(d, 11, hy + 9, 3, 1, rgb(skin_d, 0.9))
            R(d, 10, hy + 3, 2, 2, rgb(skin, 1.12))
        elif direction == "right":
            R(d, 18, hy + 5, 2, 2, INK)
            R(d, 18, hy + 9, 3, 1, rgb(skin_d, 0.9))
            R(d, 20, hy + 3, 2, 2, rgb(skin, 1.12))
        else:
            R(d, 13, hy + 5, 2, 2, INK)
            R(d, 17, hy + 5, 2, 2, INK)
            R(d, 13, hy + 4, 2, 1, rgb(hair, 0.9))
            R(d, 17, hy + 4, 2, 1, rgb(hair, 0.9))
            R(d, 15, hy + 7, 2, 1, skin_d)
            R(d, 14, hy + 9, 4, 1, rgb(skin_d, 0.82))
        if cfg.get("moustache") and direction != "up":
            if direction == "left":
                R(d, 10, hy + 8, 4, 1, rgb(hair, 0.72))
            elif direction == "right":
                R(d, 17, hy + 8, 4, 1, rgb(hair, 0.72))
            else:
                R(d, 12, hy + 8, 8, 1, rgb(hair, 0.72))
        if cfg.get("beard"):
            if direction == "left":
                R(d, 10, hy + 9, 5, 3, hair)
            elif direction == "right":
                R(d, 17, hy + 9, 5, 3, hair)
            else:
                R(d, 11, hy + 9, 10, 3, hair)
                R(d, 13, hy + 11, 6, 1, rgb(hair, 0.8))
        if cfg.get("glasses"):
            if direction == "left":
                R(d, 10, hy + 4, 6, 1, INK)
                R(d, 10, hy + 7, 6, 1, INK)
                R(d, 10, hy + 4, 1, 4, INK)
                R(d, 15, hy + 4, 1, 4, INK)
            elif direction == "right":
                R(d, 16, hy + 4, 6, 1, INK)
                R(d, 16, hy + 7, 6, 1, INK)
                R(d, 16, hy + 4, 1, 4, INK)
                R(d, 21, hy + 4, 1, 4, INK)
            else:
                R(d, 11, hy + 4, 5, 1, INK)
                R(d, 11, hy + 7, 5, 1, INK)
                R(d, 11, hy + 4, 1, 4, INK)
                R(d, 15, hy + 4, 1, 4, INK)
                R(d, 16, hy + 4, 5, 1, INK)
                R(d, 16, hy + 7, 5, 1, INK)
                R(d, 20, hy + 4, 1, 4, INK)
                R(d, 16, hy + 5, 4, 1, (170, 196, 210, 90))
        if cfg.get("stubble") and direction == "down" and not cfg.get("beard"):
            R(d, 12, hy + 10, 8, 1, rgb(skin_d, 0.8))
    # лёгкий контровой свет слева (2 пикселя)
    if direction in ("down", "left"):
        R(d, 9, ty + 2, 1, 4, rgb(coat, 1.28))
    return im

def build_sheet(cid):
    dirs = ["down", "left", "right", "up"]
    sheet = Image.new("RGBA", (CW * 6, CELL_H * 4), (0, 0, 0, 0))
    for r, dirn in enumerate(dirs):
        for c in range(6):
            phase = c if c < 2 else c  # 0,1 idle; 2..5 walk
            im = draw_char(cid, dirn, phase)
            sheet.alpha_composite(im, (c * CW, r * CELL_H))
    return sheet

def main():
    for cid in CH:
        sheet = build_sheet(cid)
        sheet.save(os.path.join(OUT, "%s.png" % cid))
    print("world pixel sheets:", len(CH), "cell 32x44, 6x4, sheet 192x176")

if __name__ == "__main__":
    main()
