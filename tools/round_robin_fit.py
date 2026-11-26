#!/usr/bin/env python3
"""Placeholder ratings for the open play regulars from an all-AI round robin.

Usage:
  python3 tools/round_robin_fit.py --game N      print "STYLES a b c d" for game N (used by tools/round_robin.sh)
  python3 tools/round_robin_fit.py --summary N.. print one line per finished game (points per team)
  python3 tools/round_robin_fit.py [--write]     fit every finished game; --write writes
                                                 data/open_play/regular_ratings.json

Data: logs/bench_rr_g<N>.perf.jsonl, one per game, "point_ending" notes; "winner" is the team
(0 = actors 0 and 2, 1 = actors 1 and 3). Every rally won counts as a point won (side-out
scoring only scores on serve, so rallies give about twice the data and measure the same play).

Model: per rally, p(team A wins) = 1 / (1 + exp(-k (meanA - meanB))), mean = team mean rating,
k = ln(0.62 / 0.38) so a 1.0 gap is 62% of rallies. Maximum likelihood (projected Newton steps,
clamped 2.0-8.0), mean centred at 3.0, rounded to 0.1. A bootstrap over rallies (resampled with
replacement, refitted within 3.0 +- WIDE, not the clamp) gives a 95% half-width per regular; a
half-width of WIDE means the data cannot place that regular at all. If every regular's 95% interval holds
3.0 the styles do not separate and every rating is written as 3.0.
"""
import datetime, json, math, os, random, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
REGULARS = os.path.join(ROOT, "data", "open_play", "regulars.json")
OUT = os.path.join(ROOT, "data", "open_play", "regular_ratings.json")
K = math.log(0.62 / 0.38)
CENTRE, LO, HI = 3.0, 2.0, 8.0
WIDE = 10.0   # the bootstrap fits within 3.0 +- WIDE: a 2.0-8.0 clamp piles resamples on the bound and fakes a tight interval
BOOT = 400

# Game N: (team A = actors 0 and 2), (team B = actors 1 and 3). Each regular plays 4 games and
# sits out 2; games 1-3 and games 4-6 each give every regular 2 games. 12 different pairs.
SCHEDULE = {
	1: (("lito", "rafa"), ("june", "pia")),
	2: (("mara", "pia"), ("dex", "rafa")),
	3: (("mara", "lito"), ("dex", "june")),
	4: (("mara", "june"), ("rafa", "pia")),
	5: (("mara", "dex"), ("lito", "pia")),
	6: (("dex", "lito"), ("june", "rafa")),
}


def regulars():
	return {r["id"]: int(r["style"]) for r in json.load(open(REGULARS))["regulars"]}


def styles_for(game):
	st = regulars()
	(a0, a2), (b1, b3) = SCHEDULE[game]
	return [st[a0], st[b1], st[a2], st[b3]]   # actors 0, 1, 2, 3


def rallies(game):
	path = os.path.join(ROOT, "logs", f"bench_rr_g{game}.perf.jsonl")
	if not os.path.exists(path):
		return None
	out = []
	for line in open(path):
		r = json.loads(line)
		if r.get("note") == "point_ending":
			w = int(r["data"].get("winner", -1))
			if w in (0, 1):
				out.append(w)
	return out


def finished():
	return {g: rallies(g) for g in SCHEDULE if rallies(g) is not None}


def fit(points, ids, lo=LO, hi=HI):
	"""points: list of (teamA ids, teamB ids, a_won). Returns {id: rating}."""
	idx = {i: n for n, i in enumerate(ids)}
	r = [CENTRE] * len(ids)
	for _ in range(200):
		g = [0.0] * len(ids)
		h = [1e-6] * len(ids)
		for a, b, won in points:
			d = K * (sum(r[idx[x]] for x in a) / 2 - sum(r[idx[x]] for x in b) / 2)
			p = 1 / (1 + math.exp(-d))
			for x in a:
				g[idx[x]] += (won - p) * K / 2; h[idx[x]] += p * (1 - p) * K * K / 4
			for x in b:
				g[idx[x]] -= (won - p) * K / 2; h[idx[x]] += p * (1 - p) * K * K / 4
		step = [g[n] / h[n] for n in range(len(ids))]
		r = [r[n] + step[n] for n in range(len(ids))]
		shift = CENTRE - sum(r) / len(r)
		r = [min(hi, max(lo, v + shift)) for v in r]
		if max(abs(s) for s in step) < 1e-6:
			break
	return {i: r[idx[i]] for i in ids}


def main():
	args = sys.argv[1:]
	if args[:1] == ["--game"]:
		print(",".join(str(s) for s in styles_for(int(args[1]))))
		return
	games = finished()
	if args[:1] == ["--summary"]:
		for g in [int(x) for x in args[1:]] or sorted(games):
			if g not in games: continue
			(a0, a2), (b1, b3) = SCHEDULE[g]
			ra = games[g].count(0)
			print(f"rr_g{g}: {a0}+{a2} {ra} - {len(games[g]) - ra} {b1}+{b3} (rallies won, styles {styles_for(g)})")
		return
	ids = list(regulars())
	points = []
	for g, rs in games.items():
		a, b = SCHEDULE[g]
		points += [(a, b, 1 if w == 0 else 0) for w in rs]
	tally = {i: [0, 0] for i in ids}
	for a, b, won in points:
		for x in a: tally[x][0 if won else 1] += 1
		for x in b: tally[x][1 if won else 0] += 1
	played = [i for i in ids if sum(tally[i]) > 0]
	if not played:
		print("no finished games (logs/bench_rr_g<N>.perf.jsonl)")
		return
	est = fit(points, played)
	wide = fit(points, played, CENTRE - WIDE, CENTRE + WIDE)
	rng = random.Random(1)
	boots = {i: [] for i in played}
	for _ in range(BOOT):
		sample = [points[rng.randrange(len(points))] for _ in points]
		b = fit(sample, played, CENTRE - WIDE, CENTRE + WIDE)
		for i in played: boots[i].append(b[i])
	ci, lo95, hi95 = {}, {}, {}
	for i in played:
		v = sorted(boots[i])
		lo95[i], hi95[i] = v[int(0.025 * BOOT)], v[int(0.975 * BOOT) - 1]
		ci[i] = round((hi95[i] - lo95[i]) / 2, 1)
	separate = any(not (lo95[i] <= CENTRE <= hi95[i]) for i in played)
	ratings = {i: (round(est[i], 1) if separate and i in est else CENTRE) for i in ids}
	spread = max(est.values()) - min(est.values()) if est else 0.0
	print(f"games {sorted(games)} · {len(points)} rallies · k {K:.3f} · fitted spread {spread:.2f}")
	for i in ids:
		w, l = tally[i]
		share = w / (w + l) if w + l else float("nan")
		if i in est:
			n, z = w + l, 1.96   # Wilson 95% interval of the raw rally share (partners ignored)
			c = (w / n + z * z / (2 * n)) / (1 + z * z / n); h = z * math.sqrt(w * l / n ** 3 + z * z / (4 * n * n)) / (1 + z * z / n)
			print(f"  {i:5s} style {regulars()[i]}  won {w:3d} lost {l:3d} ({share:.0%}, 95% {c - h:.0%}-{c + h:.0%})  fit {est[i]:.2f} (unclamped {wide[i]:.2f})  95% {lo95[i]:.2f} to {hi95[i]:.2f}  (+-{ci[i]})")
		else:
			print(f"  {i:5s} no games")
	print("styles separate (an interval excludes 3.0)" if separate else "styles do not separate: every interval holds 3.0 -> all 3.0")
	if "--write" in args:
		data = {"version": 1, "placeholder": True,
			"source": f"tools/round_robin.sh games {','.join('rr_g%d' % g for g in sorted(games))}, seed 1, 180 s, {datetime.date.today()}",
			"level": "Easy",
			"points": {i: tally[i] for i in ids},
			"ratings": ratings,
			"spread_ci": {i: ci.get(i, 0.0) for i in ids}}
		with open(OUT, "w") as f:
			f.write(json.dumps(data, indent="\t") + "\n")
		print(f"wrote {os.path.relpath(OUT, ROOT)}")


if __name__ == "__main__":
	main()
