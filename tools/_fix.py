p = "tools/gen_pixel_chars.py"
s = open(p, encoding="utf-8").read()
a = s.index("    # ---- волосы / головные уборы")
b = s.index("    # ---- лицо (только не со спины)")
new = open("tools/_hair_block.txt", encoding="utf-8").read()
s = s[:a] + new + s[b + len("    # ---- лицо (только не со спины)"):]
open(p, "w", encoding="utf-8").write(s)
print("hair block replaced")