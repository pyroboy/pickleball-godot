class_name PerfToggles
extends RefCounted
## Hidden switches for docs/PERFORMANCE_PLAN.md steps ("one build, several switches").
## Each optimisation reads its own static var on the hot path (no lookups per tick).
## true = the new, cheaper way; false = the old way, kept for A/B on the phone.
## Settings (developer section) writes them via set_toggle(); PerfMonitor logs active() into perf.jsonl.

static var single_physics_step: bool = true   # 0b(a): max_physics_steps_per_frame 2 -> 1
static var display_paced_30: bool = true      # 0b(b): 30 fps cap paced to the display refresh
static var human_plan_once: bool = true       # 1: human seat plans contact once per flight change
static var touch_on_change: bool = true       # 1: touch input works only when a touch changes
static var contact_idle_skip: bool = true     # 2: no contact / surface checks with no ball in play
static var contact_lean: bool = true          # 1b: contact authority / body snapshot reuse per-tick lookups
static var card_redraw_on_change: bool = true # 5: card parts redraw only when their pose changed
static var ai_plan_once: bool = true          # 5: AI plans once per ball
static var crowd_offscreen_skip: bool = true  # 5: crowd figures off screen skip their steps
static var material_prewarm: bool = true      # 5: match materials drawn once at load (no mid-rally shader compile)
static var env_bake_cache: bool = true        # 7: world background / shadow-mask bakes reused (title -> match)
static var pose_math_cache: bool = true       # 3: per-pose results reused (body-offset cap, drive swing keys); same values
static var swing_restore_light: bool = true   # 3: a follow-through restores body + paddle only; legs / arms solve once on the new pose
static var hand_turn_closed_form: bool = true # 3: 720 deg/s hand-turn limit from one blend, not a 6-step search
static var contact_sweep_share: bool = true   # 1b: per-tick contact snapshot keeps the pose object instead of copying it
static var nvz_once_per_tick: bool = true     # 1b: kitchen-feet state scanned once a tick (was 2-3 scans of the same rig)
static var grip_fit_once: bool = true         # 3: AI contact grip fitted once per plan, not every tick of the last 0.65 s
static var shot_solve_early_exit: bool = true # 3: drop-shot solver stops at 0.2 mm (the aimed solver's tolerance)
static var shot_presolve: bool = true         # 8 / worst tick: AI shot solved a few ticks before contact; the hit tick re-solves at that flight time only
static var native_math: bool = true           # 8: C++ versions of hot maths (ball flight steps, shot launch fitting) when the native library is in the build
static var card_tick_build: bool = true       # 5: player cards built once per physics tick; the shader blends between the last two ticks each frame
static var card_build_off_tick: bool = true   # 5: the per-tick card build waits for the frame after the tick's (the tick's own frame is the heaviest); that one frame continues the last tick's motion
static var ready_restore_skip: bool = true    # 3: a waiting AI's pose restore is skipped once the hand-turn limiter is done (0.35 s), not only when settled (0.85 s)
static var held_curve_prewarm: bool = true    # 1: your held-HIT curves built ahead while no ball is coming, not mid-rally on first use
static var simple_hand_shape: bool = true     # 3: the hand the ball can hit is one palm box (12 triangles), not the skinned 702-triangle hand with fingers; set when a match is built
static var simple_hands: bool = true          # 3: hands as posed (pixel cards draw them): no grip-roll fit, no wrist-limit / free-hand solve in rallies, wrist limits never block a hit
static var stroke_anchor_steps: bool = true  # footwork: a planted foot near its stroke stance is the anchor; the other foot catches up to it (one step makes the stance)
static var hold_continues_prepose: bool = true  # your HIT hold winds up from the pre-pose already on show, not from Ready again
static var stroke_stride_steps: bool = true  # footwork: travelling fast with a stroke pose on show, strides land in the stance's shape instead of the plain run cycle
static var stroke_human_steps: bool = true   # footwork: your own held shots plant into the stroke stance too
static var side_stretch: bool = true         # footwork: fast side moves spread the feet wider (lead foot reaches out, trail foot drags behind)
static var side_stretch_distance: bool = true  # footwork: the side stretch follows the sideways distance left to the move spot (off: sideways speed)
static var backpedal_lead: bool = true      # footwork: backpedalling, the feet land a little further back (weight over the feet)
static var side_reverse: bool = true        # footwork: side strides close the feet on a hard brake / reversal (no held splits)
static var side_no_limp: bool = true        # footwork: lunge, straight trail leg, drag and foot slide only on push-offs / last reaches; cruising strides close with a light step
static var side_strides_fast_only: bool = true   # footwork: side strides (long stride, trail push / drag) only on fast moves and wide reaches; slow side moves step normally
static var side_strides_fast: bool = true   # footwork: side moves up to 3 m/s keep the side strides (were handed to the running cycle at 1.65 m/s)
static var side_even_rhythm: bool = true    # footwork: side strides step at one even pace set by speed (lead and close alike), drag eased in
static var side_spread_cap: bool = true     # footwork: side strides: widest feet apart follows the moment (cruise 1.1-1.35, push-off 1.45, brake 0.9, last reach 1.45 m)
static var feet_and_knees: bool = true      # cards: moving, the lead toe turns toward the travel and knees push out over the toes (visual only)
static var side_lunge: bool = true          # cards: side strides drawn as a lunge (trail leg straight, lead leg bent; visual only)
static var feet_set_contact: bool = true   # footwork: both feet are down before your own contact: a step in the air lands 60 ms before it, no new step starts that cannot (was: one foot in the air at 65-89% of AI hits)
static var lunge_step: bool = true   # footwork: AI, ball wide or well in front at contact: the outside foot steps toward it before the hit and back after (lunge / dink step-in and step-out)
static var ai_stutter: bool = true   # footwork: AI's last 0.3 m to its spot before a hit: quick small adjustment steps (your held shots had them already)
static var retreat_drop_step: bool = true   # footwork: a retreat of over about 1.2 m opens the hips with a drop step and shuffles back side-on, facing the net again before contact (was: a long backpedal)
static var crossover_long: bool = true   # footwork: side moves with 2 m or more to go cross over and run, then shuffle into the plant (was: only after 4 m travelled)
static var braking_step: bool = true   # footwork: stopping from a run, the last steps land further ahead and the braking pose shows (Decel Plant never showed)
static var split_mini: bool = true   # cards: the split-step hop is smaller near the kitchen line (visual only)
static var serve_step_through: bool = true   # footwork: after the serve is hit the back foot steps through into the court, then the feet recover
static var split_real: bool = true          # cards: split step drawn by the research: up at the opponent's contact, down 150 ms later, feet landing wider; on the read the near foot pulls in under the body; a small dip when already moving (visual only; docs/FOOTWORK_RESEARCH.md)
static var feet_stay_planted: bool = true   # footwork: planted feet never slide or float; the long lunge stride only on a full-speed flick from planted feet or the last reach for a ball; every other step is lifted (docs/FOOTWORK_RESEARCH.md)
static var side_strides: bool = true         # footwork: side moves step as long lead strides, trail foot pushes / drags then closes (off: stance-shaped small steps)
static var stroke_stance_steps: bool = true  # footwork: while a stroke pose shows, shuffle steps and the run stop land in that pose's stance (Wind-up feet, then Contact feet)
## docs/FUN_PLAN.md (gameplay: each one A/B's with TOGGLES=name=0 on the bench)
static var short_ball_footwork: bool = true  # B1a: steps of 0.6 m or less are a quick lunge step (no split, short plant/load); forward steps after the bounce run at full speed; a press made while the stick moved still gets help once the stick rests
static var claim_travel_time: bool = true    # B1c: the AI partner counts your real footwork time (a ball you need a step for must leave you time to step); a ball you can't make is no longer "yours", so the partner may take it on your side
static var human_dink_fit: bool = true       # B5.1: your soft shots name their tactic, so the dink fit (timing-based net margin) reaches you as it does the AI; a touch shot released over 0.45 s early is a mistimed (EARLY) one
static var easy_patience_mono: bool = true   # B4.3: Easy tries low speed-ups no sooner and no more often than Medium (it used to start after 2 soft shots at 45%, Medium after 4 at 32%)

const NAMES: Array[String] = [
	"side_stretch", "side_stretch_distance", "feet_stay_planted", "split_real", "feet_set_contact", "lunge_step", "ai_stutter", "retreat_drop_step", "crossover_long", "braking_step", "split_mini", "serve_step_through", "side_strides", "side_lunge", "feet_and_knees", "backpedal_lead", "side_reverse", "side_spread_cap", "side_even_rhythm", "side_strides_fast", "side_strides_fast_only", "side_no_limp", "stroke_stance_steps", "short_ball_footwork", "claim_travel_time", "human_dink_fit", "easy_patience_mono", "stroke_anchor_steps", "stroke_human_steps", "stroke_stride_steps", "hold_continues_prepose",
	"single_physics_step", "display_paced_30", "human_plan_once", "touch_on_change",
	"contact_idle_skip", "contact_lean", "card_redraw_on_change", "ai_plan_once", "crowd_offscreen_skip",
	"material_prewarm", "env_bake_cache", "pose_math_cache", "swing_restore_light", "hand_turn_closed_form",
	"contact_sweep_share", "nvz_once_per_tick", "grip_fit_once", "shot_solve_early_exit", "simple_hands", "shot_presolve", "simple_hand_shape", "held_curve_prewarm", "native_math", "card_tick_build", "card_build_off_tick", "ready_restore_skip",
]


static func set_toggle(toggle_name: String, value: bool) -> void:
	match toggle_name:
		"single_physics_step": single_physics_step = value
		"display_paced_30": display_paced_30 = value
		"human_plan_once": human_plan_once = value
		"touch_on_change": touch_on_change = value
		"contact_idle_skip": contact_idle_skip = value
		"contact_lean": contact_lean = value
		"card_redraw_on_change": card_redraw_on_change = value
		"ai_plan_once": ai_plan_once = value
		"crowd_offscreen_skip": crowd_offscreen_skip = value
		"material_prewarm": material_prewarm = value
		"env_bake_cache": env_bake_cache = value
		"pose_math_cache": pose_math_cache = value
		"swing_restore_light": swing_restore_light = value
		"hand_turn_closed_form": hand_turn_closed_form = value
		"contact_sweep_share": contact_sweep_share = value
		"nvz_once_per_tick": nvz_once_per_tick = value
		"grip_fit_once": grip_fit_once = value
		"shot_solve_early_exit": shot_solve_early_exit = value
		"simple_hands": simple_hands = value
		"shot_presolve": shot_presolve = value
		"simple_hand_shape": simple_hand_shape = value
		"held_curve_prewarm": held_curve_prewarm = value
		"card_tick_build": card_tick_build = value
		"card_build_off_tick": card_build_off_tick = value
		"ready_restore_skip": ready_restore_skip = value
		"native_math": native_math = value
		"side_stretch": side_stretch = value
		"side_strides": side_strides = value
		"feet_stay_planted": feet_stay_planted = value
		"split_real": split_real = value
		"feet_set_contact": feet_set_contact = value
		"lunge_step": lunge_step = value
		"ai_stutter": ai_stutter = value
		"retreat_drop_step": retreat_drop_step = value
		"crossover_long": crossover_long = value
		"braking_step": braking_step = value
		"split_mini": split_mini = value
		"serve_step_through": serve_step_through = value
		"side_lunge": side_lunge = value
		"feet_and_knees": feet_and_knees = value
		"backpedal_lead": backpedal_lead = value
		"side_reverse": side_reverse = value
		"side_spread_cap": side_spread_cap = value
		"side_even_rhythm": side_even_rhythm = value
		"side_strides_fast": side_strides_fast = value
		"side_strides_fast_only": side_strides_fast_only = value
		"side_no_limp": side_no_limp = value
		"side_stretch_distance": side_stretch_distance = value
		"stroke_stance_steps": stroke_stance_steps = value
		"short_ball_footwork": short_ball_footwork = value
		"claim_travel_time": claim_travel_time = value
		"human_dink_fit": human_dink_fit = value
		"easy_patience_mono": easy_patience_mono = value
		"stroke_anchor_steps": stroke_anchor_steps = value
		"stroke_human_steps": stroke_human_steps = value
		"stroke_stride_steps": stroke_stride_steps = value
		"hold_continues_prepose": hold_continues_prepose = value


static func get_toggle(toggle_name: String) -> bool:
	match toggle_name:
		"side_stretch": return side_stretch
		"side_strides": return side_strides
		"feet_stay_planted": return feet_stay_planted
		"split_real": return split_real
		"feet_set_contact": return feet_set_contact
		"lunge_step": return lunge_step
		"ai_stutter": return ai_stutter
		"retreat_drop_step": return retreat_drop_step
		"crossover_long": return crossover_long
		"braking_step": return braking_step
		"split_mini": return split_mini
		"serve_step_through": return serve_step_through
		"side_lunge": return side_lunge
		"feet_and_knees": return feet_and_knees
		"backpedal_lead": return backpedal_lead
		"side_reverse": return side_reverse
		"side_spread_cap": return side_spread_cap
		"side_even_rhythm": return side_even_rhythm
		"side_strides_fast": return side_strides_fast
		"side_strides_fast_only": return side_strides_fast_only
		"side_no_limp": return side_no_limp
		"side_stretch_distance": return side_stretch_distance
		"stroke_stance_steps": return stroke_stance_steps
		"short_ball_footwork": return short_ball_footwork
		"claim_travel_time": return claim_travel_time
		"human_dink_fit": return human_dink_fit
		"easy_patience_mono": return easy_patience_mono
		"stroke_anchor_steps": return stroke_anchor_steps
		"stroke_human_steps": return stroke_human_steps
		"stroke_stride_steps": return stroke_stride_steps
		"hold_continues_prepose": return hold_continues_prepose
		"single_physics_step": return single_physics_step
		"display_paced_30": return display_paced_30
		"human_plan_once": return human_plan_once
		"touch_on_change": return touch_on_change
		"contact_idle_skip": return contact_idle_skip
		"contact_lean": return contact_lean
		"card_redraw_on_change": return card_redraw_on_change
		"ai_plan_once": return ai_plan_once
		"crowd_offscreen_skip": return crowd_offscreen_skip
		"material_prewarm": return material_prewarm
		"env_bake_cache": return env_bake_cache
		"pose_math_cache": return pose_math_cache
		"swing_restore_light": return swing_restore_light
		"hand_turn_closed_form": return hand_turn_closed_form
		"contact_sweep_share": return contact_sweep_share
		"nvz_once_per_tick": return nvz_once_per_tick
		"grip_fit_once": return grip_fit_once
		"shot_solve_early_exit": return shot_solve_early_exit
		"simple_hands": return simple_hands
		"shot_presolve": return shot_presolve
		"simple_hand_shape": return simple_hand_shape
		"held_curve_prewarm": return held_curve_prewarm
		"card_tick_build": return card_tick_build
		"card_build_off_tick": return card_build_off_tick
		"ready_restore_skip": return ready_restore_skip
		"native_math": return native_math
	return false


## One bit per NAMES entry: cheap change check (PerfMonitor compares it once a second).
static func mask() -> int:
	var m: int = 0
	for i in NAMES.size():
		if get_toggle(NAMES[i]): m |= 1 << i
	return m


## {name: bool} for perf.jsonl.
static func active() -> Dictionary:
	var out: Dictionary = {}
	for n in NAMES:
		out[n] = get_toggle(n)
	return out
