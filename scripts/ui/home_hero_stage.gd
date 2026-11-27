extends TextureRect
## V2 Home hero (docs/SCREEN_PLAN.md "Home lobby", Center): your equipped player, full body, in
## the Ready pose, three-quarter view. Its own world and its own player (never a match player, so
## nothing goes under a match player's BodyPivot); the equipped look comes from Settings through
## the card rig exactly as in a match.
## Cost: it renders for a few frames while the card rig settles, then freezes: processing stops
## and the viewport keeps its last picture (a still). `rebuild()` after an equip draws it again.
## No per-frame work once frozen, and nothing ticks while the tree is paused.

const PostureLib = preload("res://scripts/posture_library.gd")

const READY_POSE_ID := 20       # posture_library.gd READY
const SETTLE_FRAMES := 6        # frames the rig needs to attach (deferred) and draw its cards
const YAW := 2.55               # three-quarter front (mobile_pose_preview.gd orbit, 2.8 = its default)
const PITCH := 0.10
const FOV := 30.0
const FRAME_HEIGHT_M := 2.15    # the body plus a little floor and head room
const TARGET := Vector3(0, 0.92, 0)

var viewport: SubViewport
var player: Node
var camera: Camera3D
var _world: Node3D
var _frames_left := 0

func _ready() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_PAUSABLE
	viewport = SubViewport.new()
	viewport.name = "HeroViewport"
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.gui_disable_input = true
	viewport.physics_object_picking = false
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	texture = viewport.get_texture()
	resized.connect(_on_resized)
	_build_world()
	_on_resized()

## Draw the hero again (after an equip changes the look).
func rebuild() -> void:
	if is_instance_valid(_world):
		viewport.remove_child(_world)
		_world.queue_free()
	_build_world()
	_render()

## True once the still is taken and nothing in the hero processes.
func is_frozen() -> bool:
	return _frames_left <= 0 and not is_processing()

func _build_world() -> void:
	_world = Node3D.new()
	_world.name = "HeroWorld"
	viewport.add_child(_world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b8d0de")
	env.environment.ambient_light_energy = 0.8
	_world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -35, 0)
	sun.light_energy = 1.2
	_world.add_child(sun)
	camera = Camera3D.new()
	camera.fov = FOV
	_world.add_child(camera)
	camera.current = true
	var dist := (FRAME_HEIGHT_M * 0.5) / tan(deg_to_rad(FOV * 0.5))
	camera.position = TARGET + Vector3(sin(YAW) * cos(PITCH), sin(PITCH), cos(YAW) * cos(PITCH)) * dist
	camera.look_at(TARGET)
	player = load("res://scripts/player.gd").new()
	player.name = "HeroPlayer"
	_world.add_child(player)
	# Human seat (ai false): the card rig shows the equipped look (video.player_profile).
	player.setup(0, {"left": -10.0, "right": 10.0, "top": -10.0, "bottom": 10.0}, Color("3985d9"), Vector3(0, 1, 0), false)
	player.posture.editor_preview_mode = true
	_disable_simulation(player)
	call_deferred("_pose_ready")

func _pose_ready() -> void:
	if not is_instance_valid(player): return
	_disable_simulation(player)   # again after BodyBuilder's deferred wiring (as mobile_pose_preview.gd)
	var ready_pose = PostureLib.instance().get_def(READY_POSE_ID)
	if ready_pose != null:
		player.posture.transition_pose_blend = ready_pose
		player.posture.force_posture_update(ready_pose)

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

func _on_resized() -> void:
	if viewport == null: return
	viewport.size = Vector2i(maxi(2, roundi(size.x)), maxi(2, roundi(size.y)))
	_render()

## Let the world (the card rig) run for a few frames, rendering, then freeze it.
func _render() -> void:
	if not is_instance_valid(_world): return
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_frames_left = SETTLE_FRAMES
	set_process(true)

func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left > 0: return
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE   # the last frame stays as the still
	if is_instance_valid(_world): _world.process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
