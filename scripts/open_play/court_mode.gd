extends RefCounted
## Rec / Rated court rules (docs/NORTH_STAR.md "Rules (Recommended)", Stage 3 of
## docs/GAME_INTERFACE_UPDATE.md). No class_name: preload by path.
##
## Rec (Casual) is the player's own settings: nothing is overridden.
## Rated is Real speed with one fixed help for every rated player: each pin below becomes a
## session override on /root/Settings (scripts/ui/settings.gd), so get_value returns it,
## the Settings panel shows the row disabled ("Set by the Rated court"), and nothing reaches
## settings.cfg. game.gd applies it from the lineup's top-level "rated" and clears it when
## the match leaves the tree.

## Every Rated pin, in one place. Only real assists are pinned; the ball shadow and the
## timing grade stay (they are not settings).
const RATED_PINS := {
	"gameplay.ai_skill_per_player": true,   # each AI plays its own level; your help is assist_level below
	"gameplay.aim_speed": 1,                # Real speed: no aim slow motion
	"gameplay.assist_level": 2,             # Normal timing help (today's Medium), the same for every rated player
	"gameplay.reaction_button": false,      # the Reaction Hit Button is a Casual help
	"gameplay.movement_guide": false,       # MOVE / TIGHT / NO TIME ring
	"gameplay.execution_accuracy": 1,       # realistic execution (no perfect training)
	"gameplay.stamina_tips": false,         # coaching tips
	"gameplay.reaction_delay": 0.0,         # no extra delay for the AI: a slowed opponent is a hidden help
	"video.focus_preview": false,           # the estimated shot arc and landing preview while aiming
}

static func _settings() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if not loop is SceneTree: return null
	return (loop as SceneTree).root.get_node_or_null("Settings")

## Rated: every pin becomes a session override. Rec: the overrides are cleared.
static func apply(rated: bool) -> void:
	if not rated:
		clear()
		return
	var s: Node = _settings()
	if s == null or not s.has_method("set_session_override"): return
	for key in RATED_PINS: s.set_session_override(key, RATED_PINS[key])

## Removes the Rated pins (only the court's own keys; other overrides are left alone).
static func clear() -> void:
	var s: Node = _settings()
	if s == null or not s.has_method("clear_session_override"): return
	for key in RATED_PINS: s.clear_session_override(key)

## True while every Rated pin is in effect.
static func rated_active() -> bool:
	var s: Node = _settings()
	if s == null or not s.has_method("has_session_override"): return false
	for key in RATED_PINS:
		if not s.has_session_override(key): return false
	return true
