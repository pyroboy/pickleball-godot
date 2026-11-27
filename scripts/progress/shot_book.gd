extends RefCounted
## The Shot book (docs/GAME_INTERFACE_UPDATE.md Stage 4, Screens rows 8 and 9): which named shots
## the player has, how often they used, timed PERFECT and landed each one in matches, their badge
## tier, and how a locked shot opens (a trial, or landing it in matches). Pure logic on plain
## Dictionaries: no file I/O except withheld_now(), no clock, no game.gd. No class_name: preload
## by path.
##
## Rule 10 (looks only): nothing here changes how a shot flies. Badge tiers only change how the
## shot's chip looks. Unlocking can never make a player stronger than today's default: with the
## lock switch off (the default) every shot already plays; withheld_styles() is only read by the
## lock runtime (package s4-trials-locks) when that switch is on.
##
## PROGRESS SECTIONS read and written here (a missing section is empty):
##   progress.shots = {book_key: {used, perfect, landed: int, unlocked: bool,
##                                by: "" | "trial" | "matches", tier: 0..3}}
##   progress.seen.shots = [book keys newly unlocked and not yet seen]   (the host removes a key
##                                                                        once its detail is opened)
## CTX (what ProgressService hands every rule):
##   ctx.summary.shots = {raw_key: {used, perfect, landed}}   raw_key: a ShotNames.classify output
##                       (shot_names.gd NAMES keys or shot_style.gd STYLES keys) or a withheld
##                       style key; ALIASES fold raw keys into book keys, IGNORED are dropped.
##   ctx.event = {"kind": "trial_passed", "shot": key}        a passed trial unlocks that shot.

const ShotNames := preload("res://scripts/shot_names.gd")
const ShotStyle := preload("res://scripts/shot_style.gd")
const ProgressBook := preload("res://scripts/progress/progress_book.gd")
const PlayerProfile := preload("res://scripts/player_profile.gd")
const RuntimePolicy := preload("res://scripts/runtime_policy.gd")

const BASIC := "basic"
const OPEN := "open"
const HIDDEN := "hidden"

## Every number in one place.
## Badge tiers by landed in matches: bronze, silver, gold.
const TIER_LANDED := [10, 50, 150]
## An open-able shot unlocks after this many landed in matches.
const UNLOCK_LANDED := 10
## A trial is passed by landing this many of the shot in its drill (the trial runtime reads it).
const TRIAL_LANDED := 5
## A hidden shot unlocks with the first one landed in a match.
const HIDDEN_LANDED := 1
const GOLD_TIER := 3

## Every word the model makes (the screens keep their own WORDS).
const WORDS := {
	"hidden_name": "???",
	"tiers": ["No badge", "Bronze", "Silver", "Gold"],
	"locked_trial": "Trial, or %d of %d in matches",
	"locked_matches": "%d of %d in matches",
	"next_tier": "%d of %d landed for %s",
	"top_tier": "Gold: %d landed",
	"basic_open": "Always open",
	"reward_line": "New shot in your Shot book",
	"reward_hidden_line": "You found a hidden shot",
	"tier_title": "%s: %s",
	"tier_line": "%s badge: %d landed",
}

## Book entries in the order the book lists them. key -> [group, trial drill mode or "", hint].
## Trial drills are practice_launcher.gd start_drill modes (DINK, HANDS, DRIVE, RETURN, SERVE);
## a hint is plain words for a hidden shot. Name, demo and style are derived (entry()).
const ENTRIES := {
	# Basics: always open.
	"SERVE": [BASIC, "SERVE", ""],
	"RETURN": [BASIC, "RETURN", ""],
	"DINK": [BASIC, "DINK", ""],
	"DRIVE": [BASIC, "DRIVE", ""],
	"DROP": [BASIC, "", ""],
	"VOLLEY": [BASIC, "HANDS", ""],
	"LOB": [BASIC, "", ""],
	"SMASH": [BASIC, "", ""],
	# Open-able: by trial, or UNLOCK_LANDED landed in matches.
	"DEEP_RETURN": [OPEN, "RETURN", ""],
	"CHIP_RETURN": [OPEN, "RETURN", ""],
	"PUSH_DINK": [OPEN, "DINK", ""],
	"LIFT_DINK": [OPEN, "DINK", ""],
	"ROLL_DINK": [OPEN, "DINK", ""],
	"SLICE_DINK": [OPEN, "DINK", ""],
	"TWOEY_DINK": [OPEN, "DINK", ""],
	"DINK_VOLLEY": [OPEN, "DINK", ""],
	"FLICK": [OPEN, "DINK", ""],
	"RESET": [OPEN, "", ""],
	"DRIP": [OPEN, "", ""],
	"HALF_VOLLEY": [OPEN, "", ""],
	"PUNCH": [OPEN, "HANDS", ""],
	"BLOCK": [OPEN, "HANDS", ""],
	"COUNTER": [OPEN, "HANDS", ""],
	"SPEED_UP": [OPEN, "HANDS", ""],
	"ROLL_VOLLEY": [OPEN, "HANDS", ""],
	"DROP_VOLLEY": [OPEN, "HANDS", ""],
	"SWINGING_VOLLEY": [OPEN, "HANDS", ""],
	"CHICKEN_WING": [OPEN, "HANDS", ""],
	"TWOEY_DRIVE": [OPEN, "DRIVE", ""],
	"PASSING": [OPEN, "DRIVE", ""],
	"POACH": [OPEN, "", ""],
	"TOPSPIN_LOB": [OPEN, "", ""],
	"DEFENSIVE_LOB": [OPEN, "", ""],
	"SLICE_OVERHEAD": [OPEN, "", ""],
	"BACKHAND_OVERHEAD": [OPEN, "", ""],
	# Hidden: "???" with a hint until the first one lands in a match.
	"ERNE": [HIDDEN, "", "Jump the kitchen corner to volley"],
	"BERT": [HIDDEN, "", "Cross behind your partner and jump the far kitchen corner"],
	"ATP": [HIDDEN, "", "Send a wide ball around the net post, not over it"],
	"TWEENER": [HIDDEN, "", "Chase down a lob and hit it between your legs"],
	"BEHIND_THE_BACK": [HIDDEN, "", "Reach a ball behind your paddle-side hip"],
	"SCORPION": [HIDDEN, "", "Block a fast ball at head height with the paddle up and back"],
}

## Raw keys (classify outputs, style keys) that count for another book entry.
const ALIASES := {
	"ROLL": "ROLL_VOLLEY",
	"DROP_SHOT": "DROP",
	"OVERHEAD_SMASH": "SMASH",
	"THIRD_DROP": "DROP",
	"THIRD_DRIVE": "DRIVE",
}

## Raw keys that are not shots to collect (a miss, a scramble, an unnamed stroke).
const IGNORED := ["MISHIT", "JAMMED", "GROUNDSTROKE", "STRETCH", "DIVE"]

## Drills with an exchange demo (practice_launcher.gd EXCHANGE_MODES).
const DEMO_MODES := ["DINK", "HANDS"]


## The book entry for `key`: {key, name, group, hint, trial, demo, style}; {} for no entry.
static func entry(key: String) -> Dictionary:
	if not ENTRIES.has(key): return {}
	var e: Array = ENTRIES[key]
	var trial := str(e[1])
	return {"key": key, "name": ShotNames.display(key), "group": str(e[0]), "hint": str(e[2]),
		"trial": trial, "demo": DEMO_MODES.has(trial),
		"style": ShotStyle.STYLES.has(key) and int(ShotStyle.STYLES[key][0]) >= 0}


## The whole catalogue in book order: key -> entry().
static func catalogue() -> Dictionary:
	var out := {}
	for key in ENTRIES: out[key] = entry(key)
	return out


## The book key a raw key counts for; "" when it is not in the book.
static func entry_key(raw: String) -> String:
	var k := raw.strip_edges().to_upper()
	if IGNORED.has(k): return ""
	if ALIASES.has(k): k = ALIASES[k]
	return k if ENTRIES.has(k) else ""


## Badge tier (0..3) for a landed count.
static func tier_for(landed: int) -> int:
	var t := 0
	for need in TIER_LANDED:
		if landed >= int(need): t += 1
	return t


static func tier_word(tier: int) -> String:
	var w: Array = WORDS.tiers
	return str(w[clampi(tier, 0, w.size() - 1)])


## The stored state of one shot, with every field present.
static func _state(raw: Variant) -> Dictionary:
	var src: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var by := str(src.get("by", ""))
	return {"used": maxi(0, int(src.get("used", 0))), "perfect": maxi(0, int(src.get("perfect", 0))),
		"landed": maxi(0, int(src.get("landed", 0))), "unlocked": bool(src.get("unlocked", false)),
		"by": by if by in ["", "trial", "matches"] else "", "tier": clampi(int(src.get("tier", 0)), 0, GOLD_TIER)}


static func _shots(progress: Dictionary) -> Dictionary:
	var s: Variant = progress.get("shots", {})
	return s if typeof(s) == TYPE_DICTIONARY else {}


static func _seen(progress: Dictionary) -> Array:
	var seen: Variant = progress.get("seen", {})
	if typeof(seen) != TYPE_DICTIONARY: return []
	var list: Variant = (seen as Dictionary).get("shots", [])
	return list if typeof(list) == TYPE_ARRAY else []


static func is_unlocked(key: String, state: Dictionary) -> bool:
	return ENTRIES.has(key) and (str(ENTRIES[key][0]) == BASIC or bool(state.get("unlocked", false)))


## Whether a match summary's shots count (ProgressBook's rule: a finished game in one of its modes,
## or a rated game left early). A summary without a mode counts (the shots arrived on their own).
static func _summary_counts(summary: Dictionary) -> bool:
	if not summary.has("mode"): return true
	return ProgressBook.MODES.has(str(summary.mode)) and (bool(summary.get("rated", false)) or not bool(summary.get("left_early", false)))


## The rule ProgressService calls: one context into the book. The progress passed in is not
## changed. Returns {"progress", "rewards"}: a new shot is a big reward (full screen, plan rule 7),
## a tier up is a toast except gold. A shot that unlocks and reaches a tier in the same context
## gets one reward (the unlock), carrying its tier.
static func apply(progress: Dictionary, ctx: Dictionary) -> Dictionary:
	var p: Dictionary = (progress if typeof(progress) == TYPE_DICTIONARY else {}).duplicate(true)
	var shots: Dictionary = _shots(p).duplicate(true)
	var before := {}
	for key in shots: before[key] = _state(shots[key])
	var touched: Array = []
	# Match counts.
	var summary: Variant = ctx.get("summary", {})
	if typeof(summary) == TYPE_DICTIONARY and _summary_counts(summary):
		var raw_shots: Variant = (summary as Dictionary).get("shots", {})
		if typeof(raw_shots) == TYPE_DICTIONARY:
			for raw in raw_shots:
				var key := entry_key(str(raw))
				var counts: Variant = raw_shots[raw]
				if key == "" or typeof(counts) != TYPE_DICTIONARY: continue
				var st := _state(shots.get(key, {}))
				st.used += maxi(0, int(counts.get("used", 0)))
				st.perfect += maxi(0, int(counts.get("perfect", 0)))
				st.landed += maxi(0, int(counts.get("landed", 0)))
				var group := str(ENTRIES[key][0])
				if group == BASIC:
					st.unlocked = true
				elif not st.unlocked:
					var need := HIDDEN_LANDED if group == HIDDEN else UNLOCK_LANDED
					if st.landed >= need:
						st.unlocked = true
						st.by = "matches"
				shots[key] = st
				if not touched.has(key): touched.append(key)
	# A passed trial.
	var event: Variant = ctx.get("event", {})
	if typeof(event) == TYPE_DICTIONARY and str(event.get("kind", "")) == "trial_passed":
		var key := entry_key(str(event.get("shot", "")))
		if key != "" and str(ENTRIES[key][0]) == OPEN and str(ENTRIES[key][1]) != "":
			var st := _state(shots.get(key, {}))
			if not st.unlocked:
				st.unlocked = true
				st.by = "trial"
			shots[key] = st
			if not touched.has(key): touched.append(key)
	# Tiers and rewards, in book order.
	var rewards: Array = []
	var seen: Array = _seen(p).duplicate()
	for key in ENTRIES:
		if not touched.has(key): continue
		var st: Dictionary = shots[key]
		var old := _state(before.get(key, {}))
		var unlocked := is_unlocked(key, st)
		st.tier = maxi(int(old.tier), tier_for(int(st.landed)) if unlocked else 0)
		var e := entry(key)
		if str(e.group) != BASIC and st.unlocked and not old.unlocked:
			rewards.append({"kind": "shot", "id": key, "big": true, "title": e.name, "tier": int(st.tier),
				"line": WORDS.reward_hidden_line if str(e.group) == HIDDEN else WORDS.reward_line})
			if not seen.has(key): seen.append(key)
		elif int(st.tier) > int(old.tier):
			var word := tier_word(int(st.tier))
			rewards.append({"kind": "shot_tier", "id": key, "tier": int(st.tier), "big": int(st.tier) == GOLD_TIER,
				"title": WORDS.tier_title % [word, e.name], "line": WORDS.tier_line % [word, int(st.landed)]})
		shots[key] = st
	p["shots"] = shots
	var old_seen: Variant = p.get("seen", {})
	var seen_section: Dictionary = (old_seen as Dictionary).duplicate(true) if typeof(old_seen) == TYPE_DICTIONARY else {}
	seen_section["shots"] = seen
	p["seen"] = seen_section
	return {"progress": p, "rewards": rewards}


## What the Shot book shows: {"basics", "open", "locked", "hidden"}, each a list in book order of
## {key, name, group, hint, tier, tier_word, used, perfect, landed, progress_text, trial, demo,
## style, unlocked, by, new}. Unlocked hidden shots move to "open" with their real name; locked
## hidden ones show "???" and their hint.
static func view(progress: Dictionary) -> Dictionary:
	var src: Dictionary = progress if typeof(progress) == TYPE_DICTIONARY else {}
	var shots := _shots(src)
	var seen := _seen(src)
	var out := {"basics": [], "open": [], "locked": [], "hidden": []}
	for key in ENTRIES:
		var e := entry(key)
		var st := _state(shots.get(key, {}))
		var unlocked := is_unlocked(key, st)
		var tier := maxi(int(st.tier), tier_for(int(st.landed))) if unlocked else 0
		var row := {"key": key, "name": e.name, "group": e.group, "hint": e.hint, "tier": tier,
			"tier_word": tier_word(tier), "used": st.used, "perfect": st.perfect, "landed": st.landed,
			"trial": e.trial, "demo": e.demo, "style": e.style, "unlocked": unlocked,
			"by": st.by, "new": seen.has(key)}
		row["progress_text"] = progress_text(row)
		var list := "basics" if str(e.group) == BASIC else ("open" if unlocked else ("hidden" if str(e.group) == HIDDEN else "locked"))
		if list == "hidden": row.name = WORDS.hidden_name
		out[list].append(row)
	return out


## One line for a row: how a locked shot opens, or how far an open shot is from its next tier.
static func progress_text(row: Dictionary) -> String:
	var landed := int(row.get("landed", 0))
	if not bool(row.get("unlocked", false)):
		if str(row.get("group", "")) == HIDDEN: return str(row.get("hint", ""))
		var n := mini(landed, UNLOCK_LANDED)
		return WORDS.locked_trial % [n, UNLOCK_LANDED] if str(row.get("trial", "")) != "" else WORDS.locked_matches % [n, UNLOCK_LANDED]
	var tier := int(row.get("tier", 0))
	if tier >= GOLD_TIER: return WORDS.top_tier % landed
	return WORDS.next_tier % [landed, int(TIER_LANDED[tier]), tier_word(tier + 1).to_lower()]


## Style keys the game may withhold (pose-file styles not yet unlocked). Basics are never withheld.
static func withheld_styles(progress: Dictionary) -> Array:
	var shots := _shots(progress if typeof(progress) == TYPE_DICTIONARY else {})
	var out: Array = []
	for key in ENTRIES:
		var e := entry(key)
		if not bool(e.style) or str(e.group) == BASIC: continue
		if not is_unlocked(key, _state(shots.get(key, {}))): out.append(key)
	return out


## withheld_styles() of the player's saved progress, or of a fresh one under the bench or a pinned
## tool run (they must never depend on this Mac's profile).
static func withheld_now() -> Array:
	if RuntimePolicy.autoplay or RuntimePolicy.pin_settings:
		return withheld_styles(ProgressBook.empty())
	return withheld_styles(PlayerProfile.get_progress())
