extends SubViewportContainer
## V2 Home backdrop and hero (docs/SCREEN_PLAN.md "Home lobby", docs/UI_UX_COMPONENTS_AND_ASSETS.md
## "The 2.5D treatment"): the real match court built by the game's own builders (court, lines,
## net, branding; the same build as menu_ball_scene.gd), lit like a match, with your equipped
## player standing on the near court facing the camera, the net and the far court behind.
## The hero is its own player in this scene's own world (never a match player): the card rig draws
## the equipped look and plays the game's standing idle (card_expressions.gd: looks around,
## fidgets, stays upright) because no match is around. Between stretches of that idle it plays
## Home-only acts (hero_acts.gd): looking at you, crossed arms, a hand on the hip, a ball dribble,
## a paddle toss.
## Cost: one court and one card rig, drawn at half resolution like the old menu backdrop.
## `set_live(false)` (another screen on top, loading) stops the world and keeps the last frame.

const MenuBallScene := preload("res://scripts/ui/menu_ball_scene.gd")
const PostureLib := preload("res://scripts/posture_library.gd")
const HeroActs := preload("res://scripts/ui/hero_acts.gd")

signal hero_look(id: String)   # the hero's card look, once its rig has picked it (the Profile portrait)

const READY_POSE_ID := -1   # -1: the player's own standing build. 20 (posture_library.gd READY) leans
                            # the head ~15 cm toward the camera; standing keeps it over the hips
const HERO_SPOT := Vector3(0.9, 1.0, 2.9)   # near court, between the kitchen line and the baseline;
                                            # y 1.0 is the player root height a match uses (game.gd setup),
                                            # at 0 the legs fold into the floor
const FLOOR_Y := 0.075                      # the court surface (menu_ball_scene.gd _floor_y)
const BODY_CENTRE := 0.95               # m above the floor framed at the rect's centre
const FRAME_HEIGHT_M := 2.25            # body plus head room and feet, fitted to the rect height
const VIEW_YAW := 0.5                   # rad: three-quarter (0 = straight in front of the hero)
const VIEW_HEIGHT := 0.25               # m the camera sits above the body centre (looks a touch down)
const FOV := 34.0

var _view: SubViewport
var _world: Node3D
var _cam: Camera3D
var _court: Node3D
var hero: Node3D
var _holder: Node3D   # the hero, its card rig and its paddle skin (they attach beside the player)
var _rig: Node
var acts: RefCounted   # hero_acts.gd: the poses between the idle stretches (crossed arms, dribble ...)
var _frame := Rect2()
var _live := true

func _ready() -> void:
	name = "HomeCourtScene"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	stretch_shrink = 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_world = Node3D.new()
	_world.name = "HomeWorld"
	_view.add_child(_world)
	_build_environment()
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.05
	_cam.current = true
	_world.add_child(_cam)
	_build_hero()
	resized.connect(_aim)
	_build_court.call_deferred()   # a big build: let Home draw first

## Frame the hero inside `rect` (this control's coordinates): body centre at its centre, the
## body's height filling it.
func frame(rect: Rect2) -> void:
	_frame = rect
	_aim()

## On: the world runs and draws. Off: frozen on its last frame (nothing ticks or renders).
func set_live(on: bool) -> void:
	if on == _live or _view == null: return
	_live = on
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_world.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

func is_live() -> bool:
	return _live

## The equipped look changed (Locker): build the hero again.
func rebuild_hero() -> void:
	if is_instance_valid(_holder):
		_world.remove_child(_holder)
		_holder.queue_free()
	_rig = null
	_build_hero()

## The venue changed (scripts/environment/courts.gd): build the court world again.
func rebuild_court() -> void:
	if is_instance_valid(_court):
		_world.remove_child(_court)
		_court.queue_free()
	_court = null
	_build_court()

## The card rig drawing the hero (null until it attaches, one frame after the build).
func rig() -> Node:
	if is_instance_valid(_rig): return _rig
	if hero == null: return null
	_rig = _holder.get_node_or_null("PixelCards_%d" % hero.get_instance_id()) if is_instance_valid(_holder) else null
	return _rig

func _build_environment() -> void:
	# the match's sky, light and Filmic tonemap (as menu_ball_scene.gd)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.52, 0.85)
	sky_mat.sky_horizon_color = Color(0.78, 0.86, 0.95)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color(0.1, 0.13, 0.18)
	sky_mat.ground_horizon_color = Color(0.38, 0.42, 0.5)
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.tonemap_white = 6.0
	var we := WorldEnvironment.new()
	we.environment = environment
	_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 35, 0)
	sun.light_energy = 1.8
	sun.light_color = Color(1.0, 0.96, 0.88)
	_world.add_child(sun)

func _build_court() -> void:
	_court = MenuBallScene.MenuCourt.new()
	_court.name = "HomeCourt"
	_world.add_child(_court)
	var court_helper = load("res://scripts/court.gd").new()
	var net_helper = load("res://scripts/net.gd").new()
	court_helper.create_court(_court)
	court_helper.create_lines(_court)
	net_helper.create_net(_court)
	var branding = preload("res://scripts/court_branding.gd").new()
	_court.add_child(branding)
	branding.setup(_court)

## Team 0 (your colours) on physical side 1, so the hero faces +z: toward the camera, net behind.
func _build_hero() -> void:
	_holder = Node3D.new()
	_holder.name = "Hero"
	_world.add_child(_holder)
	hero = load("res://scripts/player.gd").new()
	hero.name = "HeroPlayer"
	_holder.add_child(hero)
	hero.setup(0, {"left": -10.0, "right": 10.0, "top": -10.0, "bottom": 10.0}, Color("3985d9"), HERO_SPOT, false, 0, 0, 1)
	hero.global_position = HERO_SPOT
	_disable_simulation(hero)
	acts = HeroActs.new()
	acts.setup(_holder, _cam)
	set_process(true)   # until the rig's motion layer exists and the acts hook into it
	call_deferred("_pose_ready")

func _process(_delta: float) -> void:
	var r := rig()
	if r == null or r.get("_motion") == null: return
	r._motion.post_hook = acts.apply
	hero_look.emit(str(r.get_meta("sprite_profile", "")))
	set_process(false)

func _pose_ready() -> void:
	if not is_instance_valid(hero): return
	_disable_simulation(hero)   # again after BodyBuilder's deferred wiring (as mobile_pose_preview.gd)
	var ready_pose = PostureLib.instance().get_def(READY_POSE_ID) if READY_POSE_ID >= 0 else null
	if ready_pose != null:
		hero.posture.transition_pose_blend = ready_pose
		hero.posture.force_posture_update(ready_pose)

## The hero never simulates: no movement, AI, input or collisions. Only its card rig (a sibling
## in this world) runs, for the standing idle.
func _disable_simulation(node: Node) -> void:
	node.set_process(false)
	node.set_physics_process(false)
	node.set_process_input(false)
	node.set_process_unhandled_input(false)
	node.set_process_unhandled_key_input(false)
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	if node is Area3D:
		node.monitoring = false
		node.monitorable = false
	for child in node.get_children(): _disable_simulation(child)

## Camera: three-quarter in front of the hero, distance so FRAME_HEIGHT_M fills the rect height,
## shifted in its own plane so the body centre lands on the rect centre.
func _aim() -> void:
	if _cam == null or size.y < 2.0: return
	var rect := _frame if _frame.size.y > 1.0 else Rect2(Vector2.ZERO, size)
	var t := tan(deg_to_rad(FOV) * 0.5)
	var dist := FRAME_HEIGHT_M * size.y / (2.0 * t * maxf(1.0, rect.size.y))
	var centre := Vector3(HERO_SPOT.x, FLOOR_Y + BODY_CENTRE, HERO_SPOT.z)
	var dir := Vector3(sin(VIEW_YAW), 0.0, cos(VIEW_YAW))
	_cam.position = centre + dir * dist + Vector3.UP * VIEW_HEIGHT
	_cam.look_at(centre, Vector3.UP)
	var px_per_m := size.y / (2.0 * dist * t)
	var off := rect.get_center() - size * 0.5
	_cam.h_offset = -off.x / px_per_m
	_cam.v_offset = off.y / px_per_m
