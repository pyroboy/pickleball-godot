extends Node3D
## Club Court world (visual only): a covered club hall, indoors, with no audience. A fresh
## acrylic court on a green run-off laid on polished maple boards (shaders/club_floor.gdshader);
## padded navy wall pads with a teal stripe, painted block walls, steel columns, a band of
## clerestory windows along both sides that lets the afternoon sun in (the same sun the player
## cards and shadows use, scripts/graphics/sun_light.gd), steel roof trusses with rows of LED
## panels, a duct run, and at each end a scoreboard, the club banner, exit doors and a water
## station. Courtside: team benches with towels and bottles, an umpire chair, a ball cart and
## potted plants.
##
## Light and air: the sun comes in through the window band on one side (the side behind-left
## of the camera, which swaps with a change of ends) and lands as striped warm patches on the
## floor, the far wall and the furniture; in the hall's haze each pane shows as a soft shaft
## (shaders/club_light_shafts.gdshader) and dust motes glint inside them
## (shaders/club_dust.gdshader). One shared trace (shaders/club_sun_window.gdshaderinc) decides
## what the sun reaches, so patches, shafts and dust agree. A light distance haze softens the
## far end and the roof. Their clocks are fed from here, so a pause stops them.
##
## Same contract as the barangay world (scripts/environment/barangay_world.gd): nothing has
## collision, nothing goes under a player, nothing writes game state, no randomness from the
## global generator. Static props are one merged mesh, the glowing parts (LED panels, window
## glass, signs) another; the static shadows (net, posts, furniture) are one baked mask
## published to ShadowMask, drawn by one ground layer. Per frame it only checks the change of
## ends and the score. Both ends are built the same, so a change of ends needs no turn.
## Cheaper to draw than the barangay: no crowd, animals, cloth, clouds or distance fog.

const Kit := preload("res://scripts/environment/env_mesh_kit.gd")
const Pal := preload("res://scripts/environment/env_palette.gd")
const ToonShader := preload("res://shaders/env_toon.gdshader")
const FloorShader := preload("res://shaders/club_floor.gdshader")
const MaskShader := preload("res://shaders/shadow_ground.gdshader")
const NetProfile := preload("res://scripts/net_profile.gd")
const Sun := preload("res://scripts/graphics/sun_light.gd")
const ShadowMask := preload("res://scripts/graphics/shadow_mask.gd")
const MaterialPrewarm := preload("res://scripts/graphics/material_prewarm.gd")
const PixelFont := preload("res://assets/fonts/arjo_pixel.fnt")
const ShaftShader := preload("res://shaders/club_light_shafts.gdshader")
const DustShader := preload("res://shaders/club_dust.gdshader")
const PixelPost := preload("res://scripts/graphics/pixel_post.gd")
const SkyShader := preload("res://shaders/club_sky.gdshader")
const GlassShader := preload("res://shaders/club_glass.gdshader")
const SKY_RADIUS := 70.0
## The ray-traced light bake (tools/bake_club_light.gd; re-run it after changing the hall).
const BAKE_DIR := "res://assets/club_light"
const GI_CELL := 0.5              # the bake's volume cell (tools/bake_club_light.gd CELL)
const GI_STRENGTH := 0.8          # how strongly the baked light shades (club_gi.gdshaderinc)
const GI_BOUNCE := 0.35           # how much warm sun bounce it adds

const HALF := Vector2(11.0, 18.0)       # inside of the walls (x, z), m
const HEIGHT := 12.0                    # ceiling; the match camera tops out near 10.2 m
const GROUND_Y := 0.066                 # just under the court surface (top 0.075)
const MASK_Y := 0.078                   # over the court lines, under the players' shadows
const MASK_RECT := Rect2(-11.0, -18.0, 22.0, 36.0)
const MASK_TEXEL := 0.04
const COURT_HALF := Vector2(3.05, 6.705)
const RUNOFF_HALF := Vector2(5.2, 9.75)        # 34 x 64 ft, the recommended play area
const BAYS := [-15.0, -9.0, -3.0, 3.0, 9.0, 15.0]   # column / truss lines (z)
const LIGHT_ROWS := [-5.0, 0.0, 5.0]               # LED rows (x)
const GLASS_X := 10.98                  # the window glass plane (both sides, |x|)
const GLASS_Y := Vector2(8.05, 10.55)   # bottom / top of the glass band
const PANES := 24                       # 1.5 m panes along each side (mullions as _wall)
const SUN_PATCH := Vector3(1.6, 1.4, 1.12)   # what direct sun multiplies a lit face by
const HAZE := Vector3(10.0, 0.035, 0.24)     # start m, per m, most (env_toon `haze`)
const DUST_PER_SIDE := 1600

var _game: Node
var _toon: ShaderMaterial
var _glow: ShaderMaterial
var _floor: ShaderMaterial
var _mask_mat: ShaderMaterial
var _mask_img: Image
var _mask_tex: ImageTexture
var _far_tex: ImageTexture
var _casters: Array = []          # [PackedVector3Array world points, opacity, ground y]
var _flipped := false
var _score := Vector2i(-1, -1)
var _score_labels: Array = []     # per end: [left, right]
var _shaft_mat: ShaderMaterial
var _dust_mat: ShaderMaterial
var _shafts: Array = []           # [-x side, +x side] MeshInstance3D
var _glass: SurfaceTool           # the clerestory panes (see-through, their own material)
var _glass_mat: ShaderMaterial
var _sky_mat: ShaderMaterial
var _gi_loaded := false
var _clock := 0.0
var _render_px := Vector2.ZERO


func setup(game: Node, parent: Node3D) -> void:
	_game = game
	name = "ClubCourtWorld"
	parent.add_child(self)
	Sun.set_flipped(false)   # a new match starts unflipped (static state outlives the scene)
	_toon = ShaderMaterial.new()
	_toon.shader = ToonShader
	_toon.set_shader_parameter("gain", Pal.GAIN)
	_toon.set_shader_parameter("light_dir", Sun.to_sun())
	# indoor light is soft: the bands sit close together (lights all round, no deep shade)
	_toon.set_shader_parameter("lit_band", Vector3(1.04, 1.02, 0.98))
	_toon.set_shader_parameter("mid_band", Vector3(0.9, 0.9, 0.95))
	_toon.set_shader_parameter("dark_band", Vector3(0.78, 0.78, 0.85))
	_toon.set_shader_parameter("fog", Vector3.ZERO)
	_toon.set_shader_parameter("court_half", COURT_HALF)
	_glow = _toon.duplicate()
	for band in ["lit_band", "mid_band", "dark_band"]: _glow.set_shader_parameter(band, Vector3.ONE)
	var apron := game.find_child("CourtApron", true, false)
	if apron is Node3D: apron.visible = false       # the floor shader draws the surround
	_build_floor(game)
	var hall := Kit.begin()
	var glow := Kit.begin()
	_glass = Kit.begin()
	_build_shell(hall, glow)
	_build_roof(hall, glow)
	for end: float in [-1.0, 1.0]: _build_end(hall, glow, end)
	_build_courtside(hall)
	_net_shadow()
	_add_mesh("ClubHall", hall, _toon)
	_add_mesh("ClubLights", glow, _glow)
	_build_shafts()
	_build_dust()
	_build_sky()
	_load_bake()
	_apply_sun()
	_build_mask()
	_bake_mask()
	# The match (not the title's quiet court): draw its materials once while it loads.
	if game.get_script() != null and str(game.get_script().resource_path) == "res://scripts/game.gd":
		MaterialPrewarm.run(game)


func _c(code: String) -> Color:
	return Pal.hex(code)


func _add_mesh(label: String, st: SurfaceTool, material: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = st.commit()
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _label(text: String, pos: Vector3, height: float, color: Color, yaw := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = PixelFont
	l.font_size = 9        # the bitmap font's own size (arjo_pixel.fnt), so it is not rescaled
	l.pixel_size = height / 9.0
	l.modulate = color
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.outline_size = 0
	l.shaded = false
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.position = pos
	l.rotation.y = yaw
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	return l


## A static caster box for the baked mask (world space).
func _shadow_box(center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	var pts := PackedVector3Array()
	for k in 8:
		pts.append(center + basis * (Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1) * size * 0.5))
	_casters.append([pts, Sun.SHADOW_OPACITY, GROUND_Y])


# ------------------------------------------------------------------ floor

func _build_floor(game: Node) -> void:
	_floor = ShaderMaterial.new()
	_floor.shader = FloorShader
	# Court blue: darker than the blue team's kit, away from the ball's yellow-green.
	var cols := {"court": "#2c5878", "court_lt": "#34627f", "kitchen": "#3d7595", "kitchen_lt": "#467d9b",
		"runoff": "#3a6b57", "runoff_lt": "#42735f", "border": "#e9ebe6",
		"wood": "#c49b6a", "wood_lt": "#cfa776", "wood_dk": "#ad8559", "seam": "#94704a"}
	for k in cols: _floor.set_shader_parameter(k, _c(cols[k]))
	_floor.set_shader_parameter("gain", Pal.GAIN)
	_floor.set_shader_parameter("court_half", COURT_HALF)
	_floor.set_shader_parameter("runoff_half", RUNOFF_HALF)
	_floor.set_shader_parameter("light_rows", Vector3(LIGHT_ROWS[0], LIGHT_ROWS[1], LIGHT_ROWS[2]))
	var ground := MeshInstance3D.new()
	ground.name = "ClubFloor"
	var plane := PlaneMesh.new()
	plane.size = HALF * 2.0 + Vector2(1.0, 1.0)
	ground.mesh = plane
	ground.position = Vector3(0, GROUND_Y, 0)
	ground.material_override = _floor
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	# court_branding.gd sets its own surface material right after this setup returns, so
	# put the shared floor on the court surface one frame later (one seamless floor).
	_court_floor.call_deferred(game)


func _court_floor(game: Node) -> void:
	var surface := game.find_child("CourtSurface", true, false)
	if surface is MeshInstance3D:
		surface.material_override = _floor


# ------------------------------------------------------------------ walls

## One wall face from u0 to u1 along its length, at `inset` from the hall's edge: pads,
## stripe, block paint, (side walls) clerestory windows, upper band. `axis` 0: a side wall at
## x = sign * HALF.x running along z; 1: an end wall at z = sign * HALF.y running along x.
func _wall(st: SurfaceTool, glow: SurfaceTool, axis: int, sign: float, u0: float, u1: float, windows: bool) -> void:
	var edge: float = (HALF.x if axis == 0 else HALF.y) * sign
	var into := -sign   # toward the court
	var at := func(u: float, y: float, depth: float) -> Vector3:
		return Vector3(edge + into * depth, y, u) if axis == 0 else Vector3(u, y, edge + into * depth)
	var size := func(len_u: float, h: float, d: float) -> Vector3:
		return Vector3(d, h, len_u) if axis == 0 else Vector3(len_u, h, d)
	var mid := (u0 + u1) * 0.5
	var length := u1 - u0
	var paint := _c("#dcd9d1")
	var course := _c("#cfccc4")
	# the wall itself (open at the window band, where the sky shows), then everything in front of it
	if windows:
		Kit.box(st, at.call(mid, GLASS_Y.x * 0.5, -0.1), size.call(length, GLASS_Y.x, 0.2), paint, Basis.IDENTITY, false)
		Kit.box(st, at.call(mid, (GLASS_Y.y + HEIGHT) * 0.5, -0.1), size.call(length, HEIGHT - GLASS_Y.y, 0.2), paint, Basis.IDENTITY, false)
	else:
		Kit.box(st, at.call(mid, HEIGHT * 0.5, -0.1), size.call(length, HEIGHT, 0.2), paint, Basis.IDENTITY, false)
	# skirting, pads with a backing (the seams), teal stripe
	Kit.box(st, at.call(mid, GROUND_Y + 0.06, 0.03), size.call(length, 0.12, 0.06), _c("#2a2f38"))
	Kit.box(st, at.call(mid, 1.13, 0.02), size.call(length, 1.98, 0.04), _c("#1c2533"))
	var pads := maxi(1, int(round(length / 1.5)))
	var pw := length / pads
	for k in pads:
		var u := u0 + pw * (k + 0.5)
		Kit.box(st, at.call(u, 1.14, 0.07), size.call(pw - 0.04, 1.92, 0.06), _c("#27384f") if k % 2 == 0 else _c("#2b3d55"))
	Kit.box(st, at.call(mid, 2.19, 0.03), size.call(length, 0.12, 0.05), _c("#2f9a94"))
	# block courses: fine darker lines every 0.4 m on the painted wall
	var top_paint := 8.0 if windows else HEIGHT - 0.6
	var y := 2.6
	while y < top_paint - 0.1:
		Kit.box(st, at.call(mid, y, 0.005), size.call(length, 0.025, 0.01), course)
		y += 0.4
	if windows:
		# sill, glass band, mullions, head
		Kit.box(st, at.call(mid, 8.0, 0.08), size.call(length, 0.12, 0.16), _c("#a3a8ad"))
		Kit.box(_glass, at.call(mid, 9.3, 0.01), size.call(length, 2.5, 0.02), Color.WHITE)
		var n := maxi(1, int(round(length / 1.5)))
		for k in n + 1:
			var u := u0 + length * float(k) / n
			Kit.box(st, at.call(u, 9.3, 0.05), size.call(0.08, 2.6, 0.08), _c("#46505b"))
		Kit.box(st, at.call(mid, 9.3, 0.04), size.call(length, 0.06, 0.06), _c("#46505b"))   # transom
		Kit.box(st, at.call(mid, 10.6, 0.06), size.call(length, 0.14, 0.12), _c("#a3a8ad"))
		Kit.box(st, at.call(mid, 11.3, 0.005), size.call(length, 1.4, 0.01), _c("#cbc8c1"))


func _build_shell(st: SurfaceTool, glow: SurfaceTool) -> void:
	for sign: float in [-1.0, 1.0]:
		_wall(st, glow, 0, sign, -HALF.y, HALF.y, true)
		_wall(st, glow, 1, sign, -HALF.x, HALF.x, false)
		# steel columns on the bay lines along the side walls, with base plates
		for z: float in BAYS:
			var x := sign * (HALF.x - 0.22)
			Kit.box(st, Vector3(x, HEIGHT * 0.5, z), Vector3(0.36, HEIGHT, 0.4), _c("#5c6671"))
			Kit.box(st, Vector3(x - sign * 0.19, HEIGHT * 0.5, z), Vector3(0.03, HEIGHT, 0.3), _c("#4d5660"))
			Kit.box(st, Vector3(x, GROUND_Y + 0.02, z), Vector3(0.5, 0.04, 0.56), _c("#454d56"))
	# corner columns
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			Kit.box(st, Vector3(sx * (HALF.x - 0.2), HEIGHT * 0.5, sz * (HALF.y - 0.2)), Vector3(0.4, HEIGHT, 0.4), _c("#5c6671"))


func _build_roof(st: SurfaceTool, glow: SurfaceTool) -> void:
	# deck and purlins
	Kit.box(st, Vector3(0, HEIGHT + 0.05, 0), Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0), _c("#3c434e"), Basis.IDENTITY, false)
	for x in range(-9, 10, 3):
		Kit.box(st, Vector3(float(x), HEIGHT - 0.12, 0), Vector3(0.12, 0.16, HALF.y * 2.0), _c("#59626d"))
	var steel := _c("#6e7884")
	for z: float in BAYS:
		var lo := HEIGHT - 1.2
		var hi := HEIGHT - 0.2
		Kit.beam(st, Vector3(-HALF.x, lo, z), Vector3(HALF.x, lo, z), 0.14, steel)
		Kit.beam(st, Vector3(-HALF.x, hi, z), Vector3(HALF.x, hi, z), 0.14, steel)
		var x := -HALF.x
		var up := true
		while x < HALF.x - 0.01:
			var nx := minf(x + 1.375, HALF.x)
			Kit.beam(st, Vector3(x, lo if up else hi, z), Vector3(nx, hi if up else lo, z), 0.07, steel)
			Kit.beam(st, Vector3(nx, lo, z), Vector3(nx, hi, z), 0.06, steel)
			x = nx
			up = not up
	# LED panels hung between the trusses: a dark housing, a bright face, two hanger wires
	for x: float in LIGHT_ROWS:
		for i in BAYS.size() - 1:
			var z: float = (BAYS[i] + BAYS[i + 1]) * 0.5
			var yy := HEIGHT - 1.6
			Kit.box(st, Vector3(x, yy + 0.05, z), Vector3(0.7, 0.08, 2.6), _c("#2f343c"))
			Kit.box(glow, Vector3(x, yy - 0.005, z), Vector3(0.6, 0.02, 2.5), _c("#fff8e8"))
			for dz: float in [-1.0, 1.0]:
				Kit.beam(st, Vector3(x, yy + 0.09, z + dz), Vector3(x, HEIGHT - 0.1, z + dz), 0.012, _c("#8a929b"))
	# square duct along one side, with hangers and round diffusers under it
	var duct := _c("#a3acb5")
	Kit.box(st, Vector3(-8.2, HEIGHT - 2.0, 0), Vector3(0.7, 0.55, HALF.y * 2.0 - 1.0), duct)
	for z in range(-15, 16, 5):
		Kit.box(st, Vector3(-8.2, HEIGHT - 2.32, float(z)), Vector3(0.5, 0.08, 0.5), _c("#8f98a1"))
		Kit.beam(st, Vector3(-8.2, HEIGHT - 1.7, float(z) + 0.4), Vector3(-8.2, HEIGHT - 0.2, float(z) + 0.4), 0.02, _c("#8a929b"))


## One end wall's furniture (end -1: the -z end, +1: the +z end), the same at both ends.
func _build_end(st: SurfaceTool, glow: SurfaceTool, end: float) -> void:
	var wz := end * HALF.y
	var into := -end
	var face := wz + into * 0.02
	var yaw := 0.0 if end < 0.0 else PI        # labels face the court
	# scoreboard: frame, dark face, centre divider; the two scores are labels
	var sb := Vector3(0, 6.6, wz + into * 0.2)
	Kit.box(st, sb, Vector3(4.6, 2.3, 0.3), _c("#3a414b"))
	Kit.box(st, sb + Vector3(0, 0, into * 0.16), Vector3(4.3, 2.0, 0.02), _c("#14181e"))
	Kit.box(glow, sb + Vector3(0, 0.82, into * 0.175), Vector3(4.1, 0.05, 0.01), _c("#2f9a94"))
	Kit.box(st, sb + Vector3(0, -0.1, into * 0.175), Vector3(0.04, 1.4, 0.01), _c("#3a414b"))
	var lbl_z := sb.z + into * 0.19
	_label("CLUB COURT", Vector3(0, sb.y + 0.6, lbl_z), 0.28, Color("#e9ebe6"), yaw)
	# screen left, seen from the court: -x at the -z end, +x at the +z end
	var left := _label("0", Vector3(1.05 * end, sb.y - 0.2, lbl_z), 1.0, Color("#ffcf6a"), yaw)
	var right := _label("0", Vector3(-1.05 * end, sb.y - 0.2, lbl_z), 1.0, Color("#ffcf6a"), yaw)
	_score_labels.append([left, right])
	# club banner under it: teal panel, white border, lettering
	var bn := Vector3(0, 3.6, face + into * 0.03)
	Kit.box(st, bn, Vector3(7.2, 1.1, 0.04), _c("#e9ebe6"))
	Kit.box(st, bn + Vector3(0, 0, into * 0.025), Vector3(7.0, 0.9, 0.02), _c("#24706c"))
	_label("PIXEL PICKLEBALL CLUB", bn + Vector3(0, 0.0, into * 0.04), 0.42, Color("#f4f5f1"), yaw)
	# exit doors at both corners, with frames, push bars and green signs
	for sx: float in [-1.0, 1.0]:
		var dx := sx * 7.4
		# (in front of the wall pads, which stand out 0.10 m)
		Kit.box(st, Vector3(dx, 1.17, face + into * 0.13), Vector3(1.9, 2.34, 0.06), _c("#5c6671"))
		for k: float in [-0.45, 0.45]:
			Kit.box(st, Vector3(dx + k, 1.1, face + into * 0.17), Vector3(0.86, 2.15, 0.04), _c("#8796a3"))
			Kit.box(st, Vector3(dx + k, 1.05, face + into * 0.21), Vector3(0.7, 0.06, 0.05), _c("#c7cdd2"))
		Kit.box(st, Vector3(dx, 2.6, face + into * 0.06), Vector3(0.7, 0.28, 0.1), _c("#2a2f38"))
		Kit.box(glow, Vector3(dx, 2.6, face + into * 0.115), Vector3(0.62, 0.2, 0.01), _c("#43c46e"))
		# wall-mounted speaker high in the corner
		Kit.box(st, Vector3(sx * 9.6, 8.6, face + into * 0.25), Vector3(0.45, 0.7, 0.4), _c("#2a2f38"), Basis(Vector3.UP, -sx * into * 0.5))
	# water station beside the right-hand door: cabinet, steel top, the bottle
	var ws := Vector3(5.6, 0.0, face + into * 0.35)
	Kit.box(st, ws + Vector3(0, 0.5, 0), Vector3(0.6, 1.0, 0.5), _c("#d7dbde"))
	Kit.box(st, ws + Vector3(0, 1.02, 0), Vector3(0.62, 0.04, 0.52), _c("#9aa2a9"))
	Kit.cylinder(st, ws + Vector3(0, 1.04, 0), 0.15, 0.15, 0.45, _c("#9fd3ea"), 8)
	_shadow_box(ws + Vector3(0, 0.75, 0), Vector3(0.6, 1.5, 0.5))
	# a potted plant in each corner beside the doors
	for sx: float in [-1.0, 1.0]:
		var pp := Vector3(sx * 9.3, 0.0, wz + into * 0.8)
		_plant(st, pp)


func _plant(st: SurfaceTool, at: Vector3) -> void:
	Kit.cylinder(st, at + Vector3(0, GROUND_Y, 0), 0.26, 0.32, 0.55, _c("#e6e3dc"), 8)
	Kit.cylinder(st, at + Vector3(0, GROUND_Y + 0.55, 0), 0.3, 0.3, 0.04, _c("#3b342c"), 8)
	var leaf := [_c("#3f7a45"), _c("#4f8c4f"), _c("#356b3c")]
	for k in 7:
		var ang := TAU * k / 7.0
		var dir := Vector3(cos(ang) * 0.45, 1.0, sin(ang) * 0.45).normalized()
		Kit.beam(st, at + Vector3(0, 0.6, 0), at + Vector3(0, 0.6, 0) + dir * (0.7 + 0.12 * (k % 3)), 0.12, leaf[k % 3])
	_shadow_box(at + Vector3(0, 0.6, 0), Vector3(0.7, 1.2, 0.7))


# ------------------------------------------------------------------ courtside

func _build_courtside(st: SurfaceTool) -> void:
	# team benches on the right side, one per half, facing the court
	var towel := [_c("#e9ebe6"), _c("#2f9a94")]
	for half: float in [-1.0, 1.0]:
		var c := Vector3(8.6, 0.0, half * 4.2)
		var frame := _c("#5c6671")
		Kit.box(st, c + Vector3(0, 0.46, 0), Vector3(0.45, 0.06, 2.4), _c("#b98f5f"))
		Kit.box(st, c + Vector3(0.24, 0.82, 0), Vector3(0.06, 0.4, 2.4), _c("#b98f5f"))
		for dz: float in [-1.05, 1.05]:
			Kit.box(st, c + Vector3(0, 0.23, dz), Vector3(0.42, 0.46, 0.05), frame)
			Kit.box(st, c + Vector3(0.24, 0.6, dz), Vector3(0.05, 0.6, 0.05), frame)
		Kit.box(st, c + Vector3(-0.02, 0.5, -0.5 * half), Vector3(0.36, 0.03, 0.5), towel[int(half > 0.0)])
		for k in 3:
			Kit.cylinder(st, c + Vector3(-0.32, GROUND_Y, 0.3 * k - 0.2), 0.04, 0.04, 0.24, _c("#7fb8d8") if k != 1 else _c("#e2e6e8"), 6)
		# a sports bag under the bench
		Kit.box(st, c + Vector3(0.0, GROUND_Y + 0.14, 0.6 * half), Vector3(0.32, 0.28, 0.7), _c("#3a4658"))
		_shadow_box(c + Vector3(0.05, 0.5, 0), Vector3(0.5, 1.0, 2.4))
	# umpire chair on the left side at the net
	var u := Vector3(-7.2, 0.0, 0.0)
	var leg := _c("#5c6671")
	for dx: float in [-0.3, 0.3]:
		for dz: float in [-0.3, 0.3]:
			Kit.beam(st, u + Vector3(dx, GROUND_Y, dz), u + Vector3(dx * 0.6, 1.4, dz * 0.6), 0.05, leg)
	Kit.box(st, u + Vector3(0, 1.42, 0), Vector3(0.5, 0.06, 0.5), _c("#24706c"))
	Kit.box(st, u + Vector3(-0.24, 1.75, 0), Vector3(0.06, 0.6, 0.5), _c("#24706c"))
	Kit.box(st, u + Vector3(0.0, 0.7, 0.0), Vector3(0.5, 0.04, 0.04), leg)
	for k in 4: Kit.box(st, u + Vector3(0.28, 0.2 + 0.3 * k, 0), Vector3(0.04, 0.03, 0.4), leg)   # ladder rungs
	_shadow_box(u + Vector3(0, 0.95, 0), Vector3(0.6, 1.9, 0.6))
	# ball cart in the far corner of the left side: wire basket on wheels
	var cart := Vector3(-8.6, 0.0, -9.0)
	var wire := _c("#9aa2a9")
	for dx: float in [-0.3, 0.3]:
		for dz: float in [-0.3, 0.3]:
			Kit.beam(st, cart + Vector3(dx, 0.12, dz), cart + Vector3(dx, 0.85, dz), 0.025, wire)
			Kit.box(st, cart + Vector3(dx, GROUND_Y + 0.05, dz), Vector3(0.06, 0.1, 0.1), _c("#2a2f38"))
	for y: float in [0.3, 0.85]:
		for side: float in [-0.3, 0.3]:
			Kit.beam(st, cart + Vector3(-0.3, y, side), cart + Vector3(0.3, y, side), 0.02, wire)
			Kit.beam(st, cart + Vector3(side, y, -0.3), cart + Vector3(side, y, 0.3), 0.02, wire)
	Kit.box(st, cart + Vector3(0, 0.62, 0), Vector3(0.56, 0.38, 0.56), _c("#c9d36a"))   # the balls, a dull lime
	Kit.beam(st, cart + Vector3(0.3, 0.85, -0.3), cart + Vector3(0.55, 1.05, -0.3), 0.025, wire)
	_shadow_box(cart + Vector3(0, 0.45, 0), Vector3(0.62, 0.9, 0.62))
	# the net posts are the game's own (powder-coated, round): only their shadows here
	for side: float in [-1.0, 1.0]:
		_shadow_box(Vector3(side * NetProfile.HALF_SPAN, NetProfile.FLOOR_Y + NetProfile.post_height() * 0.5, 0), Vector3(0.08, NetProfile.post_height(), 0.08))


## The net's shadow (world space, the net at z = 0): the open weave light (Sun.NET_OPACITY),
## the top tape full; same columns as scripts/net.gd and the barangay world.
func _net_shadow() -> void:
	var cols := 24
	for i in cols:
		var xa := lerpf(-NetProfile.HALF_SPAN, NetProfile.HALF_SPAN, float(i) / cols)
		var xb := lerpf(-NetProfile.HALF_SPAN, NetProfile.HALF_SPAN, float(i + 1) / cols)
		var fy: float = NetProfile.FLOOR_Y
		var ta: float = fy + NetProfile.height_at(xa)
		var tb: float = fy + NetProfile.height_at(xb)
		var tape: float = NetProfile.TAPE_WIDTH
		_casters.append([PackedVector3Array([Vector3(xa, fy, 0), Vector3(xb, fy, 0), Vector3(xb, tb - tape, 0), Vector3(xa, ta - tape, 0)]), Sun.NET_OPACITY, fy])
		_casters.append([PackedVector3Array([Vector3(xa, ta - tape, 0), Vector3(xb, tb - tape, 0), Vector3(xb, tb, 0), Vector3(xa, ta, 0)]), Sun.SHADOW_OPACITY, fy])


# ------------------------------------------------------------------ sunlight and air

## Toward the sun for either end of the match (as Sun.to_sun(), without touching its state).
static func _to_sun_for(flipped: bool) -> Vector3:
	var e := deg_to_rad(Sun.ELEVATION_DEG)
	var sd: Vector3 = -Sun.BASE_SHADOW_DIR if flipped else Sun.BASE_SHADOW_DIR
	return (-sd * cos(e) + Vector3.UP * sin(e)).normalized()


## Points every sun-reading material at the sun-side windows and shows that side's shafts.
func _apply_sun() -> void:
	var to_sun := Sun.to_sun()
	var side := -1.0 if to_sun.x < 0.0 else 1.0
	var band := Vector4(side * GLASS_X, GLASS_Y.x, GLASS_Y.y, 1.0)
	for m in [_toon, _floor, _shaft_mat, _dust_mat]:
		m.set_shader_parameter("light_dir", to_sun)
		m.set_shader_parameter("win_band", band)
	for i in _shafts.size(): _shafts[i].visible = (i == 0) == (side < 0.0)
	_sky_mat.set_shader_parameter("light_dir", to_sun)
	_glass_mat.set_shader_parameter("win_band", band)
	if _gi_loaded:
		for m in [_toon, _floor]: m.set_shader_parameter("gi_on", Vector4(1.0, side, GI_STRENGTH, GI_BOUNCE))


## The baked light, if the bake is there (the hall shades flat without it).
func _load_bake() -> void:
	var paths := [BAKE_DIR + "/volume_a.res", BAKE_DIR + "/volume_b.res", BAKE_DIR + "/floor.res"]
	for path in paths:
		if not ResourceLoader.exists(path): return
	# the layers' count from the image (bake.json is not exported: only data/**/*.json is)
	var stack_a: Image = load(paths[0])
	var layers := stack_a.get_height() / int(round(HALF.y * 2.0 / GI_CELL))
	_toon.set_shader_parameter("gi_a", _volume(stack_a, layers))
	_toon.set_shader_parameter("gi_b", _volume(load(paths[1]), layers))
	_floor.set_shader_parameter("gi_floor", ImageTexture.create_from_image(load(paths[2])))
	_gi_loaded = true


## A baked volume (its y layers stacked down one image) as a 3D texture.
static func _volume(stack: Image, layers: int) -> ImageTexture3D:
	var w := stack.get_width()
	var h := stack.get_height() / layers
	var slices: Array[Image] = []
	for i in layers: slices.append(stack.get_region(Rect2i(0, h * i, w, h)))
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGBA8, w, h, layers, false, slices)
	return tex


func _build_air() -> void:
	var sun := Sun.SUN_COLOR
	var haze := _c("#d3cbbd")
	for m in [_toon, _glow, _floor]:
		m.set_shader_parameter("haze", HAZE)
		m.set_shader_parameter("haze_col", haze)
	for m in [_toon, _floor]: m.set_shader_parameter("sun_patch", SUN_PATCH)
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = ShaftShader
	_shaft_mat.set_shader_parameter("sun_col", sun)
	_dust_mat = ShaderMaterial.new()
	_dust_mat.shader = DustShader
	_dust_mat.set_shader_parameter("sun_col", sun)


## The sky around the hall (seen through the windows) and the see-through glass.
func _build_sky() -> void:
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = GlassShader
	_glass_mat.set_shader_parameter("sun_col", Sun.SUN_COLOR)
	_add_mesh("ClubGlass", _glass, _glass_mat)
	_glass = null
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SkyShader
	_sky_mat.set_shader_parameter("sun_col", Sun.SUN_COLOR)
	var dome := MeshInstance3D.new()
	dome.name = "ClubSky"
	var sphere := SphereMesh.new()
	sphere.radius = SKY_RADIUS
	sphere.height = SKY_RADIUS * 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	dome.mesh = sphere
	dome.material_override = _sky_mat
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)


## One soft prism per window pane on each side, from the glass along the sunlight to the
## floor (that side's sun). UV.x runs across each face, UV.y from the glass (0) to the floor.
func _build_shafts() -> void:
	_build_air()
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x5A4F7
	for side: float in [-1.0, 1.0]:
		var to_sun := _to_sun_for(side > 0.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pane := 36.0 / PANES
		for k in PANES:
			var z0 := -HALF.y + pane * k + 0.05
			var z1 := z0 + pane - 0.1
			var a := func(z: float, y: float) -> Vector3: return Vector3(side * GLASS_X, y, z)
			var f := func(p: Vector3) -> Vector3: return p - to_sun * ((p.y - GROUND_Y) / to_sun.y)
			var t0: Vector3 = a.call(z0, GLASS_Y.y)
			var t1: Vector3 = a.call(z1, GLASS_Y.y)
			var b0: Vector3 = a.call(z0, GLASS_Y.x)
			var b1: Vector3 = a.call(z1, GLASS_Y.x)
			var col := Color(rng.randf_range(0.7, 1.0), 0, 0, 1)
			for face in [[t0, t1], [b0, b1], [t0, b0], [t1, b1]]:
				var p0: Vector3 = face[0]
				var p1: Vector3 = face[1]
				_shaft_quad(st, p0, p1, f.call(p1), f.call(p0), col)
		var mi := MeshInstance3D.new()
		mi.name = "ClubSunShafts" + ("L" if side < 0.0 else "R")
		mi.mesh = st.commit()
		mi.material_override = _shaft_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_shafts.append(mi)


## Quad p0-p1 at the glass, q1-q0 on the floor.
func _shaft_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, q1: Vector3, q0: Vector3, col: Color) -> void:
	var n := (p1 - p0).cross(q0 - p0).normalized()
	var verts := [[p0, Vector2(0, 0)], [p1, Vector2(1, 0)], [q1, Vector2(1, 1)], [q0, Vector2(0, 1)]]
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_color(col)
		st.set_uv(verts[idx][1])
		st.add_vertex(verts[idx][0])


## Dust motes scattered through both sides' sunlit air (only the sunny side's show). Each
## mote is four vertices at its home point; the shader drifts, snaps and sizes it.
func _build_dust() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xD057
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for side: float in [-1.0, 1.0]:
		var to_sun := _to_sun_for(side > 0.0)
		var made := 0
		var tries := 0
		while made < DUST_PER_SIDE and tries < DUST_PER_SIDE * 4:
			tries += 1
			var y0 := rng.randf_range(GLASS_Y.x, GLASS_Y.y)
			var start := Vector3(side * GLASS_X, y0, rng.randf_range(-HALF.y, HALF.y))
			var p := start - to_sun * rng.randf_range(0.6, (y0 - 0.4) / to_sun.y)
			if absf(p.z) > HALF.y - 0.6 or absf(p.x) > HALF.x - 0.6: continue
			made += 1
			var col := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf_range(0.45, 1.0))
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_color(col)
				st.set_uv(corners[idx])
				st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.name = "ClubDust"
	mi.mesh = st.commit()
	mi.material_override = _dust_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.0     # the motes wander from their homes
	add_child(mi)


# ------------------------------------------------------------------ static shadows

func _build_mask() -> void:
	_mask_img = Image.create(int(round(MASK_RECT.size.x / MASK_TEXEL)), int(round(MASK_RECT.size.y / MASK_TEXEL)), false, Image.FORMAT_L8)
	_mask_tex = ImageTexture.create_from_image(_mask_img)
	var none := Image.create(1, 1, false, Image.FORMAT_L8)
	_far_tex = ImageTexture.create_from_image(none)
	_mask_mat = ShaderMaterial.new()
	_mask_mat.shader = MaskShader
	_mask_mat.render_priority = -2      # before the players' shadows
	var c := Sun.SHADOW_COLOR
	_mask_mat.set_shader_parameter("shadow_col", Vector3(c.r, c.g, c.b))
	_mask_mat.set_shader_parameter("near_mask", _mask_tex)
	_mask_mat.set_shader_parameter("near_rect", Vector4(MASK_RECT.position.x, MASK_RECT.position.y, MASK_RECT.size.x, MASK_RECT.size.y))
	_mask_mat.set_shader_parameter("far_mask", _far_tex)
	_mask_mat.set_shader_parameter("far_rect", Vector4(0, 0, 0.001, 0.001))
	_mask_mat.set_shader_parameter("fog", Vector3.ZERO)
	var layer := MeshInstance3D.new()
	layer.name = "ClubShadowMask"
	var plane := PlaneMesh.new()
	plane.size = MASK_RECT.size
	layer.mesh = plane
	layer.position = Vector3(MASK_RECT.get_center().x, MASK_Y, MASK_RECT.get_center().y)
	layer.material_override = _mask_mat
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)


## Projects every caster along the sun and fills its convex hull into the mask, lighter
## shapes first so overlaps keep the darker one (a max union, never darker twice).
func _bake_mask() -> void:
	var t0 := Time.get_ticks_usec()
	var o3 := Sun.project(Vector3.UP, 0.0)
	var off := Vector2(o3.x, o3.z)
	var polys: Array = []
	for cst in _casters:
		var pts: PackedVector3Array = cst[0]
		var g: float = cst[2]
		var p2 := PackedVector2Array()
		p2.resize(pts.size())
		for i in pts.size(): p2[i] = Vector2(pts[i].x, pts[i].z) + off * (pts[i].y - g)
		polys.append([Geometry2D.convex_hull(p2), float(cst[1])])
	polys.sort_custom(func(a, b): return a[1] < b[1])
	_mask_img.fill(Color.BLACK)
	for poly in polys: _fill_hull(poly[0], poly[1])
	_mask_tex.update(_mask_img)
	ShadowMask.publish(_mask_tex, MASK_RECT)
	PerfMonitor.record("env.shadow_bake", Time.get_ticks_usec() - t0)


func _fill_hull(hull: PackedVector2Array, value: float) -> void:
	var n := hull.size()
	if n < 3: return
	var w := _mask_img.get_width()
	var h := _mask_img.get_height()
	var col := Color(value, value, value)
	var xs := PackedFloat32Array()
	var ys := PackedFloat32Array()
	var y_min := INF
	var y_max := -INF
	for q in hull:
		var x := (q.x - MASK_RECT.position.x) / MASK_TEXEL
		var y := (q.y - MASK_RECT.position.y) / MASK_TEXEL
		xs.append(x)
		ys.append(y)
		y_min = minf(y_min, y)
		y_max = maxf(y_max, y)
	for j in range(maxi(int(ceil(y_min - 0.5)), 0), mini(int(floor(y_max - 0.5)), h - 1) + 1):
		var yc := j + 0.5
		var xl := INF
		var xr := -INF
		for e in n:
			var e1 := (e + 1) % n
			var ay := ys[e]
			var by := ys[e1]
			if (ay <= yc) != (by <= yc):
				var x := xs[e] + (yc - ay) * (xs[e1] - xs[e]) / (by - ay)
				xl = minf(xl, x)
				xr = maxf(xr, x)
		var i0 := maxi(int(ceil(xl - 0.5)), 0)
		var i1 := mini(int(floor(xr - 0.5)), w - 1)
		if i1 >= i0: _mask_img.fill_rect(Rect2i(i0, j, i1 - i0 + 1, 1), col)


# ------------------------------------------------------------------ runtime

func _process(delta: float) -> void:
	if _game == null: return
	# haze and dust clocks (never the shaders' TIME: this stops with the pause)
	_clock += delta
	_shaft_mat.set_shader_parameter("haze_time", _clock)
	_dust_mat.set_shader_parameter("dust_time", _clock)
	_sky_mat.set_shader_parameter("sky_time", _clock)
	var px := get_viewport().get_visible_rect().size * PixelPost.scale_in_use
	if px != _render_px:
		_render_px = px
		_dust_mat.set_shader_parameter("render_px", px)
	var flipped: bool = _game.has_method("view_flipped") and bool(_game.view_flipped())
	if flipped != _flipped:
		_flipped = flipped
		# the sun stays behind-left of the camera at either end, as at the barangay court
		Sun.set_flipped(_flipped)
		for m in [_toon, _glow]: m.set_shader_parameter("light_dir", Sun.to_sun())
		_apply_sun()
		_bake_mask()
		_score = Vector2i(-1, -1)
	if not ("score_left" in _game): return
	var s := Vector2i(int(_game.get("score_left")), int(_game.get("score_right")))
	if s == _score: return
	_score = s
	# each board shows the score as its end sees the court: left / right from that end
	for i in _score_labels.size():
		var pair: Array = _score_labels[i]
		pair[0].text = str(s.x if not _flipped else s.y)
		pair[1].text = str(s.y if not _flipped else s.x)
