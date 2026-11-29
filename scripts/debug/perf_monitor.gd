extends Node
## Always-on performance monitor (autoload "PerfMonitor").
##
## - Hot functions call PerfMonitor.record("label", usec) via small timing wrappers.
## - Once per second writes one JSON line: fps, frame-time stats, per-system cost.
## - Any frame slower than SPIKE_MS writes a "spike" line naming what was slow.
## - F3 toggles an on-screen frame-time graph.
##
## --frame-log=path: one line per frame (state, player positions, every scope's
## ms and calls) to see what runs when nothing should; off by default.
##
## Output: logs/perf.jsonl when run from source on Mac, user://perf.jsonl in an
## exported build (iPhone). Summarise with: python3 tools/perf_report.py

const SPIKE_MS := 50.0          # ~3 dropped frames at 60 fps
var _capture_times: Array[float] = []
var _capture_dir := ""
var _capture_hide_ui := false
var _spike_ms: float = SPIKE_MS  # --spike-ms=N overrides (bench: SPIKE_MS=N tools/bench.sh)
const GRAPH_SAMPLES := 240      # ~4 s of history
const TOP_SCOPES := 6

static var _frame_costs: Dictionary = {}   # label -> [calls, total_usec, max_usec] this frame

static func record(label: String, usec: int) -> void:
	var v: Array = _frame_costs.get(label, [0, 0, 0])
	v[0] += 1
	v[1] += usec
	if usec > v[2]: v[2] = usec
	_frame_costs[label] = v

var _file: FileAccess
var _t0 := 0
var _last_usec := 0
var _sec_start := 0
var _sec_frames: PackedFloat32Array = []
var _sec_costs: Dictionary = {}           # label -> [total_usec, max_usec]
var _sec_spikes := 0
var _history: PackedFloat32Array = []
var _frames := 0
var _graph: Control
var _graph_layer: CanvasLayer
var _pose_path := ""
var _frame_file: FileAccess
var _pose_file: FileAccess
var _pose_nodes: Dictionary = {}   # player instance id -> Array[Node3D]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000000   # run after everything else in the frame
	var path := "user://perf.jsonl"
	if not OS.has_feature("template"):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://logs"))
		path = "res://logs/perf.jsonl"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--perf-out="):
			path = arg.trim_prefix("--perf-out=")
			_custom_out = true
		if arg.begins_with("--pose-trace="): _pose_path = arg.trim_prefix("--pose-trace=")
		if arg.begins_with("--frame-log="): _frame_file = FileAccess.open(arg.trim_prefix("--frame-log="), FileAccess.WRITE)
		if arg.begins_with("--frame-log="): PixelCardRig.record_drawn = true
		# Headless benches: --resolution is ignored, so size the root window here
		# (portrait 720x1280 = the phone's camera framing path).
		if arg.begins_with("--viewport="):
			var wh := arg.trim_prefix("--viewport=").split("x")
			if wh.size() == 2: get_tree().root.size = Vector2i(int(wh[0]), int(wh[1]))
		if arg.begins_with("--spike-ms="): _spike_ms = float(arg.trim_prefix("--spike-ms="))
		# Dev screenshots: --capture-at=20,30,40 --capture-out=/dir (seconds since start)
		if arg.begins_with("--capture-at="):
			for t in arg.trim_prefix("--capture-at=").split(","): _capture_times.append(float(t))
		if arg.begins_with("--capture-out="): _capture_dir = arg.trim_prefix("--capture-out=")
		if arg == "--capture-hide-ui": _capture_hide_ui = true
		if arg.begins_with("--pose-shots="):
			var shots: Node = load("res://scripts/debug/pose_shots.gd").new()
			shots.out_dir = arg.trim_prefix("--pose-shots=")
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--pose-only="): shots.only = a.trim_prefix("--pose-only=").split(",")
			add_child(shots)
		if arg.begins_with("--pose-data="):   # data-only capture for tools/pose_check.py
			var data: Node = load("res://scripts/debug/pose_data.gd").new()
			data.out_dir = arg.trim_prefix("--pose-data=")
			add_child(data)
		if arg.begins_with("--pose-studio="):   # Pose Studio: TCP link, which boots the Desktop Pose Studio (tools/pose_studio.sh)
			var link: Node = load("res://scripts/debug/pose_studio_link.gd").new()
			link.port = int(arg.trim_prefix("--pose-studio="))
			add_child(link)
	if not _custom_out: _rotate_logs(path)
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _pose_path != "":
		_pose_file = FileAccess.open(_pose_path, FileAccess.WRITE)
		process_physics_priority = 1000000   # sample after all gameplay physics
	else:
		set_physics_process(false)
	_t0 = Time.get_ticks_usec()
	_last_usec = _t0
	_sec_start = _t0
	_write({"kind": "meta", "engine": Engine.get_version_info().string, "os": OS.get_name(),
		"model": OS.get_model_name(), "renderer": RenderingServer.get_current_rendering_method(),
		"physics_hz": Engine.physics_ticks_per_second, "spike_ms": _spike_ms})
	_write_toggles()
	_build_graph()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)

func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _last_usec) / 1000.0
	_frames += 1
	_last_usec = now

	var vp := get_viewport().get_viewport_rid()
	record("render.cpu", int(RenderingServer.viewport_get_measured_render_time_cpu(vp) * 1000.0))
	record("render.gpu", int(RenderingServer.viewport_get_measured_render_time_gpu(vp) * 1000.0))
	var costs := _frame_costs
	_frame_costs = {}
	for label in costs:
		var c: Array = costs[label]
		var s: Array = _sec_costs.get(label, [0, 0, 0])
		s[0] += c[1]
		s[1] = maxi(s[1], c[1])
		s[2] += c[0]
		_sec_costs[label] = s

	if _frame_file != null: _write_frame(now, frame_ms, costs)
	_motion_frame(now, frame_ms, delta)
	_sec_frames.append(frame_ms)
	# Frames that carried a physics tick against the frames in between (at 60 fps with 30 Hz
	# physics they alternate, and only the first kind runs long): count, total and worst ms,
	# how many missed a 60 fps slot, and the engine's own physics / process times.
	var physics_frame: int = Engine.get_physics_frames()
	var kind: Array = _sec_tick_frames if physics_frame != _seen_physics_frame else _sec_free_frames
	_seen_physics_frame = physics_frame
	kind[0] += 1; kind[1] += frame_ms; kind[2] = maxf(kind[2], frame_ms)
	if frame_ms > 17.5: kind[3] += 1
	_sec_engine_phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	_sec_engine_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_history.append(frame_ms)
	if _history.size() > GRAPH_SAMPLES: _history.remove_at(0)

	if not _capture_times.is_empty() and _capture_dir != "" and _t(now) >= _capture_times[0]:
		var shot_t: float = _capture_times.pop_front()
		if _capture_hide_ui:
			for layer in get_tree().root.find_children("*", "CanvasLayer", true, false): layer.visible = false
		get_viewport().get_texture().get_image().save_png(_capture_dir.path_join("frame_%03d.png" % int(shot_t)))
		if _capture_times.is_empty(): get_tree().quit()   # capture runs end at their last shot
	if frame_ms >= _spike_ms and _frames > 30:
		_sec_spikes += 1
		_write({"kind": "spike", "t": _t(now), "ms": snappedf(frame_ms, 0.1), "state": _state(),
			"top": _top(costs, func(c): return c[1])})

	if now - _sec_start >= 1000000:
		_flush_second(now)

	if _graph_layer.visible: _graph.queue_redraw()

func _write_frame(now: int, frame_ms: float, costs: Dictionary) -> void:
	var scopes := {}
	for label in costs:
		var c: Array = costs[label]
		scopes[label] = [snappedf(c[1] / 1000.0, 0.001), c[0]]
	var row := {"f": _frames, "t": _t(now), "ms": snappedf(frame_ms, 0.01), "state": _state(), "scopes": scopes}
	if Engine.time_scale != 1.0: row["time_scale"] = snappedf(Engine.time_scale, 0.001)
	if get_tree().paused:
		row["paused"] = true
		var sc := get_tree().current_scene
		if sc != null and "contact_authority" in sc and sc.contact_authority != null and not sc.contact_authority.unresolved_continuation.is_empty():
			row["pause_reason"] = "contact_reset: " + str(sc.contact_authority.unresolved_continuation).left(400)
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("get_players"):
		for p in scene.get_players(): row["p%d" % p.actor_id] = _v(p.global_position)
		# Motion (tools/motion_report.py): what is drawn this frame, i.e. the
		# interpolated transforms, plus each player's intended speed.
		var drawn := {}
		var cam := get_viewport().get_camera_3d()
		if cam != null: drawn["cam"] = _v(cam.get_global_transform_interpolated().origin)
		# Where two fixed court points land on screen (centre, far corner): shows
		# any camera move, including turns, zoom and lens offsets.
		if cam != null:
			var px_a: Vector2 = cam.unproject_position(Vector3.ZERO)
			var px_b: Vector2 = cam.unproject_position(Vector3(3.05, 0.0, -6.7))
			drawn["cam_px"] = [snappedf(px_a.x, 0.1), snappedf(px_a.y, 0.1), snappedf(px_b.x, 0.1), snappedf(px_b.y, 0.1)]
		var ball = scene.get("ball")
		if ball is Node3D: drawn["ball"] = _v(ball.get_global_transform_interpolated().origin)
		for p in scene.get_players():
			drawn["p%d" % p.actor_id] = _v(p.get_global_transform_interpolated().origin)
			var want = p.get("current_velocity")
			if want is Vector3: drawn["v%d" % p.actor_id] = snappedf(Vector2(want.x, want.z).length(), 0.001)
			# The card joints as drawn last frame (tools/tremor_report.py).
			var rig = p.get_parent().get_node_or_null("PixelCards_%d" % p.get_instance_id()) if p.get_parent() != null else null
			if rig != null and not rig.drawn.is_empty():
				var joints := {}
				for k in rig.drawn: joints[k] = _v(rig.drawn[k])
				if p.paddle_node != null: joints["paddle"] = _v(p.paddle_node.get_global_transform_interpolated().origin)
				drawn["j%d" % p.actor_id] = joints
		row["drawn"] = drawn
	if not _events.is_empty():
		row["ev"] = _events
		_events = []
	_frame_file.store_line(JSON.stringify(row, "", false))

# Gameplay notes from game code (one small row each, always on), e.g. each AI
# shot plan. Read by tools/shot_report.py.
func note(kind: String, data: Dictionary) -> void:
	data["tick"] = Engine.get_physics_frames()
	_write({"kind": "note", "note": kind, "t": _t(Time.get_ticks_usec()), "data": data})

# ---- events (frame log only): what happened, for the debugging timeline ----
var _events: Array = []
var _ev_state := ""
var _ev_scene: Node = null

func _event(kind: String, data: Dictionary = {}) -> void:
	data["kind"] = kind
	data["tick"] = Engine.get_physics_frames()
	# Point-level events also go to perf.jsonl on every run (a few per point), so
	# bench/phone reports can summarise gameplay; the frame log gets all of them.
	if kind in ["state", "rally_end", "post_hit", "body_hit", "hit", "bounce"]:   # bounce: actual landings
		_write({"kind": "event", "event": kind, "t": _t(Time.get_ticks_usec()), "data": data})
	if _frame_file != null: _events.append(data)

func _hook_events(scene: Node) -> void:
	if scene == _ev_scene: return
	_ev_scene = scene
	var ball = scene.get("ball")
	if ball != null:
		ball.actor_hit_paddle.connect(func(a, team, _side): _event("hit", {"actor": a, "team": team, "pos": _v(ball.global_position), "vel": _v(ball.linear_velocity)}))
		ball.actor_hit_body.connect(func(a, team, _side): _event("body_hit", {"actor": a, "team": team, "pos": _v(ball.global_position)}))
		ball.bounced.connect(func(at): _event("bounce", {"pos": _v(at)}))
	var scorer = scene.get("rally_scorer")
	if scorer != null:
		scorer.rally_ended.connect(func(w, reason, detail): _event("rally_end", {"winner": w, "reason": reason, "detail": detail}))
		scorer.rally_pending.connect(func(w, reason, detail): _event("rally_pending", {"winner": w, "reason": reason, "detail": detail}))
	var serve = scene.get("game_serve")
	if serve != null:
		serve.serve_launched.connect(func(team): _event("serve", {"team": team, "pos": _v(ball.global_position) if ball != null else []}))
		serve.serve_phase_changed.connect(func(phase, _style): _event("serve_phase", {"phase": phase}))
	var between = scene.get("between_point_controller")
	if between != null: between.phase_changed.connect(func(phase): _event("between_phase", {"phase": phase}))
	var net = scene.get_node_or_null("Net")
	if net != null and net.has_signal("ball_hit_post"): net.ball_hit_post.connect(func(at): _event("post_hit", {"pos": _v(at)}))
	if scene.get("score_left") != null: _event("score", {"left": scene.score_left, "right": scene.score_right})

# ---- motion jitter (always on): counts per second + burst snapshots ----
# For every drawn object (camera, ball, players; interpolated = what is on
# screen) compare each frame's movement with its neighbours. Counted into the
# "jitter" field of each "sec" row as "<obj>:<kind>:<zone>:<state>"; zone is where a
# player is (behind = past the baseline). 3+ events for one object within
# 0.5 s writes a "jitter_burst" row with the last ~2 s of positions.
const JIT_MOVING := 0.3      # m/s: neighbours slower than this = standing
const JIT_STALL := 0.25
const JIT_POP := 3.0
const JIT_BUFFER := 120
var _sec_jitter: Dictionary = {}
var _sec_state_frames: Dictionary = {}   # state -> frames this second (exact jitter rates)
var _jit_prev: Array = []          # last 3 frames: {t, ms, state, pos: {obj: Vector3}}
var _jit_buffer: Array = []        # last JIT_BUFFER frames for burst snapshots
var _jit_recent: Dictionary = {}   # obj -> Array of event times (s)
var _jit_last_burst: Dictionary = {}   # obj -> time of its last snapshot

func _motion_frame(now: int, frame_ms: float, delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("get_players"): return
	_hook_events(scene)
	var st := _state()
	if st != _ev_state:
		_event("state", {"from": _ev_state, "to": st})
		_ev_state = st
	if get_tree().paused: return
	var pos := {}
	var cam := get_viewport().get_camera_3d()
	if cam != null: pos["cam"] = cam.get_global_transform_interpolated().origin
	var ball = scene.get("ball")
	if ball is Node3D: pos["ball"] = ball.get_global_transform_interpolated().origin
	for p in scene.get_players(): pos["p%d" % p.actor_id] = p.get_global_transform_interpolated().origin
	# Speeds use the engine frame delta (game time), not wall time: right on the
	# phone and on --fixed-fps benches alike.
	var frame := {"t": _t(now), "ms": frame_ms, "dt": maxf(delta, 1e-4), "state": st, "pos": pos}
	_sec_state_frames[st] = int(_sec_state_frames.get(st, 0)) + 1
	_jit_prev.append(frame)
	if _jit_prev.size() > 3: _jit_prev.pop_front()
	_jit_buffer.append(frame)
	if _jit_buffer.size() > JIT_BUFFER: _jit_buffer.pop_front()
	if _jit_prev.size() < 3: return
	var a: Dictionary = _jit_prev[0]; var b: Dictionary = _jit_prev[1]; var c: Dictionary = _jit_prev[2]
	for obj in b.pos:
		if not a.pos.has(obj) or not c.pos.has(obj): continue
		var d1: Vector3 = b.pos[obj] - a.pos[obj]
		var d2: Vector3 = c.pos[obj] - b.pos[obj]
		var s1: float = d1.length() / float(b.dt)
		var s2: float = d2.length() / float(c.dt)
		# Judge frame b's step (d1) against its neighbours' speeds.
		var around: float = (_jit_speed(obj) + s2) * 0.5
		_jit_store_speed(obj, s1)
		if around < JIT_MOVING: continue
		var kind := ""
		if s1 < JIT_STALL * around: kind = "stall"
		elif s1 > JIT_POP * around and s1 > 1.0: kind = "pop"
		elif d1.dot(d2) < 0.0 and _jit_prev_step.has(obj) and d1.dot(_jit_prev_step[obj]) < 0.0: kind = "reverse"
		_jit_prev_step[obj] = d1
		if kind == "": continue
		var key := "%s:%s:%s:%s" % [obj, kind, _jit_zone(obj, b.pos[obj]), b.state]
		_sec_jitter[key] = int(_sec_jitter.get(key, 0)) + 1
		var times: Array = _jit_recent.get(obj, [])
		times.append(float(b.t))
		while not times.is_empty() and float(b.t) - float(times[0]) > 0.5: times.pop_front()
		_jit_recent[obj] = times
		if times.size() >= 3 and float(b.t) - float(_jit_last_burst.get(obj, -10.0)) > 3.0:
			_jit_last_burst[obj] = float(b.t)
			_write_jitter_burst(obj, kind, b)

var _jit_speeds: Dictionary = {}
var _jit_prev_step: Dictionary = {}
func _jit_speed(obj: String) -> float: return float(_jit_speeds.get(obj, 0.0))
func _jit_store_speed(obj: String, v: float) -> void: _jit_speeds[obj] = v

func _jit_zone(obj: String, at: Vector3) -> String:
	if not obj.begins_with("p"): return "-"
	var z := absf(at.z)
	return "behind" if z > 6.7 else ("kitchen" if z < 2.13 else "court")

func _write_jitter_burst(obj: String, kind: String, at: Dictionary) -> void:
	var frames := []
	for f in _jit_buffer:
		var row := {"t": f.t, "ms": snappedf(f.ms, 0.01), "state": f.state}
		for k in f.pos: row[k] = _v(f.pos[k])
		frames.append(row)
	var scopes := {}
	for label in _sec_costs: scopes[label] = snappedf(_sec_costs[label][1] / 1000.0, 0.01)
	_write({"kind": "jitter_burst", "t": at.t, "obj": obj, "last_kind": kind, "state": at.state,
		"zone": _jit_zone(obj, at.pos[obj]), "time_scale": Engine.time_scale, "worst_scope_ms_this_sec": scopes, "frames": frames})

# ---- pose trace (--pose-trace=path): joint positions per physics tick, for before/after diffs ----

func _physics_process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("get_players"): return
	var row := {"tick": Engine.get_physics_frames()}
	var ball = scene.get("ball")
	if ball is Node3D: row["ball"] = _v(ball.global_position)
	for p in scene.get_players():
		var nodes: Array = _pose_nodes.get(p.get_instance_id(), [])
		if nodes.is_empty():
			for n in p.find_children("*", "Node3D", true, false):
				if n.name.ends_with("Pivot") or n.name in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]: nodes.append(n)
			_pose_nodes[p.get_instance_id()] = nodes
		var joints := {}
		for n in nodes: joints[n.name if not joints.has(n.name) else "%s#%d" % [n.name, joints.size()]] = _v(n.global_position)
		joints["root"] = _v(p.global_position)
		if p.paddle_node:
			var t: Transform3D = p.paddle_node.global_transform
			joints["paddle"] = _v(t.origin)
			joints["paddle_x"] = _v(t.origin + t.basis.x * 0.1)
			joints["paddle_y"] = _v(t.origin + t.basis.y * 0.1)
		row["p%d" % p.actor_id] = joints
		row["i%d" % p.actor_id] = _pose_info(p)
		row["f%d" % p.actor_id] = _foot_info(p)
	if ball != null and "flight_id" in ball: row["b"] = [int(ball.last_hit_by), int(ball.flight_id), 1 if ball.is_in_play else 0, int(ball.last_hit_actor_id) if "last_hit_actor_id" in ball else -1]
	_pose_file.store_line(JSON.stringify(row, "", false))

# Which poses a player is playing this tick, for tools/pose_timeline.py:
# [stroke posture id, base pose id, base pose mix onto the stroke, swing phase (-1 none), flags,
#  body [pivot pitch, pivot roll, crouch, runtime crouch, runtime pitch, runtime roll]]
# flags: c charging, s swing contact window, f follow-through, v serve, r special reach
func _pose_info(p) -> Array:
	var base_mix := 0.0
	if p.pose_controller != null:
		var b = p.pose_controller.get_base_pose_def()
		if b != null: base_mix = snappedf(b.stroke_overlay_mix, 0.01)
	var phase := -1
	var flags := ""
	if p.posture != null and p.posture.human_contact != null: phase = int(p.posture.human_contact.phase)
	var h = p.hitting
	if h != null:
		if h.charge_visual_active: flags += "c"
		if h.stroke_contact_active: flags += "s"
		if h.is_in_follow_through: flags += "f"
		if h.serving_visual_active: flags += "v"
	if p.special_reach_driver != null and p.special_reach_driver.active: flags += "r"
	# Body as driven this tick: pivot pitch/roll (deg), crouch; and the composed runtime pose
	# (stroke + base) it aims for: crouch, pitch, roll.
	var body := []
	if p.body_pivot != null:
		body = [snappedf(rad_to_deg(p.body_pivot.rotation.x), 0.1), snappedf(rad_to_deg(p.body_pivot.rotation.z), 0.1), snappedf(p.body_anim.crouch_amount if p.body_anim != null else 0.0, 0.01)]
		var rt = p.get_runtime_posture_def()
		if rt != null: body += [snappedf(rt.crouch_amount, 0.01), snappedf(rt.body_pitch_deg, 0.1), snappedf(rt.body_roll_deg, 0.1)]
	# AI prediction this tick: [predicted contact posture, time to contact (s), charging 0/1,
	#  shot charge 0..1 (-1 none), ball flight id, predicted contact height (m), reachable 0/1]
	var ai := []
	var brain = p.ai_brain if p.is_ai else null
	if brain != null:
		var charge: float = float(brain.motion_context.get("charge", -1.0)) if not brain.motion_context.is_empty() else -1.0
		ai = [int(brain.ai_desired_posture), snappedf(brain.ai_selected_contact_time, 0.01), 1 if brain.ai_is_charging else 0,
			snappedf(charge, 0.01), int(brain._observed_flight_id), snappedf(brain.ai_predicted_contact_position.y, 0.01),
			1 if brain.ai_selected_contact_reachable else 0]
	return [int(p.paddle_posture), int(p.base_pose_state), base_mix, phase, flags, body, ai]

# Footwork this tick, for tools/footwork_audit.py (lists: tools/pose_diff.py skips them):
# [state, gait, phase, right foot planted 0/1, left 0/1, split-step phase, side step ("lead",
#  "close" or ""), lunge 0/1, push-off 0/1, last reach 0/1, held-shot footwork state,
#  jump (0 none, 1 two-foot leap, 2 scissor kick), special move ("" or erne phase / reach kind), speed m/s,
#  flags: p feet held / put down for a contact, l lunge step out, b braking, s serve step-through]
func _foot_info(p) -> Array:
	var legs = p.leg_ik
	if legs == null: return []
	var split := "ready"
	if p.pose_controller != null and p.pose_controller.get("split_step") != null: split = str(p.pose_controller.split_step.phase)
	var held := ""
	if p.posture != null and p.posture.human_contact != null and p.posture.human_contact.footwork != null and p.posture.human_contact.footwork.active:
		held = str(p.posture.human_contact.footwork.state)
	var special := ""
	if p.erne_action != null and p.erne_action.active: special = "erne:" + str(p.erne_action.get("phase"))
	elif p.special_reach_driver != null and p.special_reach_driver.active: special = str(p.special_reach_driver.kind)
	var striding: bool = float(legs.side_stride_recent) > 0.5
	return [str(legs.locomotion_state), str(legs.locomotion_gait), str(legs.locomotion_phase), 1 if legs.right_foot_locked else 0, 1 if legs.left_foot_locked else 0,
		split, str(legs._side_last) if striding else "", 1 if striding and float(legs.side_lunge) > 0.5 else 0, 1 if legs._side_push else 0, 1 if legs._side_reach else 0,
		held, (2 if int(p.jump_style) == 1 else 1) if p.is_jumping else 0, special, snappedf(Vector2(p.current_velocity.x, p.current_velocity.z).length(), 0.01),
		legs.foot_flags() if legs.has_method("foot_flags") else ""]

func _v(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_graph_layer.visible = not _graph_layer.visible

func _flush_second(now: int) -> void:
	var n := _sec_frames.size()
	var sorted := _sec_frames.duplicate()
	sorted.sort()
	var total := 0.0
	var slow: int = 0   # frames that missed a 60 fps slot (Settings.ADAPT_SLOW_MS)
	for f in sorted:
		total += f
		if f >= 21.0: slow += 1
	var per_frame := {}
	for label in _sec_costs:
		var s: Array = _sec_costs[label]
		per_frame[label] = [snappedf(s[0] / 1000.0 / n, 0.01), snappedf(s[1] / 1000.0, 0.01), snappedf(float(s[2]) / n, 0.01)]
	var top := {}
	var labels := per_frame.keys()
	labels.sort_custom(func(a, b): return per_frame[a][0] > per_frame[b][0])
	for i in labels.size(): top[labels[i]] = per_frame[labels[i]]   # all scopes, sorted by cost
	_write({"kind": "sec", "t": _t(now), "fps": n, "state": _state(),
		"avg_ms": snappedf(total / n, 0.1), "max_ms": snappedf(sorted[n - 1], 0.1),
		"p95_ms": snappedf(sorted[int(n * 0.95)], 0.1), "spikes": _sec_spikes,
		"cpu_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
		"phys_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1),
		"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"scopes": top, "jitter": _sec_jitter, "state_frames": _sec_state_frames,
		"canary_ms": _canary_ms(), "max_fps": Engine.max_fps, "slow": slow,
		"tick_f": [int(_sec_tick_frames[0]), snappedf(_sec_tick_frames[1] / maxf(_sec_tick_frames[0], 1.0), 0.1), snappedf(_sec_tick_frames[2], 0.1), int(_sec_tick_frames[3])],
		"free_f": [int(_sec_free_frames[0]), snappedf(_sec_free_frames[1] / maxf(_sec_free_frames[0], 1.0), 0.1), snappedf(_sec_free_frames[2], 0.1), int(_sec_free_frames[3])],
		"eng_phys_avg": snappedf(_sec_engine_phys / n, 0.01), "eng_proc_avg": snappedf(_sec_engine_proc / n, 0.01)})
	_sec_tick_frames = [0, 0.0, 0.0, 0]; _sec_free_frames = [0, 0.0, 0.0, 0]
	_sec_engine_phys = 0.0; _sec_engine_proc = 0.0
	if PerfToggles.mask() != _toggle_mask: _write_toggles()
	_sec_frames.clear()
	_sec_costs.clear()
	_sec_spikes = 0
	_sec_jitter = {}
	_sec_state_frames = {}
	_sec_start = now

var _seen_physics_frame: int = -1
var _sec_tick_frames: Array = [0, 0.0, 0.0, 0]   # frames with a physics tick this second: count, total ms, worst ms, over 17.5 ms
var _sec_free_frames: Array = [0, 0.0, 0.0, 0]   # frames without one
var _sec_engine_phys: float = 0.0
var _sec_engine_proc: float = 0.0

# ---- performance plan helpers (docs/PERFORMANCE_PLAN.md, working method + step 0) ----
var _custom_out := false
var _toggle_mask: int = -1
var _canary_sink: float = 0.0
const KEEP_LOGS := 5
const CANARY_LOOPS := 3000   # ~0.09 ms on the Mac, expect ~0.2 ms on the phone cold

# Active PerfToggles (one row at start and whenever a switch changes), plus what they set.
func _write_toggles() -> void:
	_toggle_mask = PerfToggles.mask()
	_write({"kind": "toggles", "t": _t(Time.get_ticks_usec()), "toggles": PerfToggles.active(),
		"max_physics_steps": Engine.max_physics_steps_per_frame, "max_fps": Engine.max_fps})

# A fixed workload timed once a second: the same math every time, so its time only moves when
# the processor itself slows (thermal throttling), separate from the game's own work.
func _canary_ms() -> float:
	var t0: int = Time.get_ticks_usec()
	var acc: float = _canary_sink
	var x: float = 1.0001
	for i in CANARY_LOOPS:
		x = x * 1.0000001 + 0.5
		acc += sqrt(x) * 0.001 - floorf(acc)
	_canary_sink = acc * 0.0
	return snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.001)

# The phone overwrites perf.jsonl at every launch: keep the last five as perf.1 ... perf.5.
func _rotate_logs(path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path): return
	var base: String = abs_path.get_basename()
	var ext: String = abs_path.get_extension()
	var oldest: String = "%s.%d.%s" % [base, KEEP_LOGS, ext]
	if FileAccess.file_exists(oldest): DirAccess.remove_absolute(oldest)
	for i in range(KEEP_LOGS - 1, 0, -1):
		var from: String = "%s.%d.%s" % [base, i, ext]
		if FileAccess.file_exists(from): DirAccess.rename_absolute(from, "%s.%d.%s" % [base, i + 1, ext])
	DirAccess.rename_absolute(abs_path, "%s.1.%s" % [base, ext])

# label -> [ms total this frame, calls], largest first
func _top(costs: Dictionary, key: Callable) -> Dictionary:
	var labels := costs.keys()
	labels.sort_custom(func(a, b): return key.call(costs[a]) > key.call(costs[b]))
	var out := {}
	for i in mini(TOP_SCOPES, labels.size()):
		var c: Array = costs[labels[i]]
		out[labels[i]] = [snappedf(c[1] / 1000.0, 0.01), c[0]]
	return out

func _state() -> String:
	var scene := get_tree().current_scene
	if scene == null: return "none"
	var gs = scene.get("game_state")
	if gs == null: return scene.name
	return ["WAITING", "SERVING", "PLAYING", "POINT_SCORED"][int(gs)] if int(gs) < 4 else str(gs)

func _t(now: int) -> float:
	return snappedf((now - _t0) / 1000000.0, 0.01)

func _write(row: Dictionary) -> void:
	if _file == null: return
	_file.store_line(JSON.stringify(row, "", false))
	_file.flush()

# ---- on-screen graph (F3) ----

func _build_graph() -> void:
	_graph_layer = CanvasLayer.new()
	_graph_layer.layer = 128
	_graph_layer.visible = false
	add_child(_graph_layer)
	_graph = Control.new()
	_graph.position = Vector2(8, 8)
	_graph.size = Vector2(GRAPH_SAMPLES, 110)
	_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_graph.draw.connect(_draw_graph)
	_graph_layer.add_child(_graph)

func _draw_graph() -> void:
	var h := _graph.size.y
	var scale := h / 66.0   # top of graph = 66 ms
	_graph.draw_rect(Rect2(Vector2.ZERO, _graph.size), Color(0, 0, 0, 0.6))
	for ref in [16.7, 33.3]:
		var y: float = h - ref * scale
		_graph.draw_line(Vector2(0, y), Vector2(_graph.size.x, y), Color(1, 1, 1, 0.3))
	var last := 0.0
	for i in _history.size():
		var ms := _history[i]
		last = ms
		var col := Color.GREEN if ms < 17.5 else (Color.YELLOW if ms < 34.0 else Color.RED)
		_graph.draw_line(Vector2(i, h), Vector2(i, h - minf(ms, 66.0) * scale), col)
	var font := ThemeDB.fallback_font
	_graph.draw_string(font, Vector2(4, 14), "%d fps  %.1f ms  %s" % [Engine.get_frames_per_second(), last, _state()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
