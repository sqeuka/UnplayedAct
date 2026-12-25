#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""UNPLAYED ACT — VN-спрайты (440×640), world-спрайты (40×88), портреты (96×96)."""
from __future__ import annotations
import math, os, sys
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_art_v2 as g
from gen_art_v2 import hx, mix, lighten, shade, clamp, lerp, rgba, Canvas, save_rgba, WHITE, LAMP, GOLD, GOLD_D, CREAM, PAPER, PAPER_D, INK, RED, BURGUNDY, VELVET, TEAL, GREEN, NAVY, WOOD_DARK, WOOD_DESK, METAL, METAL_D, BOX, BOX_D, CONCRETE, SLATE, SNOW, FROST
VN = g.DIR_VN_CHARS
WORLD = g.DIR_WORLD
PORTRAITS = g.DIR_PORTRAITS
for d in (VN, WORLD, PORTRAITS):
    os.makedirs(d, exist_ok=True)
INKC = hx("1b1518")
EMOS = ("neutral", "serious", "soft")

CH = {
 "egor": dict(name="Егор", skin=hx("e8bd9c"), skin_d=hx("c99877"), hair=hx("2e2622"), hair_hi=hx("4a3d35"), style="messy", cloth=hx("2f5d8c"), cloth_d=hx("214468"), cloth_hi=hx("4a7cae"), inner=hx("8d8f93"), eyes=hx("4a3a2e"), collar="parka", fur=hx("d9cbb0")),
 "marina": dict(name="Марина", skin=hx("ecc7a8"), skin_d=hx("cf9f7f"), hair=hx("4a3025"), hair_hi=hx("6d4a38"), style="bun", cloth=hx("a5853f"), cloth_d=hx("7f642c"), cloth_hi=hx("c4a558"), inner=hx("e9dfc8"), eyes=hx("4d3a2c"), collar="sweater"),
 "pavel": dict(name="Павел", skin=hx("dfb392"), skin_d=hx("bd8d6c"), hair=hx("8e8b86"), hair_hi=hx("b5b2ac"), style="short", cloth=hx("33465c"), cloth_d=hx("243345"), cloth_hi=hx("4a6079"), inner=hx("3c4450"), eyes=hx("4a4038"), collar="work", moustache=True, stubble=True),
 "gushchin": dict(name="Гущин", skin=hx("e0b593"), skin_d=hx("be8e6d"), hair=hx("96938e"), hair_hi=hx("b8b5af"), style="cap", cap=hx("2e3f56"), cap_d=hx("1f2c3e"), cloth=hx("2f4058"), cloth_d=hx("213042"), cloth_hi=hx("465a76"), inner=hx("d9cdb4"), eyes=hx("43392f"), collar="uniform", moustache=True, plump=True),
 "tamara": dict(name="Тамара Петровна", skin=hx("ecc2a0"), skin_d=hx("cd9c79"), hair=hx("a9a49d"), hair_hi=hx("c4bfb8"), style="kerchief", kerchief=hx("8f8a80"), kerchief_d=hx("6f6a62"), cloth=hx("7b3038"), cloth_d=hx("5a2027"), cloth_hi=hx("9a444b"), inner=hx("e6ddc8"), apron=hx("e6ddc8"), eyes=hx("4a3a2c"), collar="apron", plump=True),
 "denis": dict(name="Денис", skin=hx("e6bd9c"), skin_d=hx("c59675"), hair=hx("9a7c5a"), hair_hi=hx("b89872"), style="swept", cloth=hx("26282e"), cloth_d=hx("17181c"), cloth_hi=hx("3a3d45"), inner=hx("26282e"), eyes=hx("4a3d30"), collar="turtleneck", scarf=hx("6b4a52")),
 "chistov": dict(name="Чистов", skin=hx("dcb08e"), skin_d=hx("b98864"), hair=hx("6a5a4a"), hair_hi=hx("8a7660"), style="cap", cap=hx("5a5b3e"), cap_d=hx("3f402a"), cloth=hx("5a5e40"), cloth_d=hx("3d4029"), cloth_hi=hx("777b55"), inner=hx("7a7260"), eyes=hx("40382f"), collar="work", stubble=True),
 "vorontsov": dict(name="Воронцов", skin=hx("e3b999"), skin_d=hx("c29272"), hair=hx("2b2a2e"), hair_hi=hx("45444a"), style="slick", cloth=hx("2a2f38"), cloth_d=hx("1b1f26"), cloth_hi=hx("414854"), inner=hx("d8d3c6"), tie=hx("6d2a33"), eyes=hx("4a4138"), collar="suit", glasses=True),
 "alina": dict(name="Алина", skin=hx("f0c9a9"), skin_d=hx("d4a583"), hair=hx("8c4a34"), hair_hi=hx("b56a4c"), style="ponytail", cloth=hx("3f5e50"), cloth_d=hx("2c4439"), cloth_hi=hx("587a68"), inner=hx("d9cdb4"), scarf=hx("a3513c"), eyes=hx("5a4030"), collar="coat_scarf"),
 "nadezhda": dict(name="Надежда Григорьевна", skin=hx("e4b998"), skin_d=hx("c39271"), hair=hx("a5a09a"), hair_hi=hx("c4bfb8"), style="kerchief", kerchief=hx("6f7c94"), kerchief_d=hx("55617a"), cloth=hx("4d5e7a"), cloth_d=hx("37465e"), cloth_hi=hx("6a7d9a"), inner=hx("d9d2c2"), apron=hx("d9d2c2"), eyes=hx("463a2e"), collar="apron", plump=True),
 "viktor": dict(name="Виктор", skin=hx("e2b795"), skin_d=hx("c08f6d"), hair=hx("8a7a68"), hair_hi=hx("a89880"), style="swept", beard=hx("8a7a68"), cloth=hx("5a4a3a"), cloth_d=hx("403427"), cloth_hi=hx("766250"), inner=hx("d8cdb6"), tie=hx("5a3a2a"), eyes=hx("453b31"), collar="suit", glasses=True),
 "elena": dict(name="Елена", skin=hx("ecc5a5"), skin_d=hx("cf9f7e"), hair=hx("d9c08e"), hair_hi=hx("efe0b8"), style="bob", cloth=hx("2f4a3a"), cloth_d=hx("213428"), cloth_hi=hx("48634f"), inner=hx("e6dcc6"), eyes=hx("4d3f33"), collar="dress", glasses=True),
 "lvov": dict(name="Лев", skin=hx("e6bc9b"), skin_d=hx("c59572"), hair=hx("b0aba3"), hair_hi=hx("c9c4bc"), style="balding", cloth=hx("5a4a38"), cloth_d=hx("3f3427"), cloth_hi=hx("76624c"), inner=hx("ded6c2"), tie=hx("4a5a6a"), eyes=hx("463c32"), collar="vest", glasses=True, stubble=True),
}

def _hair_back(c, cfg):
    hair, hi = cfg["hair"], cfg["hair_hi"]
    st = cfg["style"]
    if st == "bun":
        c.ellipse(220, 160, 92, 86, fill=hair, outline=INKC, width=5)
        c.circle(220, 70, 36, fill=hair, outline=INKC, width=5)
        c.arc(220, 70, 22, 22, 20, 250, hi, 4, alpha=0.8)
    elif st == "bob":
        c.ellipse(220, 158, 98, 92, fill=hair, outline=INKC, width=5)
        c.poly([(122, 170), (150, 250), (168, 280), (160, 190)], fill=hair, outline=INKC, width=4)
        c.poly([(318, 170), (290, 250), (272, 280), (280, 190)], fill=hair, outline=INKC, width=4)
    elif st == "ponytail":
        c.ellipse(220, 152, 90, 84, fill=hair, outline=INKC, width=5)
        c.poly([(288, 120), (352, 172), (368, 250), (350, 322), (320, 316), (336, 250), (316, 180), (284, 160)], fill=hair, outline=INKC, width=5)
        c.line([(300, 140), (328, 170), (344, 220)], hi, 4, alpha=0.7)
    elif st == "kerchief":
        c.ellipse(220, 152, 100, 94, fill=cfg["kerchief"], outline=INKC, width=5)
        c.poly([(300, 150), (352, 196), (340, 248), (296, 224)], fill=cfg["kerchief"], outline=INKC, width=4)
        c.poly([(318, 180), (344, 198), (336, 230), (312, 214)], fill=cfg["kerchief_d"], alpha=0.85)
    elif st == "cap":
        c.ellipse(220, 158, 86, 76, fill=hair, outline=INKC, width=5)
    else:
        c.ellipse(220, 150, 86, 76, fill=hair, outline=INKC, width=5)

def _hair_front(c, cfg, emo):
    hair, hi = cfg["hair"], cfg["hair_hi"]
    st = cfg["style"]
    if st == "messy":
        c.poly([(146, 176), (152, 116), (182, 128), (190, 92), (216, 122), (228, 84), (252, 118), (270, 92), (284, 126), (312, 116), (300, 186), (282, 156), (262, 174), (242, 148), (220, 172), (198, 148), (178, 172), (162, 154)], fill=hair, outline=INKC, width=5)
        c.line([(196, 104), (206, 140)], hi, 5, alpha=0.75)
        c.line([(238, 100), (236, 138)], hi, 4, alpha=0.6)
    elif st == "bun":
        c.poly([(150, 176), (156, 128), (186, 108), (218, 100), (224, 128), (204, 146), (188, 176)], fill=hair, outline=INKC, width=5)
        c.poly([(290, 176), (284, 128), (254, 108), (222, 100), (216, 128), (236, 146), (252, 176)], fill=hair, outline=INKC, width=5)
        c.line([(200, 108), (188, 150)], hi, 4, alpha=0.7)
        c.line([(242, 108), (256, 152)], hi, 4, alpha=0.6)
        c.line([(150, 190), (142, 250)], hair, 12)
        c.line([(290, 190), (298, 250)], hair, 12)
    elif st == "short":
        c.poly([(148, 172), (158, 124), (192, 104), (220, 100), (248, 104), (282, 124), (292, 172), (274, 148), (250, 158), (220, 140), (190, 158), (166, 148)], fill=hair, outline=INKC, width=5)
        c.line([(196, 112), (184, 150)], hi, 4, alpha=0.65)
    elif st == "swept":
        c.poly([(148, 170), (158, 122), (190, 102), (222, 96), (256, 104), (286, 128), (290, 170), (268, 144), (240, 130), (212, 142), (186, 150), (166, 148)], fill=hair, outline=INKC, width=5)
        c.line([(206, 108), (186, 146)], hi, 5, alpha=0.7)
        c.line([(240, 108), (262, 148)], hi, 4, alpha=0.6)
    elif st == "slick":
        c.poly([(150, 168), (160, 118), (194, 98), (228, 94), (262, 100), (288, 124), (292, 168), (272, 140), (244, 126), (210, 132), (178, 146)], fill=hair, outline=INKC, width=5)
        c.line([(214, 100), (188, 144)], hi, 5, alpha=0.75)
        c.line([(250, 104), (272, 146)], hi, 4, alpha=0.6)
    elif st == "cap":
        # козырёк и околыш
        c.poly([(144, 140), (296, 140), (316, 168), (170, 168)], fill=cfg["cap_d"], outline=INKC, width=5)
        c.poly([(146, 136), (160, 82), (220, 66), (280, 82), (294, 136)], fill=cfg["cap"], outline=INKC, width=5)
        c.poly([(146, 136), (294, 136), (294, 156), (146, 156)], fill=cfg["cap_d"], outline=INKC, width=4)
        c.circle(220, 118, 12, fill=GOLD, outline=INKC, width=3)
        c.arc(220, 118, 6, 6, 0, 360, hx("5a3f14"), 3)
        c.line([(164, 96), (182, 80)], lighten(cfg["cap"], 0.35), 5, alpha=0.8)
        c.poly([(150, 190), (140, 232), (156, 234), (166, 186)], fill=hair, outline=INKC, width=3)
        c.poly([(290, 190), (300, 232), (284, 234), (274, 186)], fill=hair, outline=INKC, width=3)
    elif st == "kerchief":
        c.poly([(146, 186), (152, 132), (188, 110), (220, 106), (252, 110), (288, 132), (294, 186), (276, 166), (252, 176), (222, 162), (192, 176), (164, 164)], fill=cfg["kerchief"], outline=INKC, width=5)
        c.line([(180, 124), (166, 160)], lighten(cfg["kerchief"], 0.35), 5, alpha=0.7)
        c.line([(256, 124), (272, 160)], lighten(cfg["kerchief"], 0.35), 4, alpha=0.6)
    elif st == "bob":
        c.poly([(148, 178), (154, 120), (190, 98), (222, 94), (258, 100), (290, 126), (294, 178), (276, 152), (254, 160), (228, 146), (204, 160), (180, 152), (162, 166)], fill=hair, outline=INKC, width=5)
        c.line([(224, 102), (206, 148)], hi, 5, alpha=0.7)
        c.line([(250, 108), (270, 150)], hi, 4, alpha=0.6)
    elif st == "ponytail":
        c.poly([(150, 176), (156, 124), (190, 102), (222, 96), (256, 104), (290, 130), (292, 176), (272, 148), (246, 142), (220, 130), (194, 146), (168, 150)], fill=hair, outline=INKC, width=5)
        c.line([(210, 104), (184, 148)], hi, 5, alpha=0.7)
        c.line([(244, 108), (270, 150)], hi, 4, alpha=0.6)
    elif st == "balding":
        c.poly([(146, 186), (150, 150), (170, 132), (184, 142), (170, 164), (166, 190)], fill=hair, outline=INKC, width=4)
        c.poly([(294, 186), (290, 150), (270, 132), (256, 142), (270, 164), (274, 190)], fill=hair, outline=INKC, width=4)
        c.line([(190, 108), (176, 146)], lighten(hair, 0.3), 5, alpha=0.6)
        c.line([(252, 108), (266, 144)], lighten(hair, 0.3), 4, alpha=0.5)

def _torso(c, cfg):
    ink = INKC
    cloth, cd, chh = cfg["cloth"], cfg["cloth_d"], cfg["cloth_hi"]
    body = [(44, 640), (62, 486), (96, 418), (142, 372), (190, 348), (220, 340), (250, 348), (298, 372), (344, 418), (378, 486), (396, 640)]
    if cfg.get("plump"):
        body = [(30, 640), (48, 490), (86, 418), (138, 370), (190, 344), (220, 336), (250, 344), (302, 370), (354, 418), (392, 490), (410, 640)]
    c.poly(body, fill=cloth, outline=ink, width=6)
    c.poly([(240, 346), (292, 372), (338, 420), (370, 488), (388, 640), (302, 640), (302, 500), (266, 418)], fill=cd, alpha=0.62)
    c.poly([(62, 486), (96, 418), (142, 372), (172, 360), (128, 432), (100, 500), (84, 640), (48, 640)], fill=chh, alpha=0.42)
    c.line([(130, 440), (114, 620)], cd, 5, alpha=0.6)
    c.line([(310, 440), (326, 620)], shade(cd, 0.8), 5, alpha=0.7)
    inner = cfg.get("inner", hx("d9cdb4"))
    collar = cfg["collar"]
    if collar == "parka":
        c.poly([(176, 358), (220, 414), (264, 358), (250, 340), (190, 340)], fill=inner, outline=ink, width=4)
        c.line([(220, 414), (220, 640)], ink, 6, alpha=0.55)
        c.line([(222, 426), (222, 640)], shade(cloth, 0.55), 3, alpha=0.7)
        for (fx, fy, rx, ry) in [(164, 370, 44, 30), (276, 370, 44, 30)]:
            c.ellipse(fx, fy, rx, ry, fill=cfg["fur"], outline=ink, width=4)
            c.arc(fx, fy + 2, rx * 0.6, ry * 0.5, 190, 330, lighten(cfg["fur"], 0.35), 4, alpha=0.7)
        c.poly([(150, 500), (182, 500), (184, 546), (152, 548)], fill=cd, outline=ink, width=3)
        c.poly([(258, 500), (290, 500), (288, 548), (256, 546)], fill=cd, outline=ink, width=3)
    elif collar == "sweater":
        c.poly([(190, 344), (220, 396), (250, 344), (238, 330), (202, 330)], fill=inner, outline=ink, width=4)
        c.line([(190, 344), (172, 364)], ink, 4, alpha=0.8)
        c.line([(250, 344), (268, 364)], ink, 4, alpha=0.8)
        for k in range(5):
            c.line([(156 + k * 34, 392), (150 + k * 34, 640)], cd, 4, alpha=0.35)
    elif collar == "work":
        c.poly([(180, 352), (220, 404), (260, 352), (246, 338), (194, 338)], fill=inner, outline=ink, width=4)
        c.poly([(146, 374), (188, 362), (200, 476), (166, 486)], fill=cd, outline=ink, width=4)
        c.poly([(294, 374), (252, 362), (240, 476), (274, 486)], fill=cd, outline=ink, width=4)
        c.circle(160, 462, 5, fill=GOLD, outline=ink, width=2)
        c.circle(280, 462, 5, fill=GOLD, outline=ink, width=2)
        c.poly([(146, 540), (190, 540), (192, 590), (148, 590)], fill=cd, outline=ink, width=3)
    elif collar == "uniform":
        c.poly([(198, 338), (220, 392), (242, 338), (232, 328), (208, 328)], fill=inner, outline=ink, width=4)
        c.poly([(212, 368), (228, 368), (232, 462), (220, 486), (208, 462)], fill=cfg.get("tie", hx("2b303a")), outline=ink, width=3)
        c.poly([(146, 372), (190, 344), (206, 372), (166, 398)], fill=chh, outline=ink, width=4)
        c.poly([(294, 372), (250, 344), (234, 372), (274, 398)], fill=chh, outline=ink, width=4)
        c.poly([(92, 412), (152, 398), (158, 420), (98, 438)], fill=cd, outline=ink, width=3)
        c.poly([(348, 412), (288, 398), (282, 420), (342, 438)], fill=cd, outline=ink, width=3)
        c.circle(320, 470, 17, fill=GOLD, outline=ink, width=3)
        c.circle(320, 470, 8, fill=chh, outline=ink, width=2)
        for k in range(3):
            c.circle(220, 500 + k * 44, 6, fill=GOLD, outline=ink, width=2)
    elif collar == "apron":
        c.poly([(196, 340), (220, 386), (244, 340), (234, 328), (206, 328)], fill=inner, outline=ink, width=4)
        ap = cfg.get("apron", hx("e6ddc8"))
        c.poly([(172, 380), (268, 380), (286, 640), (154, 640)], fill=ap, outline=ink, width=4)
        c.line([(180, 392), (168, 580)], lighten(ap, 0.35), 5, alpha=0.6)
        c.line([(262, 392), (274, 580)], shade(ap, 0.75), 5, alpha=0.5)
        c.poly([(186, 520), (254, 520), (256, 572), (188, 572)], fill=shade(ap, 0.9), outline=ink, width=3)
        c.line([(178, 380), (160, 360)], ink, 4, alpha=0.8)
        c.line([(262, 380), (280, 360)], ink, 4, alpha=0.8)
    elif collar == "turtleneck":
        c.rect(190, 262, 60, 96, fill=cloth, outline=ink, width=4, radius=8)
        for k in range(3):
            c.line([(196, 300 + k * 16), (244, 300 + k * 16)], cd, 3, alpha=0.7)
        sc = cfg.get("scarf")
        if sc is not None:
            c.poly([(154, 372), (214, 360), (220, 480), (176, 500), (146, 440)], fill=sc, outline=ink, width=4)
            c.line([(170, 384), (186, 470)], lighten(sc, 0.3), 4, alpha=0.6)
    elif collar == "suit":
        c.poly([(182, 344), (220, 432), (258, 344), (244, 332), (196, 332)], fill=inner, outline=ink, width=4)
        c.poly([(212, 370), (228, 370), (234, 470), (220, 494), (206, 470)], fill=cfg.get("tie", hx("6d2a33")), outline=ink, width=3)
        c.poly([(146, 360), (196, 350), (220, 432), (180, 486), (138, 436)], fill=cd, outline=ink, width=4)
        c.poly([(294, 360), (244, 350), (220, 432), (260, 486), (302, 436)], fill=cd, outline=ink, width=4)
        c.circle(220, 540, 6, fill=GOLD, outline=ink, width=2)
        c.circle(220, 582, 6, fill=GOLD, outline=ink, width=2)
    elif collar == "coat_scarf":
        c.poly([(180, 346), (220, 392), (260, 346), (248, 334), (192, 334)], fill=inner, outline=ink, width=4)
        sc = cfg.get("scarf", hx("a3513c"))
        c.poly([(156, 340), (284, 340), (302, 400), (238, 432), (204, 430), (140, 398)], fill=sc, outline=ink, width=4)
        c.poly([(196, 420), (236, 418), (246, 584), (204, 590)], fill=sc, outline=ink, width=4)
        for k in range(4):
            c.line([(166 + k * 30, 356), (152 + k * 34, 392)], lighten(sc, 0.28), 4, alpha=0.6)
        c.line([(212, 438), (218, 576)], shade(sc, 0.7), 4, alpha=0.6)
    elif collar == "dress":
        c.poly([(190, 344), (220, 398), (250, 344), (238, 332), (202, 332)], fill=inner, outline=ink, width=4)
        c.poly([(150, 356), (194, 348), (204, 440), (160, 470), (140, 420)], fill=chh, outline=ink, width=4)
        c.poly([(290, 356), (246, 348), (236, 440), (280, 470), (300, 420)], fill=chh, outline=ink, width=4)
        c.circle(220, 420, 6, fill=GOLD, outline=ink, width=2)
        c.circle(212, 442, 4, fill=GOLD, outline=ink, width=2)
        c.circle(228, 442, 4, fill=GOLD, outline=ink, width=2)
    elif collar == "vest":
        c.poly([(182, 344), (220, 426), (258, 344), (244, 332), (196, 332)], fill=inner, outline=ink, width=4)
        c.poly([(212, 366), (228, 366), (234, 460), (220, 484), (206, 460)], fill=cfg.get("tie", hx("4a5a6a")), outline=ink, width=3)
        c.poly([(148, 362), (196, 352), (220, 426), (192, 640), (128, 640), (134, 436)], fill=cd, outline=ink, width=4)
        c.poly([(292, 362), (244, 352), (220, 426), (248, 640), (312, 640), (306, 436)], fill=cd, outline=ink, width=4)
        for k in range(3):
            c.circle(198, 500 + k * 44, 5, fill=GOLD, outline=ink, width=2)

def _eye(c, ex, ey, cfg, emo, side):
    ry = 8.2 if emo != "serious" else 7.0
    c.ellipse(ex, ey, 13.5, ry, fill=hx("f6f1e6"), outline=INKC, width=3.2)
    ix = ex + (-1 if side < 0 else 1)
    c.circle(ix, ey + 1, 7.4, fill=cfg["eyes"])
    c.circle(ix, ey + 1, 3.5, fill=INKC)
    c.circle(ex - 2.6, ey - 2.4, 2.5, fill=WHITE)
    c.arc(ex, ey - 1, 14.0, ry + 1.8, 198, 342, INKC, 3.6)
    # уголки глаз
    c.line([(ex + side * 13, ey - 2), (ex + side * 17, ey - 5)], INKC, 2.6)

def _brow(c, ex, ey, side, emo, hair):
    ix, ox = ex - side * 17, ex + side * 21
    if emo == "serious":
        pts = [(ox, ey - 30), (ex + side * 2, ey - 24), (ix, ey - 15)]
    elif emo == "soft":
        pts = [(ox, ey - 35), (ex, ey - 39), (ix, ey - 33)]
    else:
        pts = [(ox, ey - 31), (ex, ey - 35), (ix, ey - 31)]
    c.line(pts, shade(hair, 0.72), 6.6)

def _face(c, cfg, emo):
    ey = 198
    _eye(c, 184, ey, cfg, emo, -1)
    _eye(c, 256, ey, cfg, emo, 1)
    _brow(c, 184, ey, -1, emo, cfg["hair"])
    _brow(c, 256, ey, 1, emo, cfg["hair"])
    c.line([(222, 212), (215, 232), (226, 234)], INKC, 3.6, alpha=0.7)
    c.line([(206, 234), (214, 237)], lighten(cfg["skin_d"], 0.15), 3, alpha=0.5)
    if emo == "soft":
        c.arc(220, 244, 22, 13, 25, 155, INKC, 4.4)
        c.line([(200, 240), (208, 242)], INKC, 3, alpha=0.5)
    elif emo == "serious":
        c.line([(204, 253), (220, 250), (236, 253)], INKC, 4.4)
        c.line([(208, 244), (202, 246)], INKC, 3, alpha=0.6)
    else:
        c.line([(205, 251), (220, 252), (235, 251)], INKC, 4.2)
    # лёгкие тени под скулами
    c.ellipse(184, 232, 15, 8, fill=hx("d97f6a"), alpha=0.22)
    c.ellipse(256, 232, 15, 8, fill=hx("d97f6a"), alpha=0.22)

def _head(c, cfg, emo):
    c.ellipse(220, 186, 76, 88, fill=cfg["skin"], outline=INKC, width=5.2)
    c.ellipse(220, 226, 60, 50, fill=cfg["skin"])
    c.ellipse(146, 198, 13, 21, fill=cfg["skin"], outline=INKC, width=4.4)
    c.ellipse(294, 198, 13, 21, fill=cfg["skin"], outline=INKC, width=4.4)
    c.arc(220, 178, 72, 84, 200, 250, cfg["skin_d"], 5, alpha=0.5)
    _hair_front(c, cfg, emo)
    _face(c, cfg, emo)
    if cfg.get("glasses"):
        for ex in (184, 256):
            c.rect(ex - 27, 181, 54, 34, fill=None, outline=INKC, width=4.4, radius=12)
            c.line([(ex - 27, 183), (ex - 20, 179)], hx("c9d4dc"), 3, alpha=0.6)
        c.line([(211, 196), (229, 196)], INKC, 4.2)
        c.line([(157, 192), (140, 186)], INKC, 4.2)
        c.line([(283, 192), (300, 186)], INKC, 4.2)
    if cfg.get("moustache"):
        col = shade(cfg["hair"], 0.8)
        c.poly([(186, 236), (220, 230), (254, 236), (248, 248), (220, 242), (192, 248)], fill=col, outline=INKC, width=3.4)
    if cfg.get("beard"):
        col = cfg["beard"]
        c.poly([(154, 214), (168, 258), (198, 284), (220, 292), (242, 284), (272, 258), (286, 214), (280, 262), (252, 302), (220, 316), (188, 302), (160, 262)], fill=col, outline=INKC, width=4.4)
        c.poly([(196, 252), (220, 258), (244, 252), (238, 274), (220, 282), (202, 274)], fill=shade(col, 0.82), outline=None)
        c.line([(190, 260), (178, 244)], INKC, 3, alpha=0.4)
        c.line([(250, 260), (262, 244)], INKC, 3, alpha=0.4)
    if cfg.get("stubble"):
        c.ellipse(220, 256, 56, 36, fill=hx("3a3a40"), alpha=0.16)
    # тёплый контровой свет слева
    c.ellipse(166, 150, 44, 86, fill=LAMP, alpha=0.10)

def draw_vn(cid, emo):
    cfg = CH[cid]
    c = Canvas(440, 640, ss=2)
    _hair_back(c, cfg)
    c.rect(194, 250, 52, 90, fill=cfg["skin_d"], outline=None)
    c.rect(200, 256, 40, 70, fill=cfg["skin"])
    _torso(c, cfg)
    _head(c, cfg, emo)
    return c.finish()

def generate_vn_chars():
    n = 0
    for cid in CH:
        for emo in EMOS:
            im = draw_vn(cid, emo)
            save_rgba(im, os.path.join(VN, "%s_%s.png" % (cid, emo)))
            n += 1
    print("vn chars:", n)

def generate_portraits():
    n = 0
    for cid in CH:
        src = Image.open(os.path.join(VN, "%s_neutral.png" % cid)).convert("RGBA")
        crop = src.crop((104, 62, 336, 294)).resize((96, 96), Image.Resampling.LANCZOS)
        base = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
        # мягкая тёмная подложка-круг
        yy, xx = 0, 0
        px = base.load()
        for yy in range(96):
            for xx in range(96):
                dx, dy = (xx - 48) / 48.0, (yy - 48) / 48.0
                if dx * dx + dy * dy <= 1.0:
                    px[xx, yy] = (12, 20, 30, 235)
        from PIL import ImageDraw as _ID
        _ID.Draw(base).ellipse([1, 1, 94, 94], outline=(185, 140, 70, 255), width=2)
        base.alpha_composite(crop)
        save_rgba(base, os.path.join(PORTRAITS, "%s.png" % cid))
        n += 1
    print("portraits:", n)

WORLD_IDS = ["egor", "marina", "pavel", "gushchin", "tamara", "denis", "chistov", "vorontsov", "alina", "nadezhda", "viktor", "elena", "lvov", "nikita", "vetrov"]
WCFG = {
 "egor": ("2f5d8c", "2e2622", "e8bd9c", "blue"), "marina": ("a5853f", "4a3025", "ecc7a8", "bun"), "pavel": ("33465c", "8e8b86", "dfb392", "cap"),
 "gushchin": ("2f4058", "96938e", "e0b593", "cap"), "tamara": ("7b3038", "a9a49d", "ecc2a0", "kerchief"), "denis": ("26282e", "9a7c5a", "e6bd9c", "hair"),
 "chistov": ("5a5e40", "6a5a4a", "dcb08e", "cap"), "vorontsov": ("2a2f38", "2b2a2e", "e3b999", "slick"), "alina": ("3f5e50", "8c4a34", "f0c9a9", "pony"),
 "nadezhda": ("4d5e7a", "a5a09a", "e4b998", "kerchief"), "viktor": ("5a4a3a", "8a7a68", "e2b795", "beard"), "elena": ("2f4a3a", "d9c08e", "ecc5a5", "bob"),
 "lvov": ("5a4a38", "b0aba3", "e6bc9b", "bald"), "nikita": ("3a4048", "3a3530", "e6bd9c", "hair"), "vetrov": ("6a6e74", "5a5a58", "dfb392", "cap"),
}

def draw_world(cid):
    cloth, hair, skin, style = WCFG[cid]
    cloth, hair, skin = hx(cloth), hx(hair), hx(skin)
    ink = hx("14100f")
    c = Canvas(40, 88, ss=4)
    # ноги и обувь
    c.rect(12, 62, 7, 18, fill=hx("2a2e36"), outline=ink, width=1.6)
    c.rect(21, 62, 7, 18, fill=hx("2a2e36"), outline=ink, width=1.6)
    c.rect(10, 78, 10, 6, fill=hx("1c1a18"), outline=ink, width=1.4, radius=2)
    c.rect(20, 78, 10, 6, fill=hx("1c1a18"), outline=ink, width=1.4, radius=2)
    # корпус
    c.poly([(9, 36), (10, 62), (30, 62), (31, 36), (27, 30), (13, 30)], fill=cloth, outline=ink, width=2.2)
    c.poly([(20, 32), (30, 38), (30, 62), (22, 62)], fill=shade(cloth, 0.72), alpha=0.8)
    c.line([(13, 40), (11, 60)], lighten(cloth, 0.32), 2.4, alpha=0.8)
    c.rect(8, 38, 5, 20, fill=cloth, outline=ink, width=1.8, radius=2)
    c.rect(27, 38, 5, 20, fill=cloth, outline=ink, width=1.8, radius=2)
    # руки
    c.circle(9, 59, 3.4, fill=skin, outline=ink, width=1.4)
    c.circle(31, 59, 3.4, fill=skin, outline=ink, width=1.4)
    # шея и голова
    c.rect(16, 24, 8, 8, fill=shade(skin, 0.85))
    c.circle(20, 17, 10.5, fill=skin, outline=ink, width=2.2)
    # волосы / головные уборы
    if style == "kerchief":
        c.poly([(9, 16), (12, 5), (20, 2), (28, 5), (31, 16), (27, 12), (20, 14), (13, 12)], fill=hx("7f8aa0") if cid == "nadezhda" else hx("8f8a80"), outline=ink, width=2.0)
    elif style == "cap":
        c.poly([(10, 10), (14, 2), (26, 2), (30, 10)], fill=hx("2e3f56") if cid in ("gushchin", "vetrov") else hx("5a5b3e"), outline=ink, width=2.0)
        c.poly([(8, 10), (32, 10), (34, 14), (12, 14)], fill=hx("1f2c3e") if cid in ("gushchin", "vetrov") else hx("3f402a"), outline=ink, width=1.8)
    elif style == "beard":
        c.poly([(10, 14), (12, 4), (20, 1), (28, 4), (30, 14), (26, 9), (20, 8), (14, 9)], fill=hair, outline=ink, width=2.0)
        c.poly([(14, 19), (20, 22), (26, 19), (24, 26), (20, 28), (16, 26)], fill=hair, outline=ink, width=1.8)
    elif style == "bald":
        c.poly([(10, 16), (11, 9), (14, 7), (15, 12), (14, 16)], fill=hair, outline=ink, width=1.8)
        c.poly([(30, 16), (29, 9), (26, 7), (25, 12), (26, 16)], fill=hair, outline=ink, width=1.8)
    elif style == "bob":
        c.poly([(9, 20), (10, 8), (20, 2), (30, 8), (31, 20), (27, 12), (20, 10), (13, 12)], fill=hair, outline=ink, width=2.0)
    elif style == "bun":
        c.circle(20, 4, 5.4, fill=hair, outline=ink, width=2.0)
        c.poly([(10, 16), (12, 6), (20, 2), (28, 6), (30, 16), (26, 11), (20, 9), (14, 11)], fill=hair, outline=ink, width=2.0)
    elif style == "pony":
        c.poly([(29, 12), (36, 18), (37, 30), (33, 30), (33, 20), (28, 16)], fill=hair, outline=ink, width=2.0)
        c.poly([(9, 16), (11, 6), (20, 2), (29, 6), (31, 16), (26, 11), (20, 9), (14, 11)], fill=hair, outline=ink, width=2.0)
    else:
        c.poly([(9, 16), (11, 6), (20, 2), (29, 6), (31, 16), (26, 11), (20, 9), (14, 11)], fill=hair, outline=ink, width=2.0)
    # лицо
    c.circle(16.4, 17.2, 1.5, fill=ink)
    c.circle(23.6, 17.2, 1.5, fill=ink)
    c.line([(17, 22), (20, 23), (23, 22)], ink, 1.4, alpha=0.8)
    # детали одежды
    if cid in ("marina",):
        c.poly([(15, 31), (20, 38), (25, 31)], fill=hx("e9dfc8"), outline=ink, width=1.4)
    elif cid in ("tamara", "nadezhda"):
        c.poly([(14, 36), (26, 36), (27, 60), (13, 60)], fill=hx("e6ddc8") if cid == "tamara" else hx("d9d2c2"), outline=ink, width=1.6)
    elif cid in ("vorontsov", "viktor", "lvov"):
        c.poly([(18, 31), (22, 31), (23, 46), (20, 49), (17, 46)], fill=hx("6d2a33") if cid == "vorontsov" else hx("5a3a2a"), outline=ink, width=1.2)
    elif cid in ("gushchin",):
        c.rect(26, 39, 4, 3, fill=GOLD, outline=ink, width=1.0)
    c.glow(11, 20, 12, 30, LAMP, 0.12, 1.6)
    return c.finish()

def generate_world():
    n = 0
    for cid in WORLD_IDS:
        im = draw_world(cid)
        save_rgba(im, os.path.join(WORLD, "%s.png" % cid))
        n += 1
    print("world chars:", n)

if __name__ == "__main__":
    generate_vn_chars()
    generate_world()
    generate_portraits()
