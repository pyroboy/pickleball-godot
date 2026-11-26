#!/usr/bin/env python3
"""Partner quality: does the AI partner share the court well with the human seat?
(docs/GAME_INTERFACE_UPDATE.md Stage 2, "Three checks", check 1.)

Usage: python3 tools/partner_report.py <run name> [more names] [--partner 2] [--human 0]
  reads logs/bench_<name>.perf.jsonl (tools/bench.sh, HUMAN=0) or logs/human_seat_<name>.perf.jsonl
  (tools/human_seat_bench.sh). Team 0 = actors 0 and 2; actor 0 is the human seat (or the bench
  stand-in), actor 2 the AI partner; team 1 (actors 1, 3) is the yardstick.

Per run:
  share     partner's share of team 0's shots (rally contacts from "flight" notes, serves left out:
            who serves is fixed by the rotation).
  misses    per 100 balls meant for the player: a ball is meant for an actor when team_claim's last
            owner of that flight is that actor (on a serve: the required receiver). A miss = an
            "ai_miss" note of that actor, coordinator owner, on a flight its team never touched, and
            the point lost on a ball that landed in (ending WINNER / UNCOVERED, reason DOUBLE_BOUNCE).
            Runs without ai_miss notes (the human-seat probe: the miss tracker is --autoplay only)
            count the same lost, owned, unreturned balls from team_claim + point_ending alone.
            Partner errors (its own shot in the net / out) are shown apart, per 100 of its shots.
  claims    per 100 balls at team 0 (distinct flights team 0's coordinator claimed):
            both went    = the two partners both set up for one ball: both ai_miss notes of the
                           flight show a stroke charging, or the owner changed mid-flight
                           (team_claim "changed"), or the ball was hit by the non-owner;
            neither went = a ball that landed in and beat team 0 although the coordinator had a
                           reachable offer for it (reason not "no legal reachable offer" /
                           "best-effort chase"), with no team-0 stroke charging on it. Without
                           ai_miss notes: every such ball (an upper bound).
  Bench stand-in (tools/bench.sh HUMAN=0, detected from ai_miss notes of the human actor): the
            stand-in plays every ball itself (team_coordination_bridge.gd advise, "bench human") and
            charges a stroke on nearly all of them, so its own going says nothing about the partner.
            Both went then counts partner-side evidence only: an owner change, or the partner
            charging on / hitting a ball the coordinator gave the stand-in. The stand-in's own
            charges / hits on partner-owned balls are shown apart ("stand-in side"), not marked.
            Neither went cannot fail by construction (the stand-in is charging on the ball), so its
            mark reads n/a; "partner idle" counts lost, reachable, partner-owned balls the partner
            did not charge on (the partner-side half of neither went), shown, not marked.
            Lost-in balls that no team_claim note covers (the coordinator never named an owner) are
            listed apart ("no claim note"): team_claim is only written when an owner is named, so these are balls the coordinator found no reachable offer for (winners), not in either mark.
  hole      the middle hole (tools/pair_report.py "pair_pos"): of the shots struck between the two
            partners, ball to the nearer partner, median and p90 (team 0 next to team 1).
  points    points won by team 0 / played; rally length = mean contacts per point.
Provisional marks (PASS / FAIL): share 35-65 %, neither went <= 5 per 100, partner miss rate
<= 1.5x the opponents' (0 against 0 passes).
"""
import json, os, statistics as st, sys

TEAM = {0: 0, 2: 0, 1: 1, 3: 1}
UNREACHABLE = ("no legal reachable offer", "best-effort chase")


def path_for(name):
    for p in (f"logs/bench_{name}.perf.jsonl", f"logs/human_seat_{name}.perf.jsonl", name):
        if os.path.isfile(p):
            return p
    sys.exit(f"no perf file for {name} (logs/bench_{name}.perf.jsonl or logs/human_seat_{name}.perf.jsonl)")


def load(path):
    notes = []
    for i, line in enumerate(open(path)):
        try:
            r = json.loads(line)
        except ValueError:
            continue
        if r.get("kind") == "note" and isinstance(r.get("data"), dict):
            d = r["data"]
            notes.append((int(d.get("tick", -1)), i, r["note"], d))
    notes.sort(key=lambda n: (n[0], n[1]))
    return notes


def analyse(notes, partner, human):
    flights = {}          # flight id -> record
    order = []            # flight ids in claim order
    points = []
    misses_noted = {}     # (actor, flight) -> ai_miss data
    shots = {a: 0 for a in TEAM}
    serves = {a: 0 for a in TEAM}
    pair = []
    have_miss = False
    last_hitter = -1
    unclaimed = {0: 0, 1: 0}   # lost on a ball that landed in, with no claim note for it at all
    for tick, _, kind, d in notes:
        if kind == "team_claim":
            f = int(d["flight"])
            rec = flights.get(f)
            if rec is None:
                rec = flights[f] = {"team": int(d["team"]), "first": tick, "owners": [], "changed": False,
                                    "hitter": None, "point": None, "receiver": -1}
                order.append(f)
            rec["owners"].append(int(d["owner"]))
            rec["changed"] |= bool(d.get("changed", False))
            rec["reason"] = str(d.get("reason", ""))
            rec["reachable"] = bool(d.get("own_reachable", False))
            if int(d.get("receiver", -1)) >= 0:
                rec["receiver"] = int(d["receiver"])
        elif kind == "flight":
            a = int(d["actor"])
            if a not in TEAM:
                continue
            if d.get("serve"):
                serves[a] += 1
                last_hitter = a
                continue
            shots[a] += 1
            last_hitter = a
            # The contact ends the latest open flight claimed by the hitter's team.
            for f in reversed(order):
                rec = flights[f]
                if rec["hitter"] is None and rec["point"] is None:
                    if rec["team"] == TEAM[a]:
                        rec["hitter"] = a
                    break
        elif kind == "ai_miss":
            have_miss = True
            misses_noted[(int(d["actor"]), int(d["flight"]))] = d
        elif kind == "point_ending":
            points.append(d)
            taken = False
            for f in order:
                rec = flights[f]
                if rec["hitter"] is None and rec["point"] is None:
                    rec["point"] = d
                    taken = True
            loser = 1 - int(d.get("winner", -1)) if int(d.get("winner", -1)) in (0, 1) else -1
            if (not taken and loser in (0, 1) and last_hitter in TEAM and TEAM[last_hitter] != loser
                    and str(d.get("ending")) in ("WINNER", "UNCOVERED") and str(d.get("reason")) == "DOUBLE_BOUNCE"):
                unclaimed[loser] += 1
            last_hitter = -1
        elif kind == "pair_pos":
            pair.append(d)

    def owner(rec):
        return rec["receiver"] if rec["receiver"] >= 0 and len(set(rec["owners"])) == 1 else rec["owners"][-1]

    def lost_in(rec):
        p = rec["point"]
        return (p is not None and rec["hitter"] is None and int(p.get("winner", -1)) not in (-1, rec["team"])
                and str(p.get("ending")) in ("WINNER", "UNCOVERED") and str(p.get("reason")) == "DOUBLE_BOUNCE")

    def charging(actor, f):
        return bool(misses_noted.get((actor, f), {}).get("charging", False))

    stand_in = have_miss and any(a == human for a, _ in misses_noted)
    charged = {a: sum(1 for (b, _), d in misses_noted.items() if b == a and d.get("charging", False)) for a in TEAM}
    noted = {a: sum(1 for (b, _) in misses_noted if b == a) for a in TEAM}
    meant = {a: 0 for a in TEAM}
    missed = {a: 0 for a in TEAM}
    both = neither = at0 = 0
    stand_side = changed_n = idle = partner_on_human = 0
    for f in order:
        rec = flights[f]
        o = owner(rec)
        if o in TEAM:
            meant[o] += 1
            if lost_in(rec) and (not have_miss or ((o, f) in misses_noted and misses_noted[(o, f)].get("owner", True))):
                missed[o] += 1
        if rec["team"] != 0:
            continue
        at0 += 1
        mates = [a for a in TEAM if TEAM[a] == 0]
        changed_n += rec["changed"]
        if stand_in:
            # Partner-side evidence only: the stand-in goes for every ball by construction.
            partner_went = charging(partner, f) or rec["hitter"] == partner
            stand_went = charging(human, f) or rec["hitter"] == human
            if rec["changed"] or (o == human and partner_went):
                both += 1
                partner_on_human += not rec["changed"]
            elif o == partner and stand_went:
                stand_side += 1
        else:
            both_charge = have_miss and all(charging(a, f) for a in mates)
            wrong_hitter = rec["hitter"] is not None and rec["hitter"] != o
            if both_charge or rec["changed"] or wrong_hitter:
                both += 1
        if lost_in(rec) and rec.get("reason") not in UNREACHABLE and rec.get("reachable", False):
            if not have_miss or not any(charging(a, f) for a in mates):
                neither += 1
            if stand_in and o == partner and not charging(partner, f):
                idle += 1

    errors = {a: 0 for a in TEAM}
    for p in points:
        if str(p.get("ending")) in ("FORCED_ERROR", "UNFORCED_ERROR") and int(p.get("actor", -1)) in TEAM:
            errors[int(p["actor"])] += 1

    def hole(team):
        r = [d for d in pair if d["team"] == team and d["left_x"] < d["ball_x"] < d["right_x"]]
        gaps = sorted(min(d["ball_x"] - d["left_x"], d["right_x"] - d["ball_x"]) for d in r)
        if not gaps:
            return (0, len([d for d in pair if d["team"] == team]), None, None)
        return (len(gaps), len([d for d in pair if d["team"] == team]), st.median(gaps), gaps[min(len(gaps) - 1, int(0.9 * len(gaps)))])

    opp = [a for a in TEAM if TEAM[a] == 1]
    t0 = shots[human] + shots[partner]
    return {
        "have_miss": have_miss, "shots": shots, "serves": serves, "t0_shots": t0,
        "share": shots[partner] / t0 if t0 else None,
        "meant": meant, "missed": missed, "errors": errors,
        "p_rate": 100.0 * missed[partner] / meant[partner] if meant[partner] else 0.0,
        "o_rate": 100.0 * sum(missed[a] for a in opp) / max(1, sum(meant[a] for a in opp)),
        "p_err": 100.0 * errors[partner] / shots[partner] if shots[partner] else 0.0,
        "o_err": 100.0 * sum(errors[a] for a in opp) / max(1, sum(shots[a] for a in opp)),
        "at0": at0, "both": both, "neither": neither, "unclaimed": unclaimed,
        "stand_in": stand_in, "stand_side": stand_side, "changed": changed_n, "idle": idle, "partner_on_human": partner_on_human,
        "charged": charged, "noted": noted,
        "hole0": hole(0), "hole1": hole(1),
        "points": len(points), "won0": sum(1 for p in points if int(p.get("winner", -1)) == 0),
        "rally": st.fmean([int(p.get("shots", 0)) for p in points]) if points else 0.0,
        "endings": sorted({(str(p.get("ending")), str(p.get("reason"))) for p in points}),
    }


def marks(r, partner):
    share_ok = r["share"] is not None and 0.35 <= r["share"] <= 0.65
    # With the bench stand-in, neither went cannot fail by construction: no mark (None).
    neither_ok = None if r["stand_in"] else (r["at0"] > 0 and 100.0 * r["neither"] / r["at0"] <= 5.0)
    miss_ok = r["p_rate"] <= 1.5 * r["o_rate"] if r["o_rate"] > 0 else r["p_rate"] == 0.0
    return share_ok, neither_ok, miss_ok


def main():
    args = sys.argv[1:]
    partner, human = 2, 0
    if "--partner" in args:
        i = args.index("--partner"); partner = int(args[i + 1]); del args[i:i + 2]
    if "--human" in args:
        i = args.index("--human"); human = int(args[i + 1]); del args[i:i + 2]
    if not args:
        sys.exit(__doc__)
    pf = lambda ok: "n/a" if ok is None else ("PASS" if ok else "FAIL")
    print(f"{'run':24s} {'share':>14s} {'miss/100 p|opp':>15s} {'err/100sh p|opp':>16s} {'both/100':>9s} {'neither/100':>12s} {'hole med|p90 t0 (t1)':>24s} {'won':>7s} {'rally':>6s}  marks share/neither/miss")
    any_probe = any_stand = False
    for name in args:
        r = analyse(load(path_for(name)), partner, human)
        any_probe |= not r["have_miss"]
        any_stand |= r["stand_in"]
        h0, h1 = r["hole0"], r["hole1"]
        hole = (f"{h0[2]:.2f}|{h0[3]:.2f} ({h1[2]:.2f}|{h1[3]:.2f})" if h0[2] is not None and h1[2] is not None else "n/a")
        share = f"{100 * r['share']:.0f}% ({r['shots'][partner]}/{r['t0_shots']})" if r["share"] is not None else "n/a"
        miss = f"{r['p_rate']:.1f}|{r['o_rate']:.1f}"
        err = f"{r['p_err']:.1f}|{r['o_err']:.1f}"
        b = f"{100 * r['both'] / max(1, r['at0']):.1f}"
        b += "+" if r["stand_in"] else ""
        n = ("n/a+" if r["stand_in"] else f"{100 * r['neither'] / max(1, r['at0']):.1f}") + ("" if r["have_miss"] else "*")
        s, ne, m = marks(r, partner)
        print(f"{name:24s} {share:>14s} {miss:>15s} {err:>16s} {b:>9s} {n:>12s} {hole:>24s} {r['won0']:>3d}/{r['points']:<3d} {r['rally']:6.1f}  {pf(s)} / {pf(ne)} / {pf(m)}")
        print(f"{'':24s} balls at team 0 {r['at0']}: both went {r['both']}, neither went {r['neither']}"
              f" | meant for partner {r['meant'][partner]}, missed {r['missed'][partner]}; opponents meant {r['meant'][1] + r['meant'][3]},"
              f" missed {r['missed'][1] + r['missed'][3]} | partner errors {r['errors'][partner]} of {r['shots'][partner]} shots"
              f" | shots per actor {r['shots']} serves {r['serves']}"
              f" | lost-in balls with no claim note: team 0 {r['unclaimed'][0]}, team 1 {r['unclaimed'][1]}"
              f" | struck between partners t0 {h0[0]} of {h0[1]}, t1 {h1[0]} of {h1[1]}")
        if r["stand_in"]:
            print(f"{'':24s} stand-in: charged on {r['charged'][human]} of its {r['noted'][human]} ai_miss flights"
                  f" (partner {r['charged'][partner]} of {r['noted'][partner]}) | both went (partner side) {r['both']}:"
                  f" owner changes {r['changed']} + partner on a stand-in ball {r['partner_on_human']} | stand-in side (stand-in on a"
                  f" partner ball, not marked) {r['stand_side']} | partner idle on its own lost reachable ball {r['idle']}")
        print(f"{'':24s} endings: " + ", ".join(f"{e}/{why}" for e, why in r["endings"]))
    if any_probe:
        print("* no ai_miss notes in this run (human-seat probe): neither went is an upper bound, misses from team_claim + point_ending.")
    if any_stand:
        print("+ bench stand-in run: both went counts partner-side evidence only; neither went has no mark"
              " (the stand-in charges on nearly every ball, so it cannot fail).")
    print("Few points per run: miss and neither-went counts are small; read them as counts, not settled rates.")


if __name__ == "__main__":
    main()
