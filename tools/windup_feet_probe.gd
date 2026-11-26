extends SceneTree
## Do the feet reach the footwork a stroke's Wind-up key asks for, in play? All-AI match.
## Per stroke, at the last wind-up tick and at the hit: how far each foot is from the stance of
## the pose shown at that tick, how fast the player is moving, and how far the wind-up stance
## is from the stance shown at the hit (what the Wind-up key asks the feet to do differently).
## Run: godot --headless --path . --fixed-fps 60 -s tools/windup_feet_probe.gd -- --mobile-runtime --autoplay --doubles --seed=1 [--secs=120]
var _game: Node
var _t := 0.0
var _secs := 120.0
var _st: Dictionary = {}     # player -> state
var _rows: Array = []
var _last_hitter := -99
var _human := false   # --human: the human seat holds HIT on incoming balls (no --autoplay); only its strokes are reported
var _held := false

class Driver extends Node:
	var bench
	func _physics_process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="): _secs = float(a.trim_prefix("--secs="))
		if a == "--human": _human = true
		if a == "--off": PerfToggles.stroke_stance_steps = false
		if a == "--no-anchor": PerfToggles.stroke_anchor_steps = false
		if a == "--no-stride": PerfToggles.stroke_stride_steps = false
		if a == "--no-human": PerfToggles.stroke_human_steps = false
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new(); d.bench = self; d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _shown(p):
	return p.posture.transition_pose_blend if p.posture.transition_pose_blend != null else p.leg_ik._heading_def

func _set_hit(down: bool) -> void:
	var mobile = _game.get("mobile_controls")
	if mobile == null or not mobile.enabled:
		if down: Input.action_press("ui_accept")
		else: Input.action_release("ui_accept")
		return
	var ev := InputEventScreenTouch.new()
	ev.index = 3; ev.pressed = down; ev.position = mobile._charge_center
	mobile._input(ev)

func _drive_human() -> void:
	var ball = _game.ball
	var me = _game.player_left
	var state: int = int(_game.game_state)
	var want := false
	if ball.is_in_play:
		var to_player: Vector3 = me.global_position - ball.global_position
		want = ball.linear_velocity.z > 0.5 and ball.last_hit_by != me.player_num and Vector2(to_player.x, to_player.z).length() >= 1.4
	elif state in [int(_game.GameState.SERVING), int(_game.GameState.WAITING)] and int(_game.serving_team) == int(me.player_num):
		want = fmod(_t, 1.2) < 0.6
	if want and not _held: _set_hit(true); _held = true
	elif not want and _held: _set_hit(false); _held = false

func _plan_gap(p, feet: Array, base: Vector3) -> float:
	var g := 0.0
	for i in 2: g = maxf(g, Vector2(feet[i].x - base.x - p.leg_ik._stroke_offsets[i].x, feet[i].z - base.z - p.leg_ik._stroke_offsets[i].z).length())
	return g

func _late(buf: Array, now: Dictionary) -> float:
	var g: Array = []
	for o in buf:
		if float(now.t) - float(o.t) <= 0.3 and str(o.name) == str(now.name): g.append(o.gap)
	return _med(g) if not g.is_empty() else float(now.gap)

func _late_ok(buf: Array, now: Dictionary) -> float:
	var n := 0; var ok := 0
	for o in buf:
		if float(now.t) - float(o.t) <= 0.3 and str(o.name) == str(now.name):
			n += 1; ok += int(float(o.gap) <= 0.08)
	return float(ok) / float(maxi(n, 1))

## Seconds from the stance settling (within 3 cm of what it is at the hit) to the feet making its
## shape (8 cm); -1 = never before the hit. Second value: how long before the hit the feet were set.
func _delay(buf: Array, now: Dictionary) -> Array:
	var settled := -1.0
	for o in buf:
		var d := 0.0
		for i in 2: d = maxf(d, (Vector3(o.rel[i]) - Vector3(now.rel[i])).length())
		if str(o.name) != str(now.name) or d > 0.03: settled = -1.0; continue
		if settled < 0.0: settled = float(o.t)
		if float(o.shape) <= 0.08: return [float(o.t) - settled, float(now.t) - float(o.t)]
	return [-1.0, 0.0]

## Metres a foot moved along the ground while it was down (not in a step) in the window: foot slide.
func _slide(buf: Array) -> float:
	var m := 0.0
	for i in range(1, buf.size()):
		for side in 2:
			if buf[i].air[side] or buf[i - 1].air[side]: continue
			var a: Vector3 = buf[i - 1].world[side]; var b: Vector3 = buf[i].world[side]
			m += Vector2(a.x - b.x, a.z - b.z).length()
	return m

func _steps(buf: Array) -> int:
	var n := 0
	for i in range(1, buf.size()):
		for side in 2:
			if buf[i].air[side] and not buf[i - 1].air[side]: n += 1
	return n

func _snap(p) -> Dictionary:
	var def = _shown(p)
	if def == null: return {}
	var base := Vector3(p.global_position.x, p.leg_ik.ANKLE_HEIGHT, p.global_position.z)
	var tg: Array = p.leg_ik._stance_targets(def, base)
	var feet: Array = [p.leg_ik.right_foot_smooth, p.leg_ik.left_foot_smooth]
	var gap := 0.0
	for i in 2: gap = maxf(gap, Vector2(feet[i].x - tg[i].x, feet[i].z - tg[i].z).length())
	return {"gap": gap, "rel": [tg[0] - base, tg[1] - base], "feet_rel": [feet[0] - base, feet[1] - base], "speed": Vector2(p.current_velocity.x, p.current_velocity.z).length(),
		"prep": str(p.leg_ik.drive_preparation.state), "gait": "%s/%s%s" % [p.leg_ik.locomotion_phase, p.leg_ik.locomotion_gait, "/run" if p.leg_ik._run_active else ""], "t": _t, "world": [feet[0], feet[1]], "shape": Vector2((feet[0].x - feet[1].x) - (tg[0].x - tg[1].x), (feet[0].z - feet[1].z) - (tg[0].z - tg[1].z)).length(), "air": [p.leg_ik.right_step_t < 1.0, p.leg_ik.left_step_t < 1.0], "name": str(def.display_name) if "display_name" in def else "?"}

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and _game.is_inside_tree(): current_scene = _game
	if _t < 2.0 or not _game.has_method("get_players"): return
	var ball = _game.get("ball")
	if _human: _drive_human()
	for p in _game.get_players():
		if _human and p != _game.player_left: continue
		if p == null or p.hitting == null or p.leg_ik == null or p.posture == null: continue
		var id: int = p.get_instance_id()
		var buf: Array = _st.get(id, [])
		var now := _snap(p)
		if now.is_empty() or p.hitting.serving_visual_active: _st[id] = []; continue
		# the hit: this player became the last hitter. Look back over the stroke (0.8 s).
		if ball != null and ball.last_hit_by == p.player_num and _last_hitter != p.player_num and buf.size() >= 4:
			var best: Dictionary = {}; var asked := 0.0; var moving := 0
			if "Ready" in str(now.name): buf = [now]; _st[id] = buf; continue   # the partner (same team number), not the hitter
			for old in buf:
				if str(old.name) != str(now.name): continue   # only this stroke's own keys, not the ready stance before it
				var d := 0.0
				for i in 2: d = maxf(d, (Vector3(old.rel[i]) - Vector3(now.rel[i])).length())
				if d >= asked: asked = d; best = old
				if old.speed > 0.1: moving += 1
			if best.is_empty(): buf = []; _st[id] = buf; continue
			# While the wind-up stance stays on show (within 4 cm of it): the closest the feet got, and for how long it showed.
			var held := 0; var closest := INF; var last_gap := INF
			for old in buf:
				if str(old.name) != str(now.name): continue
				var d2 := 0.0
				for i in 2: d2 = maxf(d2, (Vector3(old.rel[i]) - Vector3(best.rel[i])).length())
				if d2 <= 0.04: held += 1
				# feet against the WIND-UP stance itself, whatever is on show now
				var g := 0.0
				for i in 2: g = maxf(g, Vector2(old.feet_rel[i].x - best.rel[i].x, old.feet_rel[i].z - best.rel[i].z).length())
				closest = minf(closest, g); last_gap = g
			var moved := 0.0
			for i in 2: moved = maxf(moved, (Vector3(best.feet_rel[i]) - Vector3(now.feet_rel[i])).length())
			_rows.append({"pose": now.name, "wind_gap": best.gap, "hit_gap": now.gap, "asked": asked, "moved": moved, "wind_speed": best.speed, "hit_speed": now.speed,
				"ticks": buf.size(), "moving": moving, "prep": best.prep, "gait": best.gait, "hit_gait": now.gait, "slide": _slide(buf), "delay": _delay(buf, now), "shape": now.shape, "steps": _steps(buf), "ai": p.is_ai, "late_gap": _late(buf, now), "late_ok": _late_ok(buf, now), "lead": _t - float(best.t), "held": held, "closest": closest, "last_gap": last_gap})
			buf = []
		buf.append(now)
		if buf.size() > 24: buf.pop_front()
		_st[id] = buf
	if ball != null: _last_hitter = ball.last_hit_by
	if _t >= _secs: _report()

func _med(a: Array) -> float:
	if a.is_empty(): return 0.0
	a.sort(); return a[a.size() / 2]

func _report() -> void:
	var n := _rows.size()
	print("strokes with a wind-up: ", n)
	if n > 0:
		var wg: Array = []; var hg: Array = []; var ask: Array = []; var mv := 0; var all_mv := 0; var reached := 0; var asked_n := 0; var asked_reached := 0; var preps := {}
		for r in _rows:
			wg.append(r.wind_gap); hg.append(r.hit_gap); ask.append(r.asked)
			if r.wind_speed > 0.1: mv += 1
			if r.ticks > 0 and r.moving == r.ticks: all_mv += 1
			if r.wind_gap <= 0.08: reached += 1
			if r.asked > 0.08:
				asked_n += 1
				if r.wind_gap <= 0.08: asked_reached += 1
			preps[r.prep] = int(preps.get(r.prep, 0)) + 1
		print("feet within 8 cm of the wind-up stance at wind-up end: %d of %d" % [reached, n])
		print("median foot gap to the shown stance: wind-up end %.2f m, hit %.2f m" % [_med(wg), _med(hg)])
		print("wind-up stance differs from the hit stance by more than 8 cm: %d of %d (median difference %.2f m); of those, feet reached it: %d" % [asked_n, n, _med(ask), asked_reached])
		print("still moving at wind-up end: %d; moving for the whole wind-up: %d" % [mv, all_mv])
		var ws: Array = []; var hs: Array = []; var gaits := {}; var hgaits := {}; var leads: Array = []
		for r in _rows:
			ws.append(r.wind_speed); hs.append(r.hit_speed); leads.append(r.lead)
			gaits[r.gait] = int(gaits.get(r.gait, 0)) + 1; hgaits[r.hit_gait] = int(hgaits.get(r.hit_gait, 0)) + 1
		ws.sort(); hs.sort()
		print("speed at the wind-up moment: median %.2f, 75%% %.2f, 90%% %.2f m/s; at the hit: median %.2f, 75%% %.2f, 90%% %.2f" % [ws[ws.size()/2], ws[ws.size()*3/4], ws[ws.size()*9/10], hs[hs.size()/2], hs[hs.size()*3/4], hs[hs.size()*9/10]])
		print("wind-up moment is %.2f s before the hit (median)" % _med(leads))
		print("gait at the wind-up moment: ", gaits)
		print("gait at the hit: ", hgaits)
		var cl: Array = []; var lg: Array = []; var hd: Array = []; var got := 0; var got_last := 0; var an := 0
		for r in _rows:
			if r.asked <= 0.08: continue
			an += 1; cl.append(r.closest); lg.append(r.last_gap); hd.append(r.held)
			if r.closest <= 0.08: got += 1
			if r.last_gap <= 0.08: got_last += 1
		print("WIND-UP STANCE (strokes where it differs from Contact: %d): shown for %d ticks (median); feet within 8 cm of it at some point of the stroke %d; median closest %.2f m" % [an, int(_med(hd)), got, _med(cl)])
		var hgot := 0
		for r in _rows:
			if r.hit_gap <= 0.08: hgot += 1
		print("CONTACT STANCE at the hit: feet within 8 cm in %d of %d; median gap %.2f m" % [hgot, n, _med(hg)])
		var lgs: Array = []; var lok: Array = []; var slow_n := 0; var slow_ok := 0; var fast_n := 0; var fast_ok := 0
		for r in _rows:
			lgs.append(r.late_gap); lok.append(r.late_ok)
			if "run" in str(r.hit_gait).split("/")[-1] or r.wind_speed > 1.65: fast_n += 1; fast_ok += int(r.hit_gap <= 0.08)
			else: slow_n += 1; slow_ok += int(r.hit_gap <= 0.08)
		var sh: Array = []; var shok := 0; var stp := 0
		for r in _rows:
			sh.append(r.shape); shok += int(r.shape <= 0.08); stp += r.steps
		print("STANCE SHAPE at the hit (foot-to-foot, wherever the pair sits): within 8 cm in %d of %d; median %.2f m | steps in the 0.8 s before the hit: %.1f per stroke" % [shok, n, _med(sh), float(stp) / n])
		var dl: Array = []; var early: Array = []
		for r in _rows:
			early.append(r.delay[1])
			if r.delay[0] >= 0.0: dl.append(r.delay[0])
		print("DELAY from the stance settling to the feet making its shape: median %.2f s (made before the hit in %d of %d) | feet set this long before the hit: median %.2f s" % [_med(dl), dl.size(), n, _med(early)])
		var sl: Array = []; var run_n := 0; var run_shape := 0; var run_dl: Array = []
		for r in _rows:
			sl.append(r.slide)
			if r.wind_speed > 1.65:
				run_n += 1; run_shape += int(r.shape <= 0.08)
				if r.delay[0] >= 0.0: run_dl.append(r.delay[0])
		print("FOOT SLIDE while down, 0.8 s before the hit: median %.3f m, worst %.3f m" % [_med(sl), sl.max()])
		print("ARRIVING FAST (over 1.65 m/s when the stroke pose came on): %d strokes; stance shape right at the hit %d; delay median %.2f s (made in %d)" % [run_n, run_shape, _med(run_dl), run_dl.size()])
		print("LAST 0.3 s before the hit: median gap to the stance on show %.2f m; share of those ticks within 8 cm (median stroke) %.0f%%" % [_med(lgs), _med(lok) * 100.0])
		print("at the hit, feet within 8 cm: arriving at a run %d of %d; shuffling / standing %d of %d" % [fast_ok, fast_n, slow_ok, slow_n])
		var mvd: Array = []
		for r in _rows:
			if r.asked > 0.08: mvd.append(r.moved)
		print("when asked: median distance the feet really moved between that moment and the hit %.2f m" % _med(mvd))
		print("drive preparation state: ", preps)
		var by := {}
		for r in _rows:
			var b: Array = by.get(r.pose, [0, 0, 0.0, 0.0]); b[0] += 1
			if r.wind_gap <= 0.08: b[1] += 1
			b[2] += r.wind_gap; b[3] += r.asked; by[r.pose] = b
		for k in by: print("  %-28s n=%3d reached=%3d mean gap %.2f m, mean asked %.2f m" % [k, by[k][0], by[k][1], by[k][2] / by[k][0], by[k][3] / by[k][0]])
	quit(0)
