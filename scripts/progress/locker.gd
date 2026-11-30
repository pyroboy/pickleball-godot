extends RefCounted
## The Locker (docs/GAME_INTERFACE_UPDATE.md, Screens row 11; rule 10 "Looks only"): three
## slots, character, paddle and colour; each item opens at a Level and can then be equipped.
## No class_name: preload by path. Static functions only, no nodes, nothing ticks.
##
## Looks only. Nothing here reads or writes anything that changes play: the character is the
## card atlas the human wears (pixel_card_rig.gd `_pick_profile`, Settings "video.player_profile"),
## the paddle is a face design (paddle_skin.gd `_pick_design`, Settings "video.paddle"; the
## regulation outline never changes), and the colour is your own colour on the screens (the
## player card frame, your YOU row on the court board, the result card frame). It never
## recolours a player on court: the team colour (atlas per team plus accents) always shows, and
## the ball stays plain neon.
##
## Saved in the save store (PlayerProfile.get_value / set_value "locker", profile.json with its
## version, backup and checksum):
##   {"version": 1, "character": "", "paddle": "", "colour": "", "seen_level": 1, "starter": ""}
## "" in a slot = nothing equipped = today's behaviour (a free look picked at random, the look's
## own paddle, the blue information colour). "starter" (Stage 5, Name and look): the look picked
## on first launch, open from Level 1 whatever its Level ("" = none; older saves read as "").

const PlayerProfile := preload("res://scripts/player_profile.gd")
const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")

const KEY := "locker"
const VERSION := 1
const SLOTS := ["character", "paddle", "colour"]
const CARDS_META := "res://assets/pixel_cards/cards_meta.json"
## The paddle designs paddle_skin.gd draws (read as data here: paddle_skin.gd names the Settings
## autoload, which a tool script's preloads cannot compile against).
const PADDLES := "res://data/paddles.json"
## The Settings keys the game already reads for the human's look (character and paddle only).
const SETTING_KEYS := {"character": "video.player_profile", "paddle": "video.paddle"}

## The Level each item opens at, all in one place. Two of each slot at Level 1, so a new player
## has a choice; the rest spread up to Level 12. Order inside a slot = the order shown.
## Each Level-1 character's own paddle is open at Level 1 too (ace: raw_carbon, rookie: lilac_print).
const OPENS_AT := {
	"character": {"rookie": 1, "ace": 1, "speedster": 3, "veteran": 6, "sunny": 7, "power": 9, "bruiser": 12},
	"paddle": {"lilac_print": 1, "raw_carbon": 1, "walnut": 2, "sunset_fade": 5, "graphite_red": 8, "ember_edge": 11},
	"colour": {"sky": 1, "violet": 1, "rose": 4, "sand": 7, "silver": 10, "indigo": 12},
}

## Your own colour on the screens: none is a team colour (pixel_card_rig.gd ACCENT_DISPLAY,
## UiTheme.TEAM_BLUE / TEAM_RED) or the ball's neon (d2ee2c); tools/locker_tests.gd checks it.
## "sky" is UiTheme.BLUE, the colour used when nothing is equipped.
const COLOURS := [
	{"id": "sky", "word": "Sky", "color": Color("84ceff")},
	{"id": "violet", "word": "Violet", "color": Color("b48cff")},
	{"id": "rose", "word": "Rose", "color": Color("ff8fc8")},
	{"id": "sand", "word": "Sand", "color": Color("e6cf9a")},
	{"id": "silver", "word": "Silver", "color": Color("c8d0d8")},
	{"id": "indigo", "word": "Indigo", "color": Color("7a7cff")},
]
const DEFAULT_COLOUR := "sky"

static var _look_names: Dictionary = {}
static var _paddles: Dictionary = {}


## data/paddles.json "designs" (the same file paddle_skin.gd reads), cached.
static func paddle_designs() -> Dictionary:
	if _paddles.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PADDLES))
		var d: Variant = parsed.get("designs", {}) if parsed is Dictionary else {}
		_paddles = d if d is Dictionary else {}
	return _paddles


static func fresh() -> Dictionary:
	return {"version": VERSION, "character": "", "paddle": "", "colour": "", "seen_level": 1, "starter": ""}


## The saved state, filled out with defaults (never null, never a missing key).
static func state() -> Dictionary:
	var out := fresh()
	var saved: Variant = PlayerProfile.get_value(KEY, {})
	if saved is Dictionary:
		for k in out:
			if saved.has(k) and typeof(saved[k]) == typeof(out[k]): out[k] = saved[k]
		if saved.has("seen_level") and (typeof(saved.seen_level) == TYPE_FLOAT): out.seen_level = int(saved.seen_level)
	out.seen_level = maxi(1, int(out.seen_level))
	for slot in SLOTS:
		if not _known(slot, str(out[slot])): out[slot] = ""
	if not _known("character", str(out.starter)): out.starter = ""
	return out


static func _save(s: Dictionary) -> void:
	PlayerProfile.set_value(KEY, s)


# --- Items ------------------------------------------------------------------------------------

## Every item of a slot in show order: {id, name, open, opens_at, equipped}.
static func items(slot: String, level: int) -> Array:
	var out: Array = []
	if not OPENS_AT.has(slot): return out
	var on := equipped_id(slot)
	var first := starter() if slot == "character" else ""
	for id: String in OPENS_AT[slot]:
		if not _exists(slot, id): continue
		var at := int(OPENS_AT[slot][id])
		out.append({"id": id, "name": item_name(slot, id), "open": level >= at or id == first, "opens_at": at, "equipped": id == on})
	return out


## The id in effect for a slot: the saved one, and for the colour "sky" when none is saved.
static func equipped_id(slot: String) -> String:
	var id := str(state().get(slot, ""))
	if id.is_empty() and slot == "colour": return DEFAULT_COLOUR
	return id


static func opens_at(slot: String, id: String) -> int:
	return int(OPENS_AT.get(slot, {}).get(id, 0))


static func is_open(slot: String, id: String, level: int) -> bool:
	if not _known(slot, id) or id.is_empty(): return false
	return level >= opens_at(slot, id) or (slot == "character" and id == starter())


## The look picked on first launch ("" when none).
static func starter() -> String:
	return str(state().starter)


## Name and look (first launch): makes `id` the starter look, open from Level 1, equips it and
## mirrors it to Settings. Looks only. Refuses an unknown look (returns false, writes nothing).
static func set_starter(id: String) -> bool:
	if id.is_empty() or not _known("character", id): return false
	var s := state()
	if str(s.starter) != id or str(s.character) != id:
		s.starter = id
		s.character = id
		_save(s)
	apply_to_settings()
	return true


static func item_name(slot: String, id: String) -> String:
	match slot:
		"character":
			if _look_names.is_empty():
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARDS_META))
				var profiles: Dictionary = parsed.get("profiles", {}) if parsed is Dictionary else {}
				for k in profiles: _look_names[k] = str(profiles[k].get("name", str(k).capitalize()))
			return str(_look_names.get(id, id.capitalize()))
		"paddle":
			return str(paddle_designs().get(id, {}).get("name", id.capitalize()))
		"colour":
			for c in COLOURS:
				if c.id == id: return c.word
	return id.capitalize()


## The two colours that show a paddle design (face base and edge), for swatches.
static func paddle_colours(id: String) -> Array:
	var d: Dictionary = paddle_designs().get(id, {})
	return [Color(str(d.get("base", "#555555"))), Color(str(d.get("edge", "#222222")))]


static func colour_of(id: String) -> Color:
	for c in COLOURS:
		if c.id == id: return c.color
	return UiTheme.BLUE


## Your own colour on the screens (the equipped one, else UiTheme.BLUE).
static func colour() -> Color:
	var id := str(state().colour)
	return UiTheme.BLUE if id.is_empty() else colour_of(id)


static func _exists(slot: String, id: String) -> bool:
	match slot:
		"character":
			item_name(slot, id)
			return _look_names.has(id)
		"paddle":
			return paddle_designs().has(id)
		"colour":
			for c in COLOURS:
				if c.id == id: return true
	return false


## "" (nothing equipped) or an id this Locker knows and the game has.
static func _known(slot: String, id: String) -> bool:
	if id.is_empty(): return true
	return OPENS_AT.get(slot, {}).has(id) and _exists(slot, id)


# --- Equip ------------------------------------------------------------------------------------

## Equips an open item: saves it and mirrors character and paddle to Settings (only when the
## value differs). Refuses a locked or unknown id (returns false, writes nothing).
static func equip(slot: String, id: String, level: int) -> bool:
	if not SLOTS.has(slot) or not is_open(slot, id, level): return false
	var s := state()
	if str(s[slot]) != id:
		s[slot] = id
		_save(s)
	_mirror(slot, id)
	return true


## Re-mirrors the saved choice to Settings (at launch, or after a settings reset). Writes
## nothing when nothing is equipped or the value already matches.
static func apply_to_settings() -> void:
	var s := state()
	for slot in SETTING_KEYS:
		var id := str(s[slot])
		if not id.is_empty(): _mirror(slot, id)


static func _mirror(slot: String, id: String) -> void:
	if not SETTING_KEYS.has(slot) or id.is_empty(): return
	var settings := _settings()
	if settings == null: return
	if str(settings.get_value(SETTING_KEYS[slot], "")) != id:
		settings.set_value(SETTING_KEYS[slot], id)


static func _settings() -> Node:
	var loop := Engine.get_main_loop()
	if not loop is SceneTree: return null
	return (loop as SceneTree).root.get_node_or_null("Settings")


# --- New looks --------------------------------------------------------------------------------

## Items opened above the last Level the Locker was seen at, up to `level`: [{slot, id, name, opens_at}].
static func new_looks(level: int) -> Array:
	var seen := int(state().seen_level)
	var first := starter()
	var out: Array = []
	for slot in SLOTS:
		for it in items(slot, level):
			if slot == "character" and it.id == first: continue   # open since the first launch
			if it.opens_at > seen and it.opens_at <= level:
				out.append({"slot": slot, "id": it.id, "name": it.name, "opens_at": it.opens_at})
	return out


## The Locker was shown at `level`: its new looks are no longer new (saves only on a change).
static func mark_seen(level: int) -> void:
	var s := state()
	if level > int(s.seen_level):
		s.seen_level = level
		_save(s)


## The next `count` openings above `level`, in Level order: [{slot, id, name, opens_at}].
static func next_openings(level: int, count: int = 3) -> Array:
	var out: Array = []
	for slot in SLOTS:
		for it in items(slot, level):
			if not it.open: out.append({"slot": slot, "id": it.id, "name": it.name, "opens_at": it.opens_at})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.opens_at != b.opens_at: return a.opens_at < b.opens_at
		return SLOTS.find(a.slot) < SLOTS.find(b.slot))
	return out.slice(0, count)
