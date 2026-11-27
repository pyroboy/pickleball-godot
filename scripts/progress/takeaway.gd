extends RefCounted
## The result screen's one takeaway (docs/NORTH_STAR.md "Result screen"): it names a visible
## cause from the player's OWN misses (the stamp words of scripts/shot_execution_error.gd
## `mishit` and scripts/point_ending.gd), or the timing share, else a neutral line. Never says
## "forced", never blames the partner or luck. Every line is in WORDS. No class_name.

## Causes in tie-break order (the first wins a tie).
const CAUSES := ["EARLY", "LATE", "MOVING", "TOO LOW TO DRIVE", "LOW STAMINA", "NET", "OUT"]
## Ending words that mean OUT (point_ending.gd "where" line).
const OUT_WORDS := ["OUT", "LONG", "WIDE", "JUST OUT", "JUST LONG", "JUST WIDE"]
const ON_TIME := ["PERFECT", "GOOD"]
const OFF_TIME := ["EARLY", "LATE"]
## A cause is named only with at least this many misses of it.
const MIN_MISSES := 1
## With no misses: name the timing when at least this many timing reads...
const MIN_READS := 4
## ...and say it was good from this share on time, or name early / late below LOW_SHARE.
const GOOD_SHARE := 0.7
const LOW_SHARE := 0.5

const TIMING_ON := "TIMING_ON"
const NEUTRAL := ""

const WORDS := {
	"EARLY": "Most of your misses came from swinging early. Let the ball come to you.",
	"LATE": "Most of your misses came from swinging late. Start your swing a touch sooner.",
	"MOVING": "Most of your misses came while you were still moving. Get set before you hit.",
	"TOO LOW TO DRIVE": "Most of your misses were drives from too low. Dink or drop the low balls.",
	"LOW STAMINA": "Most of your misses came on low stamina. Pick your rushes to keep some in the tank.",
	"NET": "Most of your misses went into the net. Give the low balls more lift.",
	"OUT": "Most of your misses went out. Take a little pace off near the lines.",
	"TIMING_ON": "Your timing was on for most shots. Keep that rhythm.",
	"TIMING_EARLY": "Most of your swings were early. Let the ball come to you.",
	"TIMING_LATE": "Most of your swings were late. Start your swing a touch sooner.",
	"": "No pattern in your misses this game. Keep playing your game.",
}


## `summary`: {misses: {cause: n}, timing: {word: n}} (other keys ignored). Returns {cause, text}.
static func pick(summary: Dictionary) -> Dictionary:
	var misses := _miss_counts(summary.get("misses", {}))
	var top := NEUTRAL
	var top_n := 0
	for cause in CAUSES:
		if int(misses.get(cause, 0)) > top_n:
			top = cause
			top_n = int(misses[cause])
	if top_n >= MIN_MISSES:
		return _line(top)
	var timing: Variant = summary.get("timing", {})
	var on := 0
	var early := 0
	var late := 0
	if typeof(timing) == TYPE_DICTIONARY:
		for word in timing:
			var n := maxi(0, int(timing[word]))
			var w := str(word).to_upper()
			if ON_TIME.has(w): on += n
			elif w == "EARLY": early += n
			elif w == "LATE": late += n
	var reads := on + early + late
	if reads >= MIN_READS:
		var share := float(on) / float(reads)
		if share >= GOOD_SHARE:
			return _line(TIMING_ON)
		if share < LOW_SHARE:
			return _line("EARLY", "TIMING_EARLY") if early >= late else _line("LATE", "TIMING_LATE")
	return _line(NEUTRAL)


static func _line(cause: String, key: String = "-") -> Dictionary:
	return {"cause": cause, "text": str(WORDS[cause if key == "-" else key])}


static func _miss_counts(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for key in raw:
		var w := str(key).to_upper().strip_edges()
		if OUT_WORDS.has(w):
			w = "OUT"
		if CAUSES.has(w):
			out[w] = int(out.get(w, 0)) + maxi(0, int(raw[key]))
	return out
