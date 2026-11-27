#!/usr/bin/env python3
"""Contact sheet for tools/card_views.gd: one row per frozen moment, the six close views cropped
around the player plus the match view scaled down. Usage: python3 tools/card_views.py <name> [<name2>]
(two names: rows of each, interleaved, for before / after). -> logs/card_views/<name>[_vs_<name2>].png"""
import sys, glob, os
from PIL import Image, ImageDraw
VIEWS = ["front", "q34l", "left", "back", "right", "q34r"]
CROP = (210, 300, 510, 980)   # 300 x 680 around the player at the centre of 720 x 1280
def rows(name):
    d = f"logs/card_views/{name}"
    ats = sorted({os.path.basename(p).split("_")[0] for p in glob.glob(f"{d}/*.png")})
    out = []
    for at in ats:
        tiles = [Image.open(f"{d}/{at}_{v}.png").convert("RGB").crop(CROP) for v in VIEWS if os.path.exists(f"{d}/{at}_{v}.png")]
        m = f"{d}/{at}_match.png"
        if os.path.exists(m):
            tiles.append(Image.open(m).convert("RGB").resize((383, 680)).crop((0, 0, 300, 680)))
        out.append((f"{name} t={at}", tiles))
    return out
names = sys.argv[1:]
groups = [rows(n) for n in names]
lines = [r for pair in zip(*groups) for r in pair] if len(groups) > 1 else groups[0]
w, h = 300, 680
sheet = Image.new("RGB", (w * 7, (h + 24) * len(lines)), (20, 20, 20))
dr = ImageDraw.Draw(sheet)
for i, (label, tiles) in enumerate(lines):
    y = i * (h + 24)
    dr.text((6, y + 4), label, fill=(240, 240, 240))
    for j, t in enumerate(tiles): sheet.paste(t, (j * w, y + 24))
out = f"logs/card_views/{'_vs_'.join(names)}.png"
sheet.save(out)
print(out, sheet.size)
