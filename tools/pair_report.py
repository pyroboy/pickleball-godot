#!/usr/bin/env python3
"""Doubles pair movement from the bench note "pair_pos" (one per shot hit at a pair).
Usage: python3 tools/pair_report.py <bench name> [more names]   (reads logs/bench_<name>*.perf.jsonl)
Per team: slide = m the pair's midpoint moves per m the ball is off centre (0 = fixed spots),
gap between partners, how far the near partner stood from a wide ball's line, the middle hole
(ball to the nearer partner when it is struck between them), and the depth difference."""
import glob, json, statistics as st, sys

def load(name):
    rows = []
    for path in sorted(glob.glob(f"logs/bench_{name}*.perf.jsonl")):
        for line in open(path):
            if '"pair_pos"' not in line: continue
            try: rows.append(json.loads(line)["data"])
            except (ValueError, KeyError): pass
    return rows

def slope(xs, ys):
    mx, my = st.fmean(xs), st.fmean(ys)
    den = sum((x - mx) ** 2 for x in xs)
    return sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / den if den > 1e-9 else 0.0

def report(name):
    rows = load(name)
    print(f"== {name}: {len(rows)} shots at a pair")
    for team in (0, 1):
        r = [d for d in rows if d["team"] == team]
        if len(r) < 5: print(f"  team {team}: {len(r)} shots (too few)"); continue
        bx = [d["ball_x"] for d in r]
        mid = [(d["left_x"] + d["right_x"]) / 2 for d in r]
        gap = [d["right_x"] - d["left_x"] for d in r]
        wide = [min(abs(d["ball_x"] - d["left_x"]), abs(d["ball_x"] - d["right_x"])) for d in r if abs(d["ball_x"]) >= 1.8]
        depth = [abs(d["left_depth"] - d["right_depth"]) for d in r]
        on = "pair rules ON " if r[0].get("pair") else "pair rules off"
        print(f"  team {team} ({on}) {len(r)} shots | slide {slope(bx, mid):+.2f} m per m | gap median {st.median(gap):.2f} m, widest {max(gap):.2f}, over 3.3 m: {sum(g > 3.3 for g in gap)}"
              f" | near partner to a wide ball's line: median {st.median(wide):.2f} m ({len(wide)} wide)" if wide else
              f"  team {team} ({on}) {len(r)} shots | slide {slope(bx, mid):+.2f} m per m | gap median {st.median(gap):.2f} m, widest {max(gap):.2f} | no wide balls")
        print(f"      depth difference median {st.median(depth):.2f} m, over 2 m (one up, one back): {sum(d > 2.0 for d in depth)} of {len(r)}")

def slides(name):
    rows = []
    for path in sorted(glob.glob(f"logs/bench_{name}*.perf.jsonl")):
        for line in open(path):
            if '"pair_slide"' not in line: continue
            try: rows.append(json.loads(line)["data"])
            except (ValueError, KeyError): pass
    if not rows: return
    q = lambda v, p: sorted(v)[min(len(v) - 1, int(p * len(v)))]
    for far in (False, True):
        r = [d for d in rows if bool(d["far"]) == far]
        if len(r) < 3: continue
        b = [d["began"] * 1000 for d in r]; pk = [d["peak"] for d in r]
        print(f"  slides, {'far ' if far else 'near'} partner: {len(r)} | start after the shot: p10 {q(b, .1):.0f} / median {st.median(b):.0f} / p90 {q(b, .9):.0f} ms"
              f" | fastest sideways speed: median {st.median(pk):.2f}, highest {max(pk):.2f} m/s | set out to cover median {st.median([d['moved'] for d in r]):.2f} m")
    # Same shot, both partners slid: the gap between their starts.
    by = {}
    for d in rows: by.setdefault((d["team"], d["flight"]), []).append(d["began"])
    gaps = [abs(v[0] - v[1]) * 1000 for v in by.values() if len(v) == 2]
    if len(gaps) >= 3: print(f"  both partners slid on {len(gaps)} shots | gap between their starts: p10 {q(gaps, .1):.0f} / median {st.median(gaps):.0f} / p90 {q(gaps, .9):.0f} ms, under 50 ms: {sum(g < 50 for g in gaps)}")

for n in sys.argv[1:] or ["x"]:
    report(n)
    slides(n)
