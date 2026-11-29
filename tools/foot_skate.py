#!/usr/bin/env python3
"""Foot skate report for a motion bench run: do planted feet stay planted, and are steps real steps?

Usage: python3 tools/foot_skate.py <name> [base] [--only text] [--steps segment]
  reads logs/motion_bench/<name>.json (tools/motion_bench.sh <name>); with a base run, prints
  the change per segment too. --steps lists every step of the segments whose name has the text.

Measured on the drawn feet (what the cards show), once per physics tick (30 a second):
  steps    foot plants; st/s: plants per second; len: mean step length, cm
  slide%   planted-foot ticks (planted 2+ ticks) where the foot moves over 10 mm a tick
           (0.3 m/s). Papers on foot skate count a contact frame as sliding from about this speed.
  skate    how far planted feet slid, cm per metre the body travelled
  float%   planted-foot frames where the foot is drawn over 2 cm above the floor
  drag     steps that never lift 1.5 cm (a foot dragged along the floor): count and total cm
  2air%    frames with both feet in the air; 2down%: both planted
  wide / narrow   largest and smallest gap between the drawn feet, cm
  how      the stepping system used most (side = side strides, run = running cycle,
           stroke = steps into a stroke stance, step = plain steps)
Targets (docs/FOOTWORK_RESEARCH.md): slide and float 0-3% while moving; drags only on a lunge
recovery; side shuffles 3-5 steps a second with the feet never closer than about 25 cm.
"""
import json, math, os, statistics, sys

FPS = 30.0   # physics ticks a second (frames kept: one per tick)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "logs", "motion_bench")


def load(name):
    """Frames at physics ticks only. The game steps 30 times a second and the bench samples 60:
    the cards are built per tick and blended between, but the bench's read of a drawn joint on
    the in-between frame mixes an interpolated mesh with the tick's card motion (a planted foot
    out of the hidden leg's reach reads 2 cm off there, on screen it does not move). So only the
    frame that shows each tick as built is kept, and slide is measured tick to tick."""
    path = name if name.endswith(".json") else os.path.join(ROOT, name + ".json")
    frames = json.load(open(path))["frames"]
    err = [0.0, 0.0]
    for i, f in enumerate(frames):
        if "leg" not in f: continue
        for k, s in enumerate(("right", "left")):
            if f["feet"][s]["locked"]:
                err[i % 2] += math.hypot(f["feet"][s]["drawn"][0] - f["leg"]["ik"][k][0], f["feet"][s]["drawn"][2] - f["leg"]["ik"][k][2])
    keep = 0 if err[0] <= err[1] else 1
    frames = frames[keep::2]
    prev = {}
    for f in frames:
        for s in ("right", "left"):
            ft = f["feet"][s]
            was = prev.get(s)
            ft["dslide"] = math.hypot(ft["drawn"][0] - was[0], ft["drawn"][2] - was[2]) if was is not None and ft["locked"] and was[3] else 0.0
            prev[s] = ft["drawn"] + [ft["locked"]]
    return frames


def analyse(frames):
    floor = statistics.median(f["feet"][s]["drawn"][1] for f in frames for s in ("right", "left") if f["feet"][s]["locked"])
    segs = []
    for f in frames:
        if not segs or segs[-1]["seg"] != f["seg"]:
            segs.append({"seg": f["seg"], "rows": []})
        segs[-1]["rows"].append(f)
    held = {"right": 0, "left": 0}
    step = {}
    out = []
    for sg in segs:
        rows = sg["rows"]
        n = len(rows)
        m = dict(seg=sg["seg"], n=n, speed=sum(r["speed"] for r in rows) / n, steps=0, lens=[], planted=0, slide=0, skate=0.0,
                 max=0.0, floats=0, drags=0, draglen=0.0, air2=0, down2=0, wide=0.0, narrow=9.0, how={}, list=[])
        for i, r in enumerate(rows):
            lk = [r["feet"][s]["locked"] for s in ("right", "left")]
            m["air2"] += (not lk[0] and not lk[1])
            m["down2"] += (lk[0] and lk[1])
            dr = [r["feet"][s]["drawn"] for s in ("right", "left")]
            gap = math.hypot(dr[0][0] - dr[1][0], dr[0][2] - dr[1][2])
            m["wide"] = max(m["wide"], gap)
            m["narrow"] = min(m["narrow"], gap)
            if "leg" in r:
                L = r["leg"]
                how = "side" if L["side"] > 0.5 else ("run" if L["run"] else ("stroke" if L["stroke"] else "step"))
                m["how"][how] = m["how"].get(how, 0) + 1
            for s in ("right", "left"):
                ft = r["feet"][s]
                if ft["locked"]:
                    if held[s] == 0 and s in step:
                        st = step.pop(s)
                        length = math.hypot(ft["drawn"][0] - st["from"][0], ft["drawn"][2] - st["from"][2])
                        lift = st["peak"] - floor
                        m["steps"] += 1
                        m["lens"].append(length)
                        dragged = lift < 0.015 and length > 0.08
                        if dragged:
                            m["drags"] += 1
                            m["draglen"] += length
                        m["list"].append((i / FPS, s, length, lift, st["frames"] / FPS, dragged))
                    held[s] += 1
                    if held[s] >= 2:
                        m["planted"] += 1
                        if ft["dslide"] > 0.010: m["slide"] += 1
                        if ft["drawn"][1] > floor + 0.02: m["floats"] += 1
                        m["skate"] += ft["dslide"]
                        m["max"] = max(m["max"], ft["dslide"])
                else:
                    if held[s] > 0 or s not in step: step[s] = {"from": ft["drawn"], "peak": ft["drawn"][1], "frames": 0}
                    step[s]["peak"] = max(step[s]["peak"], ft["drawn"][1])
                    step[s]["frames"] += 1
                    held[s] = 0
        out.append(m)
    return out


def moving(m):
    return not m["seg"].startswith(("react:", "expr:", "stance:", "place"))


def row(m):
    dist = max(m["speed"] * m["n"] / FPS, 0.3)
    p = max(m["planted"], 1)
    return dict(steps=m["steps"], rate=m["steps"] / (m["n"] / FPS), len=100 * (sum(m["lens"]) / len(m["lens"]) if m["lens"] else 0.0),
                slide=100 * m["slide"] / p, skate=100 * m["skate"] / dist, float=100 * m["floats"] / p, drags=m["drags"], draglen=100 * m["draglen"],
                air2=100 * m["air2"] / m["n"], down2=100 * m["down2"] / m["n"], wide=100 * m["wide"], narrow=100 * m["narrow"],
                how=max(m["how"], key=m["how"].get) if m["how"] else "-")


def total(ms):
    ms = [m for m in ms if moving(m)]
    planted = max(sum(m["planted"] for m in ms), 1)
    dist = max(sum(m["speed"] * m["n"] / FPS for m in ms), 0.3)
    return dict(slide=100 * sum(m["slide"] for m in ms) / planted, skate=100 * sum(m["skate"] for m in ms) / dist,
                float=100 * sum(m["floats"] for m in ms) / planted, steps=sum(m["steps"] for m in ms),
                drags=sum(m["drags"] for m in ms), draglen=100 * sum(m["draglen"] for m in ms))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    only = ""
    steps = ""
    argv = sys.argv[1:]
    for i, a in enumerate(argv):
        if a == "--only" and i + 1 < len(argv): only = argv[i + 1]
        if a == "--steps" and i + 1 < len(argv): steps = argv[i + 1]
    args = [a for a in args if a not in (only, steps)]
    if not args:
        print(__doc__)
        sys.exit(1)
    ms = analyse(load(args[0]))
    base = analyse(load(args[1])) if len(args) > 1 else None
    print(f"{'segment':20s} {'m/s':>5s} {'steps':>5s} {'st/s':>5s} {'len':>4s} {'slide%':>6s} {'skate':>6s} {'float%':>6s} {'drag':>4s} {'cm':>4s} {'2air%':>5s} {'2down%':>6s} {'wide':>5s} {'narrow':>6s} how" + ("   | base: slide% skate float% steps" if base else ""))
    for k, m in enumerate(ms):
        if not moving(m) or (only and only not in m["seg"]): continue
        r = row(m)
        line = f"{m['seg']:20s} {m['speed']:5.2f} {r['steps']:5d} {r['rate']:5.1f} {r['len']:4.0f} {r['slide']:6.0f} {r['skate']:6.1f} {r['float']:6.0f} {r['drags']:4d} {r['draglen']:4.0f} {r['air2']:5.0f} {r['down2']:6.0f} {r['wide']:5.0f} {r['narrow']:6.0f} {r['how']}"
        if base and k < len(base) and base[k]["seg"] == m["seg"]:
            b = row(base[k])
            line += f"   | {b['slide']:6.0f} {b['skate']:6.1f} {b['float']:5.0f} {b['steps']:5d}"
        print(line)
    t = total(ms)
    print(f"TOTAL (moving segments): slide {t['slide']:.1f}% of planted frames, skate {t['skate']:.1f} cm per m, float {t['float']:.1f}%, steps {t['steps']}, dragged steps {t['drags']} ({t['draglen']:.0f} cm)")
    if base:
        b = total(base)
        print(f"BASE                   : slide {b['slide']:.1f}% of planted frames, skate {b['skate']:.1f} cm per m, float {b['float']:.1f}%, steps {b['steps']}, dragged steps {b['drags']} ({b['draglen']:.0f} cm)")
    if steps:
        for m in ms:
            if steps not in m["seg"] or not moving(m): continue
            print(f"-- {m['seg']} ({m['speed']:.2f} m/s)")
            for (t0, s, length, lift, dur, dragged) in m["list"]:
                print(f"   {t0:5.2f} s  {s:5s} lands: {100 * length:4.0f} cm in {dur:.2f} s, lift {100 * lift:4.1f} cm{'  DRAG' if dragged else ''}")


if __name__ == "__main__":
    main()
