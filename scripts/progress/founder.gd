extends RefCounted
## The founder period (docs/NORTH_STAR.md "How it earns", founder's items; docs/GAME_INTERFACE_UPDATE.md
## Stage 5 "the founder period's end date announced"). Founder status comes from the first day
## played (PlayerProfile.get_founder().first_played), never from a code. The founder's items
## themselves are not built yet: this file only holds the end date and the words that announce it.
## Nothing is announced and nobody is a founder until a person sets END_DATE (hand-off).
## Static, no class_name: preload by path. Reads the local date; no clock elsewhere.

const PlayerProfile := preload("res://scripts/player_profile.gd")

## "YYYY-MM-DD", the last local day that counts. Empty: not set yet (a person sets it).
const END_DATE := ""
## Tests only: an end date used in place of END_DATE while not "" (screen tests show the card).
static var test_end_date := ""

## Every word the announcement uses, for a person to approve.
const WORDS := {
	"before": "Founder period: everyone who plays before %s keeps the founder's items.",
	"founder": "You are a founder: you played before %s, so the founder's items are yours for good.",
	"months": ["January", "February", "March", "April", "May", "June", "July", "August",
		"September", "October", "November", "December"],
	"date": "%s %d, %d",
}


## The end date in force: the test one, else END_DATE.
static func end_date() -> String:
	return test_end_date if test_end_date != "" else END_DATE


static func is_set(date: String = "") -> bool:
	return _valid(date if date != "" else end_date())


## True when the player's first local day played is on or before the end date (false while it
## is not set or before the first session). `first_played` (unix seconds) is read from the
## profile unless a test passes one.
static func is_founder(date: String = "", first_played: int = -1) -> bool:
	var end := date if date != "" else end_date()
	if not _valid(end): return false
	var t := first_played
	if t < 0:
		var rec: Dictionary = PlayerProfile.get_founder()
		if not rec.has("first_played"): return false
		t = int(rec.first_played)
	return local_date(t) <= end


## "" while the date is not set; on or before it the period's line; after it the founder line
## for founders and "" for everyone else. `today` is "YYYY-MM-DD" (local today when empty).
## `date` replaces the end date when given (tests).
static func announcement(today: String = "", date: String = "", first_played: int = -1) -> String:
	var end := date if date != "" else end_date()
	if not _valid(end): return ""
	var day := today if today != "" else Time.get_date_string_from_system()
	if day <= end: return WORDS.before % date_words(end)
	return WORDS.founder % date_words(end) if is_founder(end, first_played) else ""


## Local "YYYY-MM-DD" of a unix time.
static func local_date(unix: int) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0))
	return Time.get_date_string_from_unix_time(unix + bias * 60)


## "2027-03-01" -> "March 1, 2027".
static func date_words(date: String) -> String:
	var parts := date.split("-")
	var months: Array = WORDS.months
	return WORDS.date % [months[clampi(int(parts[1]) - 1, 0, 11)], int(parts[2]), int(parts[0])]


static func _valid(date: String) -> bool:
	var parts := date.split("-")
	if date.length() != 10 or parts.size() != 3: return false
	for p in parts:
		if not p.is_valid_int(): return false
	return int(parts[1]) >= 1 and int(parts[1]) <= 12 and int(parts[2]) >= 1 and int(parts[2]) <= 31
