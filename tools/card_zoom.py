#!/usr/bin/env python3
"""Close-up sheet from tools/card_views.gd shots: shoulders, hips, knees of each view, enlarged
with hard pixels. Usage: python3 tools/card_zoom.py <name> [<name2>] -> logs/card_views/<name>[_vs_<name2>]_zoom.png"""
import sys, glob, os
from PIL import Image, ImageDraw
VIEWS = ["front", "q34l", "left", "back", "right", "q34r"]
BANDS = {"shoulders": (230, 330, 490, 520), "hips": (230, 520, 490, 720), "knees": (230, 700, 490, 900)}
Z = 2
def rows(name, at):
    out = []
    for band, box in BANDS.items():
        tiles = []
        for v in VIEWS:
            f = f"logs/card_views/{name}/{at}_{v}.png"
            if os.path.exists(f):
                im = Image.open(f).convert("RGB").crop(box)
                tiles.append(im.resize((im.width * Z, im.height * Z), Image.NEAREST))
        out.append((f"{name} {at} {band}", tiles))
    return out
names = sys.argv[1:]
ats = sorted({os.path.basename(p).split("_")[0] for p in glob.glob(f"logs/card_views/{names[0]}/*.png")})
lines = []
for at in ats:
    groups = [rows(n, at) for n in names]
    for i in range(len(groups[0])):
        for g in groups: lines.append(g[i])
w = (BANDS["hips"][2] - BANDS["hips"][0]) * Z
hmax = max((b[3] - b[1]) * Z for b in BANDS.values())
sheet = Image.new("RGB", (w * 6, (hmax + 20) * len(lines)), (20, 20, 20))
dr = ImageDraw.Draw(sheet)
y = 0
for label, tiles in lines:
    dr.text((4, y + 3), label, fill=(240, 240, 240))
    for j, t in enumerate(tiles): sheet.paste(t, (j * w, y + 20))
    y += (tiles[0].height if tiles else 0) + 20
sheet = sheet.crop((0, 0, sheet.width, y))
out = f"logs/card_views/{'_vs_'.join(names)}_zoom.png"
sheet.save(out); print(out, sheet.size)
