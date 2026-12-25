from PIL import Image
import os
os.chdir("C:/Users/User/OneDrive/Документы/unplayed-act")
def head(cid, row, col=0):
    im = Image.open("assets/gen/pixel/world/%s.png" % cid).convert("RGBA")
    px = im.load()
    print("=== %s row=%d col=%d (y2..18, x6..26)" % (cid, row, col))
    for y in range(2, 19):
        line = ""
        for x in range(6, 27):
            p = px[col*32+x, row*44+y]
            if p[3] < 40: line += " "
            else:
                lum = (p[0]+p[1]+p[2])/3
                line += " .:-=+*#%@"[min(9, int(lum/26))]
        print(line)
for cid, row in [("egor",0),("egor",1),("marina",0),("vorontsov",0),("gushchin",0),("alina",0),("tamara",0)]:
    head(cid, row)