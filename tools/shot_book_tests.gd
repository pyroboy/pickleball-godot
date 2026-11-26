extends SceneTree
## The Shot book model (scripts/progress/shot_book.gd): every NAMES / STYLES key is an entry, an
## alias or ignored; aliases; tiers; unlock by matches, by trial and hidden at the first landed;
## reward kinds and big flags; the seen list; withheld_styles; withheld_now under --pin-settings.
## Pure: writes nothing.
## Run: godot --headless --path . -s tools/shot_book_tests.gd -- --pin-settings   (exits 1 on failure)

const ShotBook := preload("res://scripts/progress/shot_book.gd")
const ShotNames := preload("res://scripts/shot_names.gd")
const ShotStyle := preload("res://scripts/shot_style.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")
const RuntimePolicy := preload("res://scripts/runtime_policy.gd")
const Brand := preload("res://scripts/progress/rating_brand.gd")

var _fails := 0
var _checks := 0


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _init() -> void:
	_catalogue()
	_aliases()
	_tiers()
	_unlocks()
	_rewards_and_seen()
	_views()
	_withheld()
	_source()
	print("SHOT BOOK  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


func _match(shots: Dictionary, extra := {}) -> Dictionary:
	var s := {"mode": "open_play", "rated": false, "won": true, "left_early": false, "shots": shots}
	s.merge(extra, true)
	return {"summary": s}


func _landed(n: int) -> Dictionary:
	return {"used": n + 2, "perfect": n / 2, "landed": n}


func _catalogue() -> void:
	var missing: Array = []
	for key in ShotNames.NAMES.keys() + ShotStyle.STYLES.keys():
		var k := str(key)
		if not (ShotBook.ENTRIES.has(k) or ShotBook.ALIASES.has(k) or ShotBook.IGNORED.has(k)): missing.append(k)
	_check(missing.is_empty(), "every NAMES and STYLES key is an entry, an alias or ignored %s" % [missing])
	var both: Array = []
	for k in ShotBook.ENTRIES:
		if ShotBook.ALIASES.has(k) or ShotBook.IGNORED.has(k): both.append(k)
	for k in ShotBook.ALIASES:
		if ShotBook.IGNORED.has(k) or not ShotBook.ENTRIES.has(ShotBook.ALIASES[k]): both.append(k)
	_check(both.is_empty(), "entries, aliases and ignored keys do not overlap; aliases land on entries %s" % [both])
	var unknown: Array = []
	for k in ShotBook.ENTRIES:
		if not (ShotNames.NAMES.has(k) or ShotStyle.STYLES.has(k)): unknown.append(k)
	_check(unknown.is_empty(), "every entry is a shot the game names %s" % [unknown])
	var basics: Array = []
	var hidden: Array = []
	for k in ShotBook.ENTRIES:
		var g := str(ShotBook.ENTRIES[k][0])
		if g == ShotBook.BASIC: basics.append(k)
		elif g == ShotBook.HIDDEN: hidden.append(k)
		else: _check(g == ShotBook.OPEN, "%s group is basic, open or hidden" % k)
	_check(basics == ["SERVE", "RETURN", "DINK", "DRIVE", "DROP", "VOLLEY", "LOB", "SMASH"], "basics %s" % [basics])
	hidden.sort()
	_check(hidden == ["ATP", "BEHIND_THE_BACK", "BERT", "ERNE", "SCORPION", "TWEENER"], "hidden %s" % [hidden])
	var bad: Array = []
	for k in ShotBook.ENTRIES:
		var e := ShotBook.entry(k)
		if str(e.name) == "" or str(e.name) != ShotNames.display(k): bad.append("%s name" % k)
		if (str(e.group) == ShotBook.HIDDEN) != (str(e.hint) != ""): bad.append("%s hint" % k)
		if not str(e.trial) in ["", "DINK", "HANDS", "DRIVE", "RETURN", "SERVE"]: bad.append("%s trial" % k)
		if bool(e.demo) != (str(e.trial) in ["DINK", "HANDS"]): bad.append("%s demo" % k)
		if bool(e.style) != (ShotStyle.STYLES.has(k) and int(ShotStyle.STYLES[k][0]) >= 0): bad.append("%s style" % k)
		if str(e.group) == ShotBook.HIDDEN and str(e.trial) != "": bad.append("%s hidden with a trial" % k)
	_check(bad.is_empty(), "every entry: display name, hint only when hidden, drill mode, demo, style flag %s" % [bad])
	_check(ShotBook.entry("ERNE").hint == "Jump the kitchen corner to volley", "ERNE hint")
	_check(ShotBook.entry("ROLL_VOLLEY").style and not ShotBook.entry("DRIVE").style and not ShotBook.entry("ERNE").style,
		"style: ROLL_VOLLEY yes (pose file), DRIVE no (name only), ERNE no (not a style)")
	_check(ShotBook.entry("DINK").demo and ShotBook.entry("PUNCH").demo and not ShotBook.entry("SERVE").demo,
		"demo only for DINK and HANDS drills")
	_check(ShotBook.entry("NOPE").is_empty() and ShotBook.catalogue().size() == ShotBook.ENTRIES.size(), "catalogue and unknown entry")
	_check(ShotBook.ENTRIES.size() == 41, "41 book entries (found %d)" % ShotBook.ENTRIES.size())


func _aliases() -> void:
	var cases := {"ROLL": "ROLL_VOLLEY", "DROP_SHOT": "DROP", "OVERHEAD_SMASH": "SMASH", "THIRD_DROP": "DROP",
		"THIRD_DRIVE": "DRIVE", "PUNCH": "PUNCH", "ERNE": "ERNE", "roll": "ROLL_VOLLEY", "MISHIT": "",
		"JAMMED": "", "GROUNDSTROKE": "", "STRETCH": "", "DIVE": "", "NOT_A_SHOT": "", "": ""}
	for raw in cases:
		_check(ShotBook.entry_key(raw) == cases[raw], "entry_key(%s) = '%s' (got '%s')" % [raw, cases[raw], ShotBook.entry_key(raw)])
	var r := ShotBook.apply({}, _match({"THIRD_DROP": _landed(2), "DROP_SHOT": _landed(3), "MISHIT": _landed(4)}))
	var drop: Dictionary = r.progress.shots.DROP
	_check(int(drop.landed) == 5 and int(drop.used) == 9 and int(drop.perfect) == 2, "aliases add into one entry (DROP %s)" % [drop])
	_check(not r.progress.shots.has("MISHIT") and not r.progress.shots.has("THIRD_DROP"), "ignored and alias raw keys are never stored")


func _tiers() -> void:
	var expect := {0: 0, 9: 0, 10: 1, 49: 1, 50: 2, 149: 2, 150: 3, 999: 3}
	for n in expect: _check(ShotBook.tier_for(n) == expect[n], "tier_for(%d) = %d" % [n, expect[n]])
	_check(ShotBook.TIER_LANDED == [10, 50, 150] and ShotBook.UNLOCK_LANDED == 10 and ShotBook.TRIAL_LANDED == 5 and ShotBook.HIDDEN_LANDED == 1,
		"numbers: tiers 10/50/150, unlock 10, trial 5, hidden 1")
	_check(ShotBook.tier_word(0) == "No badge" and ShotBook.tier_word(3) == "Gold" and ShotBook.tier_word(9) == "Gold", "tier words")
	# Basic tiers.
	var p := {}
	var tiers: Array = []
	for i in 16:
		p = ShotBook.apply(p, _match({"DINK": _landed(10)})).progress
		tiers.append(int(p.shots.DINK.tier))
	_check(tiers[0] == 1 and tiers[4] == 2 and tiers[14] == 3 and tiers[15] == 3, "DINK tiers by landed: %s" % [tiers])
	# A locked shot has no tier.
	var locked: Dictionary = ShotBook.apply({}, _match({"ROLL_VOLLEY": _landed(9)})).progress
	_check(int(locked.shots.ROLL_VOLLEY.tier) == 0 and not locked.shots.ROLL_VOLLEY.unlocked, "9 landed: still locked, no tier")


func _unlocks() -> void:
	# By matches: 10 landed across games.
	var p: Dictionary = ShotBook.apply({}, _match({"ROLL": _landed(4)})).progress
	_check(not p.shots.ROLL_VOLLEY.unlocked, "4 landed: locked")
	var r := ShotBook.apply(p, _match({"ROLL_VOLLEY": _landed(6)}))
	var st: Dictionary = r.progress.shots.ROLL_VOLLEY
	_check(st.unlocked and st.by == "matches" and int(st.landed) == 10 and int(st.tier) == 1, "10 landed in matches: unlocked by matches, bronze %s" % [st])
	# Used without landing never unlocks.
	var used: Dictionary = ShotBook.apply({}, _match({"FLICK": {"used": 40, "perfect": 20, "landed": 0}})).progress
	_check(not used.shots.FLICK.unlocked, "used and PERFECT without landing: locked")
	# By trial.
	r = ShotBook.apply({}, {"event": {"kind": "trial_passed", "shot": "PUSH_DINK"}})
	st = r.progress.shots.PUSH_DINK
	_check(st.unlocked and st.by == "trial" and int(st.landed) == 0 and int(st.tier) == 0, "trial passed: unlocked by trial %s" % [st])
	_check(r.rewards.size() == 1 and r.rewards[0].kind == "shot", "trial unlock gives one new-shot reward")
	var again := ShotBook.apply(r.progress, {"event": {"kind": "trial_passed", "shot": "PUSH_DINK"}})
	_check(again.rewards.is_empty() and again.progress.shots.PUSH_DINK.by == "trial", "a second pass: no reward")
	# No trial, no trial unlock; hidden and basic ignore trials.
	for k in ["RESET", "ERNE", "DINK", "NOPE"]:
		var t := ShotBook.apply({}, {"event": {"kind": "trial_passed", "shot": k}})
		_check(t.rewards.is_empty() and not (t.progress.shots as Dictionary).has(k), "trial_passed %s changes nothing" % k)
	_check(ShotBook.apply({}, {"event": {"kind": "other", "shot": "PUSH_DINK"}}).rewards.is_empty(), "other event kinds ignored")
	# Hidden: the first landed.
	r = ShotBook.apply({}, _match({"ERNE": {"used": 3, "perfect": 0, "landed": 0}}))
	_check(not r.progress.shots.ERNE.unlocked and r.rewards.is_empty(), "hidden used but not landed: locked")
	r = ShotBook.apply(r.progress, _match({"ERNE": _landed(1)}))
	_check(r.progress.shots.ERNE.unlocked and r.progress.shots.ERNE.by == "matches", "hidden: unlocked by the first landed")
	_check(r.rewards.size() == 1 and r.rewards[0].line == ShotBook.WORDS.reward_hidden_line and r.rewards[0].title == ShotNames.display("ERNE"),
		"hidden reward names the shot: %s" % [r.rewards])
	# Summaries that do not count.
	for extra in [{"mode": "practice"}, {"mode": "lesson"}, {"left_early": true}]:
		var n := ShotBook.apply({}, _match({"DINK": _landed(20), "ERNE": _landed(1)}, extra))
		_check((n.progress.shots as Dictionary).is_empty() and n.rewards.is_empty(), "summary %s: nothing counts" % [extra])
	var rated_left := ShotBook.apply({}, _match({"DINK": _landed(3)}, {"rated": true, "left_early": true}))
	_check(int(rated_left.progress.shots.DINK.landed) == 3, "a rated game left early still counts (ProgressBook's rule)")
	var bare := ShotBook.apply({}, {"summary": {"shots": {"DINK": _landed(2)}}})
	_check(int(bare.progress.shots.DINK.landed) == 2, "a summary with only shots counts")
	# Input untouched; other sections kept.
	var src := {"version": 1, "records": {"games": 3}, "shots": {"DINK": {"landed": 2}}, "seen": {"other": [1]}}
	var copy := src.duplicate(true)
	var kept: Dictionary = ShotBook.apply(src, _match({"DINK": _landed(1), "ERNE": _landed(1)})).progress
	_check(src.hash() == copy.hash(), "apply does not change the progress passed in")
	_check(kept.records.games == 3 and kept.version == 1 and kept.seen.other == [1] and int(kept.shots.DINK.landed) == 3,
		"other sections and seen keys kept")
	# Bad input does not crash.
	var junk := ShotBook.apply({"shots": "x", "seen": 4}, {"summary": {"shots": {"DINK": "x", "ERNE": {"landed": -5}}}, "event": 3})
	_check(junk.rewards.is_empty() and int(junk.progress.shots.ERNE.landed) == 0, "junk input: empty, no reward")


func _rewards_and_seen() -> void:
	# A new shot reaching bronze in the same game: one reward, the unlock, big.
	var r := ShotBook.apply({}, _match({"PUNCH": _landed(12), "DINK": _landed(10)}))
	var kinds: Array = r.rewards.map(func(x): return [x.kind, x.id, x.big])
	_check(kinds == [["shot_tier", "DINK", false], ["shot", "PUNCH", true]],
		"rewards in book order: DINK bronze toast, PUNCH new shot full screen %s" % [kinds])
	var punch: Dictionary = r.rewards[1]
	_check(punch.title == "PUNCH VOLLEY" and int(punch.tier) == 1 and punch.line == ShotBook.WORDS.reward_line, "new-shot reward fields %s" % [punch])
	var dink: Dictionary = r.rewards[0]
	_check(int(dink.tier) == 1 and dink.title == "Bronze: DINK" and dink.line == "Bronze badge: 10 landed", "tier reward fields %s" % [dink])
	_check(r.progress.seen.shots == ["PUNCH"], "seen list holds the new shot only (basics are never new) %s" % [r.progress.seen.shots])
	# Silver toast, gold big.
	var p: Dictionary = r.progress
	r = ShotBook.apply(p, _match({"PUNCH": _landed(40)}))
	_check(r.rewards.size() == 1 and r.rewards[0].kind == "shot_tier" and int(r.rewards[0].tier) == 2 and not r.rewards[0].big, "silver: a toast %s" % [r.rewards])
	r = ShotBook.apply(r.progress, _match({"PUNCH": _landed(100)}))
	_check(r.rewards.size() == 1 and int(r.rewards[0].tier) == 3 and r.rewards[0].big, "gold: big %s" % [r.rewards])
	r = ShotBook.apply(r.progress, _match({"PUNCH": _landed(100)}))
	_check(r.rewards.is_empty(), "past gold: nothing")
	# Seen: no duplicates, appended after existing ones.
	var s := ShotBook.apply({"seen": {"shots": ["ERNE"]}}, _match({"ERNE": _landed(1), "FLICK": _landed(10)}))
	_check(s.progress.seen.shots == ["ERNE", "FLICK"], "seen keeps ERNE once, adds FLICK %s" % [s.progress.seen.shots])


func _views() -> void:
	var v := ShotBook.view({})
	_check(v.basics.size() == 8 and v.open.is_empty() and v.hidden.size() == 6 and v.locked.size() == 41 - 14,
		"fresh view: 8 basics, no open, 27 locked, 6 hidden")
	var fields := ["key", "name", "tier", "tier_word", "used", "perfect", "landed", "progress_text", "trial", "demo", "new"]
	var missing: Array = []
	for list in v.values():
		for row in list:
			for f in fields:
				if not (row as Dictionary).has(f): missing.append("%s.%s" % [row.key, f])
	_check(missing.is_empty(), "every row has the brief's fields %s" % [missing])
	var hid: Dictionary = v.hidden[0]
	_check(hid.name == "???" and hid.progress_text == hid.hint and hid.hint != "", "hidden row: ??? with its hint")
	var p: Dictionary = ShotBook.apply({}, _match({"ROLL_VOLLEY": _landed(4), "RESET": _landed(3), "BERT": _landed(1), "DINK": _landed(12)})).progress
	v = ShotBook.view(p)
	var by_key := {}
	for list in v: for row in v[list]: by_key[row.key] = [list, row]
	_check(by_key.ROLL_VOLLEY[1].progress_text == "Trial, or 4 of 10 in matches", "locked with a trial: '%s'" % by_key.ROLL_VOLLEY[1].progress_text)
	_check(by_key.RESET[1].progress_text == "3 of 10 in matches", "locked without a trial: '%s'" % by_key.RESET[1].progress_text)
	_check(by_key.BERT[0] == "open" and by_key.BERT[1].name == "BERT" and by_key.BERT[1].new, "found hidden shot moves to open, named, NEW")
	_check(by_key.DINK[1].tier == 1 and by_key.DINK[1].tier_word == "Bronze" and by_key.DINK[1].progress_text == "12 of 50 landed for silver",
		"basic with bronze: '%s'" % by_key.DINK[1].progress_text)
	_check(by_key.SERVE[1].progress_text == "0 of 10 landed for bronze" and not by_key.SERVE[1].new, "basic at zero")
	_check(v.hidden.size() == 5 and v.open.size() == 1, "one hidden found: 5 hidden left, 1 open")


func _withheld() -> void:
	var fresh := ShotBook.withheld_styles({})
	var expect: Array = []
	for k in ShotBook.ENTRIES:
		var e := ShotBook.entry(k)
		if e.style and e.group != ShotBook.BASIC: expect.append(k)
	_check(fresh == expect and not fresh.is_empty(), "fresh: every non-basic pose-file style is withheld (%d)" % fresh.size())
	var not_styles: Array = fresh.filter(func(k): return not ShotStyle.STYLES.has(k) or int(ShotStyle.STYLES[k][0]) < 0)
	_check(not_styles.is_empty(), "every withheld key is a ShotStyle pose-file key %s" % [not_styles])
	for b in ["SERVE", "RETURN", "DINK", "DRIVE", "DROP", "VOLLEY", "LOB", "SMASH", "DROP_SHOT", "OVERHEAD_SMASH"]:
		_check(not fresh.has(b), "basics never withheld: %s" % b)
	_check(fresh.has("ATP") and fresh.has("SCORPION") and not fresh.has("ERNE") and not fresh.has("TWEENER"),
		"hidden pose-file styles withheld; name-only and non-style ones not")
	var p: Dictionary = ShotBook.apply({}, _match({"ROLL_VOLLEY": _landed(10), "ATP": _landed(1)})).progress
	p = ShotBook.apply(p, {"event": {"kind": "trial_passed", "shot": "PUSH_DINK"}}).progress
	var after := ShotBook.withheld_styles(p)
	_check(not after.has("ROLL_VOLLEY") and not after.has("ATP") and not after.has("PUSH_DINK") and after.size() == fresh.size() - 3,
		"unlocked styles are not withheld")
	_check(RuntimePolicy.pin_settings, "run with --pin-settings (header)")
	_check(ShotBook.withheld_now() == ShotBook.withheld_styles(ProgressBook.empty()) and ShotBook.withheld_now() == fresh,
		"withheld_now under --pin-settings is the fresh list")


func _source() -> void:
	var text := FileAccess.get_file_as_string("res://scripts/progress/shot_book.gd")
	_check(not text.contains("\nclass_name") and not text.begins_with("class_name"), "no class_name")
	_check(not text.contains("print(") and not text.contains("FileAccess") and not text.contains("HTTP"), "no print, no file access, no network")
	_check(not text.contains(Brand.NAME), "the rating's name is not written here")
