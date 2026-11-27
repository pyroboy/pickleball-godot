extends RefCounted
## The App Store rating prompt (Stage 5; docs/NORTH_STAR.md "Rules": ask after a good moment, never
## after a loss). Apple's own prompt through an iOS plugin; the system decides whether it shows.
## Static API:
##   consider(won: bool, context: Dictionary = {}) -> bool   asks; true only when would_ask() == ""
##   would_ask(won: bool, context: Dictionary = {}) -> String "" or the reason it would not ask:
##     "loss"          never after a loss (even with a badge or a level-up)
##     "mode"          only context.mode in ASK_MODES (never a lesson, trial, practice or mid-match)
##     "first_session" founder.first_played is not older than this process
##     "cooldown"      last ask under COOLDOWN_DAYS ago, or MAX_PER_YEAR asks in the last 365 days
##     "no_backend"    no prompt on this device
##   context.now_unix (int) overrides the clock (tests).
## Asks are saved as PlayerProfile.set_value("review_prompt", {"version": 1, "asked": [unix, ...]}),
## only when a backend really asked. Caller: the result screen after its reveal, once per result.
## Callers: const RatingPrompt = preload("res://scripts/platform/rating_prompt.gd")

const PlayerProfile = preload("res://scripts/player_profile.gd")

const PLUGIN_SINGLETONS := ["PixelReview"]
const SAVE_KEY := "review_prompt"
const SAVE_VERSION := 1
const ASK_MODES := ["open_play", "tournament"]
const COOLDOWN_DAYS := 120
const MAX_PER_YEAR := 3
const DAY := 86400

static var _override: RefCounted = null

static func backend() -> RefCounted:
	if _override != null: return _override
	for name: String in PLUGIN_SINGLETONS:
		if Engine.has_singleton(name):
			return PluginBackend.new(Engine.get_singleton(name))
	return NoneBackend.new()

## Tests: a stand-in that counts requests (no prompt is shown).
static func use_standin() -> RefCounted:
	_override = StandinBackend.new()
	return _override

## Tests: a fake plugin object, bound exactly as the iOS singleton would be.
static func use_plugin_for_test(singleton: Object) -> void:
	_override = PluginBackend.new(singleton)

## Tests: the "no backend" case regardless of the device.
static func use_none() -> void:
	_override = NoneBackend.new()

static func clear_standin() -> void:
	_override = null

static func _now(context: Dictionary) -> int:
	return int(context.get("now_unix", int(Time.get_unix_time_from_system())))

## Saved ask times (unix seconds), oldest first.
static func asked_times() -> Array:
	var saved: Variant = PlayerProfile.get_value(SAVE_KEY, {})
	var out: Array = []
	if saved is Dictionary and saved.get("asked") is Array:
		for t: Variant in saved.asked: out.append(int(t))
	out.sort()
	return out

static func would_ask(won: bool, context: Dictionary = {}) -> String:
	if not won: return "loss"
	if str(context.get("mode", "")) not in ASK_MODES: return "mode"
	var now := _now(context)
	var process_start := now - int(Time.get_ticks_msec() / 1000.0)
	var founder: Dictionary = PlayerProfile.get_founder()
	if not founder.has("first_played") or int(founder.first_played) >= process_start: return "first_session"
	var times := asked_times()
	if not times.is_empty() and now - int(times[-1]) < COOLDOWN_DAYS * DAY: return "cooldown"
	var in_year := 0
	for t: int in times:
		if now - t < 365 * DAY: in_year += 1
	if in_year >= MAX_PER_YEAR: return "cooldown"
	if not backend().available(): return "no_backend"
	return ""

static func consider(won: bool, context: Dictionary = {}) -> bool:
	if would_ask(won, context) != "": return false
	if not bool(backend().request_review()): return false
	var times := asked_times()
	times.append(_now(context))
	PlayerProfile.set_value(SAVE_KEY, {"version": SAVE_VERSION, "asked": times})
	return true

class NoneBackend extends RefCounted:
	func kind() -> String: return "none"
	func available() -> bool: return false
	func request_review() -> bool: return false

class StandinBackend extends RefCounted:
	var requests := 0
	func kind() -> String: return "standin"
	func available() -> bool: return true
	func request_review() -> bool:
		requests += 1
		return true

## The iOS plugin. The singleton is expected to answer request_review() (SKStoreReviewController /
## AppStore.requestReview in the active window scene; returns at once). A missing method counts as
## "not there" instead of an error. Its return value is ignored: the call itself is the ask.
class PluginBackend extends RefCounted:
	var plugin: Object
	func _init(singleton: Object) -> void:
		plugin = singleton
	func kind() -> String: return "ios_plugin"
	func available() -> bool:
		return plugin != null and plugin.has_method("request_review")
	func request_review() -> bool:
		if not available(): return false
		plugin.call("request_review")
		return true
