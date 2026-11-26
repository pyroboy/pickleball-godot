extends SceneTree
## Headless tests for the shot style layer (scripts/shot_style.gd).
## Run: godot --headless --path . -s tools/shot_style_tests.gd

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _ctx(over: Dictionary) -> Dictionary:
	var c: Dictionary = {"shot_type": "GROUNDSTROKE", "tactic": "", "shot_intent": "AUTO", "profile": "LEGACY", "contact_height": 0.7,
		"incoming_speed": 5.0, "charge": 0.5, "is_volley": false, "near_kitchen": false, "depth": 6.5, "target": Vector3(0, 0, -5)}
	for k in over: c[k] = over[k]
	return c

func _initialize() -> void:
	var S = load("res://scripts/shot_style.gd")
	var lib = PostureLibrary.instance()
	# Every style with a pose file loads, is zone-less, and its parent exists.
	for key in S.STYLES:
		var id: int = int(S.STYLES[key][0])
		if id < 0: continue
		var def = lib.get_def(id)
		_check(def != null, "%s: pose %d loads" % [key, id])
		if def == null: continue
		_check(not def.has_zone, "%s: has no reach zone" % key)
		_check(lib.get_def(int(S.STYLES[key][1])) != null, "%s: parent exists" % key)
	var zoned := 0
	for d in lib.all_definitions():
		if d.has_zone: zoned += 1
	_check(zoned == 21, "the contact planner sees 21 zoned poses: the 18 before plus backhand overhead, tweener, behind-the-back (%d)" % zoned)
	var tw = lib.get_def(71); var btb = lib.get_def(72)
	_check(tw != null and tw.zone_behind > 0.0 and tw.zone_forward_offset < 0.0 and btb != null and btb.zone_behind > 0.0, "tweener and behind-the-back meet the ball behind the body")
	var behind_count := 0
	for d in lib.all_definitions():
		if d.zone_behind > 0.0: behind_count += 1
	_check(behind_count == 2, "no other pose may reach behind the body (%d)" % behind_count)
	_check(S.pick(tw, _ctx({"contact_height": 0.35}), S.MIX) == "TWEENER" and S.pick(btb, _ctx({"contact_height": 0.9}), S.MIX) == "BEHIND_THE_BACK", "they are named")
	var Planner = load("res://scripts/incoming_contact_planner.gd")
	_check(not Planner.may_contact_behind(null), "nobody may reach behind without being an AI trickster")
	var bho = lib.get_def(70)
	_check(bho != null and bho.has_zone and bho.zone_x_max < 0.0 and bho.zone_x_min >= -0.31 and bho.paddle_forehand_mul < 0.0 and bho.family == 3, "backhand overhead is a contact pose on the non-paddle side, within easy reach")
	_check(S.pick(bho, _ctx({"profile": "SMASH", "contact_height": 2.1, "contact_local": Vector3(-0.3, 2.1, 0.4)}), S.MIX) == "BACKHAND_OVERHEAD", "a smash from it is named backhand overhead")
	# Picks: one visible cause each.
	var fh = lib.get_def(13); var bh2 = lib.get_def(2); var oh = lib.get_def(4)
	var dink: Dictionary = {"shot_intent": "DROP", "shot_type": "DINK", "near_kitchen": true, "depth": 2.5}
	_check(S.pick(fh, _ctx(dink.merged({"contact_height": 0.2})), S.MIX) == "LIFT_DINK", "ankle-high dink is a lift dink")
	_check(S.pick(fh, _ctx(dink.merged({"contact_height": 0.5})), S.ROLL) == "ROLL_DINK", "a roller rolls a knee-high dink")
	_check(S.pick(fh, _ctx(dink.merged({"contact_height": 0.5})), S.CUT) == "SLICE_DINK", "a slicer slices it")
	_check(S.pick(fh, _ctx(dink.merged({"contact_height": 0.5})), S.PLAIN) == "PUSH_DINK", "a plain hitter pushes it")
	_check(S.pick(fh, _ctx(dink.merged({"contact_height": 0.7, "is_volley": true})), S.MIX) == "DINK_VOLLEY", "dink taken in the air")
	_check(S.pick(bh2, _ctx(dink.merged({"contact_height": 0.5})), S.MIX) == "TWOEY_DINK", "two-handed pose: twoey dink")
	_check(S.pick(fh, _ctx({"shot_intent": "DROP", "shot_type": "DROP"}), S.MIX) == "DROP_SHOT", "soft from the back: drop")
	_check(S.pick(fh, _ctx({"shot_intent": "DROP", "shot_type": "DROP", "depth": 4.0}), S.MIX) == "RESET", "soft from mid-court: reset")
	_check(S.pick(fh, _ctx({"tactic": "RETURN", "charge": 0.7}), S.MIX) == "DEEP_RETURN", "hard return: deep return")
	_check(S.pick(fh, _ctx({"tactic": "RETURN", "charge": 0.7}), S.CUT) == "CHIP_RETURN", "a slicer chips the return")
	_check(S.pick(fh, _ctx({"tactic": "DRIVE", "charge": 0.9}), S.MIX) == "DRIVE", "full hold from the back: drive")
	_check(S.pick(fh, _ctx({"charge": 0.6, "depth": 4.0}), S.MIX) == "DRIP", "medium hold from mid-court: drip")
	_check(S.pick(fh, _ctx({"is_volley": true, "incoming_speed": 9.0, "charge": 0.3, "contact_height": 1.1}), S.MIX) == "BLOCK", "fast ball, no swing: block")
	_check(S.pick(fh, _ctx({"is_volley": true, "incoming_speed": 9.0, "charge": 0.7, "contact_height": 1.1}), S.MIX) == "COUNTER", "fast ball, swing: counter")
	_check(S.pick(fh, _ctx({"is_volley": true, "charge": 0.45, "contact_height": 1.2, "near_kitchen": true}), S.PLAIN) == "PUNCH", "volley with a short hold: punch")
	_check(S.pick(oh, _ctx({"profile": "SMASH", "contact_height": 2.1}), S.MIX) == "OVERHEAD_SMASH", "overhead: smash")
	_check(S.pick(oh, _ctx({"profile": "SMASH", "contact_height": 2.1}), S.CUT) == "SLICE_OVERHEAD", "a slicer cuts the overhead")
	_check(S.pick(fh, _ctx({"profile": "OFFENSIVE_LOB", "contact_height": 0.3}), S.MIX) == "DEFENSIVE_LOB", "low and under pressure: defensive lob")
	# Traits (player_traits.gd): a set per player, tied to shots through style_favoured_by.
	var T = load("res://scripts/player_traits.gd")
	var poacher: int = T.for_ai(0, 2)
	_check(T.has(poacher, T.POACHER) and not T.has(poacher, T.ROLLER), "your partner's seat is a poacher")
	_check(T.has(T.for_ai(1, 3), T.BANGER) and T.has(T.for_ai(1, 3), T.ROLLER), "a Power Attacker is a banger and a roller")
	_check(T.for_player(0) == 0 and T.has(T.for_player(2), T.SLICER), "your trait comes from the setting")
	var poach_ctx: Dictionary = _ctx({"is_volley": true, "poach": true, "charge": 0.7, "contact_height": 1.2, "near_kitchen": true})
	_check(S.pick(fh, poach_ctx, S.MIX) == "POACH", "a hard volley on the partner's side is a poach finish")
	_check(S.pick(fh, _ctx({"is_volley": true, "poach": true, "shot_intent": "DROP", "contact_height": 0.7, "near_kitchen": true}), S.MIX) != "POACH", "a soft ball there is not")
	_check(S.pick(oh, _ctx({"profile": "SMASH", "contact_height": 2.1, "target": Vector3(2.5, 0, -5)}), S.MIX) == "OVERHEAD_SMASH", "only a slicer cuts the overhead (only-favoured)")
	_check(S.pick(fh, _ctx(dink.merged({"contact_height": 0.5})), T.mask_of([T.BANGER, T.ROLLER])) == "ROLL_DINK", "a player with two traits still rolls")
	_check(S.pick(fh, _ctx({"shot_type": "SERVE"}), S.MIX) == "", "serves have no style")
	# Body balls, around the post.
	var jam: Dictionary = {"is_volley": true, "incoming_speed": 9.0, "near_kitchen": true, "charge": 0.3}
	_check(S.pick(fh, _ctx(jam.merged({"contact_height": 1.3, "contact_local": Vector3(0.15, 1.3, 0.3)})), S.MIX) == "CHICKEN_WING", "fast ball at the paddle shoulder: chicken wing")
	_check(S.pick(fh, _ctx(jam.merged({"contact_height": 1.6, "contact_local": Vector3(0.0, 1.6, 0.3)})), S.MIX) == "SCORPION", "fast ball at the face: scorpion")
	_check(S.pick(fh, _ctx(jam.merged({"contact_height": 0.8, "contact_local": Vector3(0.0, 0.8, 0.3)})), S.MIX) == "", "fast ball at the hip: the jammed block as before")
	_check(S.pick(fh, _ctx(jam.merged({"contact_height": 1.3, "contact_local": Vector3(0.6, 1.3, 0.5)})), S.MIX) == "BLOCK", "fast ball with room at the side: an ordinary block")
	_check(S.pick(lib.get_def(10), _ctx({"outside_post": true, "charge": 0.6, "contact_height": 0.4, "contact_local": Vector3(0.8, 0.4, 0.5)}), S.MIX) == "ATP", "ball met outside the net post: around the post")
	_check(float(S.effect("ATP").arc_add) < -0.15, "around the post is hit flat")
	_check(is_equal_approx(S.styled(lib.get_def(1), "SCORPION").crouch_amount, lib.get_def(1).crouch_amount), "scorpion: contact body untouched while 'also at contact' is off")
	lib.get_def(68).style_contact_body = 1
	lib.get_def(68).torso_pitch_deg += 0.001   # a field the cache key sees, so the styled pose is rebuilt
	var scorp = S.styled(lib.get_def(1), "SCORPION")
	_check(scorp.crouch_amount > lib.get_def(1).crouch_amount + 0.3, "with 'also at contact' on, a scorpion squats at contact (%.2f)" % scorp.crouch_amount)
	lib.get_def(68).style_contact_body = 0
	_check(is_equal_approx(S.styled(lib.get_def(1), "CHICKEN_WING").crouch_amount, lib.get_def(1).crouch_amount), "other styles leave the contact body alone")
	# The pick never depends on spin.
	var a: String = S.pick(fh, _ctx(dink.merged({"contact_height": 0.5, "spin_mode": 0})), S.ROLL)
	var b: String = S.pick(fh, _ctx(dink.merged({"contact_height": 0.5, "spin_mode": 2})), S.ROLL)
	_check(a == b, "pick ignores spin")
	_check(S.spin_mode("SLICE_DINK", 0) == 2 and S.spin_mode("OVERHEAD_SMASH", 1) == 1 and S.spin_mode("", 1) == 1, "style spin, and keep when it has no say")
	# Trigger and ball effect live in the style pose: editing them changes the game.
	var punch = lib.get_def(50)
	var e: Dictionary = S.effect("PUNCH")
	_check(is_equal_approx(float(e.charge_add), punch.style_speed * S.SPEED_FULL) and float(e.charge_add) > 0.0, "punch volley is hit harder (%.3f of a hold)" % float(e.charge_add))
	_check(float(S.effect("ROLL_VOLLEY").spin_scale) > 1.0 and float(S.effect("BLOCK").charge_add) < 0.0, "roll volley has more spin, a block takes pace off")
	_check(float(S.effect("CHICKEN_WING").charge_add) <= -0.45, "a chicken wing is half a hold softer")
	_check(S.pick(fh, _ctx({"is_volley": true, "incoming_speed": 9.0, "near_kitchen": true, "charge": 0.3, "contact_height": 2.05, "contact_local": Vector3(0.1, 2.05, 0.3)}), S.MIX) != "SCORPION", "a ball above head height is never a scorpion")
	# Limits when a style is carried to another pose: never a tiny or a huge key, never a wild turn.
	for id in [0, 1, 2, 5, 6, 7, 10, 11, 13, 14, 15, 16, 17, 18, 19]:
		var other = lib.get_def(id)
		for key in S.STYLES:
			if int(S.STYLES[key][0]) < 0: continue
			var st = S.styled(other, key)
			for pair in [[other.charge_paddle_offset, st.charge_paddle_offset], [other.ft_paddle_offset, st.ft_paddle_offset]]:
				var own: Vector3 = pair[0]; var got: Vector3 = pair[1]
				if own.length() < 0.05 or int(S.STYLES[key][1]) == id: continue
				_check(got.length() >= minf(own.length(), S.KEY_MIN_LENGTH) - 0.001, "%s on pose %d: key not shrunk to nothing (%.3f)" % [key, id, got.length()])
				_check(got.length() <= maxf(own.length(), S.KEY_MAX_GROWN) + 0.001, "%s on pose %d: key not blown up (%.2f)" % [key, id, got.length()])
				_check(rad_to_deg(own.angle_to(got)) <= S.KEY_MAX_TURN_DEG + 0.5, "%s on pose %d: key turned %.0f deg" % [key, id, rad_to_deg(own.angle_to(got))])
	punch.style_effect_strength = 2.0
	_check(is_equal_approx(float(S.effect("PUNCH").charge_add), float(e.charge_add) * 2.0), "effect strength 2 doubles the effect")
	punch.style_effect_strength = 0.0
	_check(S.effect("PUNCH").is_empty() and S.spin_mode("PUNCH", 2) == 2, "effect strength 0: the ball flies as planned")
	punch.style_effect_strength = 1.0
	_check(S.effect("DRIVE").is_empty() and S.effect("").is_empty(), "name-only and empty styles have no ball effect")
	var push = lib.get_def(40)
	push.style_trigger = 1
	_check(S.pick(fh, _ctx(dink.merged({"contact_height": 0.5})), S.PLAIN) != "PUSH_DINK", "a style with its trigger off never plays")
	push.style_trigger = 0
	var lift = lib.get_def(41)
	lift.style_height_max = 0.1
	_check(S.pick(fh, _ctx(dink.merged({"contact_height": 0.2})), S.MIX) == "PUSH_DINK", "narrowing a trigger's height range hands the ball to the next style")
	lift.style_height_max = 0.3
	var Profile = load("res://scripts/shot_profile.gd")
	_check(is_equal_approx(float(Profile.create(1, 0.5, "", 1.5).topspin_rads), float(Profile.create(1, 0.5, "").topspin_rads) * 1.5), "spin amount scales the ball's spin")
	var Store2 = load("res://scripts/mobile_pose_store.gd")
	_check("style_effect_strength" in Store2.STROKE_FIELDS and Store2._valid_number("style_pace_max", 30.0) and Store2._valid_number("style_kind", 8) and not Store2._valid_number("style_kind", 9), "the phone saves and checks the style fields")
	var Fields = load("res://scripts/ui/mobile_pose_fields.gd")
	var found := false
	for d in Fields.fields(5, false):
		if d.field == "style_effect_strength" and float(d.min) == 0.0 and float(d.max) == 2.0: found = true
	_check(found, "the pose editor has the effect strength slider")
	# Playing a style on a pose: contact untouched, keys changed, name-only styles change nothing.
	var base = lib.get_def(13)
	var slice = S.styled(base, "SLICE_DINK")
	_check(slice != base and slice.posture_id == 13, "styled pose keeps the contact pose's id")
	_check(is_equal_approx(slice.paddle_forehand_mul, base.paddle_forehand_mul) and is_equal_approx(slice.paddle_y_offset, base.paddle_y_offset) and is_equal_approx(slice.paddle_forward_mul, base.paddle_forward_mul), "contact point unchanged")
	_check(is_equal_approx(slice.charge_duration, base.charge_duration) and is_equal_approx(slice.ft_duration_strike, base.ft_duration_strike), "time to contact unchanged")
	_check(slice.charge_paddle_offset.length() < base.charge_paddle_offset.length() * 0.75, "slice dink has a shorter wind-up")
	_check(slice.ft_paddle_offset.y < base.ft_paddle_offset.y, "slice dink finishes lower")
	_check(S.styled(base, "SLICE_DINK") == slice, "styled pose is cached")
	_check(S.styled(base, "DRIVE") == base and S.styled(base, "") == base, "name-only and empty styles play the pose's own keys")
	# On the style's own parent the result equals the style file's keys.
	var file = lib.get_def(43)
	_check(slice.charge_paddle_offset.is_equal_approx(file.charge_paddle_offset) and slice.ft_paddle_offset.is_equal_approx(file.ft_paddle_offset), "on its parent the style plays exactly as edited")
	# On another pose (small keys) the wind-up never flips to the front of the ball.
	for id in [1, 5, 6, 7, 14, 15, 16, 17, 18, 19, 0, 2, 10, 11]:
		var other = lib.get_def(id)
		for key in ["SLICE_DINK", "PUSH_DINK", "ROLL_DINK", "DROP_SHOT", "PUNCH", "BLOCK", "RESET", "SPEED_UP", "DEEP_RETURN", "CHIP_RETURN"]:
			var s = S.styled(other, key)
			_check(s.charge_paddle_offset.is_finite() and s.ft_paddle_offset.is_finite(), "%s on pose %d is finite" % [key, id])
			_check(s.charge_paddle_offset.length() <= maxf(other.charge_paddle_offset.length(), 0.05) * 2.6 + 0.35, "%s on pose %d: wind-up stays in proportion (%.2f vs %.2f)" % [key, id, s.charge_paddle_offset.length(), other.charge_paddle_offset.length()])
			if other.charge_paddle_offset.z < -0.15:
				_check(s.charge_paddle_offset.z < 0.0, "%s on pose %d: wind-up stays behind the contact (z %.2f)" % [key, id, s.charge_paddle_offset.z])
	# Your own swing (human_swing_playback.gd) plays the style too: same call, with and without it.
	var Swing = load("res://scripts/human_swing_playback.gd")
	var Ctx0 = load("res://scripts/shot_motion_context.gd")
	var raw: Dictionary = {"shot_intent": "DROP", "shot_type": "DINK", "near_kitchen": true, "contact_height": 0.5, "contact_local": Vector3(0.4, 0.5, 0.5), "trait": S.CUT, "depth": 2.5, "charge": 0.3}
	var with_style: Dictionary = Ctx0.commit(fh, raw)
	var plain: Dictionary = with_style.duplicate(); plain["style"] = ""
	var fin_a = Swing.finish_pose(fh, 1.0, 0.3, false, 2, true, "DROP", with_style, null)
	var fin_b = Swing.finish_pose(fh, 1.0, 0.3, false, 2, true, "DROP", plain, null)
	var head_a := Vector3(fin_a.paddle_forehand_mul, fin_a.paddle_y_offset, fin_a.paddle_forward_mul)
	var head_b := Vector3(fin_b.paddle_forehand_mul, fin_b.paddle_y_offset, fin_b.paddle_forward_mul)
	_check(str(with_style.style) == "SLICE_DINK" and head_a.distance_to(head_b) > 0.05, "your finish pose moves with the style (paddle %.0f cm from the plain finish)" % (head_a.distance_to(head_b) * 100.0))
	var hit_a = Swing.strike_pose(fh, 1.0, 0.3, false, 2, true, "DROP", with_style, null)
	var hit_b = Swing.strike_pose(fh, 1.0, 0.3, false, 2, true, "DROP", plain, null)
	_check(Vector3(hit_a.paddle_forehand_mul, hit_a.paddle_y_offset, hit_a.paddle_forward_mul).distance_to(Vector3(hit_b.paddle_forehand_mul, hit_b.paddle_y_offset, hit_b.paddle_forward_mul)) < 0.002, "and the paddle at contact stays where the ball is")
	# Motion context carries the style and the phone store accepts style ids.
	var Ctx = load("res://scripts/shot_motion_context.gd")
	var c: Dictionary = Ctx.commit(fh, {"shot_intent": "DROP", "shot_type": "DINK", "near_kitchen": true, "contact_height": 0.5, "contact_local": Vector3(0.4, 0.5, 0.5), "trait": S.CUT, "depth": 2.5})
	_check(str(c.get("style", "")) == "SLICE_DINK", "motion context names the style (%s)" % str(c.get("style", "")))
	var Store = load("res://scripts/mobile_pose_store.gd")
	_check(not Store._identity(file).is_empty(), "phone pose store accepts a style pose")
	var Names = load("res://scripts/shot_names.gd")
	_check(Names.classify({"style": "SLICE_DINK"}, Vector3(0, 2, -4), false, 6, 2.5, 0.5) == "SLICE_DINK" and Names.display("SLICE_DINK") == "SLICE DINK", "the shot label shows the style")
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
