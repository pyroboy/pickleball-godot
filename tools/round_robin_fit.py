#!/usr/bin/env python3
"""Placeholder ratings for the open play regulars from an all-AI round robin.

Usage:
  python3 tools/round_robin_fit.py --game N      print "STYLES a b c d" for game N (used by tools/round_robin.sh)
  python3 tools/round_robin_fit.py --game N --levels
                                                 print the SETS pins for game N's four AI levels (LEVELS=1)
  Add --levels to --summary / the fit / --write for the LEVELS runs (logs/bench_rrl_g<N>.*): the fit
  is then per AI level (three ratings, every regular gets their level's), not per player.
  python3 tools/round_robin_fit.py --summary N.. print one line per finished game (points per team)
  python3 tools/round_robin_fit.py [--write]     fit every finished game; --write writes
                                                 data/open_play/regular_ratings.json

Data: logs/bench_rr_g<N>.perf.jsonl, one per game, "point_ending" notes; "winner" is the team
(0 = actors 0 and 2, 1 = actors 1 and 3). Every rally won counts as a point won (side-out
scoring only scores on serve, so rallies give about twice the data and measure the same play).

Model: per rally, p(team A wins) = 1 / (1 + exp(-k (meanA - meanB))), mean = team mean rating,
k = ln(0.62 / 0.38) so a 1.0 gap is 62% of rallies. Maximum likelihood with a weak ridge toward 3.0
(RIDGE; plain maximum likelihood has no finite optimum when a game is a shut-out), maximised over
{mean = 3.0, 2.0 <= r <= 8.0} jointly (projected gradient ascent onto that set), rounded to 0.1.
A bootstrap over rallies (resampled with replacement, refitted within 3.0 +- WIDE, not the clamp)
gives a 95% half-width per regular. The styles separate only if an interval excludes 3.0 AND the
fitted spread is rarer than 5% in NULL_SIMS coin-flip round robins on the same schedule (six
intervals on a few dozen rallies exclude 3.0 by chance too often to decide alone); otherwise every
rating is written as 3.0. """
import datetime, json, math, os, random, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
REGULARS = os.path.join(ROOT, "data", "open_play", "regulars.json")
OUT = os.path.join(ROOT, "data", "open_play", "regular_ratings.json")
K = math.log(0.62 / 0.38)
CENTRE, LO, HI = 3.0, 2.0, 8.0
WIDE = 10.0   # the bootstrap fits within 3.0 +- WIDE: a 2.0-8.0 clamp piles resamples on the bound and fakes a tight interval
BOOT = 400
NULL_SIMS = 400
RIDGE = 0.1   # weak ridge toward 3.0 (a normal prior with sd 1/sqrt(0.1) = 3.2 rating points): small next to
              # the data once it separates, but it keeps the fit finite when a game is a shut-out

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


def levels():
	return {r["id"]: int(r.get("level", 0)) for r in json.load(open(REGULARS))["regulars"]}


LEVELS = "--levels" in sys.argv
PREFIX = "rrl_g" if LEVELS else "rr_g"
LEVEL_IDS = ["L0", "L1", "L2"]
# Ratings by level when the levels do not separate (placeholder, see the package note s3-regular-levels):
# half a point a level around 3.0, inside the 2.0-8.0 range.
LEVEL_PLACEHOLDER = {0: 2.5, 1: 3.0, 2: 3.5}


def levels_for(game):
	lv = levels()
	(a0, a2), (b1, b3) = SCHEDULE[game]
	return [lv[a0], lv[b1], lv[a2], lv[b3]]   # actors 0, 1, 2, 3


def styles_for(game):
	st = regulars()
	(a0, a2), (b1, b3) = SCHEDULE[game]
	return [st[a0], st[b1], st[a2], st[b3]]   # actors 0, 1, 2, 3


def rallies(game):
	path = os.path.join(ROOT, "logs", f"bench_{PREFIX}{game}.perf.jsonl")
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


def project(v, lo, hi):
	"""Euclidean projection onto {mean = CENTRE, lo <= r <= hi}: clip(v + t) with t found by bisection."""
	n = len(v)
	a, b = lo - max(v), hi - min(v)
	for _ in range(100):
		t = (a + b) / 2
		if sum(min(hi, max(lo, x + t)) for x in v) / n < CENTRE: a = t
		else: b = t
	t = (a + b) / 2
	return [min(hi, max(lo, x + t)) for x in v]


def loglik(points, idx, r, ridge):
	ll = 0.0
	for a, b, won in points:
		d = K * (sum(r[idx[x]] for x in a) / 2 - sum(r[idx[x]] for x in b) / 2)
		ll -= math.log1p(math.exp(-d if won else d)) if abs(d) < 700 else (abs(d) if (d < 0) == bool(won) else 0.0)
	return ll - ridge / 2 * sum((x - CENTRE) ** 2 for x in r)


def fit(points, ids, lo=LO, hi=HI, ridge=RIDGE, with_ll=False):
	"""points: list of (teamA ids, teamB ids, a_won). Returns {id: rating}: the maximum of the
	log-likelihood minus a weak ridge (ridge/2 * sum (r - 3)^2) over {mean = 3, lo <= r <= hi},
	by projected gradient ascent with backtracking. The objective is concave (strictly, with the
	ridge), the set convex, so this is the one optimum; without the ridge, perfectly separated
	games (0-3, 0-4) have no finite optimum and the fit runs to the box."""
	idx = {i: n for n, i in enumerate(ids)}
	r = [CENTRE] * len(ids)
	f = loglik(points, idx, r, ridge)
	step = 4.0
	for _ in range(5000):
		g = [-ridge * (x - CENTRE) for x in r]
		for a, b, won in points:
			d = K * (sum(r[idx[x]] for x in a) / 2 - sum(r[idx[x]] for x in b) / 2)
			e = won - 1 / (1 + math.exp(-max(-700, min(700, d))))
			for x in a: g[idx[x]] += e * K / 2
			for x in b: g[idx[x]] -= e * K / 2
		step = min(step * 2, 64.0)
		while True:
			c = project([r[n] + step * g[n] for n in range(len(r))], lo, hi)
			fc = loglik(points, idx, c, ridge)
			if fc >= f + 1e-4 * sum(g[n] * (c[n] - r[n]) for n in range(len(r))) or step < 1e-12:
				break
			step /= 2
		moved = max(abs(c[n] - r[n]) for n in range(len(r)))
		r, f = c, fc
		if moved < 1e-9:
			break
	out = {i: r[idx[i]] for i in ids}
	return (out, f) if with_ll else out


def main():
	args = sys.argv[1:]
	args = [a for a in args if a != "--levels"]
	if args[:1] == ["--game"]:
		if LEVELS:
			print(",".join(["gameplay.ai_skill_per_player=true"] + [f"gameplay.ai_level_{n}={v}" for n, v in enumerate(levels_for(int(args[1])))]))
		else:
			print(",".join(str(s) for s in styles_for(int(args[1]))))
		return
	games = finished()
	if args[:1] == ["--summary"]:
		for g in [int(x) for x in args[1:]] or sorted(games):
			if g not in games: continue
			(a0, a2), (b1, b3) = SCHEDULE[g]
			ra = games[g].count(0)
			print(f"{PREFIX}{g}: {a0}+{a2} {ra} - {len(games[g]) - ra} {b1}+{b3} (rallies won, styles {styles_for(g)}"
				+ (f", levels {levels_for(g)})" if LEVELS else ")"))
		return
	if LEVELS:
		return main_levels(games, "--write" in args)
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
	spread = max(est.values()) - min(est.values()) if est else 0.0
	# Global null test: how often is the fitted spread this large when every rally is a coin flip
	# (same schedule, same rally count per game)? Six 95% intervals at once, on a few dozen
	# rallies, exclude 3.0 by chance too often to be the test on their own.
	nrng = random.Random(2)
	null_big = 0
	for _ in range(NULL_SIMS):
		sim = [(a, b, 1 if nrng.random() < 0.5 else 0) for a, b, _ in points]
		e = fit(sim, played)
		null_big += max(e.values()) - min(e.values()) >= spread - 1e-9
	null_p = null_big / NULL_SIMS
	excl = [i for i in played if not (lo95[i] <= CENTRE <= hi95[i])]
	separate = bool(excl) and null_p < 0.05
	ratings = {i: (round(est[i], 1) if separate and i in est else CENTRE) for i in ids}
	print(f"games {sorted(games)} · {len(points)} rallies · k {K:.3f} · ridge {RIDGE} · fit mean {sum(est.values()) / len(est):.3f} · fitted spread {spread:.2f}")
	for i in ids:
		w, l = tally[i]
		share = w / (w + l) if w + l else float("nan")
		if i in est:
			n, z = w + l, 1.96   # Wilson 95% interval of the raw rally share (partners ignored)
			c = (w / n + z * z / (2 * n)) / (1 + z * z / n); h = z * math.sqrt(w * l / n ** 3 + z * z / (4 * n * n)) / (1 + z * z / n)
			print(f"  {i:5s} style {regulars()[i]}  won {w:3d} lost {l:3d} ({share:.0%}, 95% {c - h:.0%}-{c + h:.0%})  fit {est[i]:.2f} (box 3+-{WIDE:g}: {wide[i]:.2f})  95% {lo95[i]:.2f} to {hi95[i]:.2f}  (+-{ci[i]})")
		else:
			print(f"  {i:5s} no games")
	print(f"intervals excluding 3.0: {', '.join(excl) or 'none'} · null test: spread >= {spread:.2f} in {null_p:.0%} of {NULL_SIMS} coin-flip round robins")
	print("styles separate (an interval excludes 3.0 and the null test p < 0.05)" if separate else "styles do not separate (no interval excludes 3.0, or the spread is inside the coin-flip noise) -> all 3.0")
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


def main_levels(games, write):
	"""The LEVELS fit: one rating per AI level (L0, L1, L2; mean 3.0), each regular's rating = their
	level's. Same model, ridge, bootstrap and null test as the per-player fit, on level ids. Games
	whose two teams have the same level sum (1-3 here) add only the ridge: no level contrast."""
	ids = list(regulars())
	lv = levels()
	lid = lambda i: LEVEL_IDS[max(0, min(2, lv[i]))]
	points, raw = [], []
	for g, rs in games.items():
		a, b = SCHEDULE[g]
		for w in rs:
			won = 1 if w == 0 else 0
			raw.append((a, b, won))
			points.append((tuple(lid(x) for x in a), tuple(lid(x) for x in b), won))
	tally = {i: [0, 0] for i in ids}
	for a, b, won in raw:
		for x in a: tally[x][0 if won else 1] += 1
		for x in b: tally[x][1 if won else 0] += 1
	contrast = sum(1 for a, b, _ in points if sorted(a) != sorted(b) and sum(int(x[1]) for x in a) != sum(int(x[1]) for x in b))
	if not points:
		print("no finished games (logs/bench_rrl_g<N>.perf.jsonl)")
		return
	played = [l for l in LEVEL_IDS if any(l in a or l in b for a, b, _ in points)]
	est = fit(points, played)
	rng = random.Random(1)
	boots = {l: [] for l in played}
	for _ in range(BOOT):
		sample = [points[rng.randrange(len(points))] for _ in points]
		bf = fit(sample, played, CENTRE - WIDE, CENTRE + WIDE)
		for l in played: boots[l].append(bf[l])
	ci, lo95, hi95 = {}, {}, {}
	for l in played:
		v = sorted(boots[l])
		lo95[l], hi95[l] = v[int(0.025 * BOOT)], v[int(0.975 * BOOT) - 1]
		ci[l] = round((hi95[l] - lo95[l]) / 2, 1)
	spread = max(est.values()) - min(est.values())
	nrng = random.Random(2)
	null_big = 0
	for _ in range(NULL_SIMS):
		sim = [(a, b, 1 if nrng.random() < 0.5 else 0) for a, b, _ in points]
		e = fit(sim, played)
		null_big += max(e.values()) - min(e.values()) >= spread - 1e-9
	null_p = null_big / NULL_SIMS
	excl = [l for l in played if not (lo95[l] <= CENTRE <= hi95[l])]
	separate = bool(excl) and null_p < 0.05 and len(played) == 3
	print(f"levels fit · games {sorted(games)} · {len(points)} rallies ({contrast} with a level gap between the teams) · k {K:.3f} · ridge {RIDGE} · fitted spread {spread:.2f}")
	for l in played:
		who = ", ".join(i for i in ids if lid(i) == l)
		w = sum(tally[i][0] for i in ids if lid(i) == l); n = sum(sum(tally[i]) for i in ids if lid(i) == l)
		print(f"  {l} ({who}): rallies won {w} of {n}  fit {est[l]:.2f}  95% {lo95[l]:.2f} to {hi95[l]:.2f}  (+-{ci[l]})")
	for i in ids:
		print(f"    {i:5s} level {lv[i]} style {regulars()[i]}  won {tally[i][0]:3d} lost {tally[i][1]:3d}")
	print(f"intervals excluding 3.0: {', '.join(excl) or 'none'} · null test: spread >= {spread:.2f} in {null_p:.0%} of {NULL_SIMS} coin-flip round robins")
	# Information only (not the decision rule): the clamped spread above is capped by the 2.0 floor and
	# the mean-3.0 constraint, so also print the order evidence: the higher-level team's rally share
	# (one-sided sign test) and a likelihood-ratio null test on the wide-box (3.0 +- WIDE) fit.
	gap = [(a, b, won) for a, b, won in points if sum(int(x[1]) for x in a) != sum(int(x[1]) for x in b)]
	hi_won = sum(1 for a, b, won in gap if (sum(int(x[1]) for x in a) > sum(int(x[1]) for x in b)) == bool(won))
	sign_p = sum(math.comb(len(gap), k) for k in range(hi_won, len(gap) + 1)) / 2 ** len(gap) if gap else 1.0
	lidx = {l: n for n, l in enumerate(played)}
	lr_of = lambda pts: 2 * (fit(pts, played, CENTRE - WIDE, CENTRE + WIDE, with_ll=True)[1] - loglik(pts, lidx, [CENTRE] * len(played), RIDGE))
	lr = lr_of(points)
	lrng = random.Random(3)
	lr_p = sum(lr_of([(a, b, 1 if lrng.random() < 0.5 else 0) for a, b, _ in points]) >= lr - 1e-9 for _ in range(NULL_SIMS)) / NULL_SIMS
	wide = fit(points, played, CENTRE - WIDE, CENTRE + WIDE)
	print(f"order (information only): higher-level team won {hi_won} of {len(gap)} rallies (sign p {sign_p:.3f}) · wide fit "
		+ ", ".join(f"{l} {wide[l]:.2f}" for l in played) + f" · likelihood-ratio null p {lr_p:.2f}")
	if separate:
		print("levels separate (an interval excludes 3.0 and the null test p < 0.05) -> fitted rating per level")
	else:
		print("levels do not separate -> placeholders by level " + ", ".join(f"L{k} {v}" for k, v in LEVEL_PLACEHOLDER.items()))
	if write:
		ratings = {i: (round(min(HI, max(LO, est[lid(i)])), 1) if separate else LEVEL_PLACEHOLDER[max(0, min(2, lv[i]))]) for i in ids}
		names = ",".join(f"{PREFIX}{g}" for g in sorted(games))
		data = {"version": 1, "placeholder": not separate,
			"source": f"tools/round_robin.sh LEVELS=1 games {names}, seed 1, 180 s, {datetime.date.today()}: "
				+ ("fitted per AI level" if separate else f"levels did not separate (null p {null_p:.2f}); placeholder by level"),
			"level": "per player",
			"points": {i: tally[i] for i in ids},
			"ratings": ratings,
			"spread_ci": {i: ci.get(lid(i), 0.0) for i in ids}}
		with open(OUT, "w") as f:
			f.write(json.dumps(data, indent="\t") + "\n")
		print(f"wrote {os.path.relpath(OUT, ROOT)}")


if __name__ == "__main__":
	main()
