#!/usr/bin/env python3
"""Per named shot, from bench notes (shot_name, flight, ai_launch, point_ending).
Usage: python3 tools/shot_report.py <bench name> [more]   (reads logs/bench_<name>*.perf.jsonl)
Columns: n hits; speed m/s (launch); net clearance m (ball over the tape); apex m; landing depth m
from the net; contact height m; ended the point in the net / out (the shot was that player's last
before a net or out ending); flight grades."""
import glob, json, statistics as st, sys
from collections import defaultdict, Counter

def load(name):
    shots = []
    for path in sorted(glob.glob(f"logs/bench_{name}*.perf.jsonl")):
        by_tick = defaultdict(dict); order = []; ends = []
        for line in open(path):
            if '"kind":"note"' not in line: continue
            try: d = json.loads(line)
            except ValueError: continue
            n = d["note"]; data = d["data"]; t = data.get("tick")
            if n == "shot_name": by_tick[t]["name"] = data; order.append(t)
            elif n == "flight": by_tick[t]["flight"] = data
            elif n == "ai_launch": by_tick[t]["launch"] = data
            elif n == "point_ending": ends.append(data)
        rows = []
        for t in order:
            r = by_tick[t]
            if "name" not in r: continue
            rows.append({"tick": t, "name": r["name"]["name"], "h": r["name"].get("h"), "v": r["name"].get("v"),
                         "actor": r.get("launch", {}).get("actor", r.get("flight", {}).get("actor")), **{k: r.get("flight", {}).get(k) for k in ("clearance", "apex_h", "depth", "grade")}})
        for e in ends:
            if e.get("reason") not in ("BALL_IN_NET", "OUT_OF_BOUNDS"): continue
            last = [r for r in rows if r["tick"] <= e["tick"] and r["actor"] == e.get("actor")]
            if last: last[-1]["end"] = "net" if e["reason"] == "BALL_IN_NET" else "out"
        shots += rows
    return shots

def m(values, fmt="%.1f"):
    v = [x for x in values if isinstance(x, (int, float))]
    return (fmt % st.fmean(v)) if v else "-"

for name in sys.argv[1:]:
    shots = load(name)
    groups = defaultdict(list)
    for s in shots: groups[s["name"]].append(s)
    print(f"== {name}: {len(shots)} named shots")
    print(f"{'shot':18} {'n':>4} {'speed':>6} {'clear':>6} {'apex':>5} {'depth':>6} {'h':>5} {'net':>4} {'out':>4}  grades")
    for key, rows in sorted(groups.items(), key=lambda kv: -len(kv[1])):
        grades = Counter(r.get("grade") for r in rows if r.get("grade"))
        print(f"{key:18} {len(rows):4d} {m(r['v'] for r in rows):>6} {m((r['clearance'] for r in rows), '%.2f'):>6} {m((r['apex_h'] for r in rows), '%.2f'):>5} {m(r['depth'] for r in rows):>6} {m((r['h'] for r in rows), '%.2f'):>5}"
              f" {sum(r.get('end') == 'net' for r in rows):4d} {sum(r.get('end') == 'out' for r in rows):4d}  {dict(grades.most_common(3))}")
