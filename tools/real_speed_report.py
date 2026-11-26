#!/usr/bin/env python3
"""Real speed, scripted human seat: one table row per run of tools/human_seat_bench.sh
(docs/GAME_INTERFACE_UPDATE.md Stage 2, "Real speed ... Scripted human-seat run first, then testers").

Usage: python3 tools/real_speed_report.py <name> [more names] [--base <name>]
  reads logs/human_seat_<name>.perf.jsonl. Rows come from the probe's "probe_outcome" note
  (tools/_human_perf_probe.gd) and the "point_ending" notes; the aim speed from "bench_settings"
  when it is there, else from the name's last _<digit>. The last columns are the human seat's
  tick cost, summed as tools/human_seat_bench.sh does (human.update + proc.input_handler +
  proc.mobile_controls + draw.mobile_controls, ms per second of rally, worst single frame).
  --base names the Casual run the "hits kept" column is measured against (default: the first run).

The probe holds HIT while a ball comes in and releases it on a script, the same instant whatever
the aim speed: this shows that the mechanics work at full speed (aim plants, contacts land, no
errors), not how hard Real speed is for a person. That is the testers' call.
"""
import json, os, re, statistics as st, sys

MODES = {0: "Casual", 1: "Real speed", 2: "Short window"}
SEAT = ["human.update", "proc.input_handler", "proc.mobile_controls", "draw.mobile_controls"]


def load(name):
    path = name if os.path.isfile(name) else f"logs/human_seat_{name}.perf.jsonl"
    if not os.path.isfile(path):
        sys.exit(f"no perf file for {name} ({path})")
    out, ends, secs, mode = None, [], [], None
    for line in open(path):
        try:
            r = json.loads(line)
        except ValueError:
            continue
        if r.get("kind") == "note":
            if r["note"] == "probe_outcome":
                out = r["data"]
            elif r["note"] == "point_ending":
                ends.append(r["data"])
            elif r["note"] == "bench_settings" and isinstance(r.get("data"), dict):
                for k, v in r["data"].items():
                    if k.endswith("aim_speed"):
                        mode = int(v)
        elif r.get("kind") == "sec" and r.get("state") == "PLAYING":
            secs.append(r)
    if out is None:
        sys.exit(f"{name}: no probe_outcome note (run tools/human_seat_bench.sh; the probe writes it at the end)")
    if mode is None:
        m = re.search(r"_(\d)$", name)
        mode = int(m.group(1)) if m else -1
    frames = sum(r["fps"] for r in secs)
    seat = sum(r["scopes"].get(k, [0, 0, 0])[0] * r["fps"] for r in secs for k in SEAT) / frames * 60.0 if frames else 0.0
    worst = max((r["scopes"].get(k, [0, 0, 0])[1] for r in secs for k in SEAT), default=0.0)
    touched = sum(1 for e in ends if e.get("human_touched"))
    # An error point won by the hitter's own team means a later touch was never recorded as a shot:
    # a paddle touch without a launch (no "flight" note, point_ending.shots not stepped), so the
    # probe counts it as neither a hit nor an error and the stamp names the opponent.
    team = {0: 0, 2: 0, 1: 1, 3: 1}
    ghost = sum(1 for e in ends if str(e.get("ending")) in ("FORCED_ERROR", "UNFORCED_ERROR")
                and team.get(int(e.get("actor", -1)), -1) == int(e.get("winner", -2)) and int(e.get("winner", -1)) == 1)
    rally = st.fmean([int(e.get("shots", 0)) for e in ends]) if ends else 0.0
    return {"name": name, "mode": mode, "o": out, "points": len(ends), "rally": rally, "touched": touched,
            "seat": seat, "worst": worst, "ghost": ghost, "rally_s": frames / 60.0}


def main():
    args = sys.argv[1:]
    base = None
    if "--base" in args:
        i = args.index("--base"); base = args[i + 1]; del args[i:i + 2]
    if not args:
        sys.exit(__doc__)
    rows = [load(n) for n in args]
    ref = next((r for r in rows if r["name"] == base), rows[0])
    ref_hits = int(ref["o"]["human_hits"])
    hdr = (f"{'run':16s} {'aim speed':>15s} {'hits':>5s} {'kept':>6s} {'miss':>5s} {'err':>4s} {'fault':>6s} {'won':>4s} {'lost':>5s}"
           f" {'untracked':>10s} {'shots/rally':>12s} {'focus n':>8s} {'slow-mo s':>10s} {'seat ms/s':>10s} {'worst ms':>9s}")
    print(hdr)
    for r in rows:
        o = r["o"]
        hits = int(o["human_hits"])
        kept = f"{100.0 * hits / ref_hits:.0f}%" if ref_hits else "n/a"
        mode = f"{r['mode']} {MODES.get(r['mode'], '?')}"
        print(f"{r['name']:16s} {mode:>15s} {hits:5d} {kept:>6s} {int(o['human_misses']):5d} {int(o['human_errors']):4d}"
              f" {int(o['human_faults']):6d} {int(o['points_won']):4d} {int(o['points_lost']):5d} {r['ghost']:10d} {float(o['mean_shots']):12.2f}"
              f" {int(o['aim_focus_engagements']):8d} {float(o['aim_focus_real_s']):10.2f} {r['seat']:10.1f} {r['worst']:9.2f}")
    print()
    for r in rows:
        o = r["o"]
        print(f"{r['name']}: {o['game_seconds']} game s ({r['rally_s']:.0f} s of rally), serves {o['human_serves']}, "
              f"points {r['points']} (team 0 touched the ball in {r['touched']}), endings {o['endings']}")
    print()
    print("untracked = points team 0 lost on a net / out ball the point stamp gives to the opponent who hit before:")
    print("a team-0 paddle touch that was not a shot (no launch), so it is in neither hits nor errors.")
    print(f"kept = human hits against {ref['name']} (Casual). Rule from the plan: if Real speed keeps under about two thirds")
    print("of Casual's human hits, the 0.3 s Short window is the recommended setting for testers' Rated trial.")
    print("The probe releases HIT with scripted timing, the same in every mode: these rows show the mechanics work at")
    print("full speed, not how hard Real speed is for a person (testers' hand-off). One seed per mode: small counts.")
    real = next((r for r in rows if r["mode"] == 1), None)
    if real is not None and ref_hits:
        share = int(real["o"]["human_hits"]) / ref_hits
        verdict = "Short window recommended" if share < 2.0 / 3.0 else "Real speed holds for the scripted seat"
        print(f"Real speed kept {100 * share:.0f}% of Casual's human hits: {verdict}.")
    if int(ref["o"]["aim_focus_engagements"]) == 0:
        print(f"WARNING: aim focus never engaged in {ref['name']}: the comparison is void (fix the probe aiming first).")


if __name__ == "__main__":
    main()
