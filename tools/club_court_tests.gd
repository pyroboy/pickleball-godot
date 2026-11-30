extends SceneTree
## Club Court checks (scripts/environment/club_court_world.gd, scripts/environment/courts.gd):
## the venue catalogue and setting, the hall built on a bare court (meshes, labels, no collision),
## the walls and roof outside the match camera's reach, the baked static shadows (the net's shadow
## is in the mask), the scoreboard following the score, and the change of ends turning the sun.
## Run: godot --headless --path . -s tools/club_court_tests.gd

var _checks := 0
var _failed := 0

func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_failed += 1
		print("FAIL  ", what)


class FakeGame extends Node3D:
	var score_left := 0
	var score_right := 0
	var flipped := false
	func view_flipped() -> bool: return flipped


func _initialize() -> void:
	var Courts = load("res://scripts/environment/courts.gd")
	var Club = load("res://scripts/environment/club_court_world.gd")
	var Sun = load("res://scripts/graphics/sun_light.gd")
	var ShadowMask = load("res://scripts/graphics/shadow_mask.gd")
	var settings = root.get_node("Settings")
	_ok(Courts.IDS.size() == Courts.NAMES.size() and Courts.IDS[0] == "barangay" and Courts.IDS.has("club"), "catalogue: barangay first, club listed")
	_ok(int(settings.DEFAULTS.get("gameplay.court", -1)) == Courts.IDS.find("club"), "players start on the Club Court")
	_ok(int(settings.PINNED_DEFAULTS.get("gameplay.court", -1)) == 0, "benches and pinned tool runs stay on the barangay")
	_ok(settings.INT_CHOICES.get("gameplay.court", 0) == Courts.IDS.size(), "gameplay.court is clamped to the catalogue")

	var game := FakeGame.new()
	root.add_child(game)
	var surface := MeshInstance3D.new()
	surface.name = "CourtSurface"
	surface.mesh = PlaneMesh.new()
	game.add_child(surface)
	var holder := Node3D.new()
	game.add_child(holder)
	var version_before: int = ShadowMask.version
	var world = Club.new()
	world.setup(game, holder)
	await process_frame
	await process_frame
	_ok(world.get_parent() == holder and world.name == "ClubCourtWorld", "world added under the arena node")
	var meshes := 0
	var labels := 0
	var bodies := 0
	for n in world.find_children("*", "", true, false):
		if n is MeshInstance3D: meshes += 1
		if n is Label3D: labels += 1
		if n is CollisionObject3D: bodies += 1
	_ok(meshes == 9, "nine meshes: floor, hall, lights, glass, two shaft sets, dust, sky, shadow layer (got %d)" % meshes)
	_ok(world.SKY_RADIUS > Vector2(world.HALF.x, world.HALF.y).length() + world.HEIGHT, "the sky dome is outside the whole hall")
	_ok(labels == 8, "eight labels: title, two scores and the banner at each end (got %d)" % labels)
	_ok(bodies == 0, "nothing has collision")
	_ok(surface.material_override == world._floor, "the court surface wears the hall floor (one seamless floor)")
	# walls and roof outside the match camera (bench frame log: y 7.1-10.2, |z| 11.4-15.8, |x| < 0.3)
	_ok(world.HEIGHT > 10.2 + 1.0, "roof above the highest camera")
	_ok(world.HALF.y > 15.8 + 1.0, "end walls behind the farthest camera")
	_ok(world.HALF.x > world.RUNOFF_HALF.x + 3.0, "room beside the run-off for the benches")
	var hall: MeshInstance3D = world.get_node("ClubHall")
	var aabb: AABB = hall.mesh.get_aabb()
	_ok(aabb.position.y > -0.01 and aabb.end.y < world.HEIGHT + 0.3, "hall geometry between floor and roof")
	_ok(absf(aabb.position.z) < world.HALF.y + 0.3 and absf(aabb.position.x) < world.HALF.x + 0.3, "hall geometry inside the walls")
	# static shadows: published, and the net's shadow is in the mask
	_ok(ShadowMask.version > version_before and ShadowMask.texture == world._mask_tex, "shadow mask published")
	var img: Image = world._mask_img
	var net_px := 0
	var dark_px := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var v := img.get_pixel(x, y).r
			if v > 0.01: dark_px += 1
			var wz: float = world.MASK_RECT.position.y + (y + 0.5) * world.MASK_TEXEL
			var wx: float = world.MASK_RECT.position.x + (x + 0.5) * world.MASK_TEXEL
			if v > 0.01 and absf(wx) < 3.0 and absf(wz) < 1.5: net_px += 1
	_ok(net_px > 200, "the net's shadow is baked beside the net (%d texels)" % net_px)
	_ok(dark_px < img.get_width() * img.get_height() / 4 / 10, "static shadows cover under a tenth of the floor (%d)" % dark_px)
	# sunlight: the shafts on the sun-side windows only, every sun reader pointed at that side
	var shafts: Array = world._shafts
	var band: Vector4 = world._floor.get_shader_parameter("win_band")
	_ok(shafts.size() == 2 and shafts[0].visible and not shafts[1].visible, "unflipped: the sun comes in on the -x side")
	_ok(band.x < 0.0 and band.w > 0.5 and Sun.to_sun().x < 0.0, "the floor's sun patches trace to the -x windows")
	var dust_aabb: AABB = world.get_node("ClubDust").mesh.get_aabb()
	_ok(dust_aabb.position.y > 0.0 and dust_aabb.end.y < world.GLASS_Y.y and absf(dust_aabb.position.x) < world.HALF.x, "dust floats inside the hall, below the glass")
	# the ray-traced light bake is loaded and matches the hall (re-run tools/bake_club_light.gd after changing it)
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(world.BAKE_DIR + "/bake.json"))
	_ok(meta is Dictionary and int(meta.hall_vertices) == hall.mesh.surface_get_array_len(0), "the light bake matches the hall (else re-run tools/bake_club_light.gd)")
	var gi: Vector4 = world._floor.get_shader_parameter("gi_on")
	_ok(world._gi_loaded and gi.x > 0.5 and gi.y < 0.0 and world._toon.get_shader_parameter("gi_a") is ImageTexture3D, "baked light on the floor and the hall, sun side -x")
	# the scoreboards follow the score
	game.score_left = 3
	game.score_right = 5
	await process_frame
	var boards: Array = world._score_labels
	_ok(boards.size() == 2 and str(boards[0][0].text) == "3" and str(boards[0][1].text) == "5", "scoreboard shows 3 - 5")
	# change of ends: the sun turns with the camera, the boards swap sides, the mask is baked again
	var v_before: int = ShadowMask.version
	game.flipped = true
	await process_frame
	_ok(Sun.flipped, "the sun follows the change of ends")
	_ok(ShadowMask.version > v_before, "the mask is baked again for the turned sun")
	_ok(str(boards[0][0].text) == "5" and str(boards[0][1].text) == "3", "after the change of ends the board shows 5 - 3")
	band = world._floor.get_shader_parameter("win_band")
	_ok(shafts[1].visible and not shafts[0].visible and band.x > 0.0, "after the change of ends the sun comes in on the +x side")
	game.flipped = false
	await process_frame
	_ok(not Sun.flipped, "the sun turns back")
	print("CLUB COURT  %d checks, %d failed" % [_checks, _failed])
	game.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)
