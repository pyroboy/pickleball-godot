#!/usr/bin/env python3
"""Footwork audit of a match bench: are the foot motions used when they should be?

Usage: python3 tools/footwork_audit.py <bench name> [more names ...]
  reads logs/bench_<name>.pose.jsonl.gz (tools/bench.sh / bench_seeds.sh; pass each seed's name,
  e.g. audit_s1 audit_s2), or a trace path. --actor=0: one player only (your seat in a
  human-seat run). Ball in play only. Expected motions: docs/FOOTWORK_RESEARCH.md.

Sections:
  states      share of rally time in each footwork state, and how often each one started
  base poses  the same for the body base poses (Split Step, Forehand Lunge, Crossover Run ...)
  split       at each opponent contact: receivers standing (a split should show) or moving
  hits        feet at each own contact, by stroke family: both feet down, speed, lunge, step-in (lunge
              step out before it), stutter (adjustment steps in the second before), outside foot
  moves       each move by direction and length: which gait carried it, steps a second
  specials    jumps, scissor kicks, Erne, dives / special reaches
"""
import gzip, json, math, os, sys, collections

RATE = 30.0
STROKES = ["Forehand", "Forward", "Backhand", "Medium Overhead", "High Overhead", "Low Forehand",
           "Low Forward", "Low Backhand", "Charge Forehand", "Charge Backhand", "Wide Forehand",
           "Wide Backhand", "Volley Ready", "Mid-Low Forehand", "Mid-Low Backhand", "Mid-Low Forward",
           "Mid-Low Wide Forehand", "Mid-Low Wide Backhand", "Low Wide Forehand", "Low Wide Backhand", "Ready"]
BASES = ["Athletic Ready", "Split Step", "Recovery Ready", "Kitchen Neutral", "Dink Base", "Drop Reset Base",
         "Punch Volley Ready", "Dink Volley Ready", "Deep Volley Ready", "Groundstroke Base", "Lob Defense Base",
         "Forehand Lunge", "Backhand Lunge", "Low Scoop Lunge", "Overhead Prep", "Jump Takeoff", "Air Smash",
         "Landing Recovery", "Lateral Shuffle", "Crossover Run", "(Backpedal)", "Decel Plant"]
FAMILY = {3: "overhead", 4: "overhead", 10: "wide", 11: "wide", 16: "wide", 17: "wide", 18: "wide", 19: "wide",
          5: "low", 6: "low", 7: "low", 12: "volley"}


def load(name):
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "logs")
    path = name if os.path.exists(name) else os.path.join(root, f"bench_{name}.pose.jsonl.gz")
    rows = []
    for line in (gzip.open(path, "rt") if path.endswith(".gz") else open(path)):
        try: rows.append(json.loads(line))
        except Exception: pass
    return rows


def pct(a, b): return f"{100.0 * a / b:4.0f}%" if b else "   -"


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("--")]
    only = next((int(a.split("=")[1]) for a in sys.argv[1:] if a.startswith("--actor=")), None)   # one player (0 = your seat)
    if not names:
        print(__doc__); sys.exit(1)
    state_t = collections.Counter(); state_n = collections.Counter(); gait_t = collections.Counter()
    base_t = collections.Counter(); base_n = collections.Counter()
    live = 0
    split = dict(stand=0, stand_split=0, move=0, move_marked=0)
    hits = collections.defaultdict(lambda: dict(n=0, both=0, one=0, air=0, speed=0.0, fast=0, lunge=0, wide_ball=0, outside=0, spread=0.0, stutter=0, step_in=0, state=collections.Counter(), base=collections.Counter()))
    flag_n = collections.Counter()
    moves = collections.defaultdict(lambda: dict(n=0, dist=0.0, time=0.0, steps=0, gait=collections.Counter(), cross=0, drop=0, push=0, turn=0))
    special = collections.Counter()
    recover = [0, 0]
    for name in names:
        rows = load(name)
        if not rows or "f0" not in rows[-1]:
            print(f"{name}: no footwork data in the trace (re-run the bench)"); continue
        actors = sorted(int(k[1:]) for k in rows[-1] if k[0] == "f" and k[1:].isdigit())
        if only is not None: actors = [a for a in actors if a == only]
        prev_state = {}; prev_base = {}; prev_lock = {}; prev_flight = None; prev_special = {}; prev_jump = {}; prev_flags = {}
        ep = {}    # actor -> move episode
        pending_recover = {}   # actor -> ticks left to see a recover
        for t, r in enumerate(rows):
            b = r.get("b")
            if not b or not b[2]:
                prev_flight = b[1] if b else prev_flight
                for a in actors: ep.pop(a, None)
                continue
            live += 1
            # ---- contacts
            if prev_flight is not None and b[1] != prev_flight and b[3] >= 0 and f"p{b[3]}" in r:
                hitter = b[3]
                hz = r[f"p{hitter}"]["root"][2]
                if only is not None and hitter != only:
                    for a in actors:
                        if r[f"p{a}"]["root"][2] * hz > 0: continue
                        f = r[f"f{a}"]
                        shown = any(w.get(f"f{a}") and w[f"f{a}"][5] != "ready" for w in rows[max(0, t - 9):t + 7])
                        if f[13] < 0.3:
                            split["stand"] += 1; split["stand_split"] += shown
                        else:
                            split["move"] += 1; split["move_marked"] += shown
                    prev_flight = b[1]
                    hitter = -1
            if prev_flight is not None and b[1] != prev_flight and b[3] >= 0 and f"p{b[3]}" in r and (only is None or b[3] == only):
                hitter = b[3]
                hz = r[f"p{hitter}"]["root"][2]
                # receivers: split check
                for a in actors:
                    if r[f"p{a}"]["root"][2] * hz > 0: continue
                    f = r[f"f{a}"]
                    window = rows[max(0, t - 9):t + 7]
                    shown = any(w.get(f"f{a}") and w[f"f{a}"][5] != "ready" for w in window)
                    if f[13] < 0.3:
                        split["stand"] += 1; split["stand_split"] += shown
                    else:
                        split["move"] += 1; split["move_marked"] += shown
                # hitter: feet at contact (the row before the flight changed is the contact tick's state)
                c = rows[t - 1] if t > 0 else r
                f = c[f"f{hitter}"]; i = c[f"i{hitter}"]; pj = c[f"p{hitter}"]
                fam = FAMILY.get(i[0], "normal")
                if "v" in i[4]: fam = "serve"
                h = hits[fam]
                h["n"] += 1
                planted = f[3] + f[4]
                h["both"] += planted == 2; h["one"] += planted == 1; h["air"] += planted == 0
                h["speed"] += f[13]; h["fast"] += f[13] > 1.5
                back = rows[max(0, t - 12):t]
                h["lunge"] += any(w[f"f{hitter}"][9] or w[f"f{hitter}"][7] for w in back if w.get(f"f{hitter}"))
                h["stutter"] += any(w[f"f{hitter}"][2] == "adjust" for w in rows[max(0, t - 30):t] if w.get(f"f{hitter}"))
                h["step_in"] += any("l" in (w[f"f{hitter}"][14] if len(w[f"f{hitter}"]) > 14 else "") for w in back if w.get(f"f{hitter}"))
                h["state"][f[0]] += 1
                h["base"][BASES[i[1]] if 0 <= i[1] < len(BASES) else str(i[1])] += 1
                feet = [pj[k] for k in pj if k.startswith("FootPivot")][:2]
                if len(feet) == 2 and c.get("ball"):
                    root = pj["root"]
                    off = c["ball"][0] - root[0]
                    h["spread"] += math.hypot(feet[0][0] - feet[1][0], feet[0][2] - feet[1][2])
                    if abs(off) > 0.5:
                        h["wide_ball"] += 1
                        side = 1.0 if off > 0 else -1.0
                        out = max(feet, key=lambda p: (p[0] - root[0]) * side)
                        h["outside"] += (out[0] - root[0]) * side > 0.30
                pending_recover[hitter] = 30
                recover[1] += 1
            prev_flight = b[1]
            # ---- per actor
            for a in actors:
                f = r.get(f"f{a}"); i = r.get(f"i{a}"); pj = r.get(f"p{a}")
                if not f or not pj: continue
                state_t[f[0]] += 1; gait_t[f[1]] += 1
                flags = f[14] if len(f) > 14 else ""
                for ch in flags:
                    if ch not in prev_flags.get(a, ""): flag_n[ch] += 1
                prev_flags[a] = flags
                if prev_state.get(a) != f[0]: state_n[f[0]] += 1
                prev_state[a] = f[0]
                base = BASES[i[1]] if i and 0 <= i[1] < len(BASES) else "?"
                base_t[base] += 1
                if prev_base.get(a) != base: base_n[base] += 1
                prev_base[a] = base
                if f[11] and not prev_jump.get(a): special["scissor kick jump" if f[11] == 2 else "two-foot jump"] += 1
                prev_jump[a] = f[11]
                if f[12] and prev_special.get(a) != f[12].split(":")[0]: special[f[12].split(":")[0]] += 1
                prev_special[a] = f[12].split(":")[0] if f[12] else ""
                if a in pending_recover:
                    if f[2] == "recover" or "recover" in f[0]:
                        recover[0] += 1; pending_recover.pop(a)
                    else:
                        pending_recover[a] -= 1
                        if pending_recover[a] <= 0: pending_recover.pop(a)
                # moves
                root = pj["root"]; fwd = -1.0 if root[2] > 0 else 1.0
                locks = (f[3], f[4])
                e = ep.get(a)
                if e is None and f[13] > 0.4:
                    e = ep[a] = dict(start=root, ticks=0, steps=0, gait=collections.Counter(), cross=0, drop=0, push=0, turn=0)
                if e is not None:
                    e["ticks"] += 1; e["gait"][f[1] if f[0] not in ("backpedal",) else "backpedal"] += 1
                    pl = prev_lock.get(a, locks)
                    e["steps"] += (locks[0] and not pl[0]) + (locks[1] and not pl[1])
                    e["cross"] |= f[1] == "crossover" or f[0] == "lateral_crossover"
                    e["drop"] |= f[0] in ("lob_drop_step", "drop_step", "retreat_shuffle"); e["turn"] |= f[0] == "lob_pivot_run"; e["push"] |= bool(f[8])
                    if f[13] < 0.25 or t == len(rows) - 1:
                        dx = root[0] - e["start"][0]; dz = (root[2] - e["start"][2]) * fwd
                        dist = math.hypot(dx, dz)
                        if dist >= 0.3 and e["ticks"] >= 5:
                            way = "sideways" if abs(dx) > 2.0 * abs(dz) else ("forward" if dz > 2.0 * abs(dx) else ("backward" if -dz > 2.0 * abs(dx) else ("forward diagonal" if dz > 0 else "backward diagonal")))
                            size = "under 1 m" if dist < 1.0 else ("1-2.5 m" if dist < 2.5 else "over 2.5 m")
                            m = moves[(way, size)]
                            m["n"] += 1; m["dist"] += dist; m["time"] += e["ticks"] / RATE; m["steps"] += e["steps"]
                            m["gait"][e["gait"].most_common(1)[0][0]] += 1
                            m["cross"] += e["cross"]; m["drop"] += e["drop"]; m["push"] += e["push"]; m["turn"] += e["turn"]
                        ep.pop(a)
                prev_lock[a] = locks
    total = sum(state_t.values()) or 1
    print(f"== footwork audit: {', '.join(names)} | rally time {live / RATE:.0f} s")
    print("-- states (share of rally time per player, times started)")
    for k, v in state_t.most_common(): print(f"   {k:20s} {pct(v, total)}  x{state_n[k]}")
    never = [s for s in ["split", "lateral_crossover", "lob_drop_step", "lob_pivot_run", "lob_replant", "backpedal", "backward_strafe", "jam_recover", "short_hop_recover", "emergency_recover", "planted_contact", "recover"] if s not in state_t]
    if never: print("   never: " + ", ".join(never))
    print("-- gaits: " + ", ".join(f"{k} {pct(v, total).strip()}" for k, v in gait_t.most_common()))
    print("-- base poses (share, times started)")
    for k, v in base_t.most_common(): print(f"   {k:20s} {pct(v, total)}  x{base_n[k]}")
    print("   never: " + ", ".join(bname for bname in BASES if bname not in base_t))
    print("-- split step at the opponent's contact (receiving players)")
    print(f"   standing: {split['stand']}, split marked on {split['stand_split']} ({pct(split['stand_split'], split['stand']).strip()}) | moving: {split['move']}, marked on {split['move_marked']} ({pct(split['move_marked'], split['move']).strip()}; drawn as a dip)")
    print("-- feet at own contact, by stroke family")
    print(f"   {'family':9s} {'hits':>4s} {'both down':>9s} {'one':>5s} {'in air':>6s} {'m/s':>5s} {'over 1.5':>8s} {'lunge':>6s} {'step-in':>7s} {'stutter':>7s} {'spread cm':>9s} {'ball 0.5 m+ aside':>17s} {'outside foot out':>16s}  state at contact / base pose")
    for fam in ["normal", "wide", "low", "volley", "overhead", "serve"]:
        h = hits.get(fam)
        if not h or not h["n"]: continue
        n = h["n"]
        print(f"   {fam:9s} {n:4d} {pct(h['both'], n):>9s} {pct(h['one'], n):>5s} {pct(h['air'], n):>6s} {h['speed'] / n:5.2f} {pct(h['fast'], n):>8s} {pct(h['lunge'], n):>6s} {pct(h['step_in'], n):>7s} {pct(h['stutter'], n):>7s} {100 * h['spread'] / n:9.0f} {h['wide_ball']:17d} {pct(h['outside'], h['wide_ball']):>16s}  {', '.join(f'{k} {v}' for k, v in h['state'].most_common(3))} / {', '.join(f'{k} {v}' for k, v in h['base'].most_common(3))}")
    print(f"-- recovery: a recover state within 1 s after {recover[0]} of {recover[1]} hits ({pct(recover[0], recover[1]).strip()})")
    print("-- moves (ball in play): which gait carried them")
    print(f"   {'direction':18s} {'length':10s} {'n':>4s} {'m':>5s} {'steps/s':>7s} {'step cm':>7s}  main gait | crossover, drop step, turn-and-run, push-off stride")
    for way in ["sideways", "forward", "forward diagonal", "backward", "backward diagonal"]:
        for size in ["under 1 m", "1-2.5 m", "over 2.5 m"]:
            m = moves.get((way, size))
            if not m: continue
            print(f"   {way:18s} {size:10s} {m['n']:4d} {m['dist'] / m['n']:5.2f} {m['steps'] / max(m['time'], 0.01):7.1f} {100 * m['dist'] / max(m['steps'], 1):7.0f}  {', '.join(f'{k} {v}' for k, v in m['gait'].most_common(3))} | {m['cross']}, {m['drop']}, {m['turn']}, {m['push']}")
    print("-- specials: " + (", ".join(f"{k} {v}" for k, v in special.most_common()) or "none"))
    names = {"p": "feet held / put down for a contact", "l": "lunge steps", "b": "braking steps", "s": "serve step-throughs"}
    print("-- new motions started: " + ", ".join(f"{names[k]} {flag_n.get(k, 0)}" for k in "plbs") + f", drop steps {state_n.get('drop_step', 0)}, retreat shuffles {state_n.get('retreat_shuffle', 0)}, crossovers {state_n.get('lateral_crossover', 0)}")


if __name__ == "__main__":
    main()
