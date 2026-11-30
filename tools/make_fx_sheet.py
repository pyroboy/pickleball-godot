#!/usr/bin/env python3
"""Draws the effects sprite sheet (docs/EFFECTS_PLAN.md shared core 2): assets/fx/fx_sheet.png.

A first draft to hand-finish: hard pixels only, two tones per sprite. The game tints them
(shaders/fx_sprite.gdshader): a "core" texel (255) shows near white, an "edge" texel (128)
shows the tint. Frames run left to right. The layout is read by scripts/fx/fx_sprites.gd
(SHEET); keep both in step.

Usage: python3 tools/make_fx_sheet.py   (then let Godot re-import the PNG)
"""
import math
import os
from PIL import Image

W, H = 192, 96
CORE = (255, 255, 255, 255)
EDGE = (128, 128, 128, 255)

# name: (x, y, cell w, cell h, frames)
SHEET = {
    "puff": (0, 0, 16, 16, 3),
    "star_small": (48, 0, 16, 16, 3),
    "star": (0, 16, 16, 16, 4),
    "scuff": (64, 16, 16, 16, 1),
    "skid": (80, 16, 32, 16, 1),
    "tick": (112, 16, 16, 16, 3),
    "burst": (0, 32, 32, 32, 6),
    "shock": (0, 64, 32, 32, 4),
}

img = Image.new("RGBA", (W, H), (0, 0, 0, 0))


def put(ox, oy, x, y, c, w, h):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < w and 0 <= y < h:
        if c == EDGE and img.getpixel((ox + x, oy + y)) == CORE:
            return   # a core texel is never painted over by an edge
        img.putpixel((ox + x, oy + y), c)


def cell(name, frame):
    x, y, w, h, n = SHEET[name]
    assert frame < n
    return x + frame * w, y, w, h


def disk(name, frame, cx, cy, r, c):
    ox, oy, w, h = cell(name, frame)
    for yy in range(h):
        for xx in range(w):
            if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r + 0.3:
                put(ox, oy, xx, yy, c, w, h)


def ring(name, frame, cx, cy, r, thick, c, gaps=0, gap_phase=0.0):
    ox, oy, w, h = cell(name, frame)
    for yy in range(h):
        for xx in range(w):
            d = math.hypot(xx - cx, yy - cy)
            if r - thick < d <= r + 0.35:
                if gaps:
                    a = (math.atan2(yy - cy, xx - cx) / math.tau + gap_phase) % (1.0 / gaps) * gaps
                    if a < 0.4:
                        continue
                put(ox, oy, xx, yy, c, w, h)


def ray(name, frame, cx, cy, ang, r0, r1, c):
    ox, oy, w, h = cell(name, frame)
    steps = max(1, int((r1 - r0) * 2))
    for k in range(steps + 1):
        r = r0 + (r1 - r0) * k / steps
        put(ox, oy, cx + math.cos(ang) * r, cy + math.sin(ang) * r, c, w, h)


def dots(name, frame, cx, cy, r, count, c, phase=0.0):
    ox, oy, w, h = cell(name, frame)
    for k in range(count):
        a = math.tau * (k / count + phase)
        put(ox, oy, cx + math.cos(a) * r, cy + math.sin(a) * r, c, w, h)


def star(name, frame, cx, cy, core, arm, diag, gap=0):
    if core > 0:
        disk(name, frame, cx, cy, core, CORE)
    for k in range(4):
        a = k * math.pi / 2
        ray(name, frame, cx, cy, a, gap, gap + arm * 0.5, CORE)
        ray(name, frame, cx, cy, a, gap + arm * 0.5, gap + arm, EDGE)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        if diag > 0:
            ray(name, frame, cx, cy, a, gap * 0.7 + 1, gap * 0.7 + 1 + diag, EDGE)


# Quiet: a tiny puff that opens and breaks up.
disk("puff", 0, 7, 7, 1.6, CORE)
dots("puff", 0, 7, 7, 2.6, 6, EDGE)
dots("puff", 1, 7, 7, 3.4, 6, EDGE, 0.08)
dots("puff", 1, 7, 7, 2.0, 4, CORE, 0.12)
dots("puff", 2, 7, 7, 4.6, 6, EDGE, 0.16)

# Quiet+ (PERFECT soft shot): a small white star.
star("star_small", 0, 7, 7, 1.0, 3, 0)
star("star_small", 1, 7, 7, 0.8, 5, 2)
star("star_small", 2, 7, 7, 0, 6, 2, gap=3)

# Crisp: a pixel star that flares, opens and leaves its tips.
star("star", 0, 7, 7, 1.6, 4, 1)
star("star", 1, 7, 7, 1.2, 7, 3)
star("star", 2, 7, 7, 0, 7, 3, gap=3)
dots("star", 3, 7, 7, 7.0, 4, EDGE)
dots("star", 3, 7, 7, 5.0, 4, EDGE, 0.125)

# Big: core flash, rays, an opening ring that breaks into dots.
cx = cy = 15
disk("burst", 0, cx, cy, 4.2, CORE)
for k in range(8):
    ray("burst", 0, cx, cy, k * math.pi / 4, 4, 9 if k % 2 == 0 else 7, CORE if k % 2 == 0 else EDGE)
disk("burst", 1, cx, cy, 3.0, CORE)
ring("burst", 1, cx, cy, 6.5, 1.6, CORE)
for k in range(8):
    ray("burst", 1, cx, cy, k * math.pi / 4, 8, 14 if k % 2 == 0 else 11, EDGE)
ring("burst", 2, cx, cy, 9.5, 2.0, EDGE)
ring("burst", 2, cx, cy, 8.5, 1.0, CORE, gaps=8, gap_phase=0.06)
for k in range(8):
    ray("burst", 2, cx, cy, k * math.pi / 4, 12, 15, EDGE)
ring("burst", 3, cx, cy, 12.0, 1.6, EDGE, gaps=8)
ring("burst", 4, cx, cy, 13.5, 1.0, EDGE, gaps=12, gap_phase=0.04)
dots("burst", 5, cx, cy, 14.5, 8, EDGE, 0.06)

# Footwork (pack 2): a rubber scuff seen from above and a skid streak. Drawn as edge texels:
# the game tints them dark rubber.
ox, oy, w, h = cell("scuff", 0)
for yy in range(h):
    for xx in range(w):
        u, v = (xx - 7) / 6.0, (yy - 7) / 2.4
        if u * u + v * v <= 1.0 and (xx * 7 + yy * 3) % 5 != 0:
            put(ox, oy, xx, yy, EDGE, w, h)
ox, oy, w, h = cell("skid", 0)
for xx in range(2, 30):
    half = 1.6 * (1.0 - abs(xx - 16) / 15.0) + 0.2
    for yy in range(h):
        if abs(yy - 7) <= half and (xx + yy * 2) % 7 != 0:
            put(ox, oy, xx, yy, EDGE, w, h)

# Ball events (pack 3): a bounce tick on acrylic (four dots that open).
dots("tick", 0, 7, 7, 1.5, 4, CORE, 0.125)
dots("tick", 1, 7, 7, 3.0, 4, EDGE, 0.125)
dots("tick", 1, 7, 7, 2.0, 4, EDGE)
dots("tick", 2, 7, 7, 4.0, 4, EDGE, 0.125)

# Smash shockwave on the court (flat): radial dashes running out, never a ring, so it cannot be
# taken for the landing marker or a bounce ring.
cx = cy = 15
for f, (r0, r1) in enumerate([(3, 7), (6, 11), (10, 14), (13, 15)]):
    for k in range(8):
        a = k * math.pi / 4
        if f < 3:
            ray("shock", f, cx, cy, a, r0, (r0 + r1) / 2, CORE if f < 2 else EDGE)
            ray("shock", f, cx, cy, a, (r0 + r1) / 2, r1, EDGE)
        else:
            dots("shock", f, cx, cy, 14.5, 8, EDGE)
    if f == 1:
        dots("shock", f, cx, cy, 8.0, 8, EDGE, 1.0 / 16.0)

out = os.path.join(os.path.dirname(__file__), "..", "assets", "fx", "fx_sheet.png")
os.makedirs(os.path.dirname(out), exist_ok=True)
img.save(out)
print("wrote", os.path.normpath(out))
