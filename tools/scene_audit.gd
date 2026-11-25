extends Node
## Scene audit (debug tool, data only): what the game camera sees of the barangay world.
## Started by barangay_world.gd when the game runs with `-- --scene-audit=<out.json>`
## (tools/scene_audit.sh). Twice a second it projects a list of named places through the
## live camera and keeps, per place and per camera kind (centre, serve, between points):
## share of samples on screen, and size on screen in viewport pixels per metre (min, mean,
## max). At the end it writes those plus the cost of every environment mesh (vertices,
## triangles, instances), node and label counts, and the renderer's draw calls.
## Read it with `python3 tools/scene_audit.py <out.json>`.

const SAMPLE := 0.5

var out_path := ""
var world: Node3D
var _t := 0.0
var _stats := {}        # kind -> name -> [samples, on_screen, px_min, px_sum, px_max]
var _draws: Array = []
var _prims: Array = []
var _kinds := {}
var _swapped := false
var _gpu: Array = []       # ms the GPU spent on the root viewport, per sample
var _cpu_r: Array = []     # ms the renderer's CPU side spent on it
var _reaches := {}      # kind -> depth row z -> [half-width on the ground, top height] (last sample)

# [name, end (0 hall, 1 pandesal, -1 court), local position]
const PLACES := [
	["court: near baseline", -1, Vector3(0, 0.08, 6.7)],
	["court: kitchen line far", -1, Vector3(0, 0.08, -2.13)],
	["court: far baseline", -1, Vector3(0, 0.08, -6.7)],
	["net: post right", -1, Vector3(3.35, 0.9, 0)],
	["net: post left", -1, Vector3(-3.35, 0.9, 0)],
	["curb: right mid", -1, Vector3(7.6, 0.1, 0)],
	["curb: far end", -1, Vector3(0, 0.1, -14.1)],
	["curb: near end", -1, Vector3(0, 0.1, 14.1)],
	["new: hoop backboard", 0, Vector3(0, 3.43, -13.3)],
	["new: hoop pole base", 0, Vector3(0, 0.1, -14.55)],
	["new: palm crown behind store", 0, Vector3(8.5, 6.3, -23.1)],
	["new: palm crown hall gap", 0, Vector3(2.6, 5.9, -24.3)],
	["new: palm crown behind house", 0, Vector3(-8.4, 6.6, -24.3)],
	["new: bananas hall gap", 0, Vector3(1.8, 2.0, -23.0)],
	["new: LIGA banner", 0, Vector3(-1.72, 0.95, -19.43)],
	["new: ICE board", 0, Vector3(6.0, 0.55, -17.15)],
	["new: trompa", 0, Vector3(-0.72, 4.18, -19.3)],
	["new: piko chalk", 0, Vector3(4.95, 0.07, -8.4)],
	["new: tin plants", 0, Vector3(-8.6, 0.4, -17.7)],
	["new: kite on wire", 0, Vector3(7.95, 3.9, -18.1)],
	["new: birds hall ridge", 0, Vector3(-4.1, 4.72, -24.0)],
	["new: towel on net pole", -1, Vector3(3.44, 0.9, 0)],
	["new: hoop backboard (pandesal)", 1, Vector3(0, 3.43, -13.3)],
	["new: POST NO BILL wall", 1, Vector3(-0.75, 0.4, -25.29)],
	["new: palm crown (pandesal)", 1, Vector3(-4.8, 6.4, -26.8)],
	["new: holen ring", 1, Vector3(4.7, 0.07, -9.3)],
	["new: birds waiting shed", 1, Vector3(-3.0, 2.78, -24.85)],
	["side: scorer table", 0, Vector3(6.1, 0.8, -3.2)],
	["side: queue chairs", 0, Vector3(-6.55, 0.5, -6.2)],
	["side: ball kid by post", 0, Vector3(6.45, 0.3, 1.0)],
	["hall end: crowd bench", 0, Vector3(-3.2, 0.6, -12.4)],
	["hall end: cooler", 0, Vector3(-0.5, 0.3, -12.3)],
	["hall end: chickens", 0, Vector3(2.7, 0.2, -12.3)],
	["hall end: tricycles", 0, Vector3(7.9, 0.8, -16.0)],
	["hall end: flagpole base", 0, Vector3(0.4, 0.5, -19.0)],
	["hall end: flag", 0, Vector3(1.0, 6.7, -19.0)],
	["hall end: hall sign", 0, Vector3(-3.4, 3.33, -19.2)],
	["hall end: hall door", 0, Vector3(-3.4, 1.6, -21.0)],
	["hall end: store window", 0, Vector3(5.0, 1.6, -18.5)],
	["hall end: store sign", 0, Vector3(5.55, 3.0, -18.4)],
	["hall end: house balcony", 0, Vector3(-9.2, 3.5, -17.0)],
	["hall end: banderitas", 0, Vector3(0, 5.8, -15.15)],
	["hall end: bg row 1", 0, Vector3(0, 2.0, -32.0)],
	["hall end: bg row 3", 0, Vector3(0, 3.0, -64.0)],
	["pandesal end: audience", 1, Vector3(-3.0, 0.6, -12.4)],
	["pandesal end: cart spot", 1, Vector3(6.55, 1.0, -13.1)],
	["pandesal end: sticker post", 1, Vector3(1.4, 2.0, -15.0)],
	["pandesal end: waiting shed", 1, Vector3(-2.9, 1.5, -23.4)],
	["pandesal end: panaderya sign", 1, Vector3(-9.7, 3.15, -23.9)],
	["pandesal end: carinderia", 1, Vector3(5.0, 1.5, -24.0)],
]


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	# `--scene-audit-swap`: face the pandesal end, as the pause menu's "Court view" does,
	# without touching the saved setting.
	if OS.get_cmdline_user_args().has("--scene-audit-swap"):
		world.transform.basis = Basis(Vector3.UP, PI)
		world._floor.set_shader_parameter("flip", -1.0)
		world._extras.apply_view(1)
		world._bake_mask()
		world._live_end = 1
		_swapped = true


func _process(delta: float) -> void:
	_t += delta
	if _t < SAMPLE: return
	_t = 0.0
	var cam := get_viewport().get_camera_3d()
	if cam == null or world == null: return
	var game: Node = world._game
	var kind := "center"
	var rig = game.get("camera_rig")
	if rig != null and rig.get("gameplay_camera") != null: kind = str(rig.gameplay_camera.active_kind)
	if rig != null and rig._between_point_camera.active: kind = "between"
	if int(game.game_state) != 2 and kind == "center": kind = "center (not playing)"
	if world._live_end == 1: kind += " / pandesal end"
	_kinds[kind] = int(_kinds.get(kind, 0)) + 1
	if not _stats.has(kind): _stats[kind] = {}
	var rect := get_viewport().get_visible_rect()
	var near: Node3D = world._near
	for place in PLACES:
		var local: Vector3 = place[2]
		var p: Vector3 = (near.global_transform if int(place[1]) == 1 else world.global_transform) * local
		var s: Array = _stats[kind].get(place[0], [0, 0, 1e9, 0.0, 0.0, [0, 0]])
		s[0] += 1
		if not cam.is_position_behind(p):
			var a := cam.unproject_position(p)
			if rect.has_point(a):
				var px := a.distance_to(cam.unproject_position(p + Vector3.UP))
				s[1] += 1
				s[2] = minf(s[2], px)
				s[3] += px
				s[4] = maxf(s[4], px)
				s[5] = [roundi(a.x), roundi(a.y)]
		_stats[kind][place[0]] = s
	# how far the view reaches: half-width on the ground and top height, per depth row
	var reach := {}
	for z: float in [10.0, 6.7, 0.0, -6.7, -12.0, -15.0, -19.0, -24.0]:
		var zw := z
		reach[str(z)] = [_reach(cam, rect, Vector3(0, 0.08, zw), Vector3.RIGHT, 40.0), _reach(cam, rect, Vector3(0, 0.08, zw), Vector3.UP, 30.0)]
	_reaches[kind] = reach
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	_cpu_r.append(RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()))
	_draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_prims.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))


## Largest step from `from` along `dir` that is still on screen (0 if `from` itself is not).
func _reach(cam: Camera3D, rect: Rect2, from: Vector3, dir: Vector3, limit: float) -> float:
	var lo := 0.0
	var hi := limit
	for i in 12:
		var mid := (lo + hi) * 0.5
		var p := from + dir * mid
		if not cam.is_position_behind(p) and rect.has_point(cam.unproject_position(p)): lo = mid
		else: hi = mid
	return snappedf(lo, 0.1)


func _exit_tree() -> void:
	if out_path.is_empty() or world == null: return
	var meshes: Array = []
	var labels := 0
	var nodes := 0
	var stack: Array = [world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		nodes += 1
		for c in n.get_children(): stack.append(c)
		if n is Label3D: labels += 1
		elif n is MultiMeshInstance3D and n.multimesh != null:
			var v := _verts(n.multimesh.mesh)
			meshes.append({"name": str(n.name), "verts": v, "instances": n.multimesh.instance_count, "tris": v / 3 * n.multimesh.instance_count})
		elif n is MeshInstance3D and n.mesh != null:
			var v := _verts(n.mesh)
			meshes.append({"name": str(n.name), "verts": v, "instances": 1, "tris": v / 3, "area": _area(n)})
	var rect := get_viewport().get_visible_rect()
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify({"viewport": [rect.size.x, rect.size.y], "kinds": _kinds, "places": _stats, "reach": _reaches,
		"meshes": meshes, "labels": labels, "nodes": nodes, "people": world._people.size(),
		"draws": _draws, "prims": _prims, "gpu_ms": _gpu, "render_cpu_ms": _cpu_r}))


## Surface area (m2) of a non-indexed triangle mesh: all, and within 45 m of the court centre.
func _area(mi: MeshInstance3D) -> Array:
	if not (mi.mesh is ArrayMesh) or mi.mesh.get_surface_count() == 0: return [0, 0]
	var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] != null and mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() > 0: return [0, 0]
	var all := 0.0
	var near := 0.0
	for i in range(0, v.size() - 2, 3):
		var a := (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).length() * 0.5
		all += a
		if Vector2(v[i].x, v[i].z).length() < 45.0: near += a
	return [roundi(all), roundi(near)]


func _verts(mesh: Mesh) -> int:
	var total := 0
	if mesh is ArrayMesh:
		for i in mesh.get_surface_count(): total += mesh.surface_get_array_len(i)
	elif mesh != null:
		for i in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(i)
			var idx = arrays[Mesh.ARRAY_INDEX]
			total += idx.size() if idx != null and idx.size() > 0 else arrays[Mesh.ARRAY_VERTEX].size()
	return total
