#!/usr/bin/env python3
"""Feet left behind the body, from a bench pose trace.
Usage: python3 tools/foot_lag_report.py <bench name> [--worst N]
Per tick and player: how far each foot is from its hip joint sideways / front-back (horizontal
reach), and how low the hips sit. Split by play (rally) and between points (from a point_ending
note to the next serve). A foot more than 0.75 m from its hip horizontally is "left behind"
(the leg is about 0.86 m long, so the leg is nearly flat)."""
import gzip, json, sys, math, statistics as st
name = sys.argv[1]
worst_n = int(sys.argv[sys.argv.index("--worst") + 1]) if "--worst" in sys.argv else 6
LIMIT = 0.75
ends = []; serves = []; phases = []
for line in open(f"logs/bench_{name}.perf.jsonl"):
    if '"kind":"note"' not in line: continue
    try: d = json.loads(line)
    except ValueError: continue
    t = d["data"].get("tick")
    if d["note"] == "point_ending": ends.append(t)
    elif d["note"] == "flight" and d["data"].get("serve"): serves.append(t)
    elif d["note"] == "between_phase": phases.append((t, d["data"].get("phase")))
def between(tick):
    last_end = max([e for e in ends if e <= tick], default=None)
    if last_end is None: return False
    return not any(last_end < s <= tick for s in serves)
def phase_at(tick):
    p = [ph for t, ph in phases if t <= tick]
    return p[-1] if p else "?"
LEGS = [("ThighPivot", "ShinPivot", "FootPivot"), ("ThighPivot#4", "ShinPivot#5", "FootPivot#6")]
rows = {"play": [], "between": []}; episodes = []; ticks = {"play": 0, "between": 0}; over = {"play": 0, "between": 0}
prev = {}
with gzip.open(f"logs/bench_{name}.pose.jsonl.gz", "rt") as f:
    for line in f:
        r = json.loads(line); tick = r["tick"]
        mode = "between" if between(tick) else "play"
        for p in range(4):
            d = r.get(f"p{p}")
            if not d: continue
            reach = 0.0
            for th, sh, ft in LEGS:
                a, c = d[th], d[ft]
                reach = max(reach, math.hypot(c[0] - a[0], c[2] - a[2]))
            root = d["root"]; pr = prev.get(p); prev[p] = root
            speed = math.hypot(root[0] - pr[0], root[2] - pr[2]) * 30.0 if pr else 0.0
            rows[mode].append(reach); ticks[mode] += 1
            if reach > LIMIT:
                over[mode] += 1
                episodes.append((reach, tick, p, mode, speed, d["BodyPivot"][1]))
for mode in ("play", "between"):
    v = sorted(rows[mode])
    if not v: continue
    print(f"{mode:8s} {ticks[mode]:6d} player-ticks | foot from hip (horizontal): median {st.median(v):.2f} m, p99 {v[int(len(v) * 0.99)]:.2f}, worst {v[-1]:.2f} | left behind (> {LIMIT} m): {over[mode]} ticks ({100.0 * over[mode] / ticks[mode]:.2f}%)")
# group consecutive ticks per player into episodes
episodes.sort(key=lambda e: (e[2], e[1]))
groups = []
for e in episodes:
    if groups and groups[-1][-1][2] == e[2] and e[1] - groups[-1][-1][1] <= 3: groups[-1].append(e)
    else: groups.append([e])
print(f"episodes: {len(groups)} (play {sum(1 for g in groups if g[0][3] == 'play')}, between points {sum(1 for g in groups if g[0][3] == 'between')})")
for g in sorted(groups, key=lambda g: -max(e[0] for e in g))[:worst_n]:
    top = max(g, key=lambda e: e[0])
    print(f"  player {top[2]}  ticks {g[0][1]}-{g[-1][1]} ({len(g) / 30.0:.2f} s)  worst reach {top[0]:.2f} m  speed {top[4]:.1f} m/s  hips at {top[5]:.2f} m  {top[3]}  phase {phase_at(top[1])}")
