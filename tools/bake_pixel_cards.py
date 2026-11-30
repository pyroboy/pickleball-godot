#!/usr/bin/env python3
"""Bake 2.5D pixel-card atlases for player profiles (visual only).

Each profile (data/sprite_profiles/<id>.json) describes a body and outfit. This builds
every card part (head, torso, shorts, upper_arm, forearm, hand, thigh, shin, shoe) from
solids at real size, renders 16 views per part, adds pixel-exact details ("decals":
eyes, brows, mouth, nose, ears, laces, buttons, logo, finger lines, knee caps) where
they face the camera, quantises to 3 tones plus a selective outline, pre-compensates
colours for the game's Filmic tonemap and writes one atlas per team:

  assets/pixel_cards/profiles/<id>_blue.png, <id>_red.png
  assets/pixel_cards/profiles/<id>_blue_far.png, <id>_red_far.png  (far tier: half size, 20 degrees)
  assets/pixel_cards/cards_meta.json  ("profiles" entry with its own grid)

Profiles use a finer grid than the original cards (TEXEL m per texel, CELL px cells):
near players are drawn ~2 screen pixels per original texel, so the extra detail shows.
Heads, hands and shoes are drawn slightly larger than life (PART_SCALE) and heads at a
lower camera angle (PART_ELEV) so faces read, like most pixel-art sports games.

Usage: python3 tools/bake_pixel_cards.py [id ...] [--sheet]
  --sheet: assembled standing players, on-screen colours -> logs/sprite_profiles_<team>.png
Run Godot with --import afterwards so the new PNGs load.
"""
import json, math, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
META = os.path.join(ROOT, "assets/pixel_cards/cards_meta.json")
PROFILES = os.path.join(ROOT, "data/sprite_profiles")
OUT = os.path.join(ROOT, "assets/pixel_cards/profiles")

COLS = 16
TEXEL = 0.028           # m per texel: chunky pixels, ~2x2 screen pixels each up close
CELL = 40               # px per cell
SS = 4                  # supersampling per texel
STEP = 0.005            # solid sampling step (m), < TEXEL / SS
DETAIL = False          # True: fine marks (brows, ears, laces, logo, strands...) for finer grids
ELEV = 44.0             # game camera elevation the cards were measured at
PART_ELEV = {"head": 30.0, "torso": 40.0, "shorts": 44.0, "shoe": 44.0, "shoulder": 40.0}   # limbs/hand: side view
PART_SCALE = {"head": 1.25, "hand": 1.3, "shoe": 1.15}                      # drawn larger than life
# Limbs were 2-3 texels wide and read as sticks, most of all close up (first person). Radius x this.
LIMB_THICK = {"upper_arm": 1.32, "forearm": 1.36, "thigh": 1.16, "shin": 1.22}
# Hands are drawn on a finer grid (this many texels per normal texel) so fingers can be shown.
PART_DETAIL = {"hand": 2.0}
HAND_STEP = 0.002       # solid sampling step for the hand (its texels are a third of a normal one)
HAND_STATES = ["open", "grip", "reach", "cup"]   # rows: hand, hand_grip, hand_reach, hand_cup
# The same parts seen from other heights. The normal rows are drawn for the match camera
# (PART_ELEV, 30-44 degrees up). "low": about level, another player seen from eye height in
# first person. "top": from almost overhead, your own body when you look down, top cameras.
# Limbs and hands seen along their length. The normal limb and hand rows are pure side views; a
# limb that points toward or away from the eye (your own arm in first person, a leg from above)
# then has no drawing and was squashed into a block. These rows are the same part tilted
# toward the camera by this many degrees: "a" seen from its root end (shoulder, elbow, hip, knee,
# wrist), "b" from its far end. Row names: <part>_a42, <part>_b70, hand_grip_a50, ...
LIMB_AXIAL = (42.0, 70.0)
HAND_AXIAL = (50.0,)
LIMB_PARTS = ["upper_arm", "forearm", "thigh", "shin"]
VIEW_ELEV = {"low": 8.0, "top": 78.0}
VIEW_PARTS = ["head", "torso", "shorts", "shoe"]
LIGHT = np.array([-0.45, 0.75, 0.55]); LIGHT /= np.linalg.norm(LIGHT)
OUTLINE = 0.62          # silhouette texels: colour x this
# Far tier (players across the net): the same rows at half the texel density, with the match
# rows seen from the lower angle the camera has on the far court. Baked next to the near set
# as <id>_<team>_far.png; its grid is the near grid at exactly half size, so the card rig only
# swaps the texture (scripts/graphics/pixel_card_rig.gd).
FAR_TEXEL = 0.056
FAR_CELL = 20
FAR_ELEV = 20.0
FAR_PART_ELEV = {"head": 20.0, "torso": 20.0, "shorts": 20.0, "shoe": 20.0, "shoulder": 20.0}

TEAMS = {
    "blue": {"T": (83, 152, 236), "T_light": (168, 208, 236), "T_dark": (35, 85, 182)},
    "red":  {"T": (236, 73, 63),  "T_light": (236, 161, 147), "T_dark": (160, 35, 50)},
}

# ---------------------------------------------------------------- tonemap compensation
# Card shader: ALBEDO = texel(linear) * gain, unshaded; then exposure 1.05, Filmic
# (white 6.0, Godot 4 curve), sRGB out. Inverted per channel.
def _filmic(x):
    A, B, C, D, E, F = 0.22 * 4, 0.30 * 2, 0.10, 0.20, 0.01, 0.30
    f = lambda v: (v * (A * v + C * B) + D * E) / (v * (A * v + B) + D * F) - E / F
    return f(x) / f(6.0)

def _s2l(s): return np.where(s <= 0.04045, s / 12.92, ((s + 0.055) / 1.055) ** 2.4)
def _l2s(l): return np.where(l <= 0.0031308, l * 12.92, 1.055 * np.clip(l, 0, None) ** (1 / 2.4) - 0.055)

LUT = os.path.join(ROOT, "assets/pixel_cards/card_tonemap_lut.json")
POST_SATURATION = 1.08   # shaders/pixel_post.gdshader `saturation`

def make_compensator(gain):
    """display colour -> atlas value. Uses the in-engine measurement from
    tools/calibrate_cards.gd when present (card shader + environment + PixelPost),
    else the Filmic model above."""
    if os.path.exists(LUT):
        with open(LUT) as f: lut = json.load(f)
        atlas, screen = np.array(lut["atlas"], float), np.array(lut["screen"], float)
        xs, ys = [], []
        for a_, s_ in zip(atlas, screen):          # strictly increasing for interp
            if not xs or s_ > xs[-1]: xs.append(s_); ys.append(a_)
        xs, ys = np.array(xs), np.array(ys)
        def comp(d):
            d = np.asarray(d, float)
            if d.ndim == 1 and d.shape[0] == 3:   # undo the post's saturation boost
                l = d @ np.array([0.299, 0.587, 0.114])
                d = l + (d - l) / POST_SATURATION
            return np.interp(np.clip(d, xs[0], xs[-1]), xs, ys)
        return comp
    atlas = np.arange(256) / 255.0
    shown = _l2s(np.clip(_filmic(_s2l(atlas) * gain * 1.05), 0, 1)) * 255.0
    limit = 240
    return lambda d: np.interp(np.minimum(d, shown[limit]), shown[:limit + 1], np.arange(limit + 1))

def display_of(atlas_rgb):
    """atlas value -> on-screen colour (for previews), same source as make_compensator."""
    a = np.asarray(atlas_rgb, float)
    if os.path.exists(LUT):
        with open(LUT) as f: lut = json.load(f)
        d = np.interp(a, lut["atlas"], lut["screen"])
        l = d @ np.array([0.299, 0.587, 0.114])
        return np.clip(l[..., None] + (d - l[..., None]) * POST_SATURATION, 0, 255)
    return _l2s(np.clip(_filmic(_s2l(a / 255.0) * 2.2 * 1.05), 0, 1)) * 255

# ---------------------------------------------------------------- colours
def hex_rgb(h): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def to_hex(c): return "#%02x%02x%02x" % tuple(int(max(0, min(255, round(x)))) for x in c)
def scale_hex(h, f):
    if h.startswith("R:"):
        b, r = h[2:].split("|")
        return team_key(scale_hex(b, f), scale_hex(r, f))
    if h.startswith("T"): return "T_dark" if f < 1.0 else h
    return to_hex(np.array(hex_rgb(h), float) * f)

# Per-team key "R:<blue key>|<red key>": the same solid painted differently on each team's atlas.
def team_key(blue, red): return "R:%s|%s" % (blue, red)
def pick_key(key, team):
    if not key.startswith("R:"): return key
    b, r = key[2:].split("|")
    return r if team == "red" else b

def red_kit(pr):
    """Opponents (red team) always wear red: a light neutral top or a light bottom (white polo,
    khaki shorts) is painted in the team colour on the red atlas only; the blue atlas is unchanged.
    Without this a white kit read as beige on the concrete under the golden-hour grade."""
    def light(h, lum, spread):
        if not h.startswith("#"): return False
        c = hex_rgb(h)
        return sum(c) / 3.0 > lum and max(c) - min(c) < spread
    top, bottom = pr.get("top", {}), pr.get("bottom", {})
    body = top.get("color", "T")
    if light(body, 180, 40):
        top["color"] = team_key(body, "T")
        if light(top.get("sleeve", body), 180, 40): top["sleeve"] = team_key(top.get("sleeve", body), "T")
        col = top.get("collar", body)
        # a collar the shirt's own colour stays the same key (same outline); else darker on red
        top["collar"] = top["color"] if col == body else team_key(col, "T_dark")
        if top.get("cuff", "") == "T": top["cuff"] = team_key("T", "T_dark")
        if top.get("stripe", "") == "T": top["stripe"] = team_key("T", "#f4f4f2")
        top.setdefault("logo", team_key("T", "#f4f4f2"))
    if light(bottom.get("color", "T"), 90, 80): bottom["color"] = team_key(bottom["color"], "T_dark")
    return pr

def tones(key, team):
    """(light, main, dark) display colours for 'T', 'T_dark', 'T_light' or a hex colour."""
    key = pick_key(key, team)
    if key.startswith("T"):
        pal = TEAMS[team]
        if key == "T": return pal["T_light"], pal["T"], pal["T_dark"]
        c = np.array(pal[key], float)
        return tuple(np.minimum(c * 1.15 + 8, 255)), tuple(c), tuple(c * 0.68)
    c = np.array(hex_rgb(key), float)
    return tuple(np.minimum(c * 1.1 + 6, 255)), tuple(c), tuple(c * 0.7)

def const(key): return lambda p: np.full(len(p), key, dtype=object)

# ---------------------------------------------------------------- solids and decals
# Part-local coordinates: x lateral, y up, z forward (toward the camera in view 0),
# metres from the card's joint.

def _grid(lo, hi, step=None):
    step = step or STEP
    axes = [np.arange(a, b + step, step) for a, b in zip(lo, hi)]
    return np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)

class Solid:
    def __init__(self, kind, centre, radii, paint, y0=None, y1=None, keep=None, taper=1.0, priority=0, step=None, end=None):
        self.kind, self.c, self.r = kind, np.array(centre, float), np.array(radii, float)
        self.paint, self.y0, self.y1, self.keep, self.taper, self.priority = paint, y0, y1, keep, taper, priority
        self.step = step or STEP
        self.end = None if end is None else np.array(end, float)
        self._pts = None

    def points(self):
        if self._pts is None: self._pts = self._points()
        return self._pts

    def _points(self):
        c, r = self.c, self.r
        st = self.step
        if self.kind == "cap":     # capsule from c to end, radius r[0] (tapering to r[1] at the end)
            e = self.end; rm = float(max(r[0], r[1]))
            p = _grid(np.minimum(c, e) - rm, np.maximum(c, e) + rm, st)
            ax = e - c; L2 = max(float(ax @ ax), 1e-12)
            t = np.clip(((p - c) @ ax) / L2, 0.0, 1.0)
            near = c + t[:, None] * ax
            rad = r[0] + (r[1] - r[0]) * t
            off = p - near
            m = (off ** 2).sum(1) <= rad ** 2
            p = p[m]; n = off[m]
            n[np.linalg.norm(n, axis=1) < 1e-9] = [0, 0, 1]
        elif self.kind == "ell":
            p = _grid(c - r, c + r, st)
            m = (((p - c) / r) ** 2).sum(1) <= 1.0
            p = p[m]; n = (p - c) / r ** 2
        elif self.kind == "cyl":   # elliptical cylinder along y; radius x taper at y0
            rr = r * max(1.0, self.taper)
            p = _grid([c[0] - rr[0], self.y0, c[2] - rr[2]], [c[0] + rr[0], self.y1, c[2] + rr[2]], st)
            t = (p[:, 1] - self.y0) / max(self.y1 - self.y0, 1e-6)
            scale = self.taper + (1.0 - self.taper) * t
            q = (p[:, [0, 2]] - c[[0, 2]]) / (r[[0, 2]] * scale[:, None])
            m = (q ** 2).sum(1) <= 1.0
            p = p[m]; n = (p - c) / (np.array([r[0], 1.0, r[2]]) * scale[m, None]) ** 2; n[:, 1] = 0.0
            ends = np.zeros(len(p))      # flat caps
            n[p[:, 1] > self.y1 - st * 1.5] += [0, 2.0, 0]
        else:
            p = _grid(c - r, c + r, st)
            n = (p - c) / r
            n = np.where(np.abs(n) == np.abs(n).max(1, keepdims=True), np.sign(n), 0.0)
        if self.keep is not None and len(p):
            m = self.keep(p); p, n = p[m], n[m]
        n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        return p, n

class Implicit(Solid):
    """A shape given by a function: inside where fn(points) <= 0, between lo and hi. Its normals
    are the function's slope, so folds and flares written into fn light as folds and flares.
    `keep` cuts it (the cut faces are not meant to be seen)."""
    def __init__(self, lo, hi, fn, paint, keep=None, priority=0, step=None):
        super().__init__("imp", lo, hi, paint, keep=keep, priority=priority, step=step)
        self.fn = fn

    def _points(self):
        p = _grid(self.c, self.r, self.step)
        p = p[self.fn(p) <= 0.0]
        if self.keep is not None and len(p): p = p[self.keep(p)]
        e = 0.002
        n = np.stack([self.fn(p + d) - self.fn(p - d) for d in (np.array([e, 0, 0]), np.array([0, e, 0]), np.array([0, 0, e]))], 1)
        ln = np.linalg.norm(n, axis=1)
        n[ln < 1e-9] = [0, 0, 1]
        return p, n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

def ell(c, r, paint, **kw): return Solid("ell", c, r, paint, **kw)
def box(c, r, paint, **kw): return Solid("box", c, r, paint, **kw)
def cyl(c, r, y0, y1, paint, **kw): return Solid("cyl", c, [r[0], 0, r[1]], paint, y0=y0, y1=y1, **kw)
def cap(p0, p1, r0, r1, paint, **kw): return Solid("cap", p0, [r0, r1, 0], paint, end=p1, **kw)

class Decal:
    """Pixel-exact mark at a surface point: drawn only when that point is the visible
    surface and faces the camera. pattern: texel offsets; dx > 0 means 'outward' for
    a mark with a side (eyes, brows), i.e. away from the face centre on screen."""
    def __init__(self, p, n, key, pattern=((0, 0),), shade=1, side=0, facing=0.2, essential=False):
        self.p, self.n = np.array(p, float), np.array(n, float) / np.linalg.norm(n)
        self.key, self.pattern, self.shade, self.side, self.facing = key, pattern, shade, side, facing
        self.essential = essential   # drawn even when DETAIL is off (eyes)

def on_ell(c, r, x, y, front=1.0):
    """Point and normal on an ellipsoid's front (z) surface at lateral x, height y."""
    c, r = np.array(c, float), np.array(r, float)
    q = 1.0 - ((x - c[0]) / r[0]) ** 2 - ((y - c[1]) / r[1]) ** 2
    z = c[2] + front * r[2] * math.sqrt(max(q, 0.0))
    p = np.array([x, y, z]); n = (p - c) / r ** 2
    return p, n

# ---------------------------------------------------------------- body parts
def v(d, k, default): return d.get(k, default)

def hair_paint(hair):
    """Hair with strand texture: every third band around the head is a darker strand."""
    dark = scale_hex(hair, 0.72)
    if not DETAIL: return const(hair)
    def f(p):
        k = np.full(len(p), hair, dtype=object)
        band = np.floor(np.arctan2(p[:, 0], p[:, 2] + 0.02) * 9.0 + p[:, 1] * 30.0).astype(int)
        k[band % 3 == 0] = dark
        return k
    return f

HEAD_R = [0.08, 0.1, 0.088]

def head_part(pr):
    h = pr["head"]; skin = pr["skin"]; hair = h.get("hair_color", "#2a1c14")
    female = pr.get("sex") == "female"
    s, d = [], []
    s.append(ell([0, 0, 0], HEAD_R, const(skin)))
    s.append(ell([0, -0.06, 0.02], [0.055, 0.04, 0.06], const(skin)))                   # jaw / chin
    style = h.get("hair", "crew")
    cap = {"buzz": 0.004, "crew": 0.009, "bob": 0.014, "ponytail": 0.01, "bun": 0.01, "curly": 0.018}.get(style, 0.01)
    line = {"buzz": 0.065, "crew": 0.06, "curly": 0.058, "bob": 0.035}.get(style, 0.052)
    low = {"bob": -0.08, "ponytail": -0.035, "bun": -0.035}.get(style, 0.0)
    def keep(p, line=line, low=low):
        face = (p[:, 2] > 0.02) & (p[:, 1] < line)
        sideburn = (np.abs(p[:, 0]) > 0.07) & (p[:, 2] > 0.035) & (p[:, 1] < line + 0.01)
        return ~(face & ~(sideburn & (style == "bob"))) & (p[:, 1] > low)
    s.append(ell([0, 0.006, -0.004], [HEAD_R[0] + cap, HEAD_R[1] + cap, HEAD_R[2] + cap], hair_paint(hair), keep=keep, priority=1))
    if style == "curly":
        for x, y, z in [(-0.05, 0.08, 0.02), (0.05, 0.08, 0.02), (0, 0.1, -0.02), (-0.06, 0.05, -0.05), (0.06, 0.05, -0.05), (0, 0.07, 0.05)]:
            s.append(ell([x, y, z], [0.035, 0.03, 0.035], hair_paint(hair), priority=1))
    if style == "bob":   # fringe
        s.append(ell([0, 0.045, 0.05], [0.075, 0.03, 0.05], hair_paint(hair), priority=1, keep=lambda p: p[:, 2] > 0.02))
    tie = h.get("tie", "T")
    if style == "ponytail":
        s.append(ell([0, 0.06, -0.105], [0.03, 0.03, 0.03], const(tie), priority=2))
        s.append(ell([0, 0.0, -0.13], [0.03, 0.06, 0.03], hair_paint(hair), priority=1))
        s.append(ell([0, -0.08, -0.135], [0.022, 0.05, 0.024], hair_paint(hair), priority=1))
    if style == "bun":
        s.append(ell([0, 0.12, -0.03], [0.048, 0.042, 0.048], hair_paint(hair), priority=1))
        s.append(cyl([0, 0, -0.03], [0.034, 0.034], 0.085, 0.1, const(tie), priority=2))
    if h.get("beard"):
        s.append(ell([0, -0.05, 0.012], [0.079, 0.055, 0.084], const(h.get("beard_color", hair)),
                     keep=lambda p: (p[:, 1] < -0.035) & (p[:, 2] > -0.01), priority=1))
    # Face: eyes, brows, nose, mouth, ears, cheeks. Pixel-exact so they survive the bake.
    eye = h.get("eye", "#1d1a22")
    for sx in (-1, 1):
        p, n = on_ell([0, 0, 0], HEAD_R, sx * 0.03, 0.006)
        d.append(Decal(p, n, "#ece8e2", ((1, 0), (1, 1)), side=sx))      # eye white (outer side)
        d.append(Decal(p, n, eye, (((0, 0), (0, 1)) if not female else ((0, 0), (0, 1), (1, -1))) if DETAIL else ((0, 0),),
                       side=sx, essential=True))
        p, n = on_ell([0, 0, 0], HEAD_R, sx * 0.032, 0.032)
        d.append(Decal(p, n, scale_hex(hair, 0.8), ((-1, 0), (0, 0), (1, 0)) if not female else ((0, 0), (1, 0)), side=sx))
        p, n = on_ell([0, 0, 0], HEAD_R, sx * 0.079, -0.005)
        d.append(Decal(p, n, skin, ((0, 0), (0, 1)), shade=2, facing=-0.6))
        if female:
            p, n = on_ell([0, 0, 0], HEAD_R, sx * 0.048, -0.028)
            d.append(Decal(p, n, "#e39a8a", ((0, 0),)))
    p, n = on_ell([0, 0, 0], HEAD_R, 0.0, -0.016)
    d.append(Decal(p, n, skin, ((0, 0), (0, 1)), shade=2))
    p, n = on_ell([0, -0.06, 0.02], [0.055, 0.04, 0.06], 0.0, -0.05)
    d.append(Decal(p, n, "#b4565c" if female else scale_hex(skin, 0.62), ((-1, 0), (0, 0), (1, 0)) if female else ((-1, 0), (0, 0))))
    if h.get("sunglasses"):
        s.append(box([0, 0.008, 0.08], [0.068, 0.013, 0.012], const("#101114"), priority=3))
        p, n = on_ell([0, 0, 0], HEAD_R, -0.03, 0.012)
        d.append(Decal(p + [0, 0, 0.012], [0, 0.2, 1], "#8fa8c8", ((0, 0),), shade=0))
    wear = h.get("headwear")
    col = h.get("headwear_color", "T")
    if wear == "visor":
        s.append(cyl([0, 0, -0.004], [0.094, 0.104], 0.05, 0.072, const(col), priority=2, keep=lambda p: p[:, 2] > -0.06))
        s.append(box([0, 0.068, 0.098], [0.068, 0.005, 0.026], const(col), priority=2))
    elif wear == "headband":
        s.append(cyl([0, 0, -0.004], [0.095, 0.105], 0.04, 0.04 + v(h, "headband_width", 0.022), const(col), priority=2))
    elif wear == "bucket_hat":
        s.append(cyl([0, 0, -0.01], [0.09, 0.098], 0.06, 0.125, const(col), priority=2, taper=1.06))
        s.append(cyl([0, 0, -0.01], [0.09, 0.098], 0.06, 0.072, const(scale_hex(col, 0.7)), priority=3, taper=1.06))
        s.append(cyl([0, 0, -0.01], [0.12, 0.126], 0.052, 0.062, const(col), priority=2))
    return s, d

# A bikini bottom's top edge on the torso drawing (metres below the torso joint). The lower torso
# is drawn by the waist card down to the hips, over the top of the pelvis card: on a standing
# player its hem lands 1 cm above the pelvis card's joint (measured 2026-11-28: torso joint 0.404
# above it, waist card bottom 0.010 above it), so everything a brief shows above that is on the
# torso drawing. -0.305 is 6.5 cm above the pelvis card's joint as drawn: under the hip bones.
BAND_Y = (-0.012, 0.05)  # a bikini top's band round the chest (metres from the torso joint)
CUP_TRIM_Y = 0.004      # a bikini top's trim: below this on the cups and on the band between and beside them
BRIEF_LINE = -0.305
FILL = "@fill"           # a paint key's tag: texels the card shader draws behind the body's other cards (written with FILL_ALPHA)
FILL_ALPHA = 200         # shaders/pixel_card_body.gdshaderinc: solid, and under 0.9
SPINE_TONE = 0.9             # the furrow's colour as a share of the skin's main tone
SPINE_DIP = (-0.03, -0.29)   # a bare back's spine furrow: from under the band to the small of the back (metres from the torso joint)
BARE_SHADE_CUT = -0.4    # a bare torso takes its dark tone only where it faces well away from the light
                         # (-0.1 on cloth): on skin the wide dark block read as a patch, not a shadow
SHOULDER_X = 0.18        # scripts/player_body_dimensions.gd SHOULDER_HALF_WIDTH
SHOULDER_Y = 0.10        # ... SHOULDER_ABOVE_CHEST: the shoulder joints above the torso card's joint

def arm_top_radius(pr):
    """The upper arm's radius at the shoulder with its sleeve (upper_arm_part), metres."""
    top = pr["top"]
    g = v(pr["arms"], "upper", 1.0) * LIMB_THICK["upper_arm"]
    sleeved = top.get("type") in ("tee", "polo", "compression")
    return 0.042 * g + (SLEEVE_OFF[top_fit(pr)][1] if sleeved else 0.0)

def drawn_half_width(radius):
    """Half the width a limb of this radius is drawn (metres): centre_rows' even widths."""
    cover = 2.0 * radius / TEXEL
    return TEXEL * (1 if cover < CENTRE_THIN else (2 if cover < 5.0 else int(math.floor(cover / 2.0 + 0.5))))

def shoulder_part(pr):
    """The shoulder girdle of the player's right side (the rig mirrors it for the left), about its
    shoulder joint: the collar bone and the slope from the neck, the shoulder cap, the shoulder
    blade behind and the edge of the chest in front. Its own card (user, 2026-11-28: the torso
    divided into a ribcage shape and a collar bone / shoulder blade shape, so the shoulders
    connect to the torso): drawn just behind the ribcage, so it shows beside and above it and
    under the arm that hangs from it."""
    return torso_part(pr, "girdle")

def torso_part(pr, piece="ribcage"):
    t = pr["torso"]; top = pr["top"]; skin = pr["skin"]
    sh, waist, chest, belly = v(t, "shoulders", 1.0), v(t, "waist", 1.0), v(t, "chest", 0.0), v(t, "belly", 0.0)
    female = pr.get("sex") == "female"
    body = top.get("color", "T")
    kind = top.get("type", "tee")
    bikini = kind == "bikini"
    bottom = pr.get("bottom", {})
    brief_col = bottom.get("color", "T") if bottom.get("type") == "bikini" else None
    tank = kind in ("tank", "racerback", "muscle_tank", "bikini")      # bare shoulders and arms

    def paint_top(p):
        ax = np.abs(p[:, 0])
        if bikini:      # a sports bikini top: skin, with one band that is tall over the chest and thin round the back, and two straps in front
            k = np.full(len(p), skin, dtype=object)
            # One band of one height all the way round (a band that thinned toward the back broke
            # into dots at side and 3/4 views), the cups on it in front (all cloth: torso_part),
            # and two straps from the cups up to the chest's top.
            lo, hi = BAND_Y
            k[(p[:, 1] > lo) & (p[:, 1] < hi)] = body
            k[(p[:, 1] >= hi) & (p[:, 2] > 0.0) & (ax > 0.03) & (ax < 0.062)] = top.get("strap", body)
            if "trim" in top: k[(p[:, 1] > lo) & (p[:, 1] < CUP_TRIM_Y)] = top["trim"]
        else:
            k = None
        if bikini: return k      # (a bikini bottom is on the pelvis card only: the waist stays skin)
        if k is None: k = np.full(len(p), body, dtype=object)
        if "sides" in top: k[ax > 0.105 * waist + 0.02] = top["sides"]
        if "stripe" in top: k[(p[:, 1] > 0.0) & (p[:, 1] < 0.03) & (p[:, 2] > 0)] = top["stripe"]
        if "shoulders" in top: k[p[:, 1] > 0.085] = top["shoulders"]
        if "hem" in top: k[p[:, 1] < -0.22] = top["hem"]
        # side seam: a darker line down each side
        if DETAIL: k[(ax > 0.125 * waist) & (ax < 0.125 * waist + 0.008) & (np.abs(p[:, 2]) < 0.02)] = \
            "T_dark" if body == "T" else scale_hex(body, 0.8)
        if tank:   # scoop neckline front, deeper armholes for a muscle tank
            k[(p[:, 1] > 0.08) & (ax < 0.055) & (p[:, 2] > 0.0)] = skin
            if kind == "muscle_tank": k[(ax > 0.105 * sh) & (p[:, 1] > -0.02)] = skin
            if kind == "racerback": k[(p[:, 1] > 0.06) & (ax > 0.06) & (p[:, 2] < 0.0)] = skin
        if "collar" in top: k[(p[:, 1] > 0.115) & (ax < 0.075)] = top["collar"]
        return k

    s, d = [], []
    nr = neck_radius(pr)
    cap_col = top.get("sleeve", body) if not tank else skin
    if piece == "girdle":       # in its own frame: the joint at 0, the body's middle toward +x
        def paint_girdle(p):
            if bikini: return np.full(len(p), skin, dtype=object)      # bare shoulders: the straps end at the chest's top
            k = paint_top(p + np.array([-SHOULDER_X, SHOULDER_Y, 0.0]))
            if tank: k[p[:, 0] < SHOULDER_X - 0.105 * sh] = skin        # outside the straps
            return k
        # The shoulder cap sits round the arm's own round top (the card shader cuts the arm's top
        # to a half disc as wide as the arm is drawn, its highest point on the joint): the same
        # centre, half a texel larger, so a rim of shoulder shows round the arm at every arm angle.
        arm_r = drawn_half_width(arm_top_radius(pr))
        s.append(ell([0.0, -arm_r, 0.0], [arm_r + 0.5 * TEXEL, arm_r + 0.5 * TEXEL, arm_r + 0.6 * TEXEL], const(cap_col)))
        s.append(cap([0.02, -0.008, 0.008], [0.13, 0.016, 0.0], 0.03, 0.034, paint_girdle))        # collar bone and the slope up to the neck
        s.append(ell([0.075, -0.06, -0.068], [0.075, 0.085, 0.034], paint_girdle))                # shoulder blade
        s.append(ell([0.06, -0.055, 0.052], [0.058, 0.06, 0.038], paint_girdle))                  # the chest's edge in front of the armpit
        return s, d
    s.append(cyl([0, 0, -0.004], [nr, nr], 0.12, 0.2, const(skin)))                          # neck
    # Silhouette: shoulders -> ribcage -> narrowest waist -> flare to the hips. The torso
    # runs down to the shorts' waistband so the two cards overlap and never gap.
    # Widths are the body base's (ANATOMY below): a real waist, not a pinched one.
    rw = waist_half_width(pr) + 0.03 * belly                     # waist (narrowest)
    rh = iliac_half_width(pr) - 0.002                            # top of the hips, meets the waistband
    rib = rib_half_width(pr)
    chest_r = chest_half_width(pr)
    fit = top_fit(pr)                                            # the top as a garment on that body (GARMENTS)
    hem_y = -0.36
    if fit == "loose":      # hangs from the chest: clears the waist, falls over the waistband
        rw = max(rw + 0.012, 0.92 * rib); rh = max(rh, rw) + 0.006; hem_y = -0.375
    elif fit == "fitted":
        rw += 0.004; rh += 0.002
    if brief_col is not None:
        # Bare hips: the lower torso ends where the pelvis card is drawn, at the width the pelvis
        # has there (nearly its widest), so waist and hips are one outline. Under a shirt the hem
        # hides the step; on skin it showed as a ring round the hips (user: "the waist and
        # pelvis aren't connected").
        rh = hip_half_width(pr) - 0.014
    # The ribcage: widest under the arms, narrowing to the neck. The shoulders are not part of it
    # (shoulder_part: the girdle card).
    s.append(cyl([0, 0, 0], [chest_r, 0.1], 0.0, 0.07, paint_top, taper=rib / chest_r))
    s.append(cyl([0, 0, 0], [0.72 * chest_r, 0.072], 0.07, 0.13, paint_top, taper=1.0 / 0.72))
    s.append(cyl([0, 0, 0], [rib, 0.095], -0.16, 0.0, paint_top, taper=rw / rib))                   # ribcage -> waist
    s.append(cyl([0, 0, 0], [rw, (0.09 if fit == "loose" else 0.08) + belly * 0.03], hem_y, -0.16, paint_top, taper=rh / rw))     # waist -> hips
    if belly > 0:
        s.append(ell([0, -0.14, 0.035], [0.12 * waist, 0.1, 0.06 + 0.05 * belly], paint_top))
    if female and chest > 0:
        def paint_cup(p):      # a bikini's cups are all cloth, with the trim along their lower edge
            k = np.full(len(p), body, dtype=object)
            if "trim" in top: k[p[:, 1] < CUP_TRIM_Y] = top["trim"]
            return k
        for x in (-0.055, 0.055):
            if bikini:      # flatter and a little lower than under a shirt: the band paint below follows them at every angle
                s.append(ell([x * sh, 0.028, 0.05], [0.058, 0.05, 0.03 + 0.04 * chest], paint_cup))
            else:
                s.append(ell([x * sh, 0.03, 0.06], [0.06, 0.055, 0.035 + 0.045 * chest], paint_top))
    elif chest > 0:
        for x in (-0.06, 0.06):   # pecs
            s.append(ell([x * sh, 0.05, 0.05], [0.075 * sh, 0.06, 0.03 + 0.04 * chest], paint_top))
    # collar band / crew neck rib
    if kind == "polo":
        s.append(cyl([0, 0, 0.0], [nr + 0.014, nr + 0.01], 0.11, 0.14, const(top.get("collar", body)), priority=1))
        for y in (0.085, 0.06):
            d.append(Decal([0, y, 0.1], [0, 0, 1], scale_hex(top["collar"], 0.7) if top.get("collar", "T") != "T" else "T_dark"))
    elif not tank:
        s.append(cyl([0, 0, 0.0], [nr + 0.008, nr + 0.006], 0.12, 0.135, const("T_dark" if body == "T" else scale_hex(body, 0.8)), priority=1))
    # chest logo (left chest) and back number stripe
    if bikini:
        d.append(Decal([0, -0.215, 0.1], [0, 0, 1], scale_hex(skin, 0.78), ((0, 0), (0, 1)), shade=2, essential=True, facing=0.25))    # navel: two texels tall, seen from the front and both 3/4 views
        # The dip down the middle of a bare back (user, 2026-11-28: "a normal dip in the back of the
        # character so that it is seen in the game"): the spine's furrow, one texel wide, from
        # under the band to the small of the back. Seen from behind and both back 3/4 views (the
        # match camera's view of your own players). Drawn texels, a little under the skin's own
        # tone (SPINE_TONE): in the skin's dark tone, 30% down, the user found it too dark. He
        # meant a dip in the normal map; the game has no normal atlas yet
        # (docs/PIXEL_CARD_LIGHTING_PLAN.md brick 1). When it does, the dip belongs there and
        # this decal goes.
        rows = max(int(round((SPINE_DIP[0] - SPINE_DIP[1]) * math.cos(math.radians(PART_ELEV.get("torso", 40.0))) / TEXEL)), 2)
        d.append(Decal([0, SPINE_DIP[0], -0.105], [0, 0, -1], scale_hex(skin, SPINE_TONE), tuple((0, i) for i in range(rows)), shade=1, essential=True, facing=0.4))
        for sd in s: sd.shade_cut = BARE_SHADE_CUT
    logo = top.get("logo", "#f4f4f2" if body == "T" else "T")
    if not bikini: d.append(Decal([0.065 * sh, 0.06, 0.1 + (0.03 if female and chest > 0 else 0.0)], [0, 0, 1], logo, ((0, 0), (1, 0), (0, 1), (1, 1))))
    return s, d

# ---------------------------------------------------------------- anatomy base (hips)
# The body under the clothes, in metres (half widths, a 1.75 m adult). Before 2026-11-28 the
# hips had no body: the bottom was one tube hung 13 cm below the hip joints, 32-36 cm wide,
# over thin thighs set 10 cm apart, under a waist pinched to 15-20 cm ("diaper hips").
#   waist (narrowest)        male 0.140   female 0.125
#   top of the hips (iliac)  male 0.146   female 0.150
#   hips at their widest     male 0.165   female 0.172   (level with the hip joints)
#   crotch                   0.085 below the hip joints
# The skeleton's hip joints are HIP_JOINT_X from the middle (gameplay, not changed here), wider
# than a real hip joint (about 0.09). The thigh is drawn where a real thigh is: from the middle
# of the body out to the hip's widest point at its top, so it leans in from its joint
# (thigh_part) and the two legs meet under the crotch. A profile's "hips" / "waist" factors
# scale these by SOFT of their distance from 1.
HIP_JOINT_X = 0.12       # scripts/player_body_dimensions.gd HIP_HALF_WIDTH
HIP_JOINT_Y = 0.04       # hip joints above the bottom card's joint (HIP_HEIGHT - PELVIS_CENTER_Y)
CROTCH_DROP = 0.085
SOFT = 0.6
def _soft(f): return 1.0 + SOFT * (f - 1.0)
def _female(pr): return pr.get("sex") == "female"
def waist_half_width(pr): return (0.125 if _female(pr) else 0.140) * _soft(v(pr["torso"], "waist", 1.0))
def iliac_half_width(pr): return (0.150 if _female(pr) else 0.146) * _soft(v(pr["torso"], "hips", 1.0))
def hip_half_width(pr): return (0.172 if _female(pr) else 0.165) * _soft(v(pr["torso"], "hips", 1.0))
# Body check of 2026-11-28 (widths measured from these shapes against a 1.70 m adult): the neck was
# 7.5 cm wide (real 11.5 / 10), the ribcage 3 cm too narrow, the calf a straight taper 2-3 cm
# thinner than a real calf, the wrist as thick as the forearm and the elbow a knob wider than the
# arm. Limbs keep LIMB_THICK (drawn a little thicker than life so they do not read as sticks).
def neck_radius(pr): return 0.050 if _female(pr) else 0.057
def chest_half_width(pr): return (0.146 if _female(pr) else 0.158) * _soft(v(pr["torso"], "shoulders", 1.0))   # under the arms
def rib_half_width(pr): return (0.136 if _female(pr) else 0.150) * _soft(v(pr["torso"], "shoulders", 1.0))     # bottom of the ribcage
# Limb outlines, joint to joint: (share of the length, radius in metres before LIMB_THICK and the
# profile's own factor). A calf swells below the knee and thins to the ankle; a forearm is
# thickest below the elbow and thins to the wrist.
# The two limbs of a joint are drawn the same width at it, so neither stands out as a knob. The
# card shader narrows a limb toward its far joint (pixel_card_rig.gd LIMB_TAPER: upper arm x 0.9,
# thigh x 0.85), so the upper limb's far end is drawn that much wider than the lower limb's top:
#   elbow  upper arm 0.041 x 1.32 x 0.9  = forearm top 0.036 x 1.36 = 4.9 cm half width
#   knee   thigh     0.053 x 1.16 x 0.85 = shin top    0.043 x 1.22 = 5.2 cm
ELBOW_R = 0.041
KNEE_R = 0.053
SHIN_SHAPE = [(0.0, 0.043), (0.12, 0.045), (0.3, 0.048), (0.6, 0.038), (0.85, 0.029), (1.0, 0.028)]
FOREARM_SHAPE = [(0.0, 0.036), (0.2, 0.039), (0.6, 0.031), (1.0, 0.024)]

# ---------------------------------------------------------------- garments (fitted to the body base)
# Each kind of attire is its own shape on the body, not the body painted (user, 2026-11-28).
#   tops     loose (tee, polo): hangs from the chest, clears the waist and the waistband, wide sleeves
#            fitted (tank, racerback, muscle tank): follows the body a few millimetres off
#            tight (compression): the body itself
#            bikini: the bare torso with a band over the chest, a thin band round the back and two straps
#   shorts   loose: off the hips, each leg a tube that widens to its hem (on the thigh cards)
#            baggy: the same, longer (thigh_cover >= BAGGY_FROM) and wider at the hem
#            compression (bottom type "compression"): the body itself, a thin hem
#            bikini (bottom type "bikini"): the bare pelvis with a brief from under the hip bones down; bare thighs
#   skirts   one garment from the top of the hips over both thighs, with its own folds; the legs
#            come out from under it in tight under-shorts (a tennis skirt). pleated: sharp folds
#            all round; a-line: a few soft folds; ruffle: tiers that each flare.
TOP_FIT = {"tee": "loose", "polo": "loose", "tank": "fitted", "racerback": "fitted", "muscle_tank": "fitted", "compression": "tight", "bikini": "tight"}
SLEEVE_OFF = {"loose": (0.010, 0.018), "fitted": (0.006, 0.008), "tight": (0.003, 0.003)}   # cloth off the arm: at the shoulder, at the cuff
BAGGY_FROM = 0.6
SHORTS_OFF = {"loose": (0.008, 0.020), "baggy": (0.008, 0.026), "tight": (0.003, 0.003)}    # ... off the thigh: at the hip, at the hem
SKIRT_DROP = 1.3         # a skirt hangs this many times the profile's "length" (it is one garment now, not strips on the thighs)
BRIEF_RISE = 0.095           # a brief's leg opening above the crotch at the hip's side, in front (metres)
BRIEF_BACK = 0.75            # behind, the V reaches this share of the hips' half width at the waistband
BRIEF_BAND = 0.045           # the waistband's height: the brief's side over the hip (1.2 texels seen from the match camera; a thinner one broke into dots)
BRIEF_BAND_TOP = 0.062       # the top of a brief's waistband on the pelvis (metres above its joint)
GUSSET = 0.032               # half the width of the cloth at the crotch
GLUTE_DROP = 0.035           # (shorts' seat) how far the seat hangs below the crotch line
GLUTE_IN = 0.037             # a bare glute's middle, toward the body's middle from the hip joint (on the thigh card)
GLUTE_AT = (-0.085, -0.07)   # ... below the hip joint, and behind it
GLUTE_R = (0.085, 0.078)     # ... its height and depth radii
HIP_BALL = (-0.03, 0.05)     # the thigh's round top: its middle below the hip joint, its height radius (its top is 2 cm over the joint)
UNDER_LENGTH = 0.24      # under-shorts down the thigh when the profile gives none

def top_fit(pr): return TOP_FIT.get(pr["top"].get("type", "tee"), "loose")
def shorts_fit(pr):
    b = pr["bottom"]
    if b.get("type") in ("compression", "bikini"): return "tight"
    return "baggy" if v(b, "thigh_cover", 0.25) >= BAGGY_FROM else "loose"

def skirt_shape(top_r, top_rz, hem_r, y0, y1, zc, folds=None, tiers=0, tier_flare=0.0):
    """Inside-test for a skirt hanging from y1 (radius top_r, top_rz deep) to its hem at y0 (hem_r):
    out over the hips, then down. folds = (per turn of the body, depth at the hem); tiers flare."""
    def fn(p):
        t = np.clip((y1 - p[:, 1]) / (y1 - y0), 0.0, 1.0)
        sc = 1.0 + (hem_r / top_r - 1.0) * t ** 0.7
        ang = np.arctan2(p[:, 0], p[:, 2] - zc)
        if folds: sc = sc * (1.0 + folds[1] * t * np.cos(ang * folds[0]))
        if tiers: sc = sc * (1.0 + tier_flare * ((t * tiers) % 1.0))
        return np.sqrt((p[:, 0] / (top_r * sc)) ** 2 + ((p[:, 2] - zc) / (top_rz * sc)) ** 2) - 1.0
    return fn

# Cutting a garment-only card (user, 2026-11-28: "the upper thigh and waist should never contain
# bikini colours, only the pelvis shape ... try different strategies to cut the shapes better").
# The card is baked with the body it sits on present as a MASK: the hips, the glutes and the tops
# of both thighs take part in the render (they hide what is behind them, view by view) but their
# texels are left empty. What is drawn is exactly the cloth a camera at that angle sees on a
# standing body, so the card can be laid over the waist and thigh cards (pixel_card_rig.gd
# LAYER_BRIEF) and they show through everywhere else, in plain skin.
MASK = "__mask__"
GARMENT_ELEV = 30.0      # a garment-only pelvis card is drawn from this height at most (the match rows are 44 degrees): seen
                         # from 44 the waistband is a deep bowl with its ends turned up and the V under it two texels tall
GARMENT_COVER = 0.3      # share of a texel that cloth must cover to be drawn on a garment-only card

def brief_edge(x_abs, z, H):
    """A bikini bottom's edge, metres above the pelvis card's joint, at |x| from the body's middle
    and depth z: from the gusset at the crotch up to the hip at each side in front, a narrower V
    behind (the glutes show beside it). Cloth is between this line and the waistband's top. The
    pelvis card and the thigh cards (hip sides, glutes) both paint by it, so the garment is the
    same whichever card is drawn on top."""
    crotch = HIP_JOINT_Y - CROTCH_DROP
    front = crotch + BRIEF_RISE * np.clip((x_abs - GUSSET) / (H - GUSSET), 0.0, 1.0) ** 0.8
    back = crotch + (BRIEF_BAND_TOP - crotch) * np.clip((x_abs - GUSSET) / (BRIEF_BACK * H - GUSSET), 0.0, 1.5)
    f = np.clip((z + 0.02) / 0.05, 0.0, 1.0)
    return back + (front - back) * f

def bottom_part(pr):
    """The pelvis in its garment. Joint = pelvis centre; the hip joints are HIP_JOINT_Y above it.
    The garment is fitted to the body base: its top is the top of the hips, its widest line the
    hips' widest. Shorts end at the crotch (their legs are on the thigh cards, thigh_part); a
    skirt hangs past it over both thighs."""
    b = pr["bottom"]; kind = b.get("type", "shorts"); col = b.get("color", "T")
    top_r, H = iliac_half_width(pr), hip_half_width(pr)
    zc = -0.004
    s, d = [], []
    if kind.startswith("skirt"):
        length, flare = v(b, "length", 0.17) * SKIRT_DROP, v(b, "flare", 0.05)
        y0, y1 = 0.075 - length, 0.075
        hem_r = H + 0.012 + 0.5 * flare                  # clears the hips, then its flare
        folds, tiers, tier_flare = (2.0 * math.pi, 0.05), 0, 0.0      # pleated: one fold per stripe pair of the paint below
        if kind == "skirt_aline": folds = (6.0, -0.03)                 # six soft folds, their lines in the valleys
        if kind == "skirt_ruffle": folds, tiers, tier_flare = (9.0, 0.03), 3, 0.08
        def paint(p, col=col, kind=kind):
            k = np.full(len(p), col, dtype=object)
            ang = np.arctan2(p[:, 0], p[:, 2])
            if kind == "skirt_pleated":
                k[(np.floor(ang / (0.26 if DETAIL else 0.5)) % 2 == 0) & (p[:, 1] < 0.03)] = b.get("pleat", "T_dark")
            if kind == "skirt_aline":
                k[(np.abs(np.sin(ang * 3)) < 0.08) & (p[:, 1] < 0.04)] = scale_hex(col, 0.75) if col[0] == "#" else "T_dark"
            if kind == "skirt_ruffle":
                tier = np.floor((y1 - p[:, 1]) / (length / 3)).astype(int)
                k[tier % 2 == 1] = b.get("tier", "T_dark")
            if "panel" in b: k[np.abs(p[:, 0]) > H - 0.035] = b["panel"]
            if "hem" in b: k[p[:, 1] < y0 + 0.016] = b["hem"]
            return k
        reach = hem_r * 1.25 + 0.01
        s.append(Implicit([-reach, y0, zc - reach], [reach, y1, zc + reach], skirt_shape(top_r, 0.09, hem_r, y0, y1, zc, folds, tiers, tier_flare), paint))
    else:
        loose = 0.002 if shorts_fit(pr) == "tight" else 0.006      # cloth standing off the body
        crotch = HIP_JOINT_Y - CROTCH_DROP
        brief = kind == "bikini"      # a bikini bottom: the bare pelvis with a V of cloth in front and behind
        def v_line(p): return brief_edge(np.abs(p[:, 0]), p[:, 2] - zc, H)
        def paint(p, col=col):
            k = np.full(len(p), col, dtype=object)
            if brief:      # skin, with the cloth between its leg openings (v_line) and its waistband's top
                k[:] = MASK
                k[(p[:, 1] > v_line(p)) & (p[:, 1] < BRIEF_BAND_TOP)] = col
                k[(p[:, 1] > BRIEF_BAND_TOP - BRIEF_BAND) & (p[:, 1] < BRIEF_BAND_TOP)] = col      # the waistband, all the way round
                return k
            if "stripe" in b: k[np.abs(p[:, 0]) > H - 0.02] = b["stripe"]
            if b.get("pockets"): k[(np.abs(p[:, 0]) > 0.7 * H) & (p[:, 1] < 0.03) & (p[:, 1] > -0.03)] = scale_hex(col, 0.82)
            return k
        # The legs part at the crotch: a small notch up the middle of the lower edge.
        split = lambda p: p[:, 1] > crotch + 0.03 * np.clip(1.0 - np.abs(p[:, 0]) / 0.03, 0.0, 1.0)
        seat = lambda p: p[:, 1] > crotch
        if brief:
            # A brief's leg openings rise from the crotch to the hip at each side (higher in front
            # than behind), so the top of each thigh shows beside it: the legs come out of the
            # pelvis, not out of a straight hem (user: "the pelvis and upper thigh").
            leg_cut = lambda p: p[:, 1] > v_line(p)
            split = leg_cut
            # A V behind as well (user, 2026-11-28: "V in the front and the back ... proper crotch
            # and glutes for all angles"): the two glutes are skin, round down into the thighs,
            # with the cloth between and above them along the same line; the gusset joins front
            # and back under the crotch.
            seat = lambda p: p[:, 1] > crotch - GLUTE_DROP
            paint_seat = paint
        widen = (H + loose) / top_r
        if brief:
            # The whole brief, and nothing else, is this card: the waistband all round, the V in
            # front, the narrower V behind over the glutes, the gusset. The body is here only as a
            # mask (see MASK): cloth is one step proud of it (priority), and the thighs mask only
            # below the leg openings, so they hide the crotch and the far side from a side view
            # without ever cutting into the cloth above them.
            lg = pr["legs"]
            r_leg = (H - 0.004) / 2.0 * v(lg, "top", 1.0)
            s.append(cyl([0, 0, zc], [top_r, 0.088], 0.0, 0.075, paint, taper=widen, priority=1))
            s.append(cyl([0, 0, zc], [H + loose, 0.088 * widen], crotch, 0.0, paint, taper=0.97, priority=1))
            for x in (-1, 1):
                s.append(ell([x * (HIP_JOINT_X - GLUTE_IN), HIP_JOINT_Y + GLUTE_AT[0], GLUTE_AT[1]], [0.5 * H, GLUTE_R[0], GLUTE_R[1]], paint, priority=1))      # the glute (thigh_part's, in this card's frame)
                below = lambda p: p[:, 1] < np.minimum(v_line(p), BRIEF_BAND_TOP - BRIEF_BAND)      # never over the waistband
                s.append(cap([x * (H - r_leg), HIP_JOINT_Y, 0], [x * (H - r_leg), HIP_JOINT_Y - 0.25, 0], r_leg, r_leg * 0.9, const(MASK), keep=below))
            s.append(ell([0, crotch + 0.01, zc - 0.01], [GUSSET, 0.022, 0.075], const(col), priority=1))      # the gusset under the crotch
            for sd in s: sd.shade_cut = BARE_SHADE_CUT
        else:
            s.append(cyl([0, 0, zc], [top_r, 0.088], 0.0, 0.075, paint, taper=widen))                          # top of the hips -> widest
            s.append(cyl([0, 0, zc], [H + loose, 0.088 * widen], crotch, 0.0, paint, taper=0.97, keep=split))  # widest -> crotch
            for x in (-1, 1):                                                                                   # the seat
                s.append(ell([x * 0.45 * H, -0.005, -0.062], [0.5 * H, 0.07, 0.055], paint, keep=seat))
        if not brief:
            d.append(Decal([0.012, 0.055, 0.09], [0, 0, 1], b.get("drawstring", "#f1efe8"), ((0, 0), (0, 1))))
            d.append(Decal([-0.012, 0.055, 0.09], [0, 0, 1], b.get("drawstring", "#f1efe8"), ((0, 0), (0, 1))))
    band = b.get("waistband", "T_dark" if col == "T" else scale_hex(col, 0.78))
    if kind != "bikini": s.append(cyl([0, 0, zc], [top_r + 0.004, 0.092], 0.058, 0.08, const(band), priority=1))
    return s, d

def limb(length, r_top, r_bot, base, covers):
    """Vertical limb from y=0 down to -length. covers: (from_frac, to_frac, key, extra_r)."""
    s = [cyl([0, 0, 0], [r_top, r_top * 0.9], -length, 0, const(base), taper=r_bot / r_top)]
    for a, b_, key, extra in covers:
        y1, y0 = -a * length, -b_ * length
        t = (y1 + y0) * 0.5 / -length
        r = r_top + (r_bot - r_top) * t + extra
        s.append(cyl([0, 0, 0], [r, r * 0.9], y0, y1, const(key), priority=1))
    return s

def shaped_limb(length, shape, g, base, covers, depth=0.95):
    """A vertical limb whose radius follows `shape` (x g) from its joint to its far joint, a little
    flatter front to back. covers as limb(): (from, to, key, off the limb), shells that follow it."""
    ts = np.linspace(0.0, 1.0, 65)
    rs = np.interp(ts, [q[0] for q in shape], [q[1] * g for q in shape])
    for _ in range(4): rs = np.concatenate([[rs[0]], (rs[:-2] + 2.0 * rs[1:-1] + rs[2:]) / 4.0, [rs[-1]]])   # no corners in the outline
    def shell(extra):
        return lambda p: np.sqrt(p[:, 0] ** 2 + (p[:, 2] / depth) ** 2) - (np.interp(np.clip(-p[:, 1] / length, 0.0, 1.0), ts, rs) + extra)
    cut = lambda lo, hi: (lambda p: (p[:, 1] >= lo) & (p[:, 1] <= hi))
    def piece(extra, key, lo, hi, priority):
        reach = float(rs.max()) + extra + 0.006
        return Implicit([-reach, lo, -reach], [reach, hi, reach], shell(extra), const(key), keep=cut(lo, hi), priority=priority)
    s = [piece(0.0, base, -length, 0.0, 0)]
    for a, b_, key, extra in covers: s.append(piece(extra, key, -b_ * length, -a * length, 1))
    return s

LEAN_OVER = 0.45         # share of a leaning limb's length over which it comes back onto its joint line

def lean_centre(lean, t):
    """How far a leaning limb's middle is from its joint line (metres), t = 0 at its joint .. 1."""
    return lean * np.clip(1.0 - np.asarray(t, float) / LEAN_OVER, 0.0, 1.0)

def lean_limb(length, r_top, r_bot, base, covers, lean):
    """A limb whose top sits `lean` metres toward the body's middle from its joint. It comes back
    onto the line between its two joints over its first LEAN_OVER and runs straight on that line
    from there, so its far joint (the knee) is drawn exactly on the joint and its lower part is
    the same on both sides (user, 2026-11-28: "an offset where the joints are": a limb leaning
    all the way down was half a texel off its knee in most views). Round in section, tapering;
    cut flat at both joints like limb(). The middle is the drawing's +x: limb art is drawn for
    the player's right side (-x; the chest logo at +x is the left chest) and the card rig mirrors
    it for the left (pixel_card_rig.gd `mirror`)."""
    ym = -LEAN_OVER * length
    def pieces(r0, r1, key, lo, hi, priority, keep=None):      # radius r0 at the joint .. r1 at the far joint
        rm = r0 + (r1 - r0) * LEAN_OVER
        out = []
        for q0, q1, a0, a1, y_hi, y_lo in (([lean, 0, 0], [0, ym, 0], r0, rm, 0.0, ym), ([0, ym, 0], [0, -length, 0], rm, r1, ym, -length)):
            top, bot = min(hi, y_hi), max(lo, y_lo)
            if top <= bot: continue
            cutk = lambda p, top=top, bot=bot: (p[:, 1] >= bot) & (p[:, 1] <= top) & (keep(p) if keep is not None else True)
            out.append(cap(q0, q1, a0, a1, const(key), priority=priority, keep=cutk))
        return out
    s = pieces(r_top, r_bot, base, -length, 0.0, 0)
    for cover in covers:      # (from, to, key, off the limb at `from`[, off the limb at `to`]): a tube that may widen
        a, b_, key, e0 = cover[:4]
        grow = ((cover[4] if len(cover) > 4 else e0) - e0) / max(b_ - a, 1e-6)
        s += pieces(r_top + e0 - grow * a, r_bot + e0 + grow * (1.0 - a), key, -b_ * length, -a * length, 1)
    s[0].pieces = pieces       # for shells the part adds itself (a side stripe)
    return s

def upper_arm_part(pr, L):
    a = pr["arms"]; g = v(a, "upper", 1.0) * LIMB_THICK["upper_arm"]; top = pr["top"]
    sleeved = top.get("type") in ("tee", "polo", "compression")
    covers = []
    sl = v(top, "sleeve_length", 0.4)
    if sleeved:
        off = SLEEVE_OFF[top_fit(pr)]      # a loose sleeve stands off the arm, a compression sleeve is the arm
        covers.append((0.0, sl, top.get("sleeve", top.get("color", "T")), off[1]))
        covers.append((sl - 0.06, sl, top.get("cuff", "T_dark" if top.get("sleeve", top.get("color", "T")) == "T" else scale_hex(top.get("sleeve", "#888888"), 0.8)), off[1] + 0.002))
    if a.get("tattoo"):
        covers.append((0.5, 0.56, a["tattoo"], 0.002)); covers.append((0.6, 0.64, a["tattoo"], 0.002))
    s = limb(L, 0.042 * g, ELBOW_R * g, pr["skin"], covers)
    if DETAIL:
        s.append(ell([0, -0.42 * L, 0.01], [0.046 * g, 0.075, 0.052 * g], const(pr["skin"])))      # biceps
        s.append(ell([0, -0.5 * L, -0.012], [0.04 * g, 0.08, 0.045 * g], const(pr["skin"])))      # triceps
    s.append(ell([0, 0, 0], [0.05 * g, 0.045, 0.05 * g], const(covers[0][2] if sleeved else pr["skin"])))
    # The elbow end is rounded so it meets the forearm's elbow as a joint, not a seam.
    s.append(ell([0, -L, 0], [ELBOW_R * g, 0.03, ELBOW_R * g], const(pr["skin"] if not (sleeved and sl >= 0.95) else covers[0][2])))
    return s, []

def forearm_part(pr, L):
    a = pr["arms"]; g = v(a, "fore", 1.0) * LIMB_THICK["forearm"]; acc = a.get("forearm", {})
    skin = a.get("forearm_skin", pr["skin"])
    covers = []
    kind, col = acc.get("type"), acc.get("color", "#1a1a1a")
    if kind == "wristband": covers.append((0.78, 0.97, col, 0.012))
    if kind == "watch":
        covers.append((0.84, 0.94, "#2a2a2e", 0.006)); covers.append((0.86, 0.92, col, 0.012))
    if kind == "elbow_sleeve": covers.append((0.0, 0.42, col, 0.006))
    if kind == "compression_sleeve": covers.append((0.0, 0.95, col, 0.004))
    s = shaped_limb(L, FOREARM_SHAPE, g, skin, covers)
    elbow = skin if not covers or covers[0][0] > 0 else covers[0][2]
    # The elbow: a joint the width of the arm, with its point shaded at the back.
    s.append(ell([0, -0.004, -0.004], [0.037 * g, 0.032, 0.039 * g], const(elbow)))
    # (The elbow's point was a two-texel dark mark at the back: on a bare arm it read as a square
    # stuck on the elbow. The joint cap draws the elbow now.)
    return s, []

def hand_part(pr, state="open"):
    """A hand with a palm, four fingers and a thumb, on the hand's finer grid (PART_DETAIL).
    y runs down from the wrist, x across the palm (+ = thumb side), z out of the palm.
    open:  ready for the ball: fingers straight and a little apart, thumb out.
    grip:  closed round the paddle handle (either hand that is on the paddle).
    reach: fingers straight and spread wide, at full stretch.
    cup:   holding the ball: fingers and thumb curled forward round it, palm hollowed."""
    a = pr["arms"]; S = v(a, "hand", 1.0); col = a.get("glove", pr["skin"])
    kw = {"step": HAND_STEP}
    paint = const(col)
    s, d = [], []
    s.append(ell([0, -0.036 * S, 0], [0.037 * S, 0.040 * S, 0.016 * S], paint, **kw))                   # palm
    s.append(cap([0, 0.004 * S, 0], [0, -0.014 * S, 0], 0.024 * S, 0.028 * S, paint, **kw))             # wrist
    xs = (0.026, 0.0088, -0.0088, -0.026)          # index, middle, ring, little across the knuckles
    lens = (0.058, 0.064, 0.059, 0.046)
    ky = -0.068
    r = 0.0086 * S
    line_z = 0.016
    if state == "grip":
        for x in xs:    # over the knuckle, down the front, tips tucked back toward the palm
            s.append(cap([x * S, ky * S, 0.002 * S], [x * S, (ky - 0.020) * S, 0.022 * S], r, r, paint, **kw))
            s.append(cap([x * S, (ky - 0.020) * S, 0.022 * S], [x * S, (ky + 0.004) * S, 0.032 * S], r, r * 0.92, paint, **kw))
        s.append(cap([0.034 * S, -0.026 * S, 0.010 * S], [-0.006 * S, -0.058 * S, 0.036 * S], 0.0105 * S, 0.0095 * S, paint, **kw))   # thumb across
        line_z = 0.030
    elif state == "cup":
        for x, L in zip(xs, lens):   # out from the knuckle, then curling forward and up round the ball
            mid = [x * 1.12 * S, (ky - L * 0.5) * S, 0.022 * S]
            tip = [x * 1.16 * S, (ky - L * 0.62) * S, 0.048 * S]
            s.append(cap([x * S, ky * S, 0.002 * S], mid, r, r * 0.95, paint, **kw))
            s.append(cap(mid, tip, r * 0.95, r * 0.86, paint, **kw))
        s.append(cap([0.030 * S, -0.022 * S, 0.008 * S], [0.050 * S, -0.050 * S, 0.026 * S], 0.0105 * S, 0.0098 * S, paint, **kw))   # thumb, curling in
        s.append(cap([0.050 * S, -0.050 * S, 0.026 * S], [0.040 * S, -0.064 * S, 0.046 * S], 0.0098 * S, 0.009 * S, paint, **kw))
        line_z = 0.026
    else:
        spread = 1.55 if state == "reach" else 1.24
        curl = 0.004 if state == "reach" else 0.009
        grow = 1.06 if state == "reach" else 1.0
        for x, L in zip(xs, lens):
            tip = [x * spread * S, (ky - L * grow) * S, curl * S]
            s.append(cap([x * S, ky * S, 0.0], tip, r, r * 0.86, paint, **kw))
        if state == "reach":
            s.append(cap([0.030 * S, -0.020 * S, 0.004 * S], [0.070 * S, -0.050 * S, 0.006 * S], 0.0105 * S, 0.009 * S, paint, **kw))
        else:
            s.append(cap([0.030 * S, -0.022 * S, 0.006 * S], [0.062 * S, -0.058 * S, 0.012 * S], 0.0105 * S, 0.009 * S, paint, **kw))
    # The lines between the fingers, on both faces (pixel-exact, so they survive the downsample).
    line = ((0, 0), (0, 1), (0, 2)) if state in ("grip", "cup") else ((0, 0), (0, 1), (0, 2), (0, 3))
    for x in (0.0174, 0.0, -0.0174):
        y = (ky - 0.008) * S if state in ("grip", "cup") else (ky - 0.006) * S
        sx = x * {"reach": 1.12, "open": 1.06, "cup": 1.06}.get(state, 1.0)
        d.append(Decal([sx * S, y, line_z * S], [0, 0, 1], col, line, shade=2, essential=True, facing=0.3))
        d.append(Decal([sx * S, y, -0.012 * S], [0, 0, -1], col, line, shade=2, essential=True, facing=0.3))
    for x in xs:      # knuckles, a light spot each on the back of the hand
        d.append(Decal([x * S, (ky + 0.004) * S, -0.012 * S], [0, 0, -1], col, ((0, 0),), shade=0, essential=True, facing=0.3))
    if a.get("tape"):
        s.append(box([0, -0.062 * S, 0], [0.036 * S, 0.006, 0.018 * S], const(a["tape"]), priority=1, **kw))
    return s, d

def thigh_part(pr, L):
    lg = pr["legs"]; g = v(lg, "thigh", 1.0) * LIMB_THICK["thigh"]; b = pr["bottom"]
    covers = []
    cov, key = v(b, "thigh_cover", 0.25), b.get("color", "T")
    skirt = b.get("type", "").startswith("skirt")
    off = SHORTS_OFF[shorts_fit(pr)]
    if skirt:     # the skirt is one garment on the bottom card; the leg wears tight under-shorts
        under = b.get("under", "T_dark" if key == "T" else scale_hex(key, 0.7))
        covers.append((0.0, v(b, "under_length", UNDER_LENGTH), under, 0.003))
    elif cov > 0:
        c1 = min(cov, 1.0)
        covers.append((0.0, c1, key, off[0], off[1]))
        if "hem" in b: covers.append((c1 - 0.06, c1, b["hem"], off[1] + 0.002, off[1] + 0.003))
    # A real thigh (anatomy base above): at its top it fills from the middle of the body to the
    # hips' widest point, so it is thicker than the old stick and leans in from the hip joint;
    # the two thighs meet under the crotch. The profile's thigh factor sets the knee end.
    H = hip_half_width(pr)
    # "legs": {"top": f} thickens the thigh's top (1 = it fills half the hips): its outside stays
    # on the hips' widest line, the extra goes toward the middle, where the two thighs overlap.
    r_top, r_bot = (H - 0.004) / 2.0 * v(lg, "top", 1.0), KNEE_R * g
    lean = HIP_JOINT_X - (H - r_top)
    s = lean_limb(L, r_top, r_bot, pr["skin"], covers, lean)
    if b.get("type") == "bikini":
        # A bare hip belongs to the leg, in skin only (never the garment's colour): the hip joint
        # is a ball (the thigh's round top, up into the pelvis) with its glute behind, 5 cm proud
        # of the lower back seen from the side. The pelvis card (the brief alone) is laid over
        # them. Thigh frame: the hip joint at 0, the body's middle toward +x.
        s.append(ell([lean, HIP_BALL[0], 0.0], [r_top, HIP_BALL[1], r_top], const(pr["skin"])))
        s.append(ell([GLUTE_IN, GLUTE_AT[0], GLUTE_AT[1]], [0.5 * H, GLUTE_R[0], GLUTE_R[1]], const(pr["skin"])))
        for sd in s: sd.shade_cut = BARE_SHADE_CUT      # a wide bare thigh: the dark tone only where it faces well away (it read as brown patches)
    if DETAIL: s.append(ell([0, -0.45 * L, 0.012], [0.058 * g, 0.12, 0.05 * g], const(covers[-1][2] if cov > 0.5 and not skirt else pr["skin"])))  # quads
    if "stripe" in b and cov > 0 and not skirt:     # down the outside of the leg
        def outside(p, L=L, lean=lean, r_top=r_top, r_bot=r_bot, cov=cov):
            t = np.clip(-p[:, 1] / L, 0.0, 1.0)
            return lean_centre(lean, t) - p[:, 0] > 0.7 * (r_top + (r_bot - r_top) * t)
        grow = (off[1] - off[0]) / min(cov, 1.0)        # on the widening leg of the shorts
        s += s[0].pieces(r_top + off[0] + 0.004, r_bot + off[0] + grow + 0.004, b["stripe"], -min(cov, 1.0) * L, 0.0, 2, keep=outside)
    # Where the leg's own width starts (a share of its length): below the shorts' hem or the
    # under-shorts; a leg in shorts to the knee has one width from near its top (bake: flat_from).
    s[0].flat_from = (v(b, "under_length", UNDER_LENGTH) if skirt else (min(cov, 1.0) if 0.0 < cov < 0.85 else (0.0 if b.get("type") == "bikini" else 0.15)))
    d = []
    if cov < 0.85:   # kneecap highlight
        d.append(Decal([0, -L + 0.015, 0.046 * g], [0, 0, 1], pr["skin"], ((0, 0), (1, 0)), shade=0, essential=True))
    return s, d

def shin_part(pr, L):
    lg = pr["legs"]; g = v(lg, "shin", 1.0) * LIMB_THICK["shin"]; sock = lg.get("socks", {})
    covers = []
    b = pr["bottom"]
    over = v(b, "thigh_cover", 0.25) - 1.0
    if over > 0: covers.append((0.0, over, b.get("color", "T"), 0.02))
    if lg.get("brace") and lg["brace"].get("part") == "shin":
        covers.append((0.0, 0.22, lg["brace"]["color"], 0.012)); covers.append((0.06, 0.1, "#2a2a2e", 0.014))
    sh = v(sock, "height", 0.12)
    scol = sock.get("color", "#f1efe8")
    if sh > 0:
        covers.append((1.0 - sh, 1.0, scol, 0.006))
        covers.append((1.0 - sh, 1.0 - sh + 0.04, scale_hex(scol, 0.85) if scol[0] == "#" else "T_dark", 0.008))   # cuff rib
    for st in sock.get("stripes", []):
        covers.append((st[0], st[1], st[2], 0.008))
    if lg.get("calf_sleeve"): covers.append((0.25, 0.7, lg["calf_sleeve"], 0.006))
    if lg.get("ankle_tape"):
        covers.append((0.84, 0.98, lg["ankle_tape"], 0.01)); covers.append((0.9, 0.92, scale_hex(lg["ankle_tape"], 0.8), 0.011))
    s = shaped_limb(L, SHIN_SHAPE, g, pr["skin"], covers)
    knee = covers[0][2] if covers and covers[0][0] == 0.0 and covers[0][1] > 0.05 else pr["skin"]
    s.append(ell([0, -0.004, 0.006], [0.044 * g, 0.038, 0.046 * g], const(knee)))                  # the knee: the width of the leg there, not a knob
    return s, []

def shoe_part(pr):
    sh = pr["shoes"]; col, sole = sh.get("color", "#f1efe8"), sh.get("sole", "#d3d1c7")
    w = v(sh, "width", 1.0)
    s = [box([0, -0.087, 0.045], [0.046 * w, 0.011, 0.13], const(sole)),
         ell([0, -0.052, 0.04], [0.045 * w, 0.04, 0.125], const(col), keep=lambda p: p[:, 1] > -0.076),
         ell([0, -0.06, 0.13], [0.04 * w, 0.025, 0.05], const(sh.get("toe", scale_hex(col, 0.9) if col[0] == "#" else col)), priority=1,
             keep=lambda p: p[:, 1] > -0.076)]
    collar = 0.02 if sh.get("high") else -0.02
    s.append(cyl([0, 0, -0.03], [0.042 * w, 0.05], -0.07, collar, const(col)))
    s.append(cyl([0, 0, -0.03], [0.043 * w, 0.051], collar - 0.012, collar, const(sh.get("collar", scale_hex(col, 0.82))), priority=1))
    if "accent" in sh:
        s.append(box([0, -0.056, 0.02], [0.047 * w, 0.009, 0.06], const(sh["accent"]), priority=1,
                     keep=lambda p: np.abs(p[:, 0]) > 0.04 * w))
    if "heel" in sh:
        s.append(box([0, -0.05, -0.078], [0.03 * w, 0.028, 0.01], const(sh["heel"]), priority=1))
    lace = sh.get("laces", "#c9c6bc" if hex_rgb(col if col[0] == "#" else "#ffffff")[0] > 200 else "#f1efe8")
    d = [Decal([0, -0.014 - z * 0.25, z], [0, 1, 0.35], lace, ((-1, 0), (1, 0)), facing=0.1) for z in (0.02, 0.05, 0.08)]
    return s, d

# ---------------------------------------------------------------- rendering
CENTRE_THIN = 2.2        # a row at least this wide (texels, true width) is drawn four wide, not two: the card shader
                         # narrows a limb toward its far joint by itself, and a two-texel ankle or wrist then
                         # showed as a 4 cm stick. Wider rows take the nearest even width.

# The leg's shape is drawn, in whole texels (user, 2026-11-28: "more like pixel art rather than
# forced bent pixels": the card shader used to squeeze a constant-width drawing into the knee,
# calf and ankle, which bent its texels). The shader no longer narrows a thigh or a shin.
THIGH_STEP = (0.2, 0.75)     # a thigh narrows to the knee's width over this stretch (start, length: shares of its length below its
                             # garment), one texel at a time: first on the inside of the leg, then on the outside
CALF_ROWS = (0.18, 0.58)     # shares of the shin's length where the calf adds one texel on its back
ANKLE_FROM = 0.82            # ... and from where the ankle loses one there
BACK_SEEN = 0.38             # |sin| of the view's turn from which the leg's back is on one side of the drawing

def calf_rows(out, y0, y1, view):
    """The lower leg's outline on a drawing of one even width: the calf one texel out on the back
    of the leg, the ankle one texel in there (the Achilles); the front (the shin bone) stays
    straight. Seen from the front or the back the leg's back is not a side of the drawing: the
    outside of the leg takes it (the drawing is the player's right leg; the rig mirrors it)."""
    th = math.radians(view * 22.5)
    back = -math.sin(th)                                  # where the leg's back falls on the drawing's x
    side = (1 if back > 0 else -1) if abs(back) > BACK_SEEN else (-1 if math.cos(th) > 0 else 1)
    span = max(y1 - y0, 1.0)
    for y in range(out.shape[0]):
        xs = np.nonzero(out[y] >= 0)[0]
        if not len(xs): continue
        t = (y + 0.5 - y0) / span
        edge = xs.max() if side > 0 else xs.min()
        if CALF_ROWS[0] <= t < CALF_ROWS[1] and 0 <= edge + side < out.shape[1]:
            out[y, edge + side] = out[y, edge]
        elif t >= ANKLE_FROM and len(xs) > 2:
            out[y, edge] = -1

def centre_rows(out, blk, flat_from=None, taper_to=None):
    """Limb drawings sit on texel boundaries: every row is made an even number of texels wide,
    the same on both sides of the boundary nearest its true middle. For a limb on its joint line
    that boundary is the line itself (anchor x is a whole number); a leaning thigh's upper rows
    sit a whole texel toward the body. A row three or five texels wide could only sit half a
    texel to one side, so a limb stepped sideways where its width changed and at the joint with
    the next limb (user, 2026-11-28: "an offset where the joints are").
    `flat_from` (a row): from there down the limb keeps one width, that row's (user: "focus on
    the knees": a thigh six texels wide stepped to four just above the knee). The card shader
    narrows it to the next limb's width at the joint (pixel_card_rig.gd limb_tables: the taper
    is measured from these drawings)."""
    xc = np.arange(out.shape[1]) + 0.5
    halves, mids, rows = [], [], []
    for y in range(out.shape[0]):
        if not (out[y] >= 0).any(): continue
        cov = (blk[y] >= 0).mean(1)
        cover = cov.sum()                                         # the row's true width, texels
        halves.append(1 if cover < CENTRE_THIN else (2 if cover < 5.0 else int(math.floor(cover / 2.0 + 0.5))))
        mids.append(int(math.floor((xc * cov).sum() / max(cover, 1e-6) + 0.5)))
        rows.append(y)
    trims = [0] * len(rows)
    for i in range(1, len(rows) - 1):                             # a single row out of step with both neighbours follows them
        if halves[i - 1] == halves[i + 1] != halves[i]: halves[i] = halves[i - 1]
        if mids[i - 1] == mids[i + 1] != mids[i]: mids[i] = mids[i - 1]
    if flat_from is not None:
        below = [i for i, y in enumerate(rows) if y >= flat_from]
        if below:
            for i in below[1:]: halves[i] = halves[below[0]]
            if taper_to is not None and halves[below[0]] > taper_to[1]:      # ... then down to the next limb's width, one texel at a time
                h0, y0 = halves[below[0]], rows[below[0]]
                for i in below:
                    t = (rows[i] - y0) / max(taper_to[0] - y0, 1.0)
                    u = min(max((t - THIGH_STEP[0]) / THIGH_STEP[1], 0.0), 1.0)
                    wide = max(2 * taper_to[1], 2 * h0 - int(math.floor((2 * h0 - 2 * taper_to[1]) * u + 0.5)))
                    halves[i] = (wide + 1) // 2
                    trims[i] = wide % 2          # an odd width: one texel less on the inside of the leg
    inner = taper_to[2] if taper_to is not None else 1
    for y, half, mid, trim in zip(rows, halves, mids, trims):
        row = out[y]
        xs = np.nonzero(row >= 0)[0]
        new = np.full_like(row, -1)
        lo, hi = mid - half, mid + half
        if trim: lo, hi = (lo, hi - 1) if inner > 0 else (lo + 1, hi)
        for x in range(max(lo, 0), min(hi, out.shape[1])):
            new[x] = row[xs[np.abs(xs - x).argmin()]]             # its own texel, or the nearest drawn one's
        out[y] = new

def tidy_blob(out):
    """A small part's drawing without stray texels: a texel with one drawn neighbour or none goes,
    a gap with three or four is filled (the girdle is a handful of lumps a few texels across, and
    their single-texel spurs and notches read as noise)."""
    for _ in range(2):
        solid = out >= 0
        pad = np.pad(solid, 1)
        near = pad[:-2, 1:-1].astype(int) + pad[2:, 1:-1] + pad[1:-1, :-2] + pad[1:-1, 2:]
        out[solid & (near <= 1)] = -1
        padded = np.pad(out, 1, constant_values=-1)
        for y, x in zip(*np.nonzero(~solid & (near >= 3))):
            vals = [c for c in (padded[y, x + 1], padded[y + 2, x + 1], padded[y + 1, x], padded[y + 1, x + 2]) if c >= 0]
            out[y, x] = max(set(vals), key=vals.count)

def render(solids, decals, view, anchor, elev_deg, mpt, centre=False, flat_from=None, tidy=False, taper_to=None, calf=None):
    """One view of a part -> (code[CELL,CELL] int: key_id*3+shade or -1, keys, edge mask).
    Joint at `anchor` texel. Front-most surface wins; accessories (priority) win ties."""
    th, e = math.radians(view * 22.5), math.radians(elev_deg)
    ry = np.array([[math.cos(th), 0, math.sin(th)], [0, 1, 0], [-math.sin(th), 0, math.cos(th)]])
    rx = np.array([[1, 0, 0], [0, math.cos(e), -math.sin(e)], [0, math.sin(e), math.cos(e)]])
    rot = rx @ ry
    n_sub = CELL * SS
    depth = np.full((n_sub, n_sub), -np.inf); rawz = np.full((n_sub, n_sub), -np.inf)
    code = np.full((n_sub, n_sub), -1)
    keys, key_id = [], {}
    for sd in solids:
        p, n = sd.points()
        if not len(p): continue
        kk = sd.paint(p)
        pc, nc = p @ rot.T, n @ rot.T
        u = np.floor((anchor[0] + pc[:, 0] / mpt) * SS).astype(int)
        w = np.floor((anchor[1] - pc[:, 1] / mpt) * SS).astype(int)
        ok = (u >= 0) & (u < n_sub) & (w >= 0) & (w < n_sub)
        u, w, z, nc, kk = u[ok], w[ok], pc[ok, 2], nc[ok], kk[ok]
        lit = nc @ LIGHT
        shade = np.where(lit > 0.72, 0, np.where(lit > getattr(sd, "shade_cut", -0.1), 1, 2))
        uk, inv = np.unique(kk.astype(str), return_inverse=True)
        ids = np.array([key_id.setdefault(k, len(key_id)) for k in uk])
        for k in uk:
            if k not in keys: keys.append(k)
        c = ids[inv.reshape(-1)] * 3 + shade
        score = z + sd.priority * 0.006
        order = np.argsort(score)
        u, w, score, z, c = u[order], w[order], score[order], z[order], c[order]
        better = score > depth[w, u]
        u, w, score, z, c = u[better], w[better], score[better], z[better], c[better]
        depth[w, u] = score; rawz[w, u] = z; code[w, u] = c
    keys = sorted(key_id, key=key_id.get)
    # Downsample: solid when >= 40% of subsamples are; value = most common subsample code.
    blk = code.reshape(CELL, SS, CELL, SS).transpose(0, 2, 1, 3).reshape(CELL, CELL, SS * SS)
    zb = rawz.reshape(CELL, SS, CELL, SS).max((1, 3))
    solid = (blk >= 0).mean(2) >= 0.4
    out = np.full((CELL, CELL), -1)
    for y, x in zip(*np.nonzero(solid)):
        vals = blk[y, x][blk[y, x] >= 0]
        out[y, x] = np.bincount(vals).argmax()
    if centre:
        centre_rows(out, blk, flat_from, taper_to)
        if calf is not None: calf_rows(out, calf[0], calf[1], view)
        solid = out >= 0
    if tidy:
        tidy_blob(out)
        solid = out >= 0
    if MASK in key_id:
        # A garment-only card: a texel is cloth when cloth covers GARMENT_COVER of it (by the most
        # common tone it would lose every thin strap to the body round it), in the garment's flat
        # main tone; the masked body's texels are not drawn. Then single stray texels go.
        mk = key_id[MASK]
        out[:] = -1
        for y in range(CELL):
            for x in range(CELL):
                vals = blk[y, x]
                cloth = vals[(vals >= 0) & (vals // 3 != mk)]
                if len(cloth) >= GARMENT_COVER * vals.size: out[y, x] = (np.bincount(cloth // 3).argmax()) * 3 + 1
        pad = np.pad(out >= 0, 1)
        near = sum(pad[1 + dy:1 + dy + CELL, 1 + dx:1 + dx + CELL].astype(int) for dy in (-1, 0, 1) for dx in (-1, 0, 1) if (dy, dx) != (0, 0))
        out[(out >= 0) & (near == 0)] = -1
        solid = out >= 0
    # Cleanup: a texel matching none of its 4 neighbours, while 3+ of them agree, takes
    # their colour. Removes speckles where shading tones meet; 1-px lines survive.
    for _ in range(2):
        pad = np.pad(out, 1, constant_values=-1)
        nb = np.stack([pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]])
        for y, x in zip(*np.nonzero(solid)):
            n = nb[:, y, x]
            if (n == out[y, x]).any(): continue
            vals, cnt = np.unique(n[n >= 0], return_counts=True)
            if len(cnt) and cnt.max() >= 3: out[y, x] = vals[cnt.argmax()]
    edge = np.zeros_like(solid)
    if solid.sum() > 14:
        pad = np.pad(solid, 1)
        edge = solid & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    # Decals: pixel-exact marks on visible, camera-facing surface points.
    centre_x = anchor[0]
    for dc in decals:
        if not (DETAIL or dc.essential): continue
        pc, nc = rot @ dc.p, rot @ dc.n
        if nc[2] < dc.facing: continue
        x = int(math.floor(anchor[0] + pc[0] / mpt)); y = int(math.floor(anchor[1] - pc[1] / mpt))
        if not (0 <= x < CELL and 0 <= y < CELL) or not solid[y, x] or zb[y, x] > pc[2] + 0.012: continue
        out_sign = 1 if (rot @ np.array([dc.side, 0, 0]))[0] >= 0 else -1
        kid = key_id.setdefault(dc.key, len(key_id))
        if kid >= len(keys): keys.append(dc.key)
        for dx, dy in dc.pattern:
            xx, yy = x + dx * (out_sign if dc.side else 1), y + dy
            if 0 <= xx < CELL and 0 <= yy < CELL and solid[yy, xx]:
                out[yy, xx] = kid * 3 + dc.shade
                edge[yy, xx] = False
    return out, keys, edge

HEM_FROM = 0.2      # open_hem: the hem is looked for below this share of the cell under the torso's joint

def open_hem(out, edge, anchor_y):
    """A bare hip (user, 2026-11-28: "blend the waist, upper thigh and pelvis so they don't have
    dark borders around the pelvis"): the lower torso's hem is not an edge of the body, the
    pelvis and the thighs carry on below it in the same skin. Its bottom outline texels keep
    their own colour; the outline down the two sides stays. A texel at a step of the hem (its
    side empty, but the row above carries on past it) is bottom, not side."""
    solid = out >= 0
    pad = np.pad(solid, 1)
    below, left, right = pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]
    up_left, up_right = pad[:-2, :-2], pad[:-2, 2:]
    side = (~left & ~up_left) | (~right & ~up_right)      # on the drawing's side silhouette
    step = (~left & up_left) | (~right & up_right)
    low = (np.arange(CELL)[:, None] > anchor_y + HEM_FROM * CELL)
    edge[edge & low & ~side & (~below | step)] = False

# The bare pelvis under the hem (pelvis_fill): rows of the torso cell on the 40-texel grid and the
# share of the hem's width filled on each. The waist card puts row 34 at the hips (pixel_card_rig.gd
# WAIST_END); the crotch is 5.5 cm below that, row 36.
PELVIS_ROWS = ((34, 1.0), (35, 0.6), (36, 0.3))
PELVIS_MAX_ELEV = 60.0       # not on the from-above drawing: the pelvis is under the body there

def pelvis_fill(out, keys, skin):
    """A bare hip: skin under the torso's hem down to the crotch, as FILL texels (the card shader
    draws them behind both thighs). The waist card and the two thigh cards are three flat cards
    that never quite meet: between the legs and under the hem in a bend the court showed, or the
    cards' dark outlines. Drawn in whole texels: the hem's width down to the hips' row, then in
    to the crotch. Returns nothing; adds its paint key to `keys`."""
    solid = out >= 0
    scale = CELL / 40.0
    widths = solid.sum(1)
    top = int(26 * scale)
    if widths[top:].max() < 2: return
    hem = max(y for y in range(top, CELL) if widths[y] >= 0.6 * widths[top:].max())      # the hem's lowest full row (its bottom is curved)
    xs = np.nonzero(solid[hem])[0]
    cx, half = (xs.min() + xs.max() + 1) / 2.0, (xs.max() + 1 - xs.min()) / 2.0
    key = skin + FILL
    if key not in keys: keys.append(key)
    code = keys.index(key) * 3 + 1      # the middle tone
    for y in range(hem + 1, min(int(round(PELVIS_ROWS[-1][0] * scale)), CELL - 1) + 1):
        share = next((sh for row, sh in PELVIS_ROWS if y <= round(row * scale)), PELVIS_ROWS[-1][1])
        h = max(int(round(half * share)), 1)
        for x in range(max(int(cx - h), 0), min(int(cx + h), CELL)):
            if out[y, x] < 0: out[y, x] = code

GROIN_ROWS = 4.0    # open_groin: texels below the hip joint (the crotch is CROTCH_DROP = 3 texels down)

def open_groin(out, edge, anchor_y, inner, rows):
    """A bare hip, as open_hem: the inside of a thigh's top is not an edge of the body either (the
    pelvis and the other thigh are there), so from the thigh's top to `rows` texels below its
    joint the outline on the side toward the body's middle (`inner`: +1 / -1 on the drawing)
    keeps the skin's own colour. Where the two thighs part, below the crotch, it is drawn."""
    solid = out >= 0
    pad = np.pad(solid, 1)
    beside = pad[1:-1, 2:] if inner > 0 else pad[1:-1, :-2]
    high = (np.arange(CELL)[:, None] <= anchor_y + rows)
    edge[edge & high & ~beside] = False

def colourise(out, keys, edge, team, comp):
    img = np.zeros((CELL, CELL, 4), np.uint8)
    table = {}
    for y, x in zip(*np.nonzero(out >= 0)):
        c = out[y, x]
        if c not in table: table[c] = np.array(tones(keys[c // 3].removesuffix(FILL), team)[c % 3], float)
        rgb = table[c] * (OUTLINE if edge[y, x] else 1.0)
        img[y, x, :3] = np.clip(np.round(comp(rgb)), 0, 255)
        img[y, x, 3] = FILL_ALPHA if keys[c // 3].endswith(FILL) else 255
    return img

def grid_for(meta):
    """Profile grid: the original nine rows at TEXEL / CELL, then the extra rows.
    hand rows carry "detail" (texels per normal texel); *_low / *_top are other view heights."""
    k = meta["meters_per_texel"] / TEXEL
    off = (CELL - meta["cell"][0] * k) / 2.0
    parts = {}
    for name, info in meta["parts"].items():
        q = {"row": info["row"], "anchor": [info["anchor"][0] * k + off, info["anchor"][1] * k + off]}
        if "end" in info: q["end"] = [info["end"][0] * k + off, info["end"][1] * k + off]
        if name in PART_DETAIL: q["detail"] = PART_DETAIL[name]
        parts[name] = q
    row = int(meta["rows"])
    for state in HAND_STATES[1:]:
        q = dict(parts["hand"]); q["row"] = row; row += 1
        parts["hand_" + state] = q
    for tag in VIEW_ELEV:
        for name in VIEW_PARTS:
            q = dict(parts[name]); q["row"] = row; q["elev"] = VIEW_ELEV[tag]; row += 1
            parts["%s_%s" % (name, tag)] = q
    def axial(base, degrees):
        nonlocal row
        for e in degrees:
            for tag, sign in (("a", 1.0), ("b", -1.0)):
                q = dict(parts[base]); q["row"] = row; q["axial"] = sign * e; q["of"] = base; row += 1
                if "end" in q:      # the far joint, where the tilted drawing puts it
                    q["end"] = [q["end"][0], q["anchor"][1] + (q["end"][1] - q["anchor"][1]) * math.cos(math.radians(e))]
                parts["%s_%s%d" % (base, tag, int(e))] = q
    for name in LIMB_PARTS: axial(name, LIMB_AXIAL)
    for state in HAND_STATES: axial("hand" if state == "open" else "hand_" + state, HAND_AXIAL)
    parts["shoulder"] = {"row": row, "anchor": [CELL / 2.0, CELL / 2.0]}; row += 1     # the shoulder girdle, appended last: no row moves
    for tag in VIEW_ELEV:
        parts["shoulder_%s" % tag] = {"row": row, "anchor": [CELL / 2.0, CELL / 2.0], "elev": VIEW_ELEV[tag]}; row += 1
    return {"cell": [CELL, CELL], "cols": COLS, "rows": row, "meters_per_texel": TEXEL, "parts": parts,
            "view_elev": dict(VIEW_ELEV, mid=ELEV)}

def build_parts(pr, grid):
    parts = grid["parts"]
    L = lambda name: (parts[name]["end"][1] - parts[name]["anchor"][1]) * TEXEL
    built = {
        "head": head_part(pr), "torso": torso_part(pr), "shorts": bottom_part(pr),
        "upper_arm": upper_arm_part(pr, L("upper_arm")), "forearm": forearm_part(pr, L("forearm")),
        "hand": hand_part(pr, "open"), "thigh": thigh_part(pr, L("thigh")), "shin": shin_part(pr, L("shin")),
        "shoe": shoe_part(pr), "shoulder": shoulder_part(pr),
    }
    for state in HAND_STATES[1:]: built["hand_" + state] = hand_part(pr, state)
    return built

def skirt_meta(pr):
    """A look's 3D miniskirt (scripts/graphics/skirt_cloth.gd) for the meta: the profile's "skirt"
    entry plus the body it hangs on, in metres, so the cloth and the drawn hips and thighs agree."""
    lg = pr["legs"]
    H = hip_half_width(pr)
    r_top = (H - 0.004) / 2.0 * v(lg, "top", 1.0)
    return dict(pr["skirt"], body={
        "hip": round(H, 4), "iliac": round(iliac_half_width(pr), 4), "band_y": BRIEF_BAND_TOP,
        "thigh_top": round(r_top, 4), "thigh_lean": round(HIP_JOINT_X - (H - r_top), 4),
        "knee": round(KNEE_R * v(lg, "thigh", 1.0) * LIMB_THICK["thigh"], 4)})

def bake_far(pid, meta):
    """The far-tier set of one profile: {"textures", "grid"} for its "far" meta entry."""
    global TEXEL, CELL, PART_ELEV
    keep = (TEXEL, CELL, PART_ELEV)
    TEXEL, CELL, PART_ELEV = FAR_TEXEL, FAR_CELL, FAR_PART_ELEV
    try: out = bake(pid, meta, "_far")
    finally: TEXEL, CELL, PART_ELEV = keep
    out["grid"]["elevation_deg"] = FAR_ELEV
    return {"textures": out["textures"], "grid": out["grid"]}

def bake(pid, meta, suffix=""):
    with open(os.path.join(PROFILES, pid + ".json")) as f: pr = json.load(f)
    pr = red_kit(pr)
    comp = make_compensator(float(meta.get("gain", 1.0)))
    grid = grid_for(meta)
    garment_only = pr.get("bottom", {}).get("type") == "bikini"
    if garment_only: grid["bottom_over"] = True      # the bottom card is the garment alone: laid over the waist and the thighs (pixel_card_rig.gd LAYER_BRIEF)
    parts = build_parts(pr, grid)
    rows = int(grid["rows"])
    atlases = {team: np.zeros((rows * CELL, COLS * CELL, 4), np.uint8) for team in TEAMS}
    jobs = []     # (row name, solids, decals, base part, elevation)
    for name, (solids, decals) in parts.items():
        base = "hand" if name.startswith("hand") else name
        jobs.append((name, solids, decals, base, PART_ELEV.get(base, 0.0)))
    for tag, elev in VIEW_ELEV.items():
        for name in VIEW_PARTS:
            jobs.append(("%s_%s" % (name, tag), parts[name][0], parts[name][1], name, elev))
        jobs.append(("shoulder_%s" % tag, parts["shoulder"][0], parts["shoulder"][1], "shoulder", elev))
    for name, info in grid["parts"].items():
        if "axial" in info:
            src = info["of"]
            jobs.append((name, parts[src][0], parts[src][1], "hand" if src.startswith("hand") else src, float(info["axial"])))
    shin_halves = {}      # view -> half the width the shin is drawn at its knee, texels (its socks and sleeves included)
    def shin_half(k):
        if k not in shin_halves:
            q = grid["parts"]["shin"]
            o, _, _ = render(parts["shin"][0], parts["shin"][1], k, q["anchor"], PART_ELEV.get("shin", 0.0), TEXEL / PART_SCALE.get("shin", 1.0), True, q["anchor"][1])
            row = o[int(q["anchor"][1]) + 1]
            shin_halves[k] = max(int((row >= 0).sum()) // 2, 1)
        return shin_halves[k]
    for name, solids, decals, base, elev in jobs:
        info = grid["parts"][name]
        if garment_only and name == "shorts": elev = min(elev, GARMENT_ELEV)
        mpt = TEXEL / PART_SCALE.get(base, 1.0) / PART_DETAIL.get(base, 1.0)
        for k in range(COLS):
            centre = base in LIMB_PARTS and "end" in info      # limbs sit on texel boundaries
            flat_from = None
            if centre and base == "thigh":                      # one width from where the garment ends (thigh_part) to the knee
                share = getattr(solids[0], "flat_from", 0.15)
                flat_from = info["anchor"][1] + (info["end"][1] - info["anchor"][1]) * share + 1.0
            elif centre and base == "shin":                     # one width, the knee's: the card shader narrows it to the ankle
                flat_from = info["anchor"][1]                   # (a calf six texels wide stepped to a four-texel ankle half way down)
            taper_to = calf = None
            if centre and base == "thigh":      # down to the width the shin is drawn at its top
                th_k = math.radians(k * 22.5)      # the inside of the leg on the drawing (the right leg's: +x), or its back seen side-on
                inner = (1 if math.cos(th_k) > 0 else -1) if abs(math.cos(th_k)) > BACK_SEEN else (1 if -math.sin(th_k) > 0 else -1)
                taper_to = (info["end"][1], shin_half(k), inner)
            elif centre and base == "shin":
                calf = (info["anchor"][1], info["end"][1])
            out, keys, edge = render(solids, decals, k, info["anchor"], elev, mpt, centre, flat_from, base == "shoulder", taper_to, calf)
            if garment_only and base == "shorts": edge[:] = False      # thin cloth: an outline would darken nearly all of it
            if garment_only and base == "torso":
                open_hem(out, edge, info["anchor"][1])
                if elev <= PELVIS_MAX_ELEV: pelvis_fill(out, keys, pr["skin"])
            if garment_only and base == "thigh" and centre and abs(math.cos(math.radians(k * 22.5))) > BACK_SEEN:      # not side-on: there the two sides are the hip crease and the glute
                open_groin(out, edge, info["anchor"][1], 1 if math.cos(math.radians(k * 22.5)) > 0 else -1,
                           max(GROIN_ROWS * math.cos(math.radians(float(info.get("axial", 0.0)))), 2.0) * CELL / 40.0)
            for team, atlas in atlases.items():
                atlas[info["row"] * CELL:(info["row"] + 1) * CELL, k * CELL:(k + 1) * CELL] = colourise(out, keys, edge, team, comp)
    paths = {}
    for team, atlas in atlases.items():
        rel = "profiles/%s_%s%s.png" % (pid, team, suffix)
        Image.fromarray(atlas).save(os.path.join(ROOT, "assets/pixel_cards", rel))
        paths[team] = "res://assets/pixel_cards/" + rel
    out = {"name": pr.get("name", pid), "sex": pr.get("sex", ""), "paddle": pr.get("paddle", ""),
           "textures": paths, "grid": grid}
    if pr.get("skirt"): out["skirt"] = skirt_meta(pr)
    return out

# ---------------------------------------------------------------- previews
_JOINTS = {"head": (0, 0.33), "torso": (0, 0.05), "shorts": (0, -0.37)}
_LIMBS = [("upper_arm", 0.18, 0.15), ("forearm", 0.19, -0.1), ("hand", 0.19, -0.35),
          ("thigh", HIP_JOINT_X, -0.33), ("shin", HIP_JOINT_X, -0.64), ("shoe", HIP_JOINT_X, -0.94)]

def _display(atlas, gain):
    a = np.array(atlas).astype(float)
    a[..., :3] = display_of(a[..., :3])
    return Image.fromarray(a.round().astype(np.uint8), "RGBA")

def _figure(atlas, k, grid):
    """One standing player at view k assembled from the cards, like pixel_card_rig.gd."""
    mpt, ce = grid["meters_per_texel"], math.cos(math.radians(ELEV))
    canvas = Image.new("RGBA", (CELL * 3 // 2, CELL * 9 // 4), (0, 0, 0, 0))
    ox, oy = canvas.width // 2, int(CELL * 0.75)
    th = math.radians(k * 22.5)
    items = []
    def cell(name, kk):
        r = grid["parts"][name]["row"]
        return atlas.crop((kk * CELL, r * CELL, (kk + 1) * CELL, (r + 1) * CELL))
    for name, (x, y) in _JOINTS.items():
        items.append((0.001 if name == "head" else 0.0, cell(name, k), x, y, grid["parts"][name]["anchor"], 1.0))
    for side in (-1, 1):
        for name, x, y in _LIMBS:
            info = grid["parts"][name]
            img = cell(name, k if side > 0 else (COLS - k) % COLS)     # unmirrored = the player's right (-x), as the card rig
            if side < 0: img = img.transpose(Image.FLIP_LEFT_RIGHT)
            img.info["detail"] = float(info.get("detail", 1.0))
            sy = ce if "end" in info and name != "hand" else 1.0
            depth = side * x * math.sin(th)
            if name == "thigh": depth = min(depth, 0.0) - 0.001     # the bottom draws over both thighs, as in the card rig
            items.append((depth, img, -side * x, y, info["anchor"], sy))
    if "shoulder" in grid["parts"]:      # the girdles: at the shoulder joints, just behind the ribcage
        for side in (-1, 1):
            img = cell("shoulder", k if side > 0 else (COLS - k) % COLS)
            if side < 0: img = img.transpose(Image.FLIP_LEFT_RIGHT)
            near = side * SHOULDER_X * math.sin(th) > 0.02      # the near shoulder draws over the chest, under its arm (as the card rig)
            items.append((0.0005 if near else -0.0005, img, -side * SHOULDER_X, _LIMBS[0][2], grid["parts"]["shoulder"]["anchor"], 1.0))
    for depth, img, x, y, anc, sy in sorted(items, key=lambda t: t[0]):
        if sy != 1.0: img = img.resize((CELL, max(1, round(CELL * sy))), Image.NEAREST); anc = (anc[0], anc[1] * sy)
        if img.info.get("detail", 1.0) != 1.0:     # finer-grid parts (hands) are drawn at 1 / detail, as in the game
            dt = img.info["detail"]
            img = img.resize((max(1, round(img.width / dt)), max(1, round(img.height / dt))), Image.BOX); anc = (anc[0] / dt, anc[1] / dt)
        px = ox + x * math.cos(th) / mpt - anc[0]
        py = oy - y * ce / mpt - anc[1]
        canvas.alpha_composite(img, (int(round(px)), int(round(py))))
    return canvas

def sheet(ids, meta, team, views=(0, 2, 4, 6, 8, 12)):
    figs = []
    for pid in ids:
        grid = meta["profiles"][pid]["grid"]
        atlas = _display(Image.open(os.path.join(OUT, "%s_%s.png" % (pid, team))).convert("RGBA"), float(meta.get("gain", 1.0)))
        figs.append([_figure(atlas, k, grid) for k in views])
    fw, fh = figs[0][0].size
    out = Image.new("RGBA", (fw * len(views), fh * len(figs)), (30, 93, 167, 255))
    for r, row in enumerate(figs):
        for c, fig in enumerate(row): out.alpha_composite(fig, (c * fw, r * fh))
    out.convert("RGB").resize((out.width * 2, out.height * 2), Image.NEAREST).save(os.path.join(ROOT, "logs/sprite_profiles_%s.png" % team))

def detail_sheet(pid, meta, team="blue", scale=6):
    """Close-ups for review: the three hand rows, and head / torso / shorts / shoe at the three
    view heights, eight views each -> logs/sprite_detail_<id>_<team>.png (on-screen colours)."""
    grid = meta["profiles"][pid]["grid"]
    atlas = _display(Image.open(os.path.join(OUT, "%s_%s.png" % (pid, team))).convert("RGBA"), float(meta.get("gain", 1.0)))
    names = ["hand", "hand_a50", "hand_b50", "hand_grip", "hand_grip_a50", "hand_cup", "hand_cup_a50", "hand_cup_b50"]
    for limb_name in ("upper_arm", "forearm", "thigh"):
        names += [limb_name + "_b70", limb_name + "_b42", limb_name, limb_name + "_a42", limb_name + "_a70"]
    for part in VIEW_PARTS: names += [part + "_low", part, part + "_top"]
    views = (0, 2, 4, 6, 8, 10, 12, 14)
    out = Image.new("RGBA", (CELL * len(views), CELL * len(names)), (30, 93, 167, 255))
    for r, name in enumerate(names):
        row = grid["parts"][name]["row"]
        for c, k in enumerate(views):
            out.alpha_composite(atlas.crop((k * CELL, row * CELL, (k + 1) * CELL, (row + 1) * CELL)), (c * CELL, r * CELL))
    path = os.path.join(ROOT, "logs/sprite_detail_%s_%s.png" % (pid, team))
    out.convert("RGB").resize((out.width * scale, out.height * scale), Image.NEAREST).save(path)
    return path

if __name__ == "__main__":
    np.seterr(all="ignore")  # numpy 2 + Accelerate raises spurious matmul warnings
    with open(META) as f: meta = json.load(f)
    os.makedirs(OUT, exist_ok=True)
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    ids = args or sorted(f[:-5] for f in os.listdir(PROFILES) if f.endswith(".json") and not f.startswith("_"))
    profiles = meta.setdefault("profiles", {})
    for pid in ids:
        profiles[pid] = bake(pid, meta)
        profiles[pid]["far"] = bake_far(pid, meta)
        print("baked", pid)
    with open(META, "w") as f: json.dump(meta, f, indent=1); f.write("\n")
    if "--sheet" in sys.argv:
        os.makedirs(os.path.join(ROOT, "logs"), exist_ok=True)
        all_ids = sorted(profiles)
        for team in TEAMS: sheet(all_ids, meta, team)
        print("preview: logs/sprite_profiles_blue.png, logs/sprite_profiles_red.png")
    if "--detail" in sys.argv:
        os.makedirs(os.path.join(ROOT, "logs"), exist_ok=True)
        for pid in ids: print("detail:", detail_sheet(pid, meta))
