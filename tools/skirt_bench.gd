extends SceneTree
## Skirt bench (visual only; tools/skirt_bench.sh runs it): a real doubles match with every player
## in the Sunny look, rendered in a window, card debug colours on (PICKLEBALL_CARD_DEBUG=parts
## colours: the skirt pink, the bottom card purple). Per frame, for one player:
##   - the view: the match camera, or the Home hero's (--sb-view=hero: three-quarter front, 4 deg
##     above the hips, following them): panty pixels left showing round the hips, skirt pixels,
##     and flicker (pixels that go panty, skirt, panty or skirt, panty, skirt over three frames);
##     thigh pixels beside the skirt in its upper part (the upper thigh's texels poking out past
##     the skirt's side) and inside it (seen through it);
##   - --sb-view=orbit: one run through ORBIT_YAWS x ORBIT_ELEVS camera angles round the player
##     (yaw from her facing), ORBIT_DWELL frames each in turn, the first ORBIT_SKIP after a
##     change not counted; the summary has a line per angle;
##   - the cloth (skirt_cloth.gd) in the hips' own frame: pops (a point's second difference over
##     1 cm in a frame), shimmer (the same, 1 to 10 mm, at points that should be still), how deep it
##     goes into a thigh, stretch, points above the waistband.
## The cards face the main camera, so each view is its own run (same seed: the same play).
## Args: --sb-out=<json> --sb-view=match|hero --sb-secs=20 --sb-actor=0

const PINK := Color8(227, 122, 187)
const PURPLE := Color8(88, 50, 146)
const TOL := 18
const CROP := 120                 # px half size of the window round the hips (match view)
const HERO_YAW := 0.5             # home_court_scene.gd VIEW_YAW
const HERO_DIST := 3.68           # ... FRAME_HEIGHT_M at its FOV
const HERO_UP := 0.25             # ... VIEW_HEIGHT
const HERO_FOV := 12.0            # narrower than the Home's 34: the hips fill the window
const CAM_EASE := 0.2             # the hero camera follows the drawn hips this much a frame
const ORBIT_YAWS := 8             # camera directions round the player, from her facing
const ORBIT_ELEVS := [4.0, 22.0, 42.0]   # degrees above the hips: the Home hero's, a replay's, the match camera's
const ORBIT_DWELL := 24           # frames at an angle before the next
const ORBIT_SKIP := 8             # ... of which the first are not counted (the cards turn to the new camera)
const THIGHS := [[220, 73, 74], [178, 40, 50], [140, 20, 36], [98, 3, 22]]   # thigh cards in the debug colours: right, left, right outline, left outline
const UPPER := 0.35               # share of the skirt's rows, from its top toward the hem's middle row, where a thigh beside it is the hip poking out (lower down a leg comes out under a short skirt, as it should)

var _game
var _out := "user://skirt_bench.json"
var _view := "match"
var _secs := 20.0
var _actor := 0
var _frames := 0
var _cam: Camera3D
var _masks: Array = []            # the last two frames' codes round the hips (0 other, 1 panty, 2 skirt)
var _prev_local: Array = []       # the last two frames' cloth points in the hips' frame
var _rows: Array = []
var _started := false
var _cam_at := Vector3.INF
var _cam_fwd := Vector3.ZERO
var _dump: Array = []            # --sb-dump=F,F: frames to print a coarse map of
var _lining := false              # --sb-lining: the skirt's inside drawn on its far half (off in the game), to compare
var _angle := -1                  # orbit: the angle shown (yaw index + ORBIT_YAWS * elevation index)
var _angle_since := 0             # ... and for how many frames

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sb-out="): _out = a.substr(9)
		if a.begins_with("--sb-view="): _view = a.substr(10)
		if a.begins_with("--sb-secs="): _secs = float(a.substr(10))
		if a.begins_with("--sb-actor="): _actor = int(a.substr(11))
		if a == "--sb-lining": _lining = true
		if a.begins_with("--sb-dump="):
			for v in a.substr(10).split(","): _dump.append(int(v))
	root.get_node("Settings").set_session_override("video.motion_smear", 0.0)
	_game = load("res://scenes/game.tscn").instantiate()
	_game.ready.connect(func():
		for q in _game.get_players(): q.set_meta("look_id", "sunny"))
	root.add_child.call_deferred(_game)

func _rig_of(q) -> Node:
	return q.get_parent().get_node_or_null("PixelCards_%d" % q.get_instance_id())

func _process(_delta: float) -> bool:
	if _game == null or not _game.is_inside_tree(): return false
	if current_scene != _game: current_scene = _game
	_frames += 1
	if _frames < 90: return false   # the match settles in
	var q = _game.get_player_by_actor_id(_actor)
	var rig = _rig_of(q) if q != null else null
	if rig == null or rig.get("_skirt") == null: return false
	if not _started:
		_started = true
		for p in _game.get_players():
			var r = _rig_of(p)
			if r != null: r._card_param("debug_parts", 1.0)
			if r != null and r.get("_skirt") != null and _lining: r._skirt.set_param("lining", 1.0)
		for n in root.find_children("*", "CanvasLayer", true, false):
			var sc: Script = n.get_script()
			if n.visible and not (sc != null and sc.resource_path.ends_with("pixel_post.gd")): n.visible = false
		if _view == "hero" or _view == "orbit":
			_cam = Camera3D.new()
			_cam.fov = HERO_FOV
			_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # placed each frame: no tick interpolation
			root.add_child(_cam)
	# The hips as the cards draw them (the skirt's frame), not the newest tick's: those step every
	# other frame at 60 fps, and a camera on them made every edge go back and forth.
	var hips: Vector3 = rig._skirt.frame_hips.origin
	if _cam != null:
		var fwd: Vector3 = rig._skirt.frame_hips.basis.z
		fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
		_cam_at = hips if _cam_at == Vector3.INF else _cam_at.lerp(hips, CAM_EASE)
		_cam_fwd = fwd if _cam_fwd == Vector3.ZERO else _cam_fwd.slerp(fwd, CAM_EASE).normalized()
		var dir: Vector3 = _cam_fwd.rotated(Vector3.UP, HERO_YAW)
		var up_m: float = HERO_UP
		var flat_m: float = HERO_DIST
		if _view == "orbit":
			var angle: int = ((_frames - 90) / ORBIT_DWELL) % (ORBIT_YAWS * ORBIT_ELEVS.size())
			if angle != _angle:
				_angle = angle
				_angle_since = 0
				_masks.clear()
			_angle_since += 1
			dir = _cam_fwd.rotated(Vector3.UP, TAU * float(angle % ORBIT_YAWS) / float(ORBIT_YAWS))
			var elev: float = deg_to_rad(ORBIT_ELEVS[angle / ORBIT_YAWS])
			up_m = HERO_DIST * sin(elev)
			flat_m = HERO_DIST * cos(elev)
		_cam.global_position = _cam_at + dir * flat_m + Vector3.UP * up_m
		_cam.look_at(_cam_at, Vector3.UP)
		_cam.current = true
	_measure(rig, hips)
	if float(_frames - 90) / 60.0 >= _secs:
		_finish()
		return true
	return false

func _measure(rig, hips: Vector3) -> void:
	var row := {"f": _frames, "angle": _angle, "seen": _view != "orbit" or _angle_since > ORBIT_SKIP + 1}
	# The picture: last frame's (this frame is not drawn yet; one frame behind is fine for counts).
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var img: Image = root.get_texture().get_image()
	var c: Vector2 = cam.unproject_position(hips) * (Vector2(img.get_size()) / root.get_viewport().get_visible_rect().size)
	var half: int = int(CROP * img.get_height() / root.get_viewport().get_visible_rect().size.y) if _view == "match" else int(img.get_height() * 0.3)
	var x0: int = clampi(int(c.x) - half, 0, img.get_width() - 1)
	var y0: int = clampi(int(c.y) - half, 0, img.get_height() - 1)
	var w: int = mini(half * 2, img.get_width() - x0)
	var h: int = mini(half * 2, img.get_height() - y0)
	var part: Image = img.get_region(Rect2i(x0, y0, w, h))
	part.convert(Image.FORMAT_RGB8)
	if _view != "match":   # the close views at half size (every 2nd pixel): the counting is script, a quarter of the time
		w /= 2
		h /= 2
		part.resize(w, h, Image.INTERPOLATE_NEAREST)
	var data: PackedByteArray = part.get_data()
	var codes := PackedByteArray()
	codes.resize(w * h)
	var panty: int = 0
	var skirt: int = 0
	for i in w * h:
		var r: int = data[i * 3]
		var g: int = data[i * 3 + 1]
		var b: int = data[i * 3 + 2]
		if absi(r - 88) + absi(g - 50) + absi(b - 146) <= TOL:
			codes[i] = 1
			panty += 1
		elif absi(r - 227) + absi(g - 122) + absi(b - 187) <= TOL:
			codes[i] = 2
			skirt += 1
		elif r > 80 and g < 90 and b < 90:
			for k in THIGHS.size():
				var t: Array = THIGHS[k]
				if absi(r - t[0]) + absi(g - t[1]) + absi(b - t[2]) <= TOL:
					codes[i] = 3 + (k & 1)   # 3: the right leg's colours, 4: the left's (the mirrored cards)
					break
	var flicker: int = 0
	if _masks.size() == 2 and _masks[0].size() == codes.size() and _masks[1].size() == codes.size():
		var a: PackedByteArray = _masks[0]
		var bm: PackedByteArray = _masks[1]
		for i in codes.size():
			var now: int = codes[i]
			if now != 0 and now < 3 and a[i] == now and bm[i] != 0 and bm[i] < 3 and bm[i] != now: flicker += 1
	if _frames in _dump:
		print("MAP frame %d (%s view, angle %d): P panty, S skirt, T thigh, f flicker" % [_frames, _view, _angle])
		var st: int = maxi(w / 60, 1)
		for yy in range(0, h, st * 2):
			var line := ""
			for xx in range(0, w, st):
				var cp := 0
				var cs := 0
				var cf := 0
				var ct := 0
				for dy in st * 2:
					for dx in st:
						var i: int = (yy + dy) * w + xx + dx
						if yy + dy >= h or xx + dx >= w: continue
						if codes[i] == 1: cp += 1
						elif codes[i] == 2: cs += 1
						elif codes[i] >= 3: ct += 1
						if _masks.size() == 2 and _masks[0].size() == codes.size() and codes[i] != 0 and _masks[0][i] == codes[i] and _masks[1][i] != 0 and _masks[1][i] != codes[i]: cf += 1
				line += "f" if cf > 0 else ("P" if cp > 0 else ("S" if cs > st else ("T" if ct > st else " ")))
			print("  " + line)
	_masks.append(codes)
	if _masks.size() > 2: _masks.pop_front()
	# Panty pixels below the hem (no skirt under them in their column: seen under the skirt, which
	# is fine, user 2026-11-28) and the rest (beside or through it: the ones to fix).
	var lowest := PackedInt32Array()
	lowest.resize(w)
	lowest.fill(-1)
	for yy in h:
		for xx in w:
			if codes[yy * w + xx] == 2: lowest[xx] = yy
	var below: int = 0
	for yy in h:
		for xx in w:
			if codes[yy * w + xx] == 1 and yy > lowest[xx]: below += 1
	# Thigh pixels the skirt should cover:
	#   beside its top: in the skirt's top rows (from its top, UPPER of the way to the hem's
	#     middle row), left of its leftmost or right of its rightmost pixel of the row, within
	#     reach of it (another player may be in the window): the hip poking out past the skirt.
	#     Lower down a thigh beside the skirt is a leg coming out under a short skirt (a crouch
	#     puts the thigh forward under the hem line): not counted.
	#   through it: skirt above and below in its column;
	#   in the opening: skirt below it in its column, none above (the hips inside the waistband,
	#     seen from above: body where body is, reported only).
	var highest := PackedInt32Array()
	highest.resize(w)
	highest.fill(-1)
	for yy in range(h - 1, -1, -1):
		for xx in w:
			if codes[yy * w + xx] == 2: highest[xx] = yy
	var hems: Array = []
	for xx in w:
		if lowest[xx] >= 0: hems.append(lowest[xx])
	hems.sort()
	var top: int = -1
	var span_lo := PackedInt32Array()
	var span_hi := PackedInt32Array()
	span_lo.resize(h)
	span_hi.resize(h)
	for yy in h:
		var lo: int = -1
		var hi: int = -1
		for xx in w:
			if codes[yy * w + xx] == 2:
				if lo < 0: lo = xx
				hi = xx
		span_lo[yy] = lo
		span_hi[yy] = hi
		if hi - lo >= 3 and top < 0: top = yy
	var thigh_side: int = 0
	var thigh_in: int = 0
	var thigh_over: int = 0
	if top >= 0 and hems.size() > 0:
		var reach: int = w / 6
		var zone_end: int = top + int(float(hems[hems.size() / 2] - top) * UPPER)
		for yy in h:
			for xx in w:
				if codes[yy * w + xx] < 3: continue
				if yy >= top and yy <= zone_end and span_lo[yy] >= 0 and (xx < span_lo[yy] or xx > span_hi[yy]):
					if xx >= span_lo[yy] - reach and xx <= span_hi[yy] + reach: thigh_side += 1
				elif yy < lowest[xx]:
					if yy > highest[xx]: thigh_in += 1
					else: thigh_over += 1
	row.thigh_side = thigh_side
	row.thigh_in = thigh_in
	row.thigh_over = thigh_over
	row.panty_below = below
	row.panty_side = panty - below
	row.panty = panty
	row.skirt = skirt
	row.flicker = flicker
	# The cloth, in the hips' frame.
	var cloth = rig._skirt
	var frame: Transform3D = cloth.frame_hips
	row.steps = cloth.frame_steps
	var inv: Transform3D = frame.affine_inverse()
	var local := PackedVector3Array()
	for p in cloth.points(): local.append(inv * p)
	var pop: float = 0.0
	if _prev_local.size() == 2:
		for n in range(cloth.COLS, local.size()):
			pop = maxf(pop, (local[n] - 2.0 * _prev_local[1][n] + _prev_local[0][n]).length())
	_prev_local.append(local)
	if _prev_local.size() > 2: _prev_local.pop_front()
	var thighs: Array = cloth._body_shown()[1]
	# The body as the cloth saw it, for tools/skirt_replay.gd (the cloth alone on this motion, no rendering).
	var b: Basis = frame.basis
	var body := [b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, frame.origin.x, frame.origin.y, frame.origin.z]
	for leg in thighs:
		for v in leg: body.append_array([v.x, v.y, v.z])
	row.body = body
	# How far the hips the cards show are from the newest tick's (where the skirt hung before it
	# took the cards' blend: it ran ahead of the body by this much when moving).
	var was_tick: bool = rig._tick_read
	rig._tick_read = true
	row.lead_mm = cloth._hips_frame().origin.distance_to(frame.origin) * 1000.0
	rig._tick_read = was_tick
	row.pop_mm = pop * 1000.0
	row.deep_mm = cloth.deepest_in_body(frame, thighs) * 1000.0 if thighs.size() == 2 else 0.0
	row.stretch = cloth.worst_stretch()
	var band: float = local[0].y
	var above: int = 0
	for n in range(cloth.COLS, local.size()):
		if local[n].y > band: above += 1
	row.above = above
	_rows.append(row)

func _finish() -> void:
	var n: int = _rows.size()
	var keys := ["panty", "panty_side", "panty_below", "thigh_side", "thigh_in", "thigh_over", "skirt", "flicker", "pop_mm", "deep_mm", "stretch", "above", "steps", "lead_mm"]
	var picture := ["panty", "panty_side", "panty_below", "thigh_side", "thigh_in", "thigh_over", "skirt", "flicker"]   # counted in seen frames only
	var summary := {"view": _view, "frames": n}
	for k in keys:
		var vals: Array = []
		for r in _rows:
			if bool(r.seen) or not (k in picture): vals.append(float(r[k]))
		vals.sort()
		var total: float = 0.0
		for v in vals: total += v
		var m: int = vals.size()
		summary[k] = {"mean": total / maxf(m, 1), "p95": vals[int(0.95 * (m - 1))] if m > 0 else 0.0, "max": vals[-1] if m > 0 else 0.0}
	if _view == "orbit":
		var angles: Array = []
		for a in ORBIT_YAWS * ORBIT_ELEVS.size():
			var line := {"yaw": 360 * (a % ORBIT_YAWS) / ORBIT_YAWS, "elev": ORBIT_ELEVS[a / ORBIT_YAWS], "frames": 0}
			for k in picture: line[k] = 0.0
			for r in _rows:
				if int(r.angle) != a or not bool(r.seen): continue
				line.frames += 1
				for k in picture: line[k] += float(r[k])
			for k in picture: line[k] /= maxf(line.frames, 1)
			angles.append(line)
		summary.angles = angles
	var pops: int = 0
	var flick_frames: int = 0
	var show_frames: int = 0
	for r in _rows:
		if float(r.pop_mm) > 10.0: pops += 1
		if not bool(r.seen): continue
		if int(r.flicker) > 0: flick_frames += 1
		if int(r.panty) > 0: show_frames += 1
	summary.pop_frames = pops
	var still: int = 0
	for r in _rows:
		if int(r.steps) != 1: still += 1
	summary.frames_not_one_step = still
	summary.flicker_frames = flick_frames
	summary.panty_frames = show_frames
	var f := FileAccess.open(_out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"summary": summary, "rows": _rows}))
	f.close()
	summary.erase("angles")
	print("SKIRT_BENCH ", JSON.stringify(summary))
