extends SceneTree
## Headless tests for the open play court model (scripts/open_play/open_play_court.gd).
## Run: godot --headless --path . -s tools/open_play_tests.gd   (exits 1 on failure)

const Court := preload("res://scripts/open_play/open_play_court.gd")
const Styles := preload("res://scripts/ai_playing_styles.gd")
const YOU := "you"

var _fails := 0
var _checks := 0


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if cond:
		print("PASS  ", label)
	else:
		_fails += 1
		print("FAIL  ", label)


func _court(seed_value: int) -> RefCounted:
	return Court.new(seed_value, "res://data/open_play/__missing_ratings__.json")


func _ids(four: Dictionary) -> Array:
	return four.team_a + four.team_b


func _init() -> void:
	_test_data()
	_test_paddle_in()
	_test_unseen_then_you()
	_test_lineup()
	_test_partner_spread()
	_test_rule()
	_test_scores()
	_test_rating_gap()
	_test_formats_and_seed()
	_test_ratings_missing()
	_test_session()
	_test_levels()
	_test_rated_lineup()
	_test_draws_unchanged()
	_test_split_golden()
	_test_rule_switch()
	_test_challenge()
	_test_challenge_unseen()
	_test_challenge_lineup()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _test_data() -> void:
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/pixel_cards/cards_meta.json"))
	var profiles: Dictionary = meta.get("profiles", {}) if typeof(meta) == TYPE_DICTIONARY else {}
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/open_play/regulars.json"))
	_check(typeof(raw) == TYPE_DICTIONARY and int(raw.get("version", 0)) == 1, "regulars.json is version 1")
	var regs: Array = _court(1).regulars()
	_check(regs.size() == 6, "six regulars")
	var looks := {}
	var ids := {}
	var ok_style := true
	var ok_name := true
	var ok_ai := true
	var ok_look := true
	for r in regs:
		looks[r.look] = true
		ids[r.id] = true
		ok_look = ok_look and profiles.has(r.look)
		ok_style = ok_style and typeof(r.style) == TYPE_INT and r.style >= 0 and r.style < Styles.NAMES.size() \
			and r.style_name == Styles.NAMES[r.style]
		ok_name = ok_name and not str(r.name).strip_edges().is_empty()
		ok_ai = ok_ai and r.is_ai == true
	for r in raw.regulars:
		ok_ai = ok_ai and r.get("is_ai", false) == true
		# The loader folds a bad style into 0, so check the raw JSON (JSON numbers are floats).
		var st: Variant = r.get("style")
		ok_style = ok_style and (typeof(st) == TYPE_FLOAT or typeof(st) == TYPE_INT) \
			and float(st) == floorf(float(st)) and int(st) >= 0 and int(st) < Styles.NAMES.size()
	_check(looks.size() == 6 and ok_look, "six distinct looks that exist in cards_meta.json")
	_check(ids.size() == 6 and not ids.has(YOU), "six distinct ids, none is 'you'")
	_check(ok_style, "valid styles with names from ai_playing_styles.gd")
	_check(ok_name, "names non-empty")
	_check(ok_ai, "all regulars are AI")
	var on: Dictionary = _court(1).on_court()
	_check(_ids(on).size() == 4 and not _ids(on).has(YOU), "a regulars' game is on court at the start")


func _test_paddle_in() -> void:
	var c := _court(3)
	_check(not c.is_paddle_in(), "not in before paddle_in")
	var before: Array = c.rack()
	c.paddle_in()
	c.paddle_in()
	var after: Array = c.rack()
	_check(c.is_paddle_in(), "is_paddle_in after paddle_in")
	_check(after.size() == before.size() + 1 and after.back() == YOU and after.count(YOU) == 1,
		"paddle_in puts you at the rack end once (idempotent)")


func _test_unseen_then_you() -> void:
	var ok := true
	for s in 50:
		var c := _court(100 + s)
		c.paddle_in()
		var games: Array = c.play_unseen_games()
		ok = ok and games.size() >= 1 and games.size() <= 10 and c.next_game_has_you()
		for g in games:
			ok = ok and not (g.team_a + g.team_b).has(YOU)
	_check(ok, "play_unseen_games terminates and then next_game_has_you (50 seeds)")
	var lonely := _court(9)
	_check(lonely.play_unseen_games(4).size() == 4 and not lonely.next_game_has_you(),
		"without paddle_in it stops at max_games")


func _test_lineup() -> void:
	var ok := true
	for s in 50:
		var c := _court(200 + s)
		c.paddle_in()
		c.play_unseen_games()
		var four: Dictionary = c.draw_next()
		ok = ok and four.team_a.has(YOU) and four.team_a[0] == YOU and not four.team_b.has(YOU)
		var lineup: Dictionary = c.lineup_for(four, 1)
		ok = ok and lineup.format == 1 and lineup.actors.size() == 3
		ok = ok and lineup.actors.has(1) and lineup.actors.has(2) and lineup.actors.has(3)
		ok = ok and lineup.actors[2].id == four.team_a[1]
		ok = ok and lineup.actors[1].id == four.team_b[0] and lineup.actors[3].id == four.team_b[1]
		for k in lineup.actors:
			var a: Dictionary = lineup.actors[k]
			ok = ok and a.has("name") and a.has("look") and a.has("style") and a.id != YOU
	_check(ok, "you are team_a; partner is actor 2, opponents 1 and 3")


func _test_partner_spread() -> void:
	var counts := {}
	for s in 200:
		var c := _court(1000 + s)
		c.paddle_in()
		c.play_unseen_games()
		var four: Dictionary = c.draw_next()
		var partner: String = four.team_a[1]
		counts[partner] = int(counts.get(partner, 0)) + 1
	var share := 200.0 / 6.0
	var ok := counts.size() == 6
	for id in counts:
		ok = ok and counts[id] >= 1 and counts[id] <= share * 2.0
	print("      partner counts over 200 seeds: ", counts)
	_check(ok, "every regular is your partner at least once, none above twice its share")


func _test_rule() -> void:
	# Seven players (you paddled in) and the six-player court before paddle_in, where the rack
	# runs short and a loser goes straight back on.
	_test_rule_with(true, "7 players")
	_test_rule_with(false, "6 players")


func _test_rule_with(with_you: bool, label: String) -> void:
	var split_ok := true
	var three_ok := true
	var losers_ok := true
	var checked := 0
	for s in 200:
		var c := _court(300 + s)
		if with_you:
			c.paddle_in()
		var in_a_row := {}
		for g in 30:
			var four: Dictionary = c.on_court()
			var ids := _ids(four)
			for id in in_a_row.keys():
				if not ids.has(id): in_a_row[id] = 0
			for id in ids:
				in_a_row[id] = int(in_a_row.get(id, 0)) + 1
				three_ok = three_ok and in_a_row[id] <= 2
			var result: Dictionary
			if c.next_game_has_you():
				var won := (s + g) % 2 == 0
				c.record_result(won, [7, 4] if won else [3, 7])
				result = c.board().results.back()
			else:
				result = c.play_unseen_games(1)[0]
			var winners: Array = result.team_a if result.winner == 0 else result.team_b
			var losers: Array = result.team_b if result.winner == 0 else result.team_a
			var nxt: Dictionary = c.on_court()
			var rk: Array = c.rack()
			# Winners who stay are on opposite teams.
			var staying := winners.filter(func(id): return _ids(nxt).has(id))
			if staying.size() == 2:
				checked += 1
				split_ok = split_ok and nxt.team_a.has(staying[0]) != nxt.team_a.has(staying[1])
			# Coming off: losers to the rack end, then the two-game winners. Newcomers are taken
			# from the rack, so those of `off` still waiting sit at the rack end in that order.
			var tired := winners.filter(func(id): return not staying.has(id))
			var off: Array = losers + tired
			var waiting := off.filter(func(id): return rk.has(id))
			losers_ok = losers_ok and rk.slice(rk.size() - waiting.size()) == waiting
			for id in losers:
				losers_ok = losers_ok and not staying.has(id)
	_check(checked > 0 and split_ok, "staying winners end on opposite teams (%s, %d games)" % [label, checked])
	_check(three_ok, "nobody plays three games in a row (%s)" % label)
	_check(losers_ok, "losers come off to the rack end (%s)" % label)


func _legal(score: Array) -> bool:
	var hi := maxi(score[0], score[1])
	var lo := mini(score[0], score[1])
	return score.size() == 2 and hi >= 7 and hi - lo >= 2 and (hi == 7 or hi - lo == 2)


func _test_scores() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ok := true
	for format in [1, 2]:
		for i in 500:
			var ra := rng.randf_range(2.0, 5.0)
			var rb := rng.randf_range(2.0, 5.0)
			ok = ok and _legal(Court.draw_score(ra, rb, format, rng))
	_check(ok, "draw_score is always a legal final score (to 7, win by 2) in both formats")


func _test_rating_gap() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for format in [1, 2]:
		var wins := 0
		for i in 500:
			var sc: Array = Court.draw_score(4.0, 3.0, format, rng)
			if sc[0] > sc[1]: wins += 1
		print("      format %d: 1.0 better team won %d of 500" % [format, wins])
		_check(wins >= 300, "a 1.0 rating gap wins clearly more often (format %d)" % format)


func _test_formats_and_seed() -> void:
	_check(Court.open_play_format(0) == 1, "open_play_format(0) == 1")
	_check(Court.open_play_format(1) == 1 and Court.open_play_format(2) == 2, "open_play_format keeps 1 and 2")
	_check(Court.open_play_format(7) == 1, "open_play_format(other) == 1")
	var a := _court(77)
	var b := _court(77)
	a.paddle_in()
	b.paddle_in()
	var ga: Array = a.play_unseen_games()
	var gb: Array = b.play_unseen_games()
	_check(str(ga) == str(gb) and str(a.draw_next()) == str(b.draw_next()) and str(a.board()) == str(b.board()),
		"same seed gives the same sequence")


func _test_ratings_missing() -> void:
	var c := _court(4)
	var ok := true
	for r in c.regulars():
		ok = ok and is_equal_approx(r.rating, 3.0)
	_check(ok, "missing ratings file gives 3.0 each")
	var path := "user://open_play_test_ratings.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "ratings": {"mara": 4.25}}))
	f.close()
	var r2: Array = Court.new(4, path).regulars()
	var mara: Dictionary = r2.filter(func(r): return r.id == "mara")[0]
	var dex: Dictionary = r2.filter(func(r): return r.id == "dex")[0]
	_check(is_equal_approx(mara.rating, 4.25) and is_equal_approx(dex.rating, 3.0), "ratings file is read, gaps fall back to 3.0")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var board: Dictionary = c.board()
	_check(board.court == "Court 1" and board.rule == "Winners stay and split" and board.format == 1
		and board.games_played == 0 and board.results.is_empty() and board.regulars.size() == 6,
		"board shows court, rule, format and an empty start")


func _test_session() -> void:
	Court.reset_session()
	var s1: RefCounted = Court.current()
	_check(s1 != null and Court.current() == s1, "current() creates the session once")
	Court.reset_session()
	_check(Court.current() != s1, "reset_session() starts a new court")
	Court.reset_session()


# --- Stage 3 (s3-progress-model): levels, the Rated flag, ratings, draws unchanged ----------

const LEVELS := {"pia": 0, "rafa": 0, "lito": 1, "june": 1, "dex": 2, "mara": 2}


func _test_levels() -> void:
	var ok := true
	for r in _court(1).regulars():
		ok = ok and r.has("level") and typeof(r.level) == TYPE_INT and int(r.level) == int(LEVELS.get(r.id, -1))
	_check(ok, "levels loaded: Pia/Rafa 0, Lito/June 1, Dex/Mara 2")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/open_play/regulars.json"))
	var raw_ok := true
	for r in raw.regulars:
		var lv: Variant = r.get("level")
		raw_ok = raw_ok and (typeof(lv) == TYPE_FLOAT or typeof(lv) == TYPE_INT) and float(lv) == floorf(float(lv)) and int(lv) >= 0 and int(lv) <= 2
	_check(raw_ok, "regulars.json gives every regular a whole level 0..2")
	_check(Court.valid_level(2.0) == 2 and Court.valid_level(1) == 1 and Court.valid_level(3) == 0
		and Court.valid_level(-1) == 0 and Court.valid_level(1.5) == 0 and Court.valid_level("2") == 0
		and Court.valid_level(null) == 0, "a bad level reads as 0")


func _test_rated_lineup() -> void:
	var c := _court(21)
	_check(not c.is_rated(), "court starts as Rec (is_rated false)")
	c.set_rated(true)
	var on: bool = c.is_rated()
	c.set_rated(false)
	_check(on and not c.is_rated(), "set_rated round trip")
	c.paddle_in()
	c.play_unseen_games()
	var four: Dictionary = c.draw_next()
	var rec: Dictionary = c.lineup_for(four, 1)
	c.set_rated(true)
	var rated: Dictionary = c.lineup_for(four, 1)
	_check(rec.has("rated") and rec.rated == false and rated.rated == true, "lineup carries top-level rated")
	var ok := true
	for k in rated.actors:
		var a: Dictionary = rated.actors[k]
		ok = ok and a.has("level") and int(a.level) == int(LEVELS[a.id]) and a.has("rating") and is_equal_approx(float(a.rating), c.rating_of(a.id))
	_check(ok, "every lineup actor carries its level and rating")
	_check(is_equal_approx(c.rating_of(YOU), 3.0) and is_equal_approx(c.rating_of("nobody"), 3.0), "rating_of: you and unknown ids are 3.0")
	var path := "user://open_play_test_ratings_s3.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "ratings": {"mara": 4.5, "pia": 2.5}}))
	f.close()
	var rc: RefCounted = Court.new(4, path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(is_equal_approx(rc.rating_of("mara"), 4.5) and is_equal_approx(rc.team_rating(["mara", "pia"]), 3.5)
		and is_equal_approx(rc.team_rating(["mara", "dex"]), 3.75) and is_equal_approx(rc.team_rating([]), 0.0),
		"team_rating is the mean of the players' ratings")


## Today's output (before Stage 3), captured on swarm/integration 1f55f4c with the missing ratings
## file: the court must draw the same games and partners for a fixed seed.
const DRAWS_BEFORE := {
	77: '[[["lito","june"],["pia","mara"],[0,7]],[["mara","dex"],["pia","rafa"],[7,5]]] NEXT {"team_a":["you","dex"],"team_b":["june","lito"]}',
	5: '[[["dex","rafa"],["june","mara"],[0,7]],[["june","pia"],["mara","lito"],[4,7]]] NEXT {"team_a":["you","lito"],"team_b":["dex","rafa"]}',
	123: '[[["dex","lito"],["mara","june"],[7,2]],[["lito","pia"],["dex","rafa"],[4,7]]] NEXT {"team_a":["you","rafa"],"team_b":["june","mara"]}',
}


func _test_draws_unchanged() -> void:
	var ok := true
	var global_before := randi()
	seed(4242)
	var expect_global := randi()
	seed(4242)
	for s in DRAWS_BEFORE:
		var c := _court(s)
		c.set_rated(s % 2 == 1)
		c.paddle_in()
		var out := []
		for g in c.play_unseen_games(): out.append([g.team_a, g.team_b, g.score])
		var got: String = "%s NEXT %s" % [JSON.stringify(out), JSON.stringify(c.draw_next())]
		if got != DRAWS_BEFORE[s]: print("      seed %d: %s" % [s, got])
		ok = ok and got == DRAWS_BEFORE[s]
	_check(ok, "unseen-game draws and partners unchanged for fixed seeds (Rated or Rec)")
	_check(randi() == expect_global and global_before != null, "the court never touches the global RNG")


# --- Stage 4 (s4-cup-model): the challenge court rule ------------------------------------

## Captured from the court code BEFORE Stage 4 (swarm/integration 4e6fb1b, missing ratings file,
## you paddled in): per game [team_a, team_b, score, winner, rack after, team_a next, team_b next]
## over 20 games (your games: won unless game % 3 == 1), then the court RNG state. The split rule
## (the default) must play and consume the RNG exactly so.
const SPLIT_GOLDEN := {
	7: ['[[["june","rafa"],["lito","mara"],[5,7],1,["you","june","rafa"],["mara","dex"],["lito","pia"]],[["mara","dex"],["lito","pia"],[7,2],0,["lito","pia","mara"],["you","june"],["dex","rafa"]],[["you","june"],["dex","rafa"],[7,5],0,["mara","dex","rafa"],["you","pia"],["june","lito"]],[["you","pia"],["june","lito"],[7,5],0,["june","lito","you"],["pia","dex"],["rafa","mara"]],[["pia","dex"],["rafa","mara"],[7,3],0,["rafa","mara","pia"],["you","dex"],["june","lito"]],[["you","dex"],["june","lito"],[7,5],0,["june","lito","dex"],["you","mara"],["rafa","pia"]],[["you","mara"],["rafa","pia"],[7,5],0,["rafa","pia","you"],["june","dex"],["mara","lito"]],[["june","dex"],["mara","lito"],[10,8],0,["you","mara","lito"],["dex","rafa"],["june","pia"]],[["dex","rafa"],["june","pia"],[7,4],0,["june","pia","dex"],["you","rafa"],["lito","mara"]],[["you","rafa"],["lito","mara"],[7,5],0,["lito","mara","rafa"],["you","june"],["dex","pia"]],[["you","june"],["dex","pia"],[4,7],1,["rafa","you","june"],["pia","mara"],["dex","lito"]],[["pia","mara"],["dex","lito"],[6,8],1,["pia","mara","dex"],["you","june"],["lito","rafa"]],[["you","june"],["lito","rafa"],[7,5],0,["dex","lito","rafa"],["you","pia"],["june","mara"]],[["you","pia"],["june","mara"],[4,7],1,["you","pia","june"],["dex","rafa"],["mara","lito"]],[["dex","rafa"],["mara","lito"],[7,3],0,["june","mara","lito"],["you","rafa"],["dex","pia"]],[["you","rafa"],["dex","pia"],[7,5],0,["dex","pia","rafa"],["you","lito"],["june","mara"]],[["you","lito"],["june","mara"],[4,7],1,["rafa","you","lito"],["june","dex"],["mara","pia"]],[["june","dex"],["mara","pia"],[7,5],0,["mara","pia","june"],["you","lito"],["dex","rafa"]],[["you","lito"],["dex","rafa"],[7,5],0,["june","dex","rafa"],["you","pia"],["lito","mara"]],[["you","pia"],["lito","mara"],[4,7],1,["you","pia","lito"],["dex","rafa"],["mara","june"]]]', '404710109181978978'],
	31: ['[[["june","pia"],["mara","lito"],[7,5],0,["you","mara","lito"],["pia","rafa"],["june","dex"]],[["pia","rafa"],["june","dex"],[3,7],1,["pia","rafa","june"],["you","dex"],["lito","mara"]],[["you","dex"],["lito","mara"],[7,5],0,["lito","mara","dex"],["you","june"],["pia","rafa"]],[["you","june"],["pia","rafa"],[7,5],0,["pia","rafa","you"],["lito","mara"],["june","dex"]],[["lito","mara"],["june","dex"],[6,8],1,["lito","mara","june"],["you","pia"],["dex","rafa"]],[["you","pia"],["dex","rafa"],[7,5],0,["june","dex","rafa"],["you","mara"],["pia","lito"]],[["you","mara"],["pia","lito"],[7,5],0,["pia","lito","you"],["mara","dex"],["june","rafa"]],[["mara","dex"],["june","rafa"],[8,6],0,["june","rafa","mara"],["you","pia"],["dex","lito"]],[["you","pia"],["dex","lito"],[7,5],0,["mara","dex","lito"],["you","rafa"],["pia","june"]],[["you","rafa"],["pia","june"],[7,5],0,["pia","june","you"],["mara","dex"],["rafa","lito"]],[["mara","dex"],["rafa","lito"],[7,5],0,["you","rafa","lito"],["mara","june"],["dex","pia"]],[["mara","june"],["dex","pia"],[5,7],1,["mara","june","dex"],["you","rafa"],["pia","lito"]],[["you","rafa"],["pia","lito"],[7,5],0,["dex","pia","lito"],["you","mara"],["rafa","june"]],[["you","mara"],["rafa","june"],[4,7],1,["you","mara","rafa"],["june","dex"],["lito","pia"]],[["june","dex"],["lito","pia"],[6,8],1,["rafa","june","dex"],["you","pia"],["lito","mara"]],[["you","pia"],["lito","mara"],[7,5],0,["lito","mara","pia"],["you","dex"],["rafa","june"]],[["you","dex"],["rafa","june"],[4,7],1,["pia","you","dex"],["june","mara"],["rafa","lito"]],[["june","mara"],["rafa","lito"],[7,2],0,["rafa","lito","june"],["you","dex"],["mara","pia"]],[["you","dex"],["mara","pia"],[7,5],0,["june","mara","pia"],["you","rafa"],["dex","lito"]],[["you","rafa"],["dex","lito"],[4,7],1,["you","rafa","dex"],["lito","mara"],["june","pia"]]]', '2485198748163647668'],
}


func _golden_run(c: RefCounted) -> String:
	c.paddle_in()
	var out := []
	for g in 20:
		var res: Dictionary
		if c.next_game_has_you():
			var won: bool = g % 3 != 1
			c.record_result(won, [7, 5] if won else [4, 7])
			res = c.board().results.back()
		else:
			res = c.play_unseen_games(1)[0]
		out.append([res.team_a, res.team_b, res.score, res.winner, c.rack(), c.on_court().team_a, c.on_court().team_b])
	return JSON.stringify(out)


func _test_split_golden() -> void:
	var ok := true
	for s in SPLIT_GOLDEN:
		var c := _court(s)
		var got := _golden_run(c)
		var state := str(c._rng.state)
		if got != SPLIT_GOLDEN[s][0] or state != SPLIT_GOLDEN[s][1]:
			print("      seed %d: %s RNG %s" % [s, got, state])
			ok = false
	_check(ok, "split rule (default): 20 games, rack, court and RNG state as before Stage 4")
	var c2 := _court(7)
	c2.set_rule(Court.RULE_SPLIT)
	var c3 := _court(7)
	c3.set_rule(Court.RULE_CHALLENGE)
	c3.set_rule(Court.RULE_SPLIT)
	_check(_golden_run(c2) == SPLIT_GOLDEN[7][0] and _golden_run(c3) == SPLIT_GOLDEN[7][0],
		"set_rule(split), or challenge then back to split before a game, plays the golden run")


func _test_rule_switch() -> void:
	var c := _court(1)
	_check(c.rule() == Court.RULE_SPLIT and Court.RULE_SPLIT == 0 and Court.RULE_CHALLENGE == 1, "default rule is split (0)")
	var b: Dictionary = c.board()
	_check(b.rule == "Winners stay and split" and b.rule_id == 0 and b.reign.is_empty() and c.reign().is_empty(),
		"split board: rule words, rule_id 0, no reign")
	c.set_rule(Court.RULE_CHALLENGE)
	b = c.board()
	_check(c.rule() == 1 and b.rule == "Challenge court" and b.rule_id == 1 and b.reign.is_empty(),
		"challenge board: rule words, rule_id 1, no reign before a game")
	c.set_rule(5)
	_check(c.rule() == Court.RULE_SPLIT, "an unknown rule reads as split")


func _test_challenge() -> void:
	for with_you in [true, false]:
		var label := "7 players" if with_you else "6 players"
		var stay_ok := true
		var losers_ok := true
		var newcomers_ok := true
		var reign_ok := true
		var you_ok := true
		var long_reign := false
		var resets := 0
		for s in 150:
			var c := _court(500 + s)
			c.set_rule(Court.RULE_CHALLENGE)
			if with_you:
				c.paddle_in()
			var last_reign: Dictionary = {}
			for g in 30:
				var rack_before: Array = c.rack()
				var result: Dictionary
				if c.next_game_has_you():
					var won := (s + g) % 3 != 0
					c.record_result(won, [7, 4] if won else [3, 7])
					result = c.board().results.back()
				else:
					result = c.play_unseen_games(1)[0]
				var winners: Array = result.team_a if result.winner == 0 else result.team_b
				var losers: Array = result.team_b if result.winner == 0 else result.team_a
				var nxt: Dictionary = c.on_court()
				var rk: Array = c.rack()
				var w_in_a: bool = nxt.team_a.has(winners[0])
				var team_w: Array = nxt.team_a if w_in_a else nxt.team_b
				var others: Array = nxt.team_b if w_in_a else nxt.team_a
				stay_ok = stay_ok and team_w.has(winners[0]) and team_w.has(winners[1])
				losers_ok = losers_ok and rk.slice(rk.size() - 2) == losers
				var front: Array = (rack_before + losers).slice(0, 2)
				newcomers_ok = newcomers_ok and others.has(front[0]) and others.has(front[1])
				you_ok = you_ok and (not _ids(nxt).has(YOU) or nxt.team_a[0] == YOU)
				var r: Dictionary = c.reign()
				var same: bool = not last_reign.is_empty() and Court._same_team(last_reign.team, winners)
				var want: int = int(last_reign.get("games", 0)) + 1 if same else 1
				reign_ok = reign_ok and Court._same_team(r.team, winners) and int(r.games) == want
				if not same and not last_reign.is_empty(): resets += 1
				if int(r.games) >= 3: long_reign = true
				last_reign = r
			reign_ok = reign_ok and str(c.board().reign) == str(c.reign())
		_check(stay_ok, "challenge: the winning pair stays on together (%s)" % label)
		_check(losers_ok, "challenge: losers go to the rack end (%s)" % label)
		_check(newcomers_ok, "challenge: the next two from the rack front come on as a pair (%s)" % label)
		_check(reign_ok and resets > 0 and long_reign, "challenge: reign counts up, resets to 1 for a new pair, no two-game limit (%s)" % label)
		_check(you_ok, "challenge: you are in team_a, listed first (%s)" % label)
	# Your best reign: a run of wins by your pair.
	var c := _court(42)
	c.set_rule(Court.RULE_CHALLENGE)
	c.paddle_in()
	c.play_unseen_games()
	var wins := 0
	for i in 4:
		if c.next_game_has_you():
			c.record_result(true, [7, 3])
			wins += 1
	_check(wins == 4 and c.best_reign() == 4 and int(c.reign().games) == 4 and c.board().best_reign == 4,
		"challenge: your pair wins four in a row: reign 4, your best 4")
	c.record_result(false, [2, 7])
	_check(c.best_reign() == 4 and int(c.reign().games) == 1 and not c.reign().team.has(YOU),
		"challenge: beaten, the new pair's reign is 1, your best stays 4")


func _test_challenge_unseen() -> void:
	var ok := true
	for s in 50:
		var c := _court(700 + s)
		c.set_rule(Court.RULE_CHALLENGE)
		c.paddle_in()
		var games: Array = c.play_unseen_games()
		ok = ok and games.size() >= 1 and games.size() <= 10 and c.next_game_has_you()
		for g in games:
			ok = ok and not (g.team_a + g.team_b).has(YOU)
	_check(ok, "challenge: play_unseen_games stops when you are on court (50 seeds)")
	var a := _court(77)
	var b := _court(77)
	for x in [a, b]:
		x.set_rule(Court.RULE_CHALLENGE)
		x.paddle_in()
	_check(str(a.play_unseen_games()) == str(b.play_unseen_games()) and str(a.board()) == str(b.board()),
		"challenge: same seed gives the same sequence")


func _test_challenge_lineup() -> void:
	var c := _court(21)
	c.paddle_in()
	c.play_unseen_games()
	var split_lineup: Dictionary = c.lineup_for(c.draw_next(), 1)
	_check(split_lineup.has("rule") and split_lineup.rule == Court.RULE_SPLIT, "lineup carries rule 0 under split")
	var d := _court(21)
	d.set_rule(Court.RULE_CHALLENGE)
	d.paddle_in()
	d.play_unseen_games()
	var before: Dictionary = d.on_court()
	var four: Dictionary = d.draw_next()
	var l: Dictionary = d.lineup_for(four, 1)
	_check(str(four) == str(before), "challenge: draw_next keeps the pairs (no draw)")
	_check(l.rule == Court.RULE_CHALLENGE and l.actors[2].id == four.team_a[1] and four.team_a[0] == YOU,
		"challenge: lineup carries rule 1, partner is actor 2")
