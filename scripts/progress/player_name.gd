extends RefCounted
## The player's own name (Stage 5: first match "name and look", the share card). Saved in
## profile.json through PlayerProfile.get_value / set_value under KEY. The name never leaves the
## phone: Game Center uses its own alias, and Send report holds profile.json only when the player
## sends it. No moderation list (backlog).
## Callers: const PlayerName = preload("res://scripts/progress/player_name.gd")

const PlayerProfile = preload("res://scripts/player_profile.gd")

const KEY := "player_name"
const MAX_LENGTH := 12
## Punctuation a name may hold besides letters, digits and single spaces.
const PUNCTUATION := "-'._"

## Strips the ends, drops control characters and anything outside letters (A-Z, a-z and the
## Latin accented letters of Latin-1 and Latin Extended-A), digits, space and - ' . _, collapses
## inner runs of spaces to one, and cuts to MAX_LENGTH (ends stripped again after the cut).
static func sanitize(text: String) -> String:
	var kept := ""
	for i in text.length():
		var c := text.unicode_at(i)
		if c == 0x20 or _allowed(c): kept += String.chr(c)
	var out := ""
	var last_space := true   # drops leading spaces and collapses runs
	for i in kept.length():
		var ch := kept[i]
		if ch == " ":
			if last_space: continue
			last_space = true
		else:
			last_space = false
		out += ch
	out = out.strip_edges()
	if out.length() > MAX_LENGTH: out = out.left(MAX_LENGTH).strip_edges()
	return out

static func _allowed(c: int) -> bool:
	if (c >= 0x30 and c <= 0x39) or (c >= 0x41 and c <= 0x5A) or (c >= 0x61 and c <= 0x7A): return true
	if PUNCTUATION.contains(String.chr(c)): return true
	# Latin-1 letters (no multiplication or division sign) and Latin Extended-A.
	if c >= 0xC0 and c <= 0xFF and c != 0xD7 and c != 0xF7: return true
	return c >= 0x100 and c <= 0x17F

## The saved name ("" when none), sanitised again in case the file was edited by hand.
static func saved() -> String:
	var v: Variant = PlayerProfile.get_value(KEY, "")
	return sanitize(v) if v is String else ""

static func has_name() -> bool:
	return saved() != ""

## Stores sanitize(text) and returns it. Refuses a name that sanitises to "" and returns "";
## also returns "" when nothing could be saved (the bench, a tool run on the real profile).
static func save(text: String) -> String:
	var clean := sanitize(text)
	if clean == "": return ""
	PlayerProfile.set_value(KEY, clean)
	return clean if saved() == clean else ""

## The name to show: the saved one, else fallback.
static func shown(fallback: String = "You") -> String:
	var s := saved()
	return s if s != "" else fallback
