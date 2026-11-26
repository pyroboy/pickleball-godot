#!/usr/bin/env python3
"""Replay scout: finds the moments worth filming in recorded matches (docs/REPLAY_SHOT_GUIDE.md).

    python3 tools/replay_scout.py <scan dir>/s*/track.jsonl [--top 8] [--hits SEED:FROM:TO]

Reads the track.jsonl files tools/replay_record.gd writes and prints, from data only:
  shots     how often each shot name occurred (what this build can show at all)
  rallies   the most varied rallies: wide cross-court dinks, different shot types, top speed,
            length, how it ended, and the replay's tick range
  battles   hands battles: 4 or more hits in a row, each within 20 ticks (0.67 s) of the last
  specials  every scorpion, ATP, poach, Erne, Bert, dive, tweener and the like, with what came
            before and after
--hits lists one stretch hit by hit with every player's place (x, z) at each hit: what a shot
list needs. Ticks are match ticks. A replay holds ticks first_tick .. end_tick of its rally.
"""
import collections, json, re, sys

SOFT = ("DINK", "RESET", "PUSH_DINK", "SLICE_DINK", "ROLL_DINK", "LIFT_DINK", "DINK_VOLLEY")
PLAIN = SOFT + ("SERVE", "RETURN", "BLOCK")
SPECIAL = ("SCORPION", "ATP", "POACH", "ERNE", "BERT", "DIVE", "STRETCH", "TWEENER", "BEHIND_THE_BACK",
           "TWOEY_DRIVE", "CHICKEN_WING", "FLICK")


def seed_of(path):
    m = re.search(r"s(\d+)/track\.jsonl$", path)
    return int(m.group(1)) if m else path


def load(path):
    rows = [json.loads(line) for line in open(path) if line.strip()]
    return ([r for r in rows if "hit" in r], [r for r in rows if "rally" in r], {r["t"]: r for r in rows if "t" in r})


def main():
    args = sys.argv[1:]
    top, want = 8, None
    if "--top" in args:
        i = args.index("--top"); top = int(args[i + 1]); del args[i:i + 2]
    if "--hits" in args:
        i = args.index("--hits"); want = args[i + 1].split(":"); del args[i:i + 2]
    total, rallies_out, battles, specials = collections.Counter(), [], [], []
    for path in args:
        seed = seed_of(path)
        hits, rallies, frames = load(path)
        if want and str(seed) == want[0]:
            a, b = int(want[1]), int(want[2])
            print(f"seed {seed}: replays", [(r["rally"], r["first_tick"], r["end_tick"]) for r in rallies if r["first_tick"] <= b and r["end_tick"] >= a])
            for h in hits:
                if a <= h["tick"] <= b:
                    where = " ".join("p%d(%.1f,%.1f)" % (p[0], p[2][0], p[2][2]) for p in frames.get(h["tick"], {}).get("p", []))
                    print(f"  {h['tick']:5d} p{h['hit']} {h['shot']:18s} {h['mph']:5.1f} mph  ball {[round(v, 1) for v in h['pos']]}  {where}")
            continue
        for h in hits:
            total[h["shot"]] += 1
        for ra in rallies:
            a, b = ra["first_tick"], ra["end_tick"]
            hs = [h for h in hits if a <= h["tick"] <= b]
            if len(hs) < 8:
                continue
            wide = sum(1 for i, h in enumerate(hs[:-1]) if h["shot"] in SOFT and hs[i + 1]["team"] != h["team"]
                       and abs(hs[i + 1]["pos"][0] - h["pos"][0]) >= 3.0)
            kinds = collections.Counter(h["shot"] for h in hs)
            rare = {k: v for k, v in kinds.items() if k not in PLAIN}
            secs = (b - a) / 30.0
            score = 3 * wide + 4 * len(rare) + 2 * sum(min(v, 3) for v in rare.values()) + max(h["mph"] for h in hs) / 4 - max(0.0, secs - 40) * 1.2
            rallies_out.append((round(score, 1), f"seed {seed} rally {ra['rally']} ticks {a}-{b} ({secs:.0f} s, {len(hs)} hits)",
                                f"wide dinks {wide}, ends {hs[-1]['shot']} {hs[-1]['mph']} mph", rare))
        i = 0
        while i < len(hits) - 1:
            j = i
            while j + 1 < len(hits) and hits[j + 1]["tick"] - hits[j]["tick"] <= 20 and hits[j + 1]["team"] != hits[j]["team"] and hits[j + 1]["shot"] != "SERVE":
                j += 1
            if j - i + 1 >= 4:
                run = hits[i:j + 1]
                battles.append((len(run), round(sum(h["mph"] for h in run) / len(run), 1), f"seed {seed} ticks {run[0]['tick']}-{run[-1]['tick']}",
                                [(h["tick"], h["hit"], h["shot"], h["mph"]) for h in run]))
            i = j + 1
        for i, h in enumerate(hits):
            if h["shot"] in SPECIAL:
                before = hits[i - 1] if i else None
                after = hits[i + 1] if i + 1 < len(hits) else None
                specials.append(f"seed {seed} tick {h['tick']} p{h['hit']} {h['shot']} {h['mph']} mph at {[round(v, 1) for v in h['pos']]}"
                                f"  after {before['shot'] if before else '-'}, then {after['shot'] + ' at ' + str(after['tick']) if after else 'point over'}")
    if want:
        return
    print("SHOTS", dict(total.most_common()))
    print("\nRALLIES (most varied first)")
    for row in sorted(rallies_out, key=lambda r: -r[0])[:top]:
        print(" ", *row)
    print("\nHANDS BATTLES (longest, then fastest)")
    for row in sorted(battles, key=lambda r: (-r[0], -r[1]))[:top]:
        print(" ", *row)
    print("\nSPECIAL SHOTS")
    for row in specials:
        print(" ", row)


if __name__ == "__main__":
    main()
