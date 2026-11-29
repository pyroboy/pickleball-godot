#!/usr/bin/env python3
"""PASS / FAIL report for the footwork course (tools/footwork_course.sh).

Usage: python3 tools/footwork_course.py <name> [--only text] [--trace scenario text]
  reads logs/footwork_course/<name>.json. --trace prints the scenario tick by tick.

Every scenario is checked for the basics: planted feet do not slide (over 0.3 m/s on at most
3% of planted ticks) or float (over 2 cm off the floor), no drawn leg stretched over 10% past
its length, the drawn body no more than 30 cm below its standing height, at most 7.5 steps a
second. Then its own checks (COURSE in tools/footwork_course.gd):
  still                    no steps taken
  hop lo hi / dip lo hi    drawn split-step hop / moving dip, m; gravity lo hi: the body drop of the gravity step
  flight pct               both feet in the air at least that share of the time (a running gait)
  held s / no_held s       a held-shot footwork state shows / never (split, shuffle, crossover, adjust,
                           plant, load, swing, recover); held_any [..]: one of them; hit: the ball was hit
  push n                   exactly n push-off strides (the long stride of a full flick)
  first_step lo hi         the first step taken, m (the push-off stride); step_max: the longest step
  state s / no_state s     a footwork state shows / never shows; state_prefix p: one starting with p
  state_within s secs      ... within that many seconds
  state_after a b          state a shows after state b
  phase p                  a footwork phase shows ("adjust" = stutter steps)
  flag f / no_flag f       p feet held for a contact, l lunge step, b braking, s serve step-through
  base name                a base pose shows (Decel Plant ...)
  rate lo hi               steps a second while moving
  gap lo hi                feet apart, m (smallest and widest inside the range); wide_min m: they get at least that wide
  turn_max lo hi           largest hip turn, deg; turn_end_max / turn_at_contact_max: at most
  chest_turn lo hi         drawn chest turn toward a diagonal run, deg
  kitchen_clear            no planted shoe over the kitchen line while the body is behind it
  end_net lo hi            where the body ends, m from the net
  arrive m                 the body ends within m of its spot
  both_down_at_contact     both feet planted at the staged contact
  outside_foot_at_contact m   the ball-side foot is at least m out from the body then
  end_gap_max m            feet no wider than m at the end (the lunge foot came back)
  reach_stride             a last-reach lunge stride was taken; drag_max m: planted feet slid at most m in all
  serve_through m          the back foot ended m or more ahead of the other
  jump_height lo hi        body height at the top, m; land_both_down: both feet planted at the end
"""
import json, math, os, sys

RATE = 30.0
BASES = ["Athletic Ready", "Split Step", "Recovery Ready", "Kitchen Neutral", "Dink Base", "Drop Reset Base",
         "Punch Volley Ready", "Dink Volley Ready", "Deep Volley Ready", "Groundstroke Base", "Lob Defense Base",
         "Forehand Lunge", "Backhand Lunge", "Low Scoop Lunge", "Overhead Prep", "Jump Takeoff", "Air Smash",
         "Landing Recovery", "Lateral Shuffle", "Crossover Run", "(Backpedal)", "Decel Plant"]
SHOE = 0.13   # m: half a shoe
SINK_MAX = 0.30   # m the drawn hips may sit below their standing height (wide feet sit the body up to 25 cm low by design, the gravity step 4 cm more)


def ticks(rows):
    """One row per physics tick: the last rendered frame of each (the cards as built for it)."""
    out = {}
    for r in rows: out[r["k"]] = r
    return [out[k] for k in sorted(out)]


def measure(sc, kitchen, tail):
    rows = ticks(sc["rows"])
    m = {"rows": rows}
    if not rows: return m
    import statistics
    locked = [r[s]["d"][2] for r in rows for s in ("R", "L") if r[s]["lk"]]
    floor = statistics.median(locked) if locked else 0.0   # drawn height of a planted foot
    states = [r["st"] for r in rows]
    m["states"] = states
    m["first"] = {}
    for r in rows: m["first"].setdefault(r["st"], r["t"])
    m["phases"] = set(r["ph"] for r in rows)
    m["flags"] = set("".join(r["fl"] for r in rows))
    m["bases"] = set(BASES[r["bp"]] if 0 <= r["bp"] < len(BASES) else str(r["bp"]) for r in rows)
    m["push"] = sum(1 for a, b in zip(rows, rows[1:]) if b["pu"] and not a["pu"]) + (1 if rows[0]["pu"] else 0)
    m["reach"] = any(r["re"] and r["lu"] for r in rows)
    planted = slide = floats = 0
    slid = 0.0
    steps = []
    held = {"R": 0, "L": 0}; lift = {}
    moving_ticks = 0
    gaps = []
    stretch = 0.0
    kitchen_bad = 0
    for i, r in enumerate(rows):
        speed = math.hypot(r["v"][0], r["v"][1])
        moving_ticks += speed > 0.3
        gaps.append(math.hypot(r["R"]["d"][0] - r["L"]["d"][0], r["R"]["d"][1] - r["L"]["d"][1]))
        for s in ("R", "L"):
            f = r[s]
            stretch = max(stretch, f["s"])
            if f["lk"]:
                if held[s] == 0 and s in lift:
                    steps.append((r["t"], math.hypot(f["ik"][0] - lift[s][0], f["ik"][1] - lift[s][1]), speed))
                    lift.pop(s)
                held[s] += 1
                if held[s] >= 2 and i > 0:
                    # A drawn-only step (the split hop, the gravity step) lifts a foot the gameplay has
                    # planted: that is a step, not a slide. Planted here = gameplay planted and drawn on the floor.
                    drawn_step = "flow" in r and (r["flow"][0] > 0.004 or f["d"][2] > floor + 0.012 and r["flow"][1] > 0.004)
                    if drawn_step or rows[i - 1][s]["d"][2] > floor + 0.012 and "flow" in r and (rows[i - 1]["flow"][0] > 0.004 or rows[i - 1]["flow"][1] > 0.004):
                        continue
                    planted += 1
                    d = math.hypot(f["d"][0] - rows[i - 1][s]["d"][0], f["d"][1] - rows[i - 1][s]["d"][1])
                    slide += d > 0.010
                    slid += d
                    floats += f["d"][2] > floor + 0.02
                    if r["p"][1] >= kitchen and f["ik"][1] - SHOE < kitchen - 0.005: kitchen_bad += 1
            else:
                if held[s] > 0 or s not in lift: lift[s] = rows[i - 1][s]["ik"] if i > 0 else f["ik"]   # where it stood before it lifted
                held[s] = 0
    m["slide"] = 100.0 * slide / max(planted, 1)
    m["float"] = 100.0 * floats / max(planted, 1)
    m["slid"] = slid
    m["steps"] = len(steps)
    m["step_max"] = max([s[1] for s in steps], default=0.0)
    m["rate"] = len([s for s in steps if s[2] > 0.3]) / max(moving_ticks / RATE, 0.2) if moving_ticks >= 6 else 0.0   # steps landed while moving
    m["first_step"] = steps[0][1] if steps else 0.0
    m["gap"] = (min(gaps), max(gaps))
    m["end_gap"] = gaps[-1]
    m["stretch"] = stretch
    m["kitchen_bad"] = kitchen_bad
    m["hop"] = max((r["flow"][0] for r in rows if "flow" in r), default=0.0)
    m["dip"] = max((r["flow"][1] for r in rows if "flow" in r), default=0.0)
    m["chest"] = max((abs(r["flow"][2]) for r in rows if "flow" in r), default=0.0)
    m["turn_max"] = max(abs(r["hd"]) for r in rows)
    m["turn_end"] = abs(rows[-1]["hd"])
    m["end"] = rows[-1]["p"]
    m["jump"] = max(r["p"][2] for r in rows)
    m["end_down"] = rows[-1]["R"]["lk"] and rows[-1]["L"]["lk"]
    m["flight"] = 100.0 * sum(1 for r in rows if not r["R"]["lk"] and not r["L"]["lk"]) / len(rows)   # both feet in the air
    m["held"] = set(r.get("hs", "") for r in rows) - {""}
    m["hit"] = sc.get("contact_t", -1.0) is not None and sc.get("contact_t", -1.0) >= 0.0
    m["split_seen"] = bool(sc.get("split_seen", False))
    m["top_speed"] = max(math.hypot(r["v"][0], r["v"][1]) for r in rows)
    hips = [r["hip"] for r in rows if "hip" in r]
    m["sink"] = (hips[0][1] - min(h[1] for h in hips)) if hips else 0.0        # drawn hips below where they stood at the start, m
    m["sink_game"] = (hips[0][0] - min(h[0] for h in hips)) if hips else 0.0   # the gameplay body
    if sc.get("spot"): m["arrive"] = math.hypot(rows[-1]["p"][0] - sc["spot"][0], rows[-1]["p"][1] - sc["spot"][1])
    ct = sc.get("contact_t", -1.0)
    if ct is not None and ct >= 0.0:
        c = min(rows, key=lambda r: abs(r["t"] - ct))
        m["contact"] = c
        m["both_down"] = bool(c["R"]["lk"] and c["L"]["lk"])
        m["turn_contact"] = abs(c["hd"])
        m["out_R"] = c["R"]["ik"][0] - c["p"][0]
        m["out_L"] = c["p"][0] - c["L"]["ik"][0]
    m["through"] = abs(rows[-1]["R"]["ik"][1] - rows[-1]["L"]["ik"][1])
    through = [abs(r["R"]["ik"][1] - r["L"]["ik"][1]) for r in rows if "s" in r["fl"]]
    m["through"] = max(through, default=0.0)
    return m


def check(c, m):
    """-> (ok, text)"""
    k = c[0]
    if k == "still": return m["steps"] == 0, f"steps {m['steps']}"
    if k == "hop": return c[1] <= m["hop"] <= c[2], f"hop {100 * m['hop']:.1f} cm"
    if k == "gravity": return c[1] <= m["dip"] <= c[2], f"gravity step, body drop {100 * m['dip']:.1f} cm"
    if k == "flight": return m["flight"] >= c[1], f"both feet in the air {m['flight']:.0f}% of the time"
    if k == "held": return c[1] in m["held"], f"held-shot {c[1]} {'shown' if c[1] in m['held'] else 'never'}"
    if k == "held_any": return bool(m["held"] & set(c[1])), f"held-shot travel: {', '.join(sorted(m['held'] & set(c[1]))) or 'none'}"
    if k == "no_held": return c[1] not in m["held"], f"held-shot {c[1]} {'shown' if c[1] in m['held'] else 'never'}"
    if k == "split_seen": return m["split_seen"], f"split step at the feed: {'yes' if m['split_seen'] else 'no'}"
    if k == "hit": return m["hit"], f"ball {'hit' if m['hit'] else 'not hit'}"
    if k == "dip": return c[1] <= m["dip"] <= c[2], f"dip {100 * m['dip']:.1f} cm"
    if k == "push": return m["push"] == c[1], f"push-off strides {m['push']}"
    if k == "first_step": return c[1] <= m["first_step"] <= c[2], f"first step {100 * m['first_step']:.0f} cm"
    if k == "step_max": return c[1] <= m["step_max"] <= c[2], f"longest step {100 * m['step_max']:.0f} cm"
    if k == "state": return c[1] in m["first"], f"{c[1]} {'at %.2f s' % m['first'][c[1]] if c[1] in m['first'] else 'never'}"
    if k == "state_prefix":
        found = sorted(s for s in m["first"] if s.startswith(c[1]))
        return bool(found), f"{c[1]}*: {', '.join(found) or 'never'}"
    if k == "no_state": return c[1] not in m["first"], f"{c[1]} {'at %.2f s' % m['first'][c[1]] if c[1] in m['first'] else 'never'}"
    if k == "state_within": return m["first"].get(c[1], 99.0) <= c[2], f"{c[1]} {'at %.2f s' % m['first'][c[1]] if c[1] in m['first'] else 'never'}"
    if k == "state_after":
        seen_b = False; ok = False
        for s in m["states"]:
            if s == c[2]: seen_b = True
            elif s == c[1] and seen_b: ok = True
        return ok, f"{c[1]} after {c[2]}: {'yes' if ok else 'no'}"
    if k == "phase": return c[1] in m["phases"], f"phase {c[1]} {'shown' if c[1] in m['phases'] else 'never'}"
    if k == "flag": return c[1] in m["flags"], f"flag {c[1]} {'on' if c[1] in m['flags'] else 'never'}"
    if k == "no_flag": return c[1] not in m["flags"], f"flag {c[1]} {'on' if c[1] in m['flags'] else 'never'}"
    if k == "base": return c[1] in m["bases"], f"{c[1]} {'shown' if c[1] in m['bases'] else 'never'}"
    if k == "rate": return c[1] <= m["rate"] <= c[2], f"{m['rate']:.1f} steps/s"
    if k == "wide_min": return m["gap"][1] >= c[1], f"feet up to {100 * m['gap'][1]:.0f} cm apart"
    if k == "gap": return m["gap"][0] >= c[1] and m["gap"][1] <= c[2], f"feet {100 * m['gap'][0]:.0f}-{100 * m['gap'][1]:.0f} cm apart"
    if k == "turn_max": return c[1] <= m["turn_max"] <= c[2], f"hip turn {m['turn_max']:.0f} deg"
    if k == "turn_end_max": return m["turn_end"] <= c[1], f"hip turn at the end {m['turn_end']:.0f} deg"
    if k == "turn_at_contact_max": return m.get("turn_contact", 99.0) <= c[1], f"hip turn at contact {m.get('turn_contact', -1):.0f} deg"
    if k == "chest_turn": return c[1] <= m["chest"] <= c[2], f"chest turn {m['chest']:.0f} deg"
    if k == "kitchen_clear": return m["kitchen_bad"] == 0, f"shoe over the kitchen line on {m['kitchen_bad']} ticks"
    if k == "end_net": return c[1] <= m["end"][1] <= c[2], f"ends {m['end'][1]:.2f} m from the net"
    if k == "arrive": return m.get("arrive", 99.0) <= c[1], f"{100 * m.get('arrive', 99.0):.0f} cm from the spot"
    if k == "both_down_at_contact": return m.get("both_down", False), f"feet at contact: {'both down' if m.get('both_down') else 'one in the air'}"
    if k == "outside_foot_at_contact":
        out = max(m.get("out_R", 0.0), m.get("out_L", 0.0))
        return out >= c[1], f"outside foot {100 * out:.0f} cm out"
    if k == "end_gap_max": return m["end_gap"] <= c[1], f"feet {100 * m['end_gap']:.0f} cm apart at the end"
    if k == "reach_stride": return m["reach"], f"last-reach lunge stride {'taken' if m['reach'] else 'not taken'}"
    if k == "drag_max": return m["slid"] <= c[1], f"planted feet slid {100 * m['slid']:.0f} cm in all"
    if k == "serve_through": return m["through"] >= c[1], f"back foot {100 * m['through']:.0f} cm past"
    if k == "jump_height": return c[1] <= m["jump"] <= c[2], f"jump {100 * m['jump']:.0f} cm"
    if k == "land_both_down": return bool(m["end_down"]), f"feet at the end: {'both down' if m['end_down'] else 'not both down'}"
    return False, f"unknown check {k}"


def leg_cost(path):
    """Average and worst cost of one leg update (scope leg.ik in the bench's perf log)."""
    if not os.path.exists(path): return None
    total = 0.0; calls = 0.0; worst = 0.0
    for line in open(path, errors="replace"):
        try: r = json.loads(line)
        except Exception: continue
        s = (r.get("scopes") or {}).get("leg.ik") if r.get("kind") == "sec" else None
        if not s or r.get("fps", 0) < 30: continue   # skip the loading seconds
        n = r["fps"]
        total += s[0] * n; calls += s[2] * n; worst = max(worst, s[1])
    return (total / calls, worst, int(calls)) if calls else None


def main():
    argv = sys.argv[1:]
    only = argv[argv.index("--only") + 1] if "--only" in argv else ""
    trace = argv[argv.index("--trace") + 1] if "--trace" in argv else ""
    names = [a for a in argv if not a.startswith("--") and a not in (only, trace)]
    if not names:
        print(__doc__); sys.exit(1)
    path = names[0] if names[0].endswith(".json") else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "logs", "footwork_course", names[0] + ".json")
    data = json.load(open(path))
    held_path = path[:-5] + "_held.json"   # the second pass: your seat's held shots
    if os.path.exists(held_path) and os.path.getmtime(held_path) >= os.path.getmtime(path) - 1.0:
        data["scenarios"] += json.load(open(held_path))["scenarios"]
    passed = 0; total = 0; failed = []
    print(f"{'scenario':34s} {'drive':5s} {'result':6s} {'top m/s':>7s} {'steps':>5s} {'st/s':>5s} {'slide%':>6s} {'float%':>6s} {'stretch':>7s} {'sink cm':>7s}  what was measured")
    for sc in data["scenarios"]:
        if only and only not in sc["name"]: continue
        m = measure(sc, data["kitchen"], data.get("tail", 1.0))
        if not m.get("rows"): continue
        results = []
        exempt_slide = any(c[0] in ("reach_stride", "drag_max") for c in sc["checks"])   # a lunge's toe drag is a planted foot sliding on purpose
        jumping = any(c[0] == "jump_height" for c in sc["checks"])
        if not exempt_slide: results.append((m["slide"] <= 3.0, f"planted feet sliding {m['slide']:.0f}%"))
        if not jumping: results.append((m["float"] <= 3.0, f"planted feet floating {m['float']:.0f}%"))
        results.append((m["stretch"] <= 1.10, f"drawn leg {m['stretch']:.2f} of its length"))
        posed = sc["drive"] == "you"   # a real stroke: its pose crouches the body (a wide low reach sits 40 cm down)
        if not jumping and not posed: results.append((m["sink"] <= SINK_MAX, f"body sinks {100 * m['sink']:.0f} cm (gameplay body {100 * m['sink_game']:.0f} cm)"))
        results.append((m["rate"] <= 7.5, f"{m['rate']:.1f} steps/s"))
        own = [check(c, m) for c in sc["checks"]]
        ok = all(r[0] for r in results + own)
        total += 1; passed += ok
        if not ok: failed.append(sc["name"])
        notes = "; ".join(("" if r[0] else "FAIL ") + r[1] for r in own)
        if sc["drive"] == "you":
            notes += f"; ball {'hit' if m['hit'] else 'NOT hit'}; held-shot footwork: {', '.join(sorted(m['held'])) or 'never started'}"
        basics = "; ".join("FAIL " + r[1] for r in results if not r[0])
        print(f"{sc['name']:34s} {sc['drive']:5s} {'PASS' if ok else 'FAIL':6s} {m['top_speed']:7.1f} {m['steps']:5d} {m['rate']:5.1f} {m['slide']:6.0f} {m['float']:6.0f} {m['stretch']:7.2f} {100 * m['sink']:7.0f}  {notes}{(' | ' + basics) if basics else ''}")
        if trace and trace in sc["name"]:
            for r in m["rows"]:
                print(f"     {r['t']:5.2f} v({r['v'][0]:5.2f},{r['v'][1]:5.2f}) {r['st']:17s} {r['g']:9s} {r['ph']:7s} fl '{r['fl']:3s}' pu {r['pu']} lu {r['lu']} hd {r['hd']:6.1f} eta {r['eta']:6.2f} | R {r['R']['ik'][0] - r['p'][0]:5.2f} {r['R']['ik'][1] - r['p'][1]:5.2f} y{100 * r['R']['d'][2]:4.0f} {'_' if r['R']['lk'] else '^'} | L {r['L']['ik'][0] - r['p'][0]:5.2f} {r['L']['ik'][1] - r['p'][1]:5.2f} y{100 * r['L']['d'][2]:4.0f} {'_' if r['L']['lk'] else '^'} | hips game {100 * r.get('hip', [0, 0])[0]:3.0f} drawn {100 * r.get('hip', [0, 0])[1]:3.0f} cm | flow {r.get('flow')}")
    cost = leg_cost(path[:-5] + ".perf.jsonl")
    if cost: print(f"\nlegs' cost (one player, the whole course): {cost[0]:.3f} ms a physics tick on average, worst tick {cost[1]:.2f} ms ({cost[2]} ticks)")
    print(f"\n{passed} of {total} scenarios PASS" + (f" | FAIL: {', '.join(failed)}" if failed else "") + f" | wall {data.get('wall_ms', 0) / 1000.0:.0f} s")
    sys.exit(0 if passed == total else 1)


if __name__ == "__main__":
    main()
