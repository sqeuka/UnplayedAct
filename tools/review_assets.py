from PIL import Image, ImageDraw
import os, glob
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..'))
base = os.path.join(ROOT, 'assets', 'gen')
out_dir = os.path.join(ROOT, '_review')
os.makedirs(out_dir, exist_ok=True)
files = sorted(glob.glob(os.path.join(base, '*.png')))
print('count', len(files))
for f in files:
    im = Image.open(f)
    print(os.path.basename(f), im.size, im.mode)
def sheet(names, out, cols=4, cell_w=360, cell_h=240):
    rows = (len(names) + cols - 1) // cols
    canvas = Image.new('RGB', (cols * cell_w, rows * cell_h), (25, 28, 34))
    d = ImageDraw.Draw(canvas)
    for i, n in enumerate(names):
        im = Image.open(os.path.join(base, n)).convert('RGBA')
        bg = Image.new('RGBA', im.size, (40, 44, 52, 255))
        bg.alpha_composite(im)
        im = bg.convert('RGB')
        x = (i % cols) * cell_w + 8; y = (i // cols) * cell_h + 8
        maxw, maxh = cell_w - 16, cell_h - 30
        r = min(maxw / im.width, maxh / im.height, 3.0)
        if r != 1.0:
            im = im.resize((max(1, int(im.width * r)), max(1, int(im.height * r))), Image.NEAREST)
        canvas.paste(im, (x, y))
        d.text((x, y + maxh + 2), n, fill=(230, 230, 230))
    canvas.save(out)
bgs = ['bg_title.png', 'bg_home.png', 'bg_office.png', 'bg_storage.png']
sheet(bgs, os.path.join(out_dir, 'sheet_bg.png'), cols=2, cell_w=660, cell_h=410)
chars = sorted([os.path.basename(f) for f in files if os.path.basename(f).startswith('char_')])
sheet(chars, os.path.join(out_dir, 'sheet_chars.png'), cols=5, cell_w=230, cell_h=260)
ports = sorted([os.path.basename(f) for f in files if os.path.basename(f).startswith('portrait_')])
sheet(ports, os.path.join(out_dir, 'sheet_ports.png'), cols=5, cell_w=260, cell_h=300)
props = sorted([os.path.basename(f) for f in files if os.path.basename(f).startswith('prop_') or os.path.basename(f) in ('tiles.png', 'light_radial.png')])
sheet(props, os.path.join(out_dir, 'sheet_props.png'), cols=5, cell_w=260, cell_h=220)
print('sheets done')