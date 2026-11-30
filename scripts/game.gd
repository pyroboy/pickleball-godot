extends Node3D
const WristReach = preload("res://scripts/paddle_wrist_reach.gd")
const PaddleDimensions = preload("res://scripts/paddle_dimensions.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const MatchFormat = preload("res://scripts/match_format.gd")









enum GameState{WAITING, SERVING, PLAYING, POINT_SCORED}

## Emitted once on each false -> true change of match_over (singles and doubles).
signal match_finished(winner_team: int, score: Array)
## Emitted when the human commits a rally shot (and with serve: true on a serve release).
## Keys: touch, name, zone, hold_s, flick (Vector2), target (Vector3)[, serve].
signal human_shot_chosen(info: Dictionary)
## Emitted at the start of _reset_match (rematch, pause-menu Reset) with the score being thrown away.
signal match_reset(score_before: Array)
## Emitted once per finished point (not in practice), right after last_point_ending is set.
signal point_finished(ending: Dictionary)
## Emitted at your rally contact's timing read (PERFECT / GOOD / EARLY / LATE), whether or not
## the phone controls are there to show it.
signal human_timing_read(word: String)
const CourtMode = preload("res://scripts/open_play/court_mode.gd")
const MATCH_STATS_PATH := "res://scripts/progress/match_stats.gd"
## The controls lesson runs this match (tree meta "controls_lesson", set by the menu).
var controls_lesson_active := false
## The Shot book's "shot_trial" tree meta {key, mode, speed} (s4-trials-locks), read once in
## _setup_game and removed; {} for every other match.
var shot_trial_request: Dictionary = {}
var _match_over_seen := false
## The format this game is played in (scripts/match_format.gd), read when a match starts.
var match_format_id := MatchFormat.CLASSIC
## Open play (tree meta "open_play_lineup", doubles only): the three AI seats are regulars
## from scripts/open_play/open_play_court.gd. Lineup: {"format": int, "actors": {1: {"id",
## "name", "look", "style"}, 2: {...partner}, 3: {...}}}. Actor 0 keeps your own look and name.
var open_play_active := false
var open_play_node: Node = null
var lineup: Dictionary = {}
var identity_cues: Node = null
var _open_play_is_open := false      # open_play_node has is_open() (checked once)
var _open_play_back := false         # open_play_node has handle_back() (checked once)
var _serves_this_match := 0


var score_left: = 0
var score_right: = 0
var serving_team: = 0
var game_state: GameState = GameState.WAITING
var match_over: = false
var match_winner: = -1

var _point_reset_generation: = 0
var ball_has_bounced: = false
var serve_charge_time: = 0.0
var serve_is_charging: = false
var selected_spin_mode: int = 0
var selected_shot_intent: String = "AUTO"
var selected_movement_intent: String = "AUTO"
## True while the special-shot marker shows an Erne chance for the human (special_moments.gd).
var erne_chance_live: bool = false
## Extra on-screen buttons the touch controls hand taps to (e.g. the TIPS button).
var extra_touch_buttons: Array = []
var dive_actions_enabled := false
var _execution_commits: Dictionary = {}
var _frozen_shot_intent: String = ""
var _frozen_spin_mode: int = -1
var last_shot_profile: Dictionary = {}
var _pending_auto_shot_type: String = ""
var _pending_shot_type: String = ""
var _awaiting_return: bool = false


const MIN_SERVE_SPEED: = PickleballConstants.MIN_SERVE_SPEED
const MAX_SERVE_SPEED: = PickleballConstants.MAX_SERVE_SPEED
const MAX_SERVE_CHARGE_TIME: = PickleballConstants.MAX_SERVE_CHARGE_TIME
const NON_VOLLEY_ZONE: = PickleballConstants.NON_VOLLEY_ZONE
# Keep automatic service setup behind the full shoe footprint of the approved
# forward Flat stance. Manual repositioning still uses the normal foot-fault gate.
const SERVE_RESET_DEPTH := 7.05
const BLUE_RESET_POSITION: = Vector3(1.5, 1.0, SERVE_RESET_DEPTH)
const RED_RESET_POSITION: = Vector3(-1.5, 1.0, -SERVE_RESET_DEPTH)
const SERVE_AIM_STEP: = PickleballConstants.SERVE_AIM_STEP
const SERVE_AIM_MAX: = PickleballConstants.SERVE_AIM_MAX
const ARC_INTENT_STEP: = PickleballConstants.ARC_INTENT_STEP
const ARC_INTENT_MIN: = PickleballConstants.ARC_INTENT_MIN
const ARC_INTENT_MAX: = PickleballConstants.ARC_INTENT_MAX
const SERVE_ZONE_CENTER_TOLERANCE: = 0.2


const _RallyScorer = preload("res://scripts/rally_scorer.gd")
## How each point ended (one definition: bench, phone log, stamp).
var point_ending = preload("res://scripts/point_ending.gd").new()
var last_point_ending: Dictionary = {}
var _rally_start_stamina: Array = [0.0, 0.0, 0.0, 0.0]
const _ShotPhysics = preload("res://scripts/shot_physics.gd")
const _ShotProfile = preload("res://scripts/shot_profile.gd")
const _HumanShotChoice = preload("res://scripts/human_shot_choice.gd")
const _InputHandler = preload("res://scripts/input_handler.gd")
const _AimController = preload("res://scripts/aim_controller.gd")
const _ScoreboardUI = preload("res://scripts/scoreboard_ui.gd")
const _PracticeLauncher = preload("res://scripts/practice_launcher.gd")
const _GameServe = preload("res://scripts/game_serve.gd")
const _GameTrajectory = preload("res://scripts/game_trajectory.gd")
const _GameShots = preload("res://scripts/game_shots.gd")
const _ReactionHitButton = preload("res://scripts/reaction_hit_button.gd")







var player_left: CharacterBody3D
var player_right: CharacterBody3D
# Registry is authoritative for gameplay iteration; aliases above remain for
# existing human/tool UI until those consumers migrate explicitly.
var _players_by_actor: Dictionary = {}
var match_ai_seed: int = 0
var doubles_mode := false
var doubles_state = null
var doubles_controller = null
var team_coordination = null
var ball: RigidBody3D
var rally_scorer
var contact_authority
var shot_physics
var input_handler
var mobile_controls
var movement_actions
var _fast_point_transition
var aim_controller
var aim_focus
var movement_guide
var court_audio
var court_callouts
var pvp_mode: = false
var scoreboard_ui
var practice_launcher
var practice_panel
var ball_physics_probe
var hud: CanvasLayer
var photo_history: Node   # the last 3 seconds for photo mode's rewind (scripts/fx/photo_history.gd)


var game_serve
var between_point_controller
var game_trajectory
var game_shots
var game_drop_test
var game_debug_ui
var game_sound_tune


var ai_difficulty: int = 0
## Stage 3, AI skill per player (switch gameplay.ai_skill_per_player, default off = today: one
## difficulty for every AI and for your own timing help). Cached at load and on settings_changed.
var _ai_split := false
var _assist_setting := 0      # gameplay.assist_level: 0 follow ai_difficulty, 1..3 = level 0..2
## The lineup came with "rated": true (the Rated court rules are in effect: court_mode.gd).
var rated_match := false
var debug_visuals_visible: bool = false
var _practice_mode: bool = false
var ai_serve_timer: float = 0.0


const CameraRigScript = preload("res://scripts/camera/camera_rig.gd")
var camera_rig
var main_camera: Camera3D


var serve_aim_offset_x: float = 0.0
var trajectory_arc_offset: float = 0.0


var mobile_pose_editor
var _mobile_poses_saved := false
var reaction_button
var _in_slow_mo: bool = false
var _ball_frozen: bool = false
var _frozen_trajectory_points: Array[Vector3] = []


var _service_fault_triggered: bool = false
var _last_volley_player: int = -1
var _serve_was_hit: bool = false
var fault_headline: Label = null
var fault_detail: Label = null


var _court_helper: Node
var _net_helper: Node




func register_player(actor: CharacterBody3D) -> bool:
	if not is_instance_valid(actor) or not "actor_id" in actor or actor.actor_id < 0: return false
	if actor.team_id not in [0, 1] or actor.court_side not in [0, 1]: return false
	if _players_by_actor.has(actor.actor_id): return _players_by_actor[actor.actor_id] == actor
	_players_by_actor[actor.actor_id] = actor
	actor.set_meta("registered_actor_identity", [actor.actor_id, actor.team_id])
	return true

func get_players() -> Array:
	var ids: Array = _players_by_actor.keys()
	ids.sort()
	var result: Array = []
	for id in ids:
		var actor = _players_by_actor[id]
		if is_instance_valid(actor): result.append(actor)
	return result

func get_player_by_actor_id(id: int) -> CharacterBody3D:
	var actor = _players_by_actor.get(id)
	return actor if is_instance_valid(actor) else null

func get_team_players(team: int) -> Array:
	var result: Array = []
	for actor in get_players():
		if actor.team_id == team: result.append(actor)
	return result

func get_human_actor() -> CharacterBody3D:
	for actor in get_players():
		if not actor.is_ai: return actor
	return null

func actor_label(actor) -> String:
	if actor == null: return "Player"
	if not actor.is_ai: return "You"
	if open_play_active:
		var who: String = _lineup_name(actor.actor_id)
		if not who.is_empty(): return who
	var human = get_human_actor()
	if human != null and actor.team_id == human.team_id: return "Partner"
	return "Opponent %d" % (get_team_players(actor.team_id).find(actor) + 1)

func human_may_serve() -> bool:
	var server = get_server_actor()
	return server != null and not server.is_ai and server == get_human_actor()

func server_is_ai() -> bool:
	var server = get_server_actor()
	return server != null and server.is_ai

func get_server_logical_court() -> int:
	return doubles_controller.server_logical_court() if doubles_mode and doubles_controller != null else (0 if get_server_score() % 2 == 0 else 1)

func set_ai_movement_for_roster(enabled: bool) -> void:
	for actor in get_players():
		if actor.is_ai: actor.set_ai_movement_enabled(enabled)

func observe_doubles_first_return(actor) -> Dictionary:
	if not doubles_mode: return {"valid": true}
	if doubles_controller == null or doubles_state == null or doubles_state.active_rally.is_empty():
		return {"valid": false, "unresolved": true, "winner": -1, "reason": "SERVICE_CONTEXT_UNRESOLVED", "detail": "Actual service attempt is not recorded"}
	if actor.team_id == doubles_state.serving_team or int(doubles_state.active_rally.first_return_actor) >= 0:
		return {"valid": true}
	var decision: Dictionary = doubles_controller.observe_first_return(actor)
	if not decision.get("valid", false):
		return {"valid": false, "unresolved": true, "winner": -1, "reason": "SERVICE_CONTEXT_UNRESOLVED", "detail": str(decision.get("reason", "Receiver identity unresolved"))}
	if int(decision.get("fault_team", -1)) >= 0:
		return {"valid": false, "winner": 1 - int(decision.fault_team), "reason": "WRONG_RECEIVER", "detail": "The incorrect receiver returned the serve after the correct score-call setup"}
	return {"valid": true}

func get_server_actor() -> CharacterBody3D:
	if doubles_mode and doubles_state != null:
		return get_player_by_actor_id(int(doubles_state.service_context().server_actor))
	var team: Array = get_team_players(serving_team)
	return team[0] if team.size() == 1 else null

func get_receiver_actor() -> CharacterBody3D:
	if doubles_mode and doubles_state != null:
		return get_player_by_actor_id(int(doubles_state.service_context().receiver_actor))
	var team: Array = get_team_players(1 - serving_team)
	return team[0] if team.size() == 1 else null

func get_team_court_side(team: int) -> int:
	var side := -1
	for actor in get_team_players(team):
		if side >= 0 and side != actor.court_side: return -1
		side = actor.court_side
	return side

## A locked style withheld from your stroke (gameplay.shot_locks on): the profile carries its key
## so MatchStats' ShotTracker still counts the chance toward that shot's unlock. Nothing is
## added when the context has none (the switch off: today's profile).
func _note_withheld_style(profile: Dictionary, context: Dictionary) -> void:
	var withheld: String = str(context.get("withheld_style", ""))
	if withheld == "": return
	profile["withheld_style"] = withheld
	PerfMonitor.note("shot_withheld", {"style": withheld})

func _is_practice() -> bool:
	return _practice_mode or (practice_launcher != null and practice_launcher.is_active)

func _unhandled_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.pressed:
		if RuntimePolicy.developer_tools: print("[GAME] _unhandled_input: mouse button ", event.button_index)
	if camera_rig != null:
		camera_rig.handle_input(event)

func _ready() -> void :
	_setup_environment()
	_setup_game()




func _setup_environment() -> void :
	var pixel_post := CanvasLayer.new()
	pixel_post.set_script(preload("res://scripts/graphics/pixel_post.gd"))
	pixel_post.name = "PixelPost"
	add_child(pixel_post)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "WorldEnvironment"
	var environment: Environment = Environment.new()

	environment.background_mode = Environment.BG_SKY
	# Golden hour (lighting pass 2026-11-25), one sun for everything:
	# scripts/graphics/sun_light.gd. The sky's colours go through the same compensation as
	# the props (env_palette.gd, drawn at its gain), so the horizon shows exactly as
	# Sun.HORIZON_COLOR, the colour the world's distance fog leans to: the far houses melt
	# into the sky. Deeper warm blue overhead; a sun disc and a wide warm glow toward the
	# low sun (far left), so the serve camera's sky has a direction.
	const Sun = preload("res://scripts/graphics/sun_light.gd")
	const Pal = preload("res://scripts/environment/env_palette.gd")
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Pal.comp(Color(0.3, 0.46, 0.74))
	sky_mat.sky_horizon_color = Pal.comp(Sun.HORIZON_COLOR)
	sky_mat.sky_curve = 0.09
	sky_mat.ground_bottom_color = Pal.comp(Color(0.36, 0.3, 0.34))
	sky_mat.ground_horizon_color = Pal.comp(Sun.HORIZON_COLOR)
	sky_mat.energy_multiplier = Pal.GAIN
	sky_mat.sun_angle_max = 24.0    # glow radius, degrees
	sky_mat.sun_curve = 0.08        # how fast the glow falls off (lower: wider, softer)
	sky.sky_material = sky_mat
	environment.sky = sky
	# Ambient: lower and cool (sky-blue violet), so the side away from the sun reads as shade.
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.66, 0.86)
	environment.ambient_light_energy = 0.3
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.tonemap_white = 6.0
	# Pixel look: no engine fog (the world shaders fog by distance themselves, toward the
	# same horizon colour, and players, ball, net and court stay clear).
	environment.fog_enabled = false
	env.environment = environment
	add_child(env)

	# aimed along -Sun.to_sun(), and again when the sun turns with the camera (Sun.version)
	var sun: DirectionalLight3D = preload("res://scripts/graphics/sun_follow.gd").new()
	sun.name = "Sun"
	sun.transform.basis = Basis.looking_at(-Sun.to_sun(), Vector3.UP)
	sun.light_energy = 1.9
	sun.light_color = Sun.SUN_COLOR
	sun.light_angular_distance = 1.6   # the sun disc in the sky, degrees
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 2.0
	sun.shadow_blur = 1.3
	sun.shadow_opacity = 0.85
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY   # disc and glow in the sky
	add_child(sun)


	if RuntimePolicy.developer_tools: print("[ENV] Sun created: energy=", sun.light_energy, " shadow=", sun.shadow_enabled, 
		" mode=ORTHOGONAL ambient=", environment.ambient_light_energy)




func _setup_game() -> void :
	if RuntimePolicy.bench_doubles: get_tree().set_meta("local_doubles", true)
	if RuntimePolicy.bench_seed >= 0:
		seed(RuntimePolicy.bench_seed)
		get_tree().set_meta("match_ai_seed", RuntimePolicy.bench_seed)
	if get_tree().has_meta("shot_trial"):
		var trial_meta: Variant = get_tree().get_meta("shot_trial")
		get_tree().remove_meta("shot_trial")
		if trial_meta is Dictionary: shot_trial_request = (trial_meta as Dictionary).duplicate(true)
	doubles_mode = bool(get_tree().get_meta("local_doubles", false)) and not bool(get_tree().get_meta("open_practice", false)) and shot_trial_request.is_empty()
	var court_script: Script = load("res://scripts/court.gd")
	var net_script: Script = load("res://scripts/net.gd")
	var ball_script: Script = load("res://scripts/ball.gd")
	var player_script: Script = load("res://scripts/player.gd")

	_court_helper = court_script.new()
	_net_helper = net_script.new()

	_court_helper.create_court(self)
	_court_helper.create_lines(self)
	_net_helper.create_net(self)
	var branding = preload("res://scripts/court_branding.gd").new()
	add_child(branding)
	branding.setup(self)

	var bounds: Dictionary = _court_helper.get_court_bounds()

	player_left = player_script.new()
	add_child(player_left)
	player_left.setup(0, bounds, Color(0.2, 0.5, 1.0), BLUE_RESET_POSITION, RuntimePolicy.autoplay)

	player_right = player_script.new()
	add_child(player_right)
	player_right.setup(1, bounds, Color(1.0, 0.35, 0.35), RED_RESET_POSITION, true)
	register_player(player_left)
	register_player(player_right)
	var rig_flush = preload("res://scripts/rig_arm_flush.gd").new()
	rig_flush.name = "RigArmFlush"
	add_child(rig_flush)
	if doubles_mode:
		for identity in [[2, 0], [3, 1]]:
			var actor = player_script.new()
			add_child(actor)
			var team: int = identity[1]
			var color := Color(0.35, 0.68, 1.0) if team == 0 else Color(1.0, 0.56, 0.30)
			actor.setup(team, bounds, color, Vector3(-1.5 if team == 0 else 1.5, 1.0, 7.05 if team == 0 else -3.0), true, identity[0], team, team)
			actor.name = "PlayerActor%d" % identity[0]
			register_player(actor)
		if get_tree().has_meta("open_play_lineup"):
			var meta_lineup: Variant = get_tree().get_meta("open_play_lineup")
			get_tree().remove_meta("open_play_lineup")
			if _valid_lineup(meta_lineup):
				open_play_active = true
				lineup = (meta_lineup as Dictionary).duplicate(true)
		match_format_id = _read_match_format()
		doubles_controller = preload("res://scripts/match_doubles_controller.gd").new()
		var doubles_setup_ok: bool = doubles_controller.setup(self, [], MatchFormat.target(match_format_id), match_format_id)
		assert(doubles_setup_ok, "Doubles roster/service configuration failed")
		team_coordination = preload("res://scripts/team_coordination_bridge.gd").new()
		var coordination_setup_ok: bool = team_coordination.setup(self)
		assert(coordination_setup_ok, "Doubles coordination configuration failed")
	else:
		match_format_id = _read_match_format()
	match_ai_seed = int(get_tree().get_meta("match_ai_seed")) if get_tree().has_meta("match_ai_seed") else randi()
	for actor in get_players():
		if actor.is_ai:
			actor.ai_brain.set_tactic_seed(preload("res://scripts/ai_playing_styles.gd").actor_seed(match_ai_seed, actor.actor_id))
			actor.set_ai_movement_enabled(false)
			actor.ai_brain._game_node = self

	ball = ball_script.new()
	ball.name = "Ball"
	add_child(ball)
	ball.bounced.connect(_on_ball_bounced)
	ball.hit_by_paddle.connect(_on_any_paddle_hit)

	get_node("Net").bind_ball(ball)
	var ground_shadows = preload("res://scripts/fx/ground_shadows.gd").new()
	add_child(ground_shadows)
	ground_shadows.setup(ball, player_left, player_right, get_players())
	var ball_readability = preload("res://scripts/fx/ball_readability.gd").new()
	ball_readability.ball_radius = Ball.BALL_RADIUS
	ball.add_child(ball_readability)
	# Visual only: the drawn ball meets the floor on a bounce (30 Hz interpolation skipped it).
	preload("res://scripts/graphics/ball_bounce_snap.gd").attach(ball)

	rally_scorer = _RallyScorer.new()
	rally_scorer.name = "RallyScorer"
	add_child(rally_scorer)
	rally_scorer.bind(ball, player_left, player_right)
	contact_authority = preload("res://scripts/match_contact_authority.gd").new()
	add_child(contact_authority)
	contact_authority.setup(self)
	rally_scorer.rally_ended.connect(_on_rally_ended)
	rally_scorer.rally_pending.connect(_on_rally_pending)
	var court_net = get_node_or_null("Net")
	if court_net != null and court_net.has_signal("ball_hit_post"):
		court_net.ball_hit_post.connect(rally_scorer.on_ball_hit_post)

	shot_physics = _ShotPhysics.new()
	shot_physics.setup(ball, player_left, player_right)

	scoreboard_ui = _ScoreboardUI.new()
	add_child(scoreboard_ui)

	if RuntimePolicy.developer_tools:

		ball_physics_probe = load("res://scripts/debug/ball_physics_probe.gd").new()
		ball_physics_probe.name = "BallPhysicsProbe"
		add_child(ball_physics_probe)
	practice_launcher = _PracticeLauncher.new()
	add_child(practice_launcher)
	practice_launcher.setup(self, ball, player_left, player_right, ball_physics_probe)

	for actor in get_players():
		var driver = load("res://scripts/match_special_reach_driver.gd").new()
		driver.name = "SpecialReachDriver"
		actor.add_child(driver)
		driver.setup(self, actor)
		actor.special_reach_driver = driver

	_setup_camera_rig()
	_setup_hit_feedback()
	_create_ui()
	var stamina_display = preload("res://scripts/ui/stamina_display.gd").new()
	stamina_display.game = self
	add_child(stamina_display)
	var stamina_tips = preload("res://scripts/ui/stamina_tips.gd").new()
	stamina_tips.game = self
	add_child(stamina_tips)

	# Rec / Rated court rules before any setting is read: a match without a valid open play
	# lineup never keeps a Rated court's overrides; a rated lineup applies them.
	rated_match = open_play_active and bool(lineup.get("rated", false))
	if rated_match: CourtMode.apply(true)
	else: CourtMode.clear()
	if hud != null and hud.has_method("set_rated_tag"): hud.set_rated_tag(rated_match)
	_wire_settings()


	_setup_subsystems()

	aim_controller = _AimController.new()
	aim_controller.setup(self)
	if doubles_mode:
		var identities = preload("res://scripts/ui/doubles_identity_cues.gd").new()
		add_child(identities)
		identities.setup(self)
		identity_cues = identities
		if open_play_active:
			apply_lineup(lineup)
			_start_open_play_node()


	input_handler = _InputHandler.new()
	add_child(input_handler)
	input_handler.setup(self, ball, player_left, player_right, camera_rig, practice_launcher, game_sound_tune.sound_tune_panel if game_sound_tune else null, reaction_button)

	mobile_controls = preload("res://scripts/ui/mobile_controls.gd").new()
	hud.add_child(mobile_controls)
	mobile_controls.setup(self)
	movement_actions = load("res://scripts/ui/movement_action_picker.gd").new()
	hud.add_child(movement_actions)
	movement_actions.setup(self)

	practice_panel = preload("res://scripts/ui/practice_panel.gd").new()
	add_child(practice_panel)
	practice_panel.setup(self)

	aim_focus = preload("res://scripts/solo_aim_focus.gd").new()
	add_child(aim_focus)
	aim_focus.setup(self)
	# Incoming-ball movement guide (MOVE / TIGHT / NO TIME ring): off by default
	# and not even created then (it runs a flight trace every tick). Turn it on
	# in Settings > "Incoming movement guide"; takes effect next match.
	# Every use of movement_guide is null-guarded.
	if bool(Settings.get_value("gameplay.movement_guide", false)):
		movement_guide = preload("res://scripts/ui/incoming_movement_guide.gd").new()
		add_child(movement_guide)
		movement_guide.setup(self)
		# Sample immediately after the human's published predictor cache, before
		# the later ball callback applies this tick's aerodynamic velocity change.
		movement_guide.process_physics_priority = player_left.process_physics_priority
		move_child(movement_guide, player_left.get_index() + 1)
	court_audio = preload("res://scripts/court_audio.gd").new()
	court_audio.name = "CourtAudio"
	add_child(court_audio)
	court_audio.setup(self)
	court_callouts = preload("res://scripts/court_callouts.gd").new()
	add_child(court_callouts)
	court_callouts.setup(self)


	call_deferred("_set_debug_visuals_visible_deferred", false)
	var entry_practice: bool = bool(get_tree().get_meta("open_practice", false))   # the drill opens deferred below
	if get_tree().has_meta("open_practice"):
		var requested_practice: bool = bool(get_tree().get_meta("open_practice", false))
		get_tree().remove_meta("open_practice")
		if requested_practice:
			var pause = get_node("/root/PauseController")
			if not pause.defer_entry_practice(self, practice_panel):
				practice_panel.call_deferred("open_practice")

	if not shot_trial_request.is_empty():   # Shot book > Trial / Practise / Watch: the drill, no picker
		var trial = preload("res://scripts/progress/shot_trial.gd").new()
		trial.name = "ShotTrial"
		add_child(trial)
		trial.setup(self, shot_trial_request)

	if get_tree().has_meta("open_pose_studio"):   # main menu > Pose Studio (title_screen.gd)
		get_tree().remove_meta("open_pose_studio")
		pose_studio_from_title = true
		call_deferred("open_pose_studio_phone")

	if get_tree().has_meta("controls_lesson"):   # main menu > Controls lesson
		var requested_lesson: bool = bool(get_tree().get_meta("controls_lesson", false))
		get_tree().remove_meta("controls_lesson")
		if requested_lesson and not entry_practice and not _is_practice() and shot_trial_request.is_empty():
			controls_lesson_active = true
			var lesson = preload("res://scripts/ui/controls_lesson.gd").new()
			lesson.name = "ControlsLesson"
			add_child(lesson)
			lesson.setup(self)

	if not RuntimePolicy.autoplay:   # the bench never writes the play log
		var play_log = preload("res://scripts/play_log_recorder.gd").new()
		play_log.name = "PlayLog"
		add_child(play_log)
		play_log.setup(self)
		if not pose_studio_from_title: _start_match_stats()

func _setup_subsystems() -> void :

	game_serve = _GameServe.new()
	add_child(game_serve)
	game_serve.setup(self, ball, player_left, player_right, rally_scorer, scoreboard_ui, _ShotPhysics)
	game_serve.serve_launched.connect(_on_serve_launched)

	between_point_controller = preload("res://scripts/between_point_controller.gd").new()
	add_child(between_point_controller)
	between_point_controller.setup(self)
	between_point_controller.active_changed.connect( func(active: bool):
		if camera_rig == null: return
		if active and camera_rig.has_method("begin_between_point_cinematic"):
			camera_rig.begin_between_point_cinematic(between_point_controller.get_cinematic_focus, 4.0)
		elif not active and camera_rig.has_method("end_between_point_cinematic"):
			camera_rig.end_between_point_cinematic())
	if hud.has_method("set_between_point_active"):
		between_point_controller.active_changed.connect(hud.set_between_point_active)
	if hud.has_signal("skip_retrieval_requested"):
		hud.skip_retrieval_requested.connect(between_point_controller.skip)


	game_trajectory = _GameTrajectory.new()
	add_child(game_trajectory)
	game_trajectory.setup(self, ball)
	var match_feel = preload("res://scripts/fx/match_feel.gd").new()
	add_child(match_feel)
	match_feel.setup(self)
	var rally_moments = preload("res://scripts/fx/rally_moments.gd").new()
	add_child(rally_moments)
	rally_moments.setup(self)
	var hit_fx = preload("res://scripts/fx/hit_fx.gd").new()   # hit light, sparks, sprites by shot tier
	add_child(hit_fx)
	hit_fx.setup(self, match_feel)
	var contact_haptic = preload("res://scripts/fx/contact_haptic.gd").new()   # your hits vibrate by tier (docs/FUN_PLAN.md B3.1)
	add_child(contact_haptic)
	contact_haptic.setup(self, match_feel)
	var body_hit_fx = preload("res://scripts/fx/body_hit_fx.gd").new()
	add_child(body_hit_fx)
	body_hit_fx.setup(self)
	var special_moments = preload("res://scripts/fx/special_moments.gd").new()
	add_child(special_moments)
	special_moments.setup(self)


	game_shots = _GameShots.new()
	add_child(game_shots)
	game_shots.setup(ball, player_left, player_right, scoreboard_ui)
	game_shots.cleanup()

	if not RuntimePolicy.developer_tools:
		return


	game_drop_test = load("res://scripts/debug/game_drop_test.gd").new()
	add_child(game_drop_test)
	game_drop_test.setup(ball)
	game_drop_test.test_complete.connect(_on_drop_test_complete)


	game_debug_ui = load("res://scripts/game_debug_ui.gd").new()
	add_child(game_debug_ui)
	game_debug_ui.setup(player_left, player_right, scoreboard_ui, rally_scorer, ball, 
		serve_charge_time, ai_difficulty, serve_aim_offset_x, trajectory_arc_offset)


	game_sound_tune = load("res://scripts/game_sound_tune.gd").new()
	add_child(game_sound_tune)
	game_sound_tune.setup(ball.audio_synth, scoreboard_ui, hud)
	game_sound_tune._create_sound_tune_panel(hud)




func _update_waiting_ui() -> void :
	if practice_launcher and practice_launcher.is_active:
		practice_launcher._set_status("Hold to serve into the diagonal box")
		return

	if game_state == 0:
		var serve_call: String = _format_serve_call()
		scoreboard_ui.set_state_text("Hold SPACE to charge serve\n%s  Aim: %s  Arc: %s" % [serve_call, game_trajectory.get_aim_label(), game_trajectory.get_arc_label()])




func _wire_settings() -> void :
	var s: Node = get_node_or_null("/root/Settings")
	if s == null:
		return
	_apply_setting("video.camera_mode", s.call("get_value", "video.camera_mode", 0))
	_apply_setting("video.fov", s.call("get_value", "video.fov", 60.0))
	for style_key in preload("res://scripts/ai_playing_styles.gd").SETTINGS.values():
		_apply_setting(style_key, s.call("get_value", style_key))
	_ai_split = bool(s.call("get_value", "gameplay.ai_skill_per_player", false))
	_assist_setting = int(s.call("get_value", "gameplay.assist_level", 0))
	_apply_setting("gameplay.difficulty", s.call("get_value", "gameplay.difficulty", 0))
	_apply_setting("gameplay.reaction_delay", s.call("get_value", "gameplay.reaction_delay", 0.0))
	if RuntimePolicy.autoplay: _note_bench_settings(s)
	else: _note_match_settings(s)
	_apply_setting("video.shadow_quality", s.call("get_value", "video.shadow_quality", 1))
	if s.has_signal("settings_changed") and not s.settings_changed.is_connected(_apply_setting):
		s.settings_changed.connect(_apply_setting)

## Bench only: actor 0 (the human's slot, AI-driven under --autoplay) gets a style from
## "gameplay.ai_style_self" (default All-Rounder, as before), and the pinned settings go
## to the perf log so the bench summary can print them.
func _note_bench_settings(s: Node) -> void:
	var styles = preload("res://scripts/ai_playing_styles.gd")
	var self_style: int = styles.valid_id(int(s.call("get_value", "gameplay.ai_style_self", 0)))
	var p0 = get_player_by_actor_id(0)
	if p0 != null and p0.is_ai and p0.ai_brain != null: p0.ai_brain.set_playing_style(self_style)
	var note: Dictionary = {"difficulty": ai_difficulty, "styles": [styles.NAMES[self_style]]}
	for actor_id in [1, 2, 3]:
		note.styles.append(styles.NAMES[styles.valid_id(int(s.call("get_value", styles.SETTINGS[actor_id])))])
	for key in ["gameplay.execution_accuracy", "gameplay.reaction_delay"]: note[key.trim_prefix("gameplay.")] = s.call("get_value", key)
	var pins: Dictionary = RuntimePolicy.stamina_pins()
	for actor_id in pins:
		var pp = get_player_by_actor_id(int(actor_id))
		if pp != null: pp.stamina.pinned = float(pins[actor_id]); pp.stamina._pin()
	note["stamina_pins"] = pins
	if _ai_split:   # the per-actor levels (pins gameplay.ai_level_N), only with the split on
		var levels: Array = []
		for actor_id in [0, 1, 2, 3]:
			var pa = get_player_by_actor_id(actor_id)
			levels.append(ai_level_for(pa) if pa != null else -1)
		note["ai_levels"] = levels
	PerfMonitor.note("bench_settings", note)

## Phone and Mac play (docs/FUN_PLAN.md B0): the settings that shape a match, once per
## match start, so a phone log says which difficulty and format it was played on.
func _note_match_settings(s: Node) -> void:
	var note: Dictionary = {"difficulty": ai_difficulty}
	for key in ["gameplay.match_format", "gameplay.point_transition", "gameplay.aim_speed", "gameplay.assist_level", "gameplay.stamina_bars", "gameplay.ai_skill_per_player"]:
		note[key.trim_prefix("gameplay.")] = s.call("get_value", key)
	PerfMonitor.note("match_settings", note)

func _apply_setting(key: String, value: Variant) -> void :
	var styles = preload("res://scripts/ai_playing_styles.gd")
	for actor_id in styles.SETTINGS:
		if key == styles.SETTINGS[actor_id]:
			if open_play_active: return   # the regulars keep their own styles
			var actor = get_player_by_actor_id(actor_id)
			if actor != null and actor.is_ai: actor.ai_brain.set_playing_style(int(value))
			return
	match key:
		"video.camera_mode":
			if camera_rig != null: camera_rig.set_gameplay_camera_mode(int(value))
		"video.fov":
			if camera_rig != null:
				camera_rig.set_fov(float(value))
		"gameplay.difficulty":
			var d: int = clampi(int(value), 0, 2)
			if d != ai_difficulty:
				ai_difficulty = d
				if scoreboard_ui != null:
					scoreboard_ui.update_difficulty(ai_difficulty)
			_apply_ai_levels()
		"gameplay.ai_skill_per_player":
			var on: bool = bool(value)
			if on != _ai_split:
				_ai_split = on
				_apply_ai_levels()
		"gameplay.assist_level":
			var a: int = int(value)
			if a != _assist_setting:
				_assist_setting = a
				_apply_ai_levels()
		"gameplay.reaction_delay":
			for actor in get_players():
				if actor.is_ai and actor.ai_brain != null: actor.ai_brain.extra_reaction_delay = clampf(float(value), 0.0, 0.5)
		"video.shadow_quality":
			var sun: DirectionalLight3D = get_node_or_null("Sun")
			if sun != null:
				sun.shadow_enabled = int(value) > 0




## Every AI brain's level and every player's stamina penalty. Switch off: today's two loops
## exactly (all brains and penalties from ai_difficulty). Switch on: an AI plays its seat's
## level (open play: the lineup's "level"; elsewhere the bench pin gameplay.ai_level_N; else
## ai_difficulty) and its stamina follows that level; a human's stamina follows assist_level().
func _apply_ai_levels() -> void:
	var stamina_scale: Array = preload("res://scripts/gameplay_tuning.gd").STAMINA_PENALTY_SCALE
	if not _ai_split:
		for actor in get_players():
			if actor.is_ai and actor.ai_brain != null: actor.ai_brain.ai_difficulty = ai_difficulty
		for actor in get_players():
			actor.stamina.penalty_scale = float(stamina_scale[ai_difficulty])
		return
	for actor in get_players():
		if actor.is_ai and actor.ai_brain != null: actor.ai_brain.ai_difficulty = _seat_level(actor.get_actor_id())
	for actor in get_players():
		actor.stamina.penalty_scale = float(stamina_scale[clampi(ai_level_for(actor) if actor.is_ai else assist_level(), 0, 2)])

## The level a seat's AI plays with the split on (see _apply_ai_levels).
func _seat_level(actor_id: int) -> int:
	if open_play_active:
		var entry: Variant = _lineup_actor(lineup, actor_id)
		if entry is Dictionary and (entry as Dictionary).has("level"): return clampi(int(entry.level), 0, 2)
		return ai_difficulty
	var pin: Variant = RuntimePolicy.setting_override("gameplay.ai_level_%d" % actor_id)
	if typeof(pin) == TYPE_INT: return clampi(int(pin), 0, 2)
	return ai_difficulty

## The AI skill split is on (gameplay.ai_skill_per_player, cached).
func ai_skill_split() -> bool:
	return _ai_split

## The level an AI actor plays at: ai_difficulty with the split off (today); with it on, the
## AI's own brain level. Non-AI actors get ai_difficulty (their help is assist_level()).
func ai_level_for(actor) -> int:
	if not _ai_split or actor == null or not actor.is_ai or actor.ai_brain == null: return ai_difficulty
	return clampi(int(actor.ai_brain.ai_difficulty), 0, 2)

## Your own timing help (0 wide = Easy, 1 normal, 2 tight): ai_difficulty with the split off
## (today); with it on, gameplay.assist_level - 1, or ai_difficulty when that is 0 (follow).
func assist_level() -> int:
	if not _ai_split or _assist_setting <= 0: return ai_difficulty
	return clampi(_assist_setting - 1, 0, 2)

## s3-result's match statistics node, when that file exists (written in a later wave).
func _start_match_stats() -> void:
	if get_node_or_null("MatchStats") != null or not ResourceLoader.exists(MATCH_STATS_PATH): return
	var script: Variant = load(MATCH_STATS_PATH)
	if not script is GDScript: return
	var node: Variant = (script as GDScript).new()
	if not node is Node: return
	node.name = "MatchStats"
	add_child(node)
	if node.has_method("setup"): node.setup(self)

func _setup_camera_rig() -> void :
	camera_rig = CameraRigScript.new()
	main_camera = camera_rig.setup(self, player_left, player_right, ball, Callable(self, "_is_practice"))

func _setup_hit_feedback() -> void :
	var HitFeedbackScript = preload("res://scripts/fx/hit_feedback.gd")
	var hf: Node = HitFeedbackScript.new()
	hf.name = "HitFeedback"
	add_child(hf)
	hf.call("setup", ball, camera_rig, get_players())

	var BallTrailScript = preload("res://scripts/fx/ball_trail.gd")
	var trail: MeshInstance3D = BallTrailScript.new()
	add_child(trail)
	trail.call("setup", ball)




func _create_ui() -> void :
	var HudScript = preload("res://scripts/ui/hud.gd")
	hud = HudScript.new()
	add_child(hud)
	# On the phone the only pose editor is the AutoPose Pose Studio (user's call, 2026-11-26): the
	# older slider editor stays as its hidden engine and is never shown.
	hud.pose_editor_requested.connect(open_pose_studio_phone if _RuntimePolicyForPose.mobile_runtime else open_mobile_pose_editor)
	hud.pause_requested.connect( func(): PauseController.open())
	hud.photo_requested.connect( func(): PauseController.open_photo())
	photo_history = preload("res://scripts/fx/photo_history.gd").new()
	photo_history.setup(self)
	add_child(photo_history)
	photo_history.rally_ready.connect(hud.on_rally_ready)

	if scoreboard_ui:
		scoreboard_ui.setup(hud)
		scoreboard_ui.update_difficulty(ai_difficulty)
		scoreboard_ui.update_score(score_left, score_right)
		_update_spin_selection_ui()

	var canvas: CanvasLayer = hud


	reaction_button = _ReactionHitButton.new()
	reaction_button.name = "ReactionHitButton"
	reaction_button.anchor_left = 1.0
	reaction_button.anchor_right = 1.0
	reaction_button.anchor_top = 1.0
	reaction_button.anchor_bottom = 1.0
	reaction_button.offset_left = -268.0
	reaction_button.offset_right = -20.0
	reaction_button.offset_top = -268.0
	reaction_button.offset_bottom = -20.0
	canvas.add_child(reaction_button)
	if player_left and player_left.posture:
		player_left.posture.incoming_stage_changed.connect(_on_player_stage_changed)
		player_left.posture.grade_flashed.connect(_on_player_grade_flashed)
	reaction_button.auto_fire_requested.connect(_on_reaction_auto_fire)

func _set_game_state(new_state: GameState) -> void :
	if new_state == game_state:
		return
	if RuntimePolicy.developer_tools: print("[STATE] %s -> %s" % [GameState.keys()[game_state], GameState.keys()[new_state]])
	game_state = new_state
	if ball and ball.has_method("refresh_scene_contact_owner"): ball.refresh_scene_contact_owner()
	if movement_guide and new_state != GameState.PLAYING: movement_guide.cancel()
	if aim_focus and new_state not in [GameState.WAITING, GameState.PLAYING]: aim_focus.cancel()
	if new_state == GameState.POINT_SCORED and aim_controller: aim_controller.reset()
	if practice_launcher and practice_launcher.is_wall():
		rally_scorer.cancel_rally()
		set_ai_movement_for_roster(false)
		return
	if rally_scorer:
		if new_state == GameState.PLAYING:
			var from_right: bool = get_server_logical_court() == 0
			rally_scorer.start_rally(serving_team, from_right)
			set_ai_movement_for_roster(true)
		elif new_state != GameState.PLAYING and new_state != GameState.SERVING:
			rally_scorer.end_rally()




func _physics_process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_perf_physics_process(delta)
	PerfMonitor.record("game.physics", Time.get_ticks_usec() - _pt)

func _perf_physics_process(delta: float) -> void:
	if team_coordination != null: team_coordination.begin_physics_frame(delta)
	if _tool_state_active():
		return
	if _settle_retry_team >= 0: _retry_point_settlement()

	if _in_slow_mo and game_state != GameState.PLAYING:
		_exit_slow_mo()
		if reaction_button:
			reaction_button.enter_idle()


	if hud.debug_mode and Input.is_key_pressed(KEY_T) and not _t_was_pressed:
		_t_was_pressed = true
		if game_drop_test and not game_drop_test.is_active():
			game_drop_test.start()
	if not Input.is_key_pressed(KEY_T):
		_t_was_pressed = false


	if game_serve.is_charging():



		if not (human_may_serve() and input_handler and input_handler.serve_is_charging):
			game_serve.tick_charge(delta)
		serve_charge_time = game_serve.get_charge_ratio() * MAX_SERVE_CHARGE_TIME
		serve_is_charging = true
	else:
		serve_is_charging = false


	game_trajectory.update(game_state, serving_team, serve_aim_offset_x, trajectory_arc_offset, 
		serve_charge_time, player_left.global_position, player_right.global_position)


	var _shot_type: String = game_shots.update(game_state, ball, serve_charge_time, player_left, player_right)


	if game_debug_ui:
		game_debug_ui.update_refs(serve_charge_time, ai_difficulty, serve_aim_offset_x, trajectory_arc_offset)
		game_debug_ui.update(game_state, ball, player_left, player_right)


	if game_drop_test and game_drop_test.is_active():
		game_drop_test.tick()


	# camera_rig.update runs every rendered frame in camera_rig._process.


	if game_state == GameState.WAITING and (game_drop_test == null or not game_drop_test.is_active()):
		_update_held_ball_position()

		if server_is_ai() and not _point_transition_blocks_attempt():
			ai_serve_timer += delta
			if ai_serve_timer >= 0.8:
				var ai_charge: float = randf_range(0.5, 0.8)
				serve_aim_offset_x = randf_range(-0.3, 0.3)
				trajectory_arc_offset = randf_range(-0.1, 0.1)
				_perform_serve(ai_charge)
				ai_serve_timer = 0.0
	elif game_state == GameState.PLAYING:
		if not _is_practice():
			_check_rally()

var _t_was_pressed: bool = false




func _format_serve_call() -> String:
	if doubles_mode and doubles_state != null:
		var server = get_server_actor()
		var label: String = actor_label(server)
		return "%s serves · %s" % [label, doubles_state.score_call()]
	if serving_team == 0:
		return "Blue serves: %d - %d" % [score_left, score_right]
	else:
		return "Red serves: %d - %d" % [score_right, score_left]




func _on_player_stage_changed(stage: int, posture: int, commit_dist: float, ball2ghost: float, ttc: float) -> void :
	if _tool_state_active():
		return
	if stage < 0:
		if reaction_button:
			reaction_button.enter_idle()
		_exit_slow_mo()
		return
	if game_state != GameState.PLAYING:
		if reaction_button:
			reaction_button.enter_idle()
		_exit_slow_mo()
		return
	var posture_name: String = ""
	if posture >= 0 and player_left and posture < player_left.DEBUG_POSTURE_NAMES.size():
		posture_name = player_left.DEBUG_POSTURE_NAMES[posture]
	var stage_human = player_left.posture.human_contact if player_left and player_left.posture else null
	if stage_human != null and stage_human.smash_state() == 2: posture_name = "SMASH"
	if reaction_button:
		reaction_button.update_from_stage(stage, posture_name, commit_dist, ball2ghost, ttc)

func _on_player_grade_flashed(grade: String) -> void :
	if reaction_button:
		reaction_button.show_grade(grade)
	if RuntimePolicy.developer_tools: print("[REACT] grade=%s" % grade)

func _on_reaction_auto_fire() -> void :
	if game_state == GameState.PLAYING and not input_handler.serve_is_charging:
		_perform_player_swing(1.0)

func _exit_slow_mo() -> void :
	if _in_slow_mo:
		_in_slow_mo = false
		TimeScale.release("reaction")




func _on_player_swing_press() -> void :
	if _point_transition_blocks_attempt(): return
	if aim_focus: aim_focus.begin_hold()
	if game_state == GameState.WAITING:
		game_serve.start_charge()
		return
	if game_state != GameState.PLAYING:
		return
	var human = player_left.posture.human_contact
	if human != null and human.phase >= 0:
		return

	if human != null: human.begin_held_hit()
	_pending_auto_shot_type = game_shots._classify_intended_shot(ball, player_left)
	_pending_shot_type = "DROP" if selected_shot_intent == "DROP" else _pending_auto_shot_type
	scoreboard_ui.show_shot_type(_pending_shot_type)
	if RuntimePolicy.developer_tools: print("[Shot] Blue intent: %s" % _pending_shot_type)

func _deactivate_reaction_button() -> void :
	if reaction_button:
		reaction_button.enter_idle()
	_exit_slow_mo()

func _on_player_swing_release(charge_ratio: float) -> void :
	if _point_transition_blocks_attempt(): return
	if aim_focus: aim_focus.end_hold()
	game_trajectory.clear()
	if game_state == GameState.WAITING:
		var serve_hold_s: float = serve_charge_time
		var serve_was_charging: bool = game_serve.is_charging()
		game_serve.release(charge_ratio)
		serve_charge_time = 0.0
		if serve_was_charging and not game_serve.is_charging(): human_shot_chosen.emit({"serve": true, "touch": false, "name": "SERVE", "zone": "", "hold_s": serve_hold_s,
			"flick": _last_flick_dir(), "target": aim_controller.target if aim_controller != null and "target" in aim_controller else Vector3.ZERO})
	elif game_state == GameState.PLAYING:
		_perform_player_swing(charge_ratio)
	_deactivate_reaction_button()




func _perform_serve(charge_ratio: float) -> void :
	if _point_transition_blocks_attempt(): return
	game_serve.perform_serve(charge_ratio)

func _on_serve_launched(_team: int) -> void :
	_serves_this_match += 1
	_set_game_state(GameState.PLAYING)




func _update_charge_ui(charge_ratio: float, pose_already_presented: bool = false) -> void :
	if _point_transition_blocks_attempt(): return
	if game_state == GameState.WAITING:
		if human_may_serve() and input_handler and input_handler.serve_is_charging and game_serve.is_charging():


			var desired_time: float = clampf(charge_ratio, 0.0, 1.0) * MAX_SERVE_CHARGE_TIME
			var current_time: float = game_serve.get_charge_ratio() * MAX_SERVE_CHARGE_TIME
			game_serve.tick_charge(maxf(0.0, desired_time - current_time), not pose_already_presented)
			serve_charge_time = desired_time
			serve_is_charging = true
		else:
			game_serve._update_charge_ui(charge_ratio)
	elif game_state == GameState.PLAYING:
		var human = player_left.posture.human_contact
		if human != null and not human.preparation_contact().is_empty() and _pending_auto_shot_type != "RETURN":
			var predicted_type: String = game_shots._classify_intended_shot(ball, player_left)
			if predicted_type != _pending_auto_shot_type:
				_pending_auto_shot_type = predicted_type
				_pending_shot_type = "DROP" if selected_shot_intent == "DROP" else predicted_type
				scoreboard_ui.show_shot_type(_pending_shot_type)
		var charge_label: String = "Drop touch" if selected_shot_intent == "DROP" else "Power"
		var preparation_status: String = human.preparation_status_text() if human != null else ""
		if not preparation_status.is_empty():


			scoreboard_ui.set_state_text(preparation_status if hud._portrait else "%s · %s: %d%%\nRelease SPACE to queue" % [preparation_status, charge_label, roundi(charge_ratio * 100)])
		else:
			scoreboard_ui.set_state_text("Move into paddle reach" if hud._portrait else "Move into reach of the incoming ball\n%s: %d%%" % [charge_label, roundi(charge_ratio * 100)])

func _last_flick_dir() -> Vector2:
	if mobile_controls == null or not "last_flick" in mobile_controls: return Vector2.ZERO
	return Vector2(mobile_controls.last_flick.get("dir", Vector2.ZERO))

func _perform_player_swing(charge_ratio: float) -> void :
	if _point_transition_blocks_attempt(): return
	# Rally hold: power grows with the hold up to RALLY_FULL_HOLD (1 s); a tap is a touch shot.
	var hold_seconds: float = charge_ratio * PickleballConstants.RALLY_FULL_HOLD
	var rally_hold: Dictionary = _HumanShotChoice.rally_hold(hold_seconds,
		mobile_controls.last_flick if mobile_controls != null and "last_flick" in mobile_controls else {})
	charge_ratio = float(rally_hold.charge)
	if not rally_hold.touch:
		charge_ratio = minf(charge_ratio, 1.0 - preload("res://scripts/gameplay_tuning.gd").TIRED_CHARGE_CAP * player_left.stamina.tiredness())
	var driver = player_left.special_reach_driver
	if driver != null and driver.owns_presentation(): return
	if selected_movement_intent == "DIVE" and not dive_actions_enabled:
		selected_movement_intent = "AUTO"
		scoreboard_ui.set_state_text("Dive is not available")
		return
	if selected_movement_intent in ["REACH", "DIVE"]:
		var chosen: String = selected_movement_intent
		selected_movement_intent = "AUTO"
		var intent := {"target": aim_controller.get_target(), "charge": charge_ratio,
			"spin_mode": selected_spin_mode, "aim_mode": selected_shot_intent,
			"shot_intent": "GROUNDSTROKE", "arc": trajectory_arc_offset}
		commit_execution_settings(player_left)
		if driver != null and driver.request_activation(chosen, charge_ratio, intent):
			scoreboard_ui.set_state_text("Grounded reach" if chosen == "REACH" else "Dive save")
		else:
			player_left.hitting.clear_charge_visual()
			scoreboard_ui.set_state_text("No safe reach window" if chosen == "REACH" else "No safe dive window")
		return
	var human = player_left.posture.human_contact
	if human != null and human.phase >= 0: return
	commit_execution_settings(player_left)
	if _pending_auto_shot_type != "RETURN" and human != null and not human.preparation_contact().is_empty():
		_pending_auto_shot_type = game_shots._classify_intended_shot(ball, player_left)
	_pending_shot_type = "DROP" if selected_shot_intent == "DROP" else _pending_auto_shot_type
	# Capture the chosen shot before a failed ordinary preparation clears its
	# held-input state. Automatic extension is a fallback, never a second swing.
	var reach_intent := {"target": aim_controller.get_target(), "charge": charge_ratio,
		"spin_mode": selected_spin_mode, "aim_mode": selected_shot_intent,
		"shot_intent": "GROUNDSTROKE", "arc": trajectory_arc_offset}
	# Tap = touch shot placed short, hold = power shot placed deep (docs/CONTROLS_PLAN.md).
	var restore_choice: Array = []
	# (Practice drills pick their own shot; a Pose Studio test plays like a match.)
	if _HumanShotChoice.ENABLED and human != null and (not _is_practice() or (practice_launcher != null and practice_launcher.pose_test)) and aim_controller != null:
		var preparation: Dictionary = human.preparation_contact()
		var root: Vector3 = preparation.get("target_root", player_left.global_position) if not preparation.is_empty() else player_left.global_position
		var contact_height: float = Vector3(preparation.point).y if not preparation.is_empty() else ball.global_position.y
		var choice: Dictionary = _HumanShotChoice.choose(charge_ratio, absf(root.z), contact_height, _pending_auto_shot_type == "SMASH", aim_controller.get_target(), aim_controller._end_sign, 1 if rally_hold.touch else 0,
			mobile_controls.last_flick if mobile_controls != null and "last_flick" in mobile_controls else {},
			preload("res://scripts/shot_names.gd").swing_room(preparation.get("def")) if not preparation.is_empty() else INF)
		restore_choice = [selected_shot_intent, selected_spin_mode]
		selected_shot_intent = choice.intent
		selected_spin_mode = choice.spin
		aim_controller.get_target()   # sync the aim context to the new intent first
		aim_controller.target = choice.target
		if _pending_auto_shot_type != "RETURN": _pending_shot_type = choice.shot_type
		if mobile_controls != null and mobile_controls.has_method("show_shot_feedback"):
			var fl: Dictionary = mobile_controls.last_flick if "last_flick" in mobile_controls else {}
			var shown: String = "FAST DINK" if choice.touch and choice.name in ["DINK", "RESET"] and absf(float(choice.target.z)) >= _HumanShotChoice.FAST_DINK_DEPTH - 0.01 else str(choice.name)
			mobile_controls.show_shot_feedback(shown, Vector2(fl.get("dir", Vector2.ZERO)) if choice.touch else Vector2.ZERO, choice.touch)
		PerfMonitor.note("human_input", {"touch": choice.touch, "name": choice.name, "zone": choice.zone, "charge": snappedf(charge_ratio, 0.01),
			"hold_s": snappedf(hold_seconds, 0.01), "flick": [snappedf(Vector2(mobile_controls.last_flick.get("dir", Vector2.ZERO)).x, 0.01), snappedf(Vector2(mobile_controls.last_flick.get("dir", Vector2.ZERO)).y, 0.01)] if mobile_controls != null and "last_flick" in mobile_controls else [], "h": snappedf(contact_height, 0.01), "target": [snappedf(choice.target.x, 0.01), snappedf(choice.target.z, 0.01)]})
		human_shot_chosen.emit({"touch": bool(choice.touch), "name": str(choice.name), "zone": choice.zone, "hold_s": hold_seconds,
			"flick": _last_flick_dir(), "target": choice.target})
	var swing_ok: bool = human != null and human.request_swing(charge_ratio)
	if swing_ok:
		# Your release against the ring cue, shown at once (the same read the mishit score uses).
		# A pure read: computing it without the phone controls changes nothing.
		var tune = preload("res://scripts/gameplay_tuning.gd")
		var read: Dictionary = preload("res://scripts/shot_execution_error.gd").timing_read(human.release_error, (tune.TOUCH_EARLY if PerfToggles.human_dink_fit else 99.0) if rally_hold.touch else tune.TIMING_GOOD_EARLY,
			float(tune.TIMING_GOOD_LATE[clampi(assist_level(), 0, 2)]), tune.TIMING_OPENING_SCALE if not ball.both_bounces_complete else 1.0)
		if tune.MISHIT_ON:
			if mobile_controls != null and mobile_controls.has_method("show_timing_word"): mobile_controls.show_timing_word(str(read.word))
			human_timing_read.emit(str(read.word))
	if not restore_choice.is_empty():
		selected_shot_intent = restore_choice[0]; selected_spin_mode = restore_choice[1]
	if not swing_ok:
		if PickleballConstants.MATCH_SPECIAL_ACTIONS and selected_movement_intent == "AUTO" and driver != null and driver.maybe_start_reach(charge_ratio, reach_intent):
			PerfMonitor.note("special_action", {"kind": "REACH", "actor": 0})
			scoreboard_ui.set_state_text("Grounded reach")
			return
		player_left.hitting.clear_charge_visual()
		scoreboard_ui.set_state_text("Move into reach of the incoming ball")
	else:
		var prepared: PostureDefinition = human.preparation_contact().def
		scoreboard_ui.set_state_text("Swing queued · %s" % prepared.display_name)

func commit_execution_settings(actor) -> void:
	var difficulty: int = clampi(int(Settings.get_value("gameplay.difficulty", 0)), 0, 2) if not _ai_split else ai_level_for(actor)
	_execution_commits[actor.get_actor_id()] = {"flight_id": ball.flight_id,
		"perfect": int(Settings.get_value("gameplay.execution_accuracy", 1)) == 0,
		"skill_scale": [1.25, 1.0, 0.75][difficulty] if actor.is_ai else 1.0,
		"miss_scale": float(preload("res://scripts/gameplay_tuning.gd").MISS_AI_SCALE[difficulty]) if actor.is_ai else 1.0}

## docs/FUN_PLAN.md B5.1: the aimed solver returns no tactic, so your dinks never got the dink
## fit (soft_fit was true on 0 of 153 human contacts on the phone; your soft shots peaked at
## 0.81 m, the AI's at 0.49 m). Name the soft shot so the fit and its timing margins apply.
func _tag_human_soft(launch: Dictionary) -> Dictionary:
	if not PerfToggles.human_dink_fit or launch.has("tactic"): return launch
	var kind: String = str(launch.get("profile", {}).get("shot_type", _pending_shot_type))
	if kind in preload("res://scripts/gameplay_tuning.gd").DINK_TACTICS: launch["tactic"] = kind
	return launch

func apply_contact_execution(actor, launch: Dictionary, charge: float, timing_error_seconds: float = 0.0, serve: bool = false, certificate: Dictionary = {}) -> Dictionary:
	if launch.is_empty(): return launch
	var quality = preload("res://scripts/shot_contact_quality.gd")
	var model = preload("res://scripts/shot_execution_error.gd")
	var context: Dictionary = quality.capture(actor, ball, charge, timing_error_seconds, serve)
	var physical_paddle: Transform3D = actor.paddle_node.global_transform
	var sq = preload("res://scripts/gameplay_tuning.gd")
	var timing_word: String = ""
	if not serve and sq.MISHIT_ON:
		# Timing is the release against the ring cue (human_contact_controller.release_error):
		# the swing times itself to the ball, so swing-vs-contact error is not the player's.
		var widen: float = sq.TIMING_OPENING_SCALE if not ball.both_bounces_complete else 1.0
		var read: Dictionary
		if actor.is_ai:
			# The AI's release error: one draw per ball, wider when the ball is hard to time.
			var hard: float = float(quality.carry(actor, ball, point_ending.seconds_since_contact()).carry)
			var rolls: Vector2 = _miss_rolls(actor)
			var late: float = float(sq.AI_TIMING_SIGMA[clampi(ai_level_for(actor), 0, 2)]) * (1.0 + hard) * -log(maxf(1.0 - rolls.x, 0.0001))
			read = model.timing_read(-late, sq.AI_TIMING_GOOD, sq.AI_TIMING_GOOD, widen)
			if rolls.y >= 0.6 and str(read.word) == "LATE": read.word = "EARLY"; read.dir = 1.0
			context["timing_error_seconds"] = -late
		else:
			var release: float = actor.posture.human_contact.release_error if actor.posture != null and actor.posture.get("human_contact") != null else NAN
			# A touch shot (tap or flick) may be released as early as you like: the swing waits for
			# the ball, so only a late tap is a mishit. Dinks must be easy to produce.
			var soft_shot: bool = str(launch.get("tactic", launch.get("shot_type", ""))) in sq.DINK_TACTICS
			read = model.timing_read(release, (sq.TOUCH_EARLY if PerfToggles.human_dink_fit else 99.0) if soft_shot else sq.TIMING_GOOD_EARLY, float(sq.TIMING_GOOD_LATE[clampi(assist_level(), 0, 2)]), widen)
			context["timing_error_seconds"] = release if is_finite(release) else 0.0
		context["timing"] = read.part
		context["timing_dir"] = read.dir
		timing_word = str(read.word)
	if not certificate.is_empty():
		if contact_authority == null or not contact_authority.validates_settlement(actor, certificate): return {}
		physical_paddle = certificate.paddle
		var local_surface: Vector3 = physical_paddle.affine_inverse() * Vector3(certificate.evidence.surface)
		var offset: Vector3 = local_surface - PaddleDimensions.HEAD_OFFSET
		var face_offset: float = Vector2(offset.x / PaddleDimensions.HEAD_RADIUS, offset.y / (PaddleDimensions.HEAD_LENGTH * .5)).length()
		context.surface_point = certificate.evidence.surface
		context.face_offset_normalized = face_offset; context.off_center = clampf(face_offset, 0.0, 1.0)
		context["geometry_source"] = "final_published_affine_toi"
		context["anatomy_source"] = "displayed_endpoint"
		context["contact_normal"] = certificate.evidence.normal
	var commit: Dictionary = _execution_commits.get(actor.get_actor_id(), {})
	if commit.is_empty() or int(commit.flight_id) != ball.flight_id:
		commit_execution_settings(actor)
		commit = _execution_commits[actor.get_actor_id()]
	context["perfect"] = commit.perfect
	context["skill_scale"] = commit.skill_scale
	context["miss_scale"] = commit.get("miss_scale", 1.0)
	var carry: Dictionary = quality.carry(actor, ball, point_ending.seconds_since_contact() if not serve else -1.0)
	var tuning = preload("res://scripts/gameplay_tuning.gd")
	context["tired"] = actor.stamina.tiredness()
	context["power_shot"] = str(launch.get("tactic", "")) in ["DRIVE", "SMASH", "SPEED_UP"] or launch.velocity.length() >= 12.0
	# Float: ball facts + your timing + tiredness + (AI only) its loose roll, minus the brace
	# of an AI that has read a run of power shots from the other team.
	var brace: float = 0.0
	if actor.is_ai and actor.team_id in [0, 1]:
		brace = tuning.HABIT_BRACE_STEP * clampf(float(point_ending.power_streak[1 - actor.team_id]) - 1.0, 0.0, 2.0)
	var fatigue: float = clampf(1.0 - float(actor.stamina.value) / tuning.BLOCK_TIRED_AT, 0.0, 1.0)
	var block_float: float = float(carry.get("block", 0.0)) * lerpf(tuning.BLOCK_FRESH_SHARE, 1.0, fatigue)
	var float_extra: float = tuning.TIMING_FLOAT * float(context.get("timing", 0.0)) + tuning.TIRED_FLOAT * float(context.tired) + block_float - brace
	if tuning.MISHIT_ON: float_extra += tuning.UNSET_FLOAT * clampf((float(context.get("balance", 0.0)) - tuning.UNSET_FROM) / (tuning.UNSET_FULL - tuning.UNSET_FROM), 0.0, 1.0)
	# A fresh blocker absorbs a fast ball (its pace goes back); a tired one floats it.
	# (All of the float, loose roll and timing included: those are for dink rallies.)
	var fast_scale: float = lerpf(tuning.FRESH_BLOCK_FLOAT_SCALE, 1.0, fatigue) if ball.linear_velocity.length() >= 12.0 else 1.0
	context["carry"] = 0.0 if serve else clampf((float(carry.carry) + float_extra + _ai_loose_roll(actor)) * fast_scale, 0.0, 1.0)
	context["carry_facts"] = 0.0 if serve else float(carry.carry)   # visible causes only
	# Hitting hard from below the tape: its own large-miss risk (the hitter's choice).
	var below: float = clampf(((PickleballConstants.FLOOR_Y + PickleballConstants.NET_HEIGHT) - ball.global_position.y) / 0.4, 0.0, 1.0)
	# Only close to the net (hitting hard up into it), fading out by LOW_DRIVE_FAR m; never the
	# return of serve or the third shot (both bounces not done): a deep drive off the bounce is normal.
	var near_net: float = clampf((tuning.LOW_DRIVE_FAR - absf(ball.global_position.z)) / 1.5, 0.0, 1.0)
	var opening: bool = not ball.both_bounces_complete
	context["low_drive"] = below * clampf(charge, 0.0, 1.0) * near_net if bool(context.power_shot) and not serve and not opening else 0.0
	if not serve: actor.stamina.note_contact(bool(context.power_shot), ball.linear_velocity.length())
	var miss_rolls: Vector2 = Vector2(1.0, 0.5) if serve else _miss_rolls(actor)
	context["miss_roll"] = miss_rolls.x; context["miss_dir"] = miss_rolls.y
	context["origin"] = ball.global_position   # a too-low drive may go up as a lob from here
	var intended_velocity: Vector3 = launch.velocity
	var intended_omega: Vector3 = launch.omega
	var contact_quality := 1.0
	var head: Vector3 = physical_paddle * PaddleDimensions.HEAD_OFFSET
	var peripheral: bool = head.distance_to(ball.global_position) > preload("res://scripts/incoming_contact_planner.gd").IMPACT_DISTANCE
	if peripheral:
		contact_quality = shot_physics.compute_sweet_spot_speed(context.surface_point, head, intended_velocity)
		intended_velocity *= contact_quality
		intended_omega += shot_physics.compute_sweet_spot_spin(context.surface_point, head, intended_velocity)
	# Dink fit: a soft shot to the kitchen crosses the net by the hitter's margin (dink_solver.gd).
	var soft_fit: bool = false
	if tuning.DINK_FIT_ON and not serve and not peripheral and str(launch.get("tactic", launch.get("shot_type", ""))) in tuning.DINK_TACTICS:
		var margin: float = float(tuning.DINK_MARGIN_AI[clampi(ai_level_for(actor), 0, 2)])
		if not actor.is_ai: margin = tuning.DINK_MARGIN_PERFECT if timing_word == "PERFECT" else (tuning.DINK_MARGIN_GOOD if timing_word in ["GOOD", ""] else tuning.DINK_MARGIN_OFF)
		var fitted: Vector3 = preload("res://scripts/dink_solver.gd").fit(ball.global_position, intended_velocity, intended_omega, margin)
		soft_fit = not fitted.is_equal_approx(intended_velocity)
		intended_velocity = fitted
		if soft_fit: context["carry"] = clampf(float(context.carry) - (1.0 - tuning.SOFT_FACTS_FLOAT) * float(context.carry_facts), 0.0, 1.0)
	var rng_before: int = shot_physics.accuracy.rng.state
	var result: Dictionary = model.apply(intended_velocity, intended_omega, context, shot_physics.accuracy.rng)
	shot_physics.accuracy.samples += 1
	var actual: Dictionary = launch.duplicate(true)
	actual.profile = launch.get("profile", {}).duplicate(true)
	actual.profile["intended_velocity"] = launch.velocity
	actual.profile["intended_omega"] = launch.omega
	actual.profile["intended_landing"] = launch.get("landing", launch.get("target", Vector3.ZERO))
	actual.profile["contact_quality"] = contact_quality
	actual.profile["peripheral_contact"] = peripheral
	actual.profile["physical_preexecution_velocity"] = intended_velocity
	actual.profile["physical_preexecution_omega"] = intended_omega
	actual.profile["execution_context"] = context
	actual.profile["execution_error"] = result
	actual.profile["execution_rng_before"] = str(rng_before)
	actual.profile["execution_rng_after"] = str(shot_physics.accuracy.rng.state)
	actual.profile["accuracy_sample_index"] = shot_physics.accuracy.samples
	actual.profile["accuracy_intended_target"] = launch.get("target", Vector3.ZERO)
	actual.profile["accuracy_region_reliable"] = false
	actual.profile["accuracy_preview_estimate_only"] = true
	actual.velocity = result.velocity; actual.omega = result.omega
	PerfMonitor.note("execution", {"actor": actor.get_actor_id(), "ai": actor.is_ai, "peripheral": peripheral,
		"quality": snappedf(contact_quality, 0.01), "pitch": snappedf(float(result.pitch_deg), 0.01),
		"speed": snappedf(float(result.speed_fraction), 0.001), "difficulty": snappedf(float(result.envelope.difficulty), 0.01),
		"vy_plan": snappedf(launch.velocity.y, 0.01), "vy_out": snappedf(result.velocity.y, 0.01),
		"stamina": snappedf(float(actor.stamina.value), 0.1), "serve": serve, "carry": snappedf(float(context.carry), 0.01),
		"timing_s": snappedf(float(context.get("timing_error_seconds", timing_error_seconds)), 0.001), "timing_word": timing_word,
		"mishit": snappedf(float(result.get("mishit", 0.0)), 0.01), "parts": result.get("mishit_parts", []), "balance": snappedf(float(context.get("balance", 0.0)), 0.01),
		"low_drive": snappedf(float(context.get("low_drive", 0.0)), 0.01), "soft_fit": soft_fit, "tired": snappedf(float(context.tired), 0.01),
		"cost": [snappedf(float(actor.stamina.last_cost.streak), 0.1), snappedf(float(actor.stamina.last_cost.block), 0.1)],
		"players": _player_snapshot(),
		"since_hit": snappedf(point_ending.seconds_since_contact(), 0.01), "pressure": snappedf(model.pressure(result.context), 0.01),
		"large_miss": bool(result.get("large_miss", false)), "low_lob": bool(result.get("low_lob", false)), "miss_cause": str(result.get("miss_cause", ""))})
	if serve:
		_rally_start_stamina = [0.0, 0.0, 0.0, 0.0]
		for p in get_players():
			var aid: int = p.get_actor_id()
			if aid >= 0 and aid < 4: _rally_start_stamina[aid] = snappedf(float(p.stamina.value), 0.1)
	point_ending.record_contact(actor.get_actor_id(), actor.team_id, model.pressure(result.context),
		str(launch.get("tactic", launch.get("shot_type", ""))), result.velocity.length(), serve, str(result.get("miss_cause", "")),
		maxf(model.pressure(result.context), maxf(float(result.context.get("extension", 0.0)), float(result.context.get("balance", 0.0)))))
	actual.profile["timing_word"] = timing_word
	# Swing room of the stroke pose at contact: the shot name reads it (a compact pose cannot drive).
	var stroke_pose = actor.posture.transition_pose_blend if actor.posture != null else null
	if stroke_pose == null: stroke_pose = actor.get_runtime_posture_def()
	actual.profile["swing_room"] = preload("res://scripts/shot_names.gd").swing_room(stroke_pose)
	# Flight quality as it leaves the paddle (flight_grade.gd): trail colour, AI reply, data.
	var flight_grade: Dictionary = preload("res://scripts/flight_grade.gd").grade(ball.global_position, actual.velocity, actual.omega)
	flight_grade["team"] = actor.team_id; flight_grade["tick"] = Engine.get_physics_frames(); flight_grade["serve"] = serve
	ball.set_meta("flight_grade", flight_grade)
	PerfMonitor.note("flight", {"actor": actor.get_actor_id(), "ai": actor.is_ai, "serve": serve, "grade": flight_grade.grade,
		"tactic": str(launch.get("tactic", launch.get("shot_type", ""))), "clearance": snappedf(float(flight_grade.clearance), 0.01),
		"apex_past": snappedf(float(flight_grade.apex_past), 0.01), "apex_h": snappedf(float(flight_grade.apex_h), 0.01),
		"depth": snappedf(float(flight_grade.depth), 0.01), "arrive": snappedf(float(flight_grade.arrive), 0.01), "speed": snappedf(float(flight_grade.speed), 0.1), "from_net": snappedf(absf(ball.global_position.z), 0.01),
		"h": snappedf(ball.global_position.y - PickleballConstants.FLOOR_Y, 0.01)})
	actual["intended_landing"] = launch.get("landing", launch.get("target", Vector3.ZERO))
	# The old solver landing no longer predicts this perturbed launch. Keep it
	# explicitly intended; actual ball/net/floor integration decides the result.
	actual["intended_solution_feasible"] = launch.get("feasible", false)
	actual["intended_net_clear"] = launch.get("net_clear", false)
	for key in ["landing", "feasible", "net_clear", "net_y"]: actual.erase(key)
	return actual

## The word flashed at your contact: the release timing (PERFECT / GOOD / EARLY / LATE), or the
## old paddle-to-ball grade when there is none (practice walls, perfect training).
func _timing_grade(launch: Dictionary, fallback: String) -> String:
	var word: String = str(launch.get("profile", {}).get("timing_word", ""))
	return word if word != "" else fallback

## AI loose dinks: one roll per incoming flight on the actor's own stream (plan ground
## rules 2 and 3). Zero spread means no draw at all, so the dial at off changes nothing.
var _loose_rngs: Dictionary = {}
var _loose_rolls: Dictionary = {}
func _ai_loose_roll(actor) -> float:
	if not actor.is_ai: return 0.0
	var spread: float = float(preload("res://scripts/gameplay_tuning.gd").AI_LOOSE_SPREAD[clampi(ai_level_for(actor), 0, 2)])
	if preload("res://scripts/gameplay_tuning.gd").DINK_FIT_ON and preload("res://scripts/gameplay_tuning.gd").MISHIT_ON: spread = 0.0   # floats come from timing and footing
	if spread <= 0.0: return 0.0
	var id: int = actor.get_actor_id()
	var key: Array = [id, ball.flight_id]
	if not _loose_rolls.has(key):
		if not _loose_rngs.has(id):
			var rng := RandomNumberGenerator.new()
			RuntimePolicy.seed_rng(rng, preload("res://scripts/gameplay_tuning.gd").SALT_FLOAT + id)
			_loose_rngs[id] = rng
		if _loose_rolls.size() > 64: _loose_rolls.clear()
		var r: float = _loose_rngs[id].randf()
		_loose_rolls[key] = spread * r * r   # mostly small, sometimes a real pop-up
	return float(_loose_rolls[key])

## Large-miss rolls: own stream per actor, one pair per flight. Nothing drawn when off.
var _miss_rngs: Dictionary = {}
var _miss_cache: Dictionary = {}
func _miss_rolls(actor) -> Vector2:
	if not preload("res://scripts/gameplay_tuning.gd").MISS_ON: return Vector2(1.0, 0.5)
	var id: int = actor.get_actor_id()
	var key: Array = [id, ball.flight_id]
	if not _miss_cache.has(key):
		if not _miss_rngs.has(id):
			var rng := RandomNumberGenerator.new()
			RuntimePolicy.seed_rng(rng, preload("res://scripts/gameplay_tuning.gd").SALT_MISS + id)
			_miss_rngs[id] = rng
		if _miss_cache.size() > 64: _miss_cache.clear()
		_miss_cache[key] = Vector2(_miss_rngs[id].randf(), _miss_rngs[id].randf())
	return _miss_cache[key]

## Data: every player's court position and velocity (actor order 0..3), x/z only.
func _player_snapshot() -> Array:
	var out: Array = [[], [], [], []]
	for p in get_players():
		var aid: int = p.get_actor_id()
		if aid < 0 or aid > 3: continue
		var g: Vector3 = p.global_position; var v: Vector3 = p.current_velocity
		out[aid] = [snappedf(g.x, 0.01), snappedf(g.z, 0.01), snappedf(v.x, 0.1), snappedf(v.z, 0.1)]
	return out

func execution_preview_context(charge: float, serve: bool = false) -> Dictionary:
	var context: Dictionary = preload("res://scripts/shot_contact_quality.gd").capture(player_left, ball, charge, 0.0, serve)
	# The ball is not touching the current paddle during preparation. Never
	# treat its distance from the head as an actual off-center contact sample.
	context.off_center = 0.0
	context["perfect"] = int(Settings.get_value("gameplay.execution_accuracy", 1)) == 0
	context["skill_scale"] = 1.0
	return context

func _apply_special_reach_contact(driver, evidence: Dictionary = {}) -> bool:
	# The special driver owns only a certified displayed motion. This remains
	# the same legal physical-contact and shot-response boundary as a rally hit.
	if driver == null or not driver.active or not driver.contact_window_active: return false
	if game_state != GameState.PLAYING or get_tree().paused or ball == null or not ball.is_in_play or _tool_state_active(): return false
	var actor = driver.actor
	if actor not in get_players(): return false
	var planner = preload("res://scripts/incoming_contact_planner.gd")
	if not planner.legal_contact(actor, ball): return false
	var actual: Dictionary = driver.physical_contact_report()
	if not actual.get("valid", false) or not actual.get("finite_touch", false): return false
	if not preload("res://scripts/finite_paddle_contact.gd").touches(actor.paddle_node.global_transform, ball.global_position, ball.BALL_RADIUS): return false
	if contact_authority and not contact_authority.before_paddle(actor, evidence): return false
	var intent: Dictionary = driver.intent
	var target: Vector3 = intent.get("target", Vector3.INF)
	if not target.is_finite(): return false
	var charge: float = clampf(float(intent.get("charge", 0.25)), 0.0, 1.0)
	var mode: int = int(intent.get("spin_mode", 0))
	var aim_mode: String = str(intent.get("aim_mode", "AUTO"))
	var shot_kind: String = str(intent.get("shot_intent", "GROUNDSTROKE"))
	var launch: Dictionary = shot_physics.solve_aimed_launch(ball.global_position, target, charge, actor.court_side, mode, aim_mode, shot_kind, float(intent.get("arc", 0.0)), true)
	if launch.is_empty(): return false
	var timing_error: float = driver.helper.elapsed - float(driver.helper.plan.get("time", driver.helper.elapsed))
	launch = apply_contact_execution(actor, launch, charge, timing_error)
	launch.profile = launch.profile.duplicate(true)
	launch.profile["movement_action"] = driver.kind
	launch.profile["motion_profile"] = "LONG_REACH" if driver.kind == "REACH" else "EMERGENCY_DIVE"
	launch.profile["actual_contact_position"] = ball.global_position
	launch.profile["contact_stroke_serial"] = driver.stroke_serial
	ball.set_meta("aim_target", target)
	ball.set_meta("shot_profile", launch.profile)
	ball.suppress_paddle_collision(actor.paddle_node)
	ball.linear_velocity = launch.velocity
	ball.angular_velocity = launch.omega
	if actor.posture: actor.posture.notify_ball_hit()
	var recorded: bool = ball.hit_by_actor(actor) if ball.has_method("hit_by_actor") else ball.hit_by_player(actor.player_num)
	if not recorded: return false
	var event: Dictionary = ball.paddle_contact_context()
	actor.set_meta("legal_net_followthrough_flight", ball.flight_id)
	if contact_authority: contact_authority.note_paddle_contact(actor)
	actor.stamina.spend_contact(shot_kind, launch.velocity.length())
	last_shot_profile = launch.profile
	if actor.player_num == 0:
		clear_frozen_spin_selection()
		scoreboard_ui.show_speed(launch.velocity.length() * 2.23694)
		scoreboard_ui.show_shot_type("REACH SAVE" if driver.kind == "REACH" else "DIVE SAVE")
		scoreboard_ui.set_state_text("Rally!")
	else:
		actor.ai_brain.ai_hit_cooldown = actor.ai_brain.AI_HIT_COOLDOWN
	return ball.paddle_contact_is_current(event)

func _apply_player_contact_hit(charge_ratio: float, _contact_posture: int, spin_mode: int = -1, shot_intent: String = "", target_override: Vector3 = Vector3.INF) -> bool:
	if game_state != GameState.PLAYING or ball == null: return false
	var planner = preload("res://scripts/incoming_contact_planner.gd")
	if not planner.legal_contact(player_left, ball): return false
	var human = player_left.posture.human_contact
	if human == null or not human.owns_contact_window(ball): return false
	if not human.motion_context.is_empty() and ball.bounces_since_last_hit != int(human.motion_context.get("required_bounces", human.motion_context.get("bounces", ball.bounces_since_last_hit))): return false
	var paddle_pos: Vector3 = PaddleReach.head_world(player_left)
	var contact_error: float = paddle_pos.distance_to(ball.global_position)


	var geometry = preload("res://scripts/paddle_clearance.gd")
	if geometry.distance_to_head_shape(player_left.paddle_node.to_local(ball.global_position)) > ball.BALL_RADIUS + geometry.contact_surface_tolerance(): return false
	var pose: PostureDefinition = player_left.posture.transition_pose_blend
	if pose == null: pose = PostureLibrary.instance().get_def(_contact_posture)
	var actual_shoulder: Vector3 = WristReach.live_shoulder(player_left, pose)
	if paddle_pos.distance_to(actual_shoulder) > PaddleReach.MAX_HEAD_DISTANCE + 0.001: return false
	if not WristReach.fits(player_left.paddle_node.global_transform, pose, actual_shoulder, WristReach.link_budget(player_left, pose)): return false
	if contact_authority and not contact_authority.before_paddle(player_left, human.last_contact_evidence): return false

	var committed_mode: int = selected_spin_mode if spin_mode < 0 else spin_mode
	var committed_intent: String = selected_shot_intent if shot_intent.is_empty() else shot_intent


	var shot_target: Vector3 = aim_controller.get_target() if target_override == Vector3.INF else target_override
	var launch: Dictionary
	if practice_launcher and practice_launcher.is_wall():
		launch = practice_launcher.wall_practice.solve_launch(ball.global_position, shot_target, charge_ratio, committed_mode, committed_intent)
	elif practice_launcher and practice_launcher.is_exchange() and ( not practice_launcher.allow_attacks or practice_launcher.demo_enabled):
		launch = practice_launcher.solve_exchange_launch(ball.global_position, 0)
	else:
		shot_physics.style_effect = preload("res://scripts/shot_style.gd").effect(str(human.motion_context.get("style", "")))
		launch = shot_physics.solve_aimed_launch(ball.global_position, shot_target,
			charge_ratio, player_left.court_side, committed_mode, committed_intent, str(human.motion_context.get("shot_type", _pending_shot_type)), float(human.motion_context.get("arc", trajectory_arc_offset)), true)
		shot_physics.style_effect = {}
		if launch.is_empty(): return false
	if contact_error > planner.IMPACT_DISTANCE and practice_launcher and (practice_launcher.is_wall() or practice_launcher.is_exchange() and (not practice_launcher.allow_attacks or practice_launcher.demo_enabled)):
		var local_ball: Vector3 = player_left.paddle_node.to_local(ball.global_position)
		var local_incoming: Vector3 = player_left.paddle_node.global_basis.inverse() * ball.linear_velocity
		var surface_point: Vector3 = player_left.paddle_node.to_global(geometry.closest_head_surface(local_ball, local_incoming))
		var quality: float = shot_physics.compute_sweet_spot_speed(surface_point, paddle_pos, launch.velocity)
		launch.velocity *= quality
		launch.omega += shot_physics.compute_sweet_spot_spin(surface_point, paddle_pos, launch.velocity)

		launch.profile = launch.profile.duplicate()
		launch.profile["contact_quality"] = quality
		launch.profile["peripheral_contact"] = true
		launch.profile["accuracy_region_reliable"] = false
	if not (practice_launcher and (practice_launcher.is_wall() or practice_launcher.is_exchange() and (not practice_launcher.allow_attacks or practice_launcher.demo_enabled))):
		launch = apply_contact_execution(player_left, _tag_human_soft(launch), charge_ratio, human.elapsed - human.strike_time)
	launch["profile"] = launch.profile.duplicate(true)
	launch.profile["motion_profile"] = str(human.motion_context.get("profile", "LEGACY"))
	launch.profile["style"] = str(human.motion_context.get("style", ""))
	_note_withheld_style(launch.profile, human.motion_context)
	_pending_shot_type = str(launch.profile.get("shot_type", _pending_shot_type))
	ball.set_meta("aim_target", launch.target)
	ball.suppress_paddle_collision(player_left.paddle_node)
	ball.linear_velocity = launch.velocity
	ball.angular_velocity = launch.omega
	last_shot_profile = launch.profile
	ball.set_meta("shot_profile", launch.profile)
	player_left.posture.notify_ball_hit()
	if not ball.hit_by_actor(player_left): return false
	var event: Dictionary = ball.paddle_contact_context()
	player_left.set_meta("legal_net_followthrough_flight", ball.flight_id)
	if contact_authority: contact_authority.note_paddle_contact(player_left)
	if player_left.erne_action.active: player_left.erne_action.notify_hit()
	player_left.stamina.spend_contact(_pending_shot_type, ball.linear_velocity.length())
	clear_frozen_spin_selection()
	scoreboard_ui.show_speed(ball.linear_velocity.length() * 2.23694)
	if _pending_shot_type != "":
		scoreboard_ui.show_shot_type(_pending_shot_type)
	else:
		scoreboard_ui.show_shot_type(game_shots._classify_trajectory(ball.linear_velocity))
	_pending_shot_type = ""
	_pending_auto_shot_type = ""
	scoreboard_ui.set_state_text(practice_launcher.status_text if practice_launcher and practice_launcher.is_active else "Rally!")
	player_left.posture.grade_flashed.emit(_timing_grade(launch, player_left.posture._commit_selector.grade_ball_to_ghost(contact_error)))
	return ball.paddle_contact_is_current(event)

func settle_human_contact_intent(actor, intent: Dictionary, certificate: Dictionary) -> bool:
	if contact_authority == null or not contact_authority.validates_settlement(actor, certificate): return false
	var human = actor.posture.human_contact
	if human == null or not human.contact_intent_is_current(intent): return false
	if ball.bounces_since_last_hit != int(intent.motion_context.get("required_bounces", ball.bounces_since_last_hit)): return false
	var at_elapsed: float = float(intent.elapsed) - (1.0 - float(certificate.evidence.fraction)) * float(intent.control_seconds)
	if at_elapsed < 0.0 or at_elapsed > float(intent.strike_time) + .1: return false
	var charge_ratio: float = intent.charge_ratio
	var actual_paddle: Transform3D = certificate.paddle
	var paddle_pos: Vector3 = actual_paddle * preload("res://scripts/paddle_dimensions.gd").HEAD_OFFSET
	var contact_error: float = paddle_pos.distance_to(ball.global_position)
	var planner = preload("res://scripts/incoming_contact_planner.gd")
	var geometry = preload("res://scripts/paddle_clearance.gd")
	var committed_mode: int = int(intent.spin_mode)
	var committed_intent: String = str(intent.shot_intent)


	var shot_target: Vector3 = Vector3(intent.target)
	var launch: Dictionary
	if practice_launcher and practice_launcher.is_wall():
		launch = practice_launcher.wall_practice.solve_launch(ball.global_position, shot_target, charge_ratio, committed_mode, committed_intent)
	elif practice_launcher and practice_launcher.is_exchange() and ( not practice_launcher.allow_attacks or practice_launcher.demo_enabled):
		launch = practice_launcher.solve_exchange_launch(ball.global_position, 0)
	else:
		shot_physics.style_effect = preload("res://scripts/shot_style.gd").effect(str(intent.motion_context.get("style", "")))
		launch = shot_physics.solve_aimed_launch(ball.global_position, shot_target,
			charge_ratio, actor.court_side, committed_mode, committed_intent, str(intent.motion_context.get("shot_type", _pending_shot_type)), float(intent.motion_context.get("arc", trajectory_arc_offset)), true)
		shot_physics.style_effect = {}
		if launch.is_empty(): return false
	if launch.is_empty(): return false
	# Contact rule (match_contact_authority.contact_launch): the planned trajectory
	# wins while the face is within tolerance; too far off is a pop-up mishit.
	launch = contact_authority.contact_launch(actor, certificate, launch, "authored")
	if launch.is_empty(): return false
	var mishit: bool = bool(launch.get("mishit", false))
	if contact_error > planner.IMPACT_DISTANCE and practice_launcher and (practice_launcher.is_wall() or practice_launcher.is_exchange() and (not practice_launcher.allow_attacks or practice_launcher.demo_enabled)):
		var local_ball: Vector3 = actual_paddle.affine_inverse() * ball.global_position
		var local_incoming: Vector3 = actual_paddle.basis.inverse() * ball.linear_velocity
		var surface_point: Vector3 = Vector3(certificate.evidence.surface)
		var quality: float = shot_physics.compute_sweet_spot_speed(surface_point, paddle_pos, launch.velocity)
		launch.velocity *= quality
		launch.omega += shot_physics.compute_sweet_spot_spin(surface_point, paddle_pos, launch.velocity)

		launch.profile = launch.profile.duplicate()
		launch.profile["contact_quality"] = quality
		launch.profile["peripheral_contact"] = true
		launch.profile["accuracy_region_reliable"] = false
	if not mishit and not (practice_launcher and (practice_launcher.is_wall() or practice_launcher.is_exchange() and (not practice_launcher.allow_attacks or practice_launcher.demo_enabled))):
		launch = apply_contact_execution(actor, _tag_human_soft(launch) if not actor.is_ai else launch, charge_ratio, float(intent.elapsed) - (1.0 - float(certificate.evidence.fraction)) * float(intent.control_seconds) - float(intent.strike_time), false, certificate)
	if not mishit:
		launch = contact_authority.contact_launch(actor, certificate, launch, "executed")
		if launch.is_empty(): return false
	launch["profile"] = launch.profile.duplicate(true)
	launch.profile["motion_profile"] = str(intent.motion_context.get("profile", "LEGACY"))
	launch.profile["style"] = str(intent.motion_context.get("style", ""))
	_note_withheld_style(launch.profile, intent.motion_context)
	_pending_shot_type = str(launch.profile.get("shot_type", _pending_shot_type))
	ball.set_meta("aim_target", launch.target)
	ball.suppress_paddle_collision(actor.paddle_node)
	ball.linear_velocity = launch.velocity
	ball.angular_velocity = launch.omega
	last_shot_profile = launch.profile
	ball.set_meta("shot_profile", launch.profile)
	actor.posture.notify_ball_hit()
	if not ball.hit_by_actor(actor): return false
	var event: Dictionary = ball.paddle_contact_context()
	actor.set_meta("legal_net_followthrough_flight", ball.flight_id)
	if actor.erne_action.active: actor.erne_action.notify_hit()
	actor.stamina.spend_contact(_pending_shot_type, ball.linear_velocity.length())
	clear_frozen_spin_selection()
	scoreboard_ui.show_speed(ball.linear_velocity.length() * 2.23694)
	if _pending_shot_type != "":
		scoreboard_ui.show_shot_type(_pending_shot_type)
	else:
		scoreboard_ui.show_shot_type(game_shots._classify_trajectory(ball.linear_velocity))
	_pending_shot_type = ""
	_pending_auto_shot_type = ""
	scoreboard_ui.set_state_text(practice_launcher.status_text if practice_launcher and practice_launcher.is_active else "Rally!")
	actor.posture.grade_flashed.emit(_timing_grade(launch, actor.posture._commit_selector.grade_ball_to_ghost(contact_error)))
	return ball.paddle_contact_is_current(event)





func _check_rally() -> void :
	if ball.global_position.y < 0.1 and ball.linear_velocity.y < -1.0:
		ball_has_bounced = true




func _on_rally_pending(_winner: int, reason: String, _detail: String) -> void:
	# The ball is dead; player recovery and landing must keep running so a
	# late NVZ momentum fault can still determine the point before scoring.
	ball.is_in_play = false
	if movement_guide: movement_guide.cancel()
	if aim_focus: aim_focus.cancel()
	if _in_slow_mo: _exit_slow_mo()
	var human = player_left.posture.human_contact if player_left != null and player_left.posture != null else null
	if human != null and human.phase < 2:
		human.cancel(false)
	set_ai_movement_for_roster(false)
	scoreboard_ui.set_state_text("Landing check · " + reason.replace("_", " "))

func _on_rally_ended(winner: int, reason: String, detail: String) -> void :
	if _is_practice():
		if practice_launcher: practice_launcher.finish_attempt(winner, reason, detail)
		return
	if game_state == GameState.POINT_SCORED or match_over:
		return
	for p in get_players():
		if p.is_ai and p.ai_brain != null: p.ai_brain.flush_miss_note()
	var last_flight = ball.get_meta("flight_grade", null) if ball != null else null
	var ending: Dictionary = point_ending.classify(winner, reason, ball.global_position if ball != null else Vector3.INF,
		float(last_flight.get("clearance", -1.0)) if last_flight is Dictionary else -1.0)
	ending["winner"] = winner
	# Stamina per actor (0..3) at the serve and at the end of the rally (stamina analysis).
	var st_end: Array = [0.0, 0.0, 0.0, 0.0]
	for p in get_players():
		var aid: int = p.get_actor_id()
		if aid >= 0 and aid < 4: st_end[aid] = snappedf(float(p.stamina.value), 0.1)
	ending["stamina_start"] = _rally_start_stamina.duplicate()
	ending["stamina_end"] = st_end
	var low_s: Array = [0.0, 0.0, 0.0, 0.0]
	for p in get_players():
		var aid2: int = p.get_actor_id()
		if aid2 >= 0 and aid2 < 4: low_s[aid2] = snappedf(float(p.stamina.seconds_low), 0.1)
	ending["seconds_low"] = low_s
	ending["players"] = _player_snapshot()
	ending["human_touched"] = point_ending.human_team_touched
	PerfMonitor.note("point_ending", ending)
	last_point_ending = ending
	point_finished.emit(ending)
	point_ending.reset()
	var tuning = preload("res://scripts/gameplay_tuning.gd")
	if tuning.LONG_RALLY_REFILL_ON and int(ending.shots) >= tuning.LONG_RALLY:
		# Long-rally reward: the winning team gets a small refill (loser none).
		for p in get_players():
			if p.team_id == winner: p.stamina.refill(tuning.LONG_RALLY_REFILL)

	var line_call: bool = reason == RallyScorer.FAULT_OUT_OF_BOUNDS and ball.last_hit_by in [0, 1] and ball.bounces_since_last_hit <= 1 and winner == 1 - ball.last_hit_by
	var human_actor = get_human_actor()
	if human_actor != null:
		# Casual players get the reason in a few friendly words, from their side's
		# view, inside the result banner (line calls included).
		var told: Dictionary = preload("res://scripts/fault_explainer.gd").explain(reason, detail, winner, human_actor.team_id)
		var dropped_line: String = _dropped_in_line(human_actor) if reason == "DOUBLE_BOUNCE" and not told.won else ""
		if dropped_line != "": told.line = dropped_line
		scoreboard_ui.show_fault(told.headline, told.line, 1 if told.won else -1)
	elif not line_call:
		scoreboard_ui.show_fault(reason.replace("_", " "), detail)
	_on_point_scored(winner)

# A rejected settlement (contact or landing still unresolved, or no live rally record) used
# to leave the match on "Point settlement pending" forever. Retry each physics tick, and if
# it never resolves replay the point from the serve so play cannot hang.
var _settle_retry_team: int = -1
var _settle_retry_ticks: int = 0
var _settle_retry_reason: String = ""
const SETTLE_RETRY_TRANSIENT_TICKS: int = 300
const SETTLE_RETRY_HARD_TICKS: int = 30

func _retry_point_settlement() -> void:
	if game_state == GameState.POINT_SCORED or match_over or not doubles_mode or _is_practice():
		_settle_retry_team = -1
		return
	_settle_retry_ticks += 1
	var limit: int = SETTLE_RETRY_HARD_TICKS if _settle_retry_reason.begins_with("inactive") else SETTLE_RETRY_TRANSIENT_TICKS
	if _settle_retry_ticks > limit:
		_settle_retry_team = -1
		if RuntimePolicy.developer_tools: print("[Game] point settlement never resolved (%s); replaying the point" % _settle_retry_reason)
		_reset_ball(false)
		return
	_on_point_scored(_settle_retry_team)

## Why a ball died on your side (docs/FUN_PLAN.md B1b / B2.2), from what really happened: your
## last press in this rally, whose ball the team claim said it was, where it bounced.
func _dropped_in_line(human_actor) -> String:
	var controller = human_actor.posture.human_contact if human_actor.get("posture") != null else null
	var press: Dictionary = controller.last_press_end if controller != null else {}
	var recent: bool = not press.is_empty() and Time.get_ticks_msec() - int(press.get("msec", 0)) < 2500
	if recent and str(press.get("word", "")) == "TOO FAR": return "Too far to reach. Move sooner!"
	if recent and str(press.get("word", "")) == "TOO LATE": return "Too late! Press as it comes."
	var coord = get("team_coordination")
	if coord != null:
		for p in get_players():
			if p == human_actor or p.team_id != human_actor.team_id: continue
			var d: Dictionary = coord.last_decision_by_actor.get(p.get_actor_id(), {})
			if not d.is_empty() and int(d.get("owner", -1)) == p.get_actor_id(): return "Your partner's ball."
	if ball != null and absf(ball.global_position.z) < PickleballConstants.NON_VOLLEY_ZONE: return "Short ball. Step in!"
	return ""

func _on_point_scored(winning_team: int) -> void :
	if _is_practice():
		if practice_launcher: practice_launcher.finish_attempt(winning_team, "FAULT", "Try the same shot again")
		return
	if game_state == GameState.POINT_SCORED or match_over or winning_team not in [0, 1]:
		return
	_match_over_seen = false
	var side_out: bool = winning_team != serving_team
	if doubles_mode:
		var outcome: Dictionary = doubles_controller.settle_rally(winning_team)
		if not outcome.get("accepted", false):
			scoreboard_ui.set_state_text("Point settlement pending · " + str(outcome.get("reason", "service context")))
			if _settle_retry_team != winning_team:
				_settle_retry_team = winning_team
				_settle_retry_ticks = 0
			_settle_retry_reason = str(outcome.get("reason", ""))
			return
		_settle_retry_team = -1
		side_out = bool(outcome.side_out)
		_note_match_over()   # doubles: match_over was copied from doubles_match_state
	var presentations: Array = between_point_controller.capture_presentations()
	_point_reset_generation += 1
	_set_game_state(GameState.POINT_SCORED)
	ball.is_in_play = false
	set_ai_movement_for_roster(false)
	ai_serve_timer = 0.0
	_last_volley_player = -1

	var rally_point: bool = MatchFormat.rally_scoring(match_format_id)   # a side-out here also scores
	if doubles_mode:
		scoreboard_ui.update_score(score_left, score_right)
		scoreboard_ui.set_state_text(_format_serve_call())
	else:
		var singles: Dictionary = MatchFormat.apply_singles_point({"scores": [score_left, score_right], "serving_team": serving_team}, winning_team, match_format_id)
		score_left = int(singles.scores[0])
		score_right = int(singles.scores[1])
		serving_team = int(singles.serving_team)
		side_out = bool(singles.side_out)
		if singles.point_scored:
			scoreboard_ui.update_score(score_left, score_right)
		if singles.point_scored and side_out:
			scoreboard_ui.set_state_text(MatchFormat.WORDS.singles_point_serve % [score_left, score_right, hud.team_name(winning_team)])
		elif singles.point_scored:
			scoreboard_ui.set_state_text("Point! %d - %d" % [score_left, score_right])
		else:
			scoreboard_ui.set_state_text("Sideout · %s serves" % hud.team_name(winning_team))

	# Doubles: the ledger decided (its format's target); singles: the format's target, win by 2.
	if (match_over if doubles_mode else MatchFormat.is_over(score_left, score_right, match_format_id)):
		ball.freeze = true
		ball.linear_velocity = Vector3.ZERO
		ball.angular_velocity = Vector3.ZERO
		match_over = true
		match_winner = 0 if score_left > score_right else 1
		_note_match_over()
		var low_m: Array = []
		for p in get_players(): low_m.append([p.get_actor_id(), snappedf(float(p.stamina.seconds_low), 0.1)])
		PerfMonitor.note("match_summary", {"score": [score_left, score_right], "winner": match_winner, "difficulty": ai_difficulty, "seconds_low": low_m, "format": MatchFormat.log_key(match_format_id)})
		_clear_finished_match_controls(presentations)
		scoreboard_ui.show_rally_result(winning_team, side_out, true)
		if court_audio: court_audio.play_point_cue(winning_team, side_out, true)
		scoreboard_ui.set_state_text("%s · %d - %d\nChoose Rematch to play again" % ["%s win%s!" % [hud.team_name(match_winner), "" if hud.team_name(match_winner) in ["You", "Opponents"] else "s"], score_left, score_right])
		return
	scoreboard_ui.show_rally_result(winning_team, side_out)
	if court_audio: court_audio.play_point_cue(winning_team, side_out and not rally_point, false)
	if not _try_fast_point_transition(): between_point_controller.begin(presentations)

## Emits match_finished once per false -> true change of match_over.
func _note_match_over() -> void:
	if not match_over or _match_over_seen: return
	_match_over_seen = true
	match_finished.emit(match_winner, [score_left, score_right])

func _clear_finished_match_controls(presentations: Array) -> void :



	if aim_focus: aim_focus.cancel()
	if movement_guide: movement_guide.cancel()
	_exit_slow_mo()
	TimeScale.release_all_slowmo()
	TimeScale.cancel_hitstop()
	game_serve.cleanup()
	input_handler.cancel_charge_input()
	if mobile_controls: mobile_controls.cancel_all()
	clear_frozen_spin_selection()
	for player in get_players():
		var actor_index: int = get_players().find(player)
		player.hitting.clear_charge_visual()
		if player.ai_brain:
			player.ai_brain.cancel_execution_commit()
			player.ai_brain.ai_is_charging = false
			player.ai_brain.ai_charge_time = 0.0
			player.ai_brain.ai_state = player.ai_brain.AIState.INTERCEPT_POSITION
			player.ai_brain.incoming_pose_override = null
			player.ai_brain.ai_reach_pose = null
			player.ai_brain._charge_reach_pose = null
		if actor_index < presentations.size() and presentations[actor_index].get("pose") != null:
			var pose: PostureDefinition = presentations[actor_index].pose
			player.posture.transition_pose_blend = pose
			if player.posture.human_contact:
				player.posture.human_contact.visual_pose = pose

func get_server_score(team: int = -1) -> int:
	var selected_team: int = serving_team if team < 0 else team
	return score_left if selected_team == 0 else score_right

# True when the human has changed ends and plays from the far (-z) end. The
# camera rig turns half a turn and screen-relative input is turned with it.
func view_flipped() -> bool:
	return doubles_mode and player_left != null and player_left.court_side == 1

func _point_transition_blocks_attempt() -> bool:
	return _fast_point_transition != null and _fast_point_transition.blocks_attempt()

func _point_transition_blocks_movement() -> bool:
	return _fast_point_transition != null and _fast_point_transition.blocks_movement()

func _try_fast_point_transition() -> bool:
	# Sample customization only at the accepted finalized-point boundary.
	if int(Settings.get_value("gameplay.point_transition")) != 1: return false
	if _fast_point_transition == null:
		_fast_point_transition = load("res://scripts/fast_point_transition.gd").new()
		add_child(_fast_point_transition)
		_fast_point_transition.setup(self)
	return _fast_point_transition.begin()

func request_fast_point_reset(expected_generation: int) -> bool:
	if _fast_point_transition == null or not _fast_point_transition.can_reset(expected_generation): return false
	_reset_ball(false, expected_generation)
	return _fast_point_transition.active and _point_reset_generation == expected_generation + 1 and game_state == GameState.WAITING

func request_rematch() -> void :
	if not match_over or _is_practice(): return
	_reset_match()

# ------------------------------------------------------------------ open play hooks
const OPEN_PLAY_MATCH_PATH := "res://scripts/open_play/open_play_match.gd"
const LINEUP_SEATS := [1, 2, 3]   # 2 is your partner; 1 and 3 the opponents; 0 stays you

## The format for the game about to start: the open play lineup's, else the setting.
func _read_match_format() -> int:
	if open_play_active and lineup.has("format"): return MatchFormat.valid(lineup.format)
	return MatchFormat.current()

static func _lineup_actor(l: Dictionary, actor_id: int) -> Variant:
	var actors: Variant = l.get("actors", null)
	if not actors is Dictionary: return null
	if (actors as Dictionary).has(actor_id): return actors[actor_id]
	return (actors as Dictionary).get(str(actor_id), null)

static func _valid_lineup(l: Variant) -> bool:
	if not l is Dictionary: return false
	if (l as Dictionary).has("format") and not (l.format is int and int(l.format) in [MatchFormat.CLASSIC, MatchFormat.SIDEOUT_7, MatchFormat.RALLY_7]): return false
	var looks: Dictionary = PixelCardRig._load_meta().get("profiles", {})
	var styles = preload("res://scripts/ai_playing_styles.gd")
	for actor_id in LINEUP_SEATS:
		var entry: Variant = _lineup_actor(l, actor_id)
		if not entry is Dictionary: return false
		if not entry.get("name", null) is String or str(entry.name).strip_edges().is_empty(): return false
		if not looks.has(str(entry.get("look", ""))): return false
		if not entry.get("style", null) is int or styles.valid_id(entry.style) != int(entry.style): return false
		if (entry as Dictionary).has("level") and not (entry.level is int and int(entry.level) >= 0 and int(entry.level) <= 2): return false
	if (l as Dictionary).has("rated") and not l.rated is bool: return false
	return true

func _lineup_name(actor_id: int) -> String:
	var entry: Variant = _lineup_actor(lineup, actor_id)
	return str(entry.get("name", "")) if entry is Dictionary else ""

## Puts a lineup on court: styles, looks (cards and paddle rebuilt only when the look
## changes) and name tags for actors 1-3; its format is kept for the next reset. Doubles only.
func apply_lineup(l: Dictionary) -> bool:
	if not doubles_mode or not _valid_lineup(l): return false
	for actor_id in LINEUP_SEATS:
		var actor = get_player_by_actor_id(actor_id)
		if actor == null or actor.ai_brain == null: return false
	# Rec / Rated court rules first, so every setting read below sees them.
	rated_match = bool(l.get("rated", false))
	CourtMode.apply(rated_match)
	lineup = l.duplicate(true)
	open_play_active = true
	_apply_ai_levels()   # split on: the lineup's levels; off: every brain back to ai_difficulty (today's values)
	if hud != null and hud.has_method("set_rated_tag"): hud.set_rated_tag(rated_match)
	var names: Dictionary = {}
	for actor_id in LINEUP_SEATS:
		var entry: Dictionary = _lineup_actor(lineup, actor_id)
		var actor = get_player_by_actor_id(actor_id)
		actor.ai_brain.set_playing_style(int(entry.style))
		actor.set_meta("look_id", str(entry.look))
		_refresh_look(actor)
		names[actor_id] = str(entry.name)
	if identity_cues != null and identity_cues.has_method("set_names"): identity_cues.set_names(names)
	return true

## Visual only. Before the first build (PixelCardRig.attach runs deferred from player.gd)
## the look_id meta is enough; afterwards the cards and the paddle are rebuilt in place.
func _refresh_look(actor) -> void:
	var host: Node = actor.get_parent()
	var rig: Node = host.get_node_or_null("PixelCards_%d" % actor.get_instance_id()) if host != null else null
	if rig == null or str(rig.get_meta("sprite_profile", "")) == str(actor.get_meta("look_id", "")): return
	PixelCardRig.attach(actor)
	preload("res://scripts/graphics/paddle_skin.gd").refresh(actor)

## Open play: the next game with a new lineup, without a scene change. Only when the match
## is over or before its first serve. Timed (PerfMonitor "open_play.lineup_swap").
func start_next_game(l: Dictionary) -> bool:
	if not doubles_mode or _is_practice(): return false
	if not match_over and _serves_this_match > 0: return false
	var began := Time.get_ticks_usec()
	if not apply_lineup(l): return false
	if practice_panel != null:
		practice_panel._shown_result = false
		practice_panel.hide()
	_reset_match()
	var usec := Time.get_ticks_usec() - began
	PerfMonitor.record("open_play.lineup_swap", usec)
	PerfMonitor.note("lineup_swap", {"usec": usec})
	return true

func _start_open_play_node() -> void:
	if open_play_node != null or not ResourceLoader.exists(OPEN_PLAY_MATCH_PATH): return
	var script: Variant = load(OPEN_PLAY_MATCH_PATH)
	if not script is GDScript: return
	var node: Variant = (script as GDScript).new()
	if not node is Node: return
	node.name = "OpenPlay"
	open_play_node = node
	_open_play_is_open = node.has_method("is_open")
	_open_play_back = node.has_method("handle_back")
	add_child(node)
	if node.has_method("setup"): node.setup(self)

func _reset_ball(preserve_positions: bool = false, quick_generation: int = -1) -> void :
	if _fast_point_transition != null: _fast_point_transition.observe_reset_request(quick_generation)
	_execution_commits.clear()
	_settle_retry_team = -1
	if rally_scorer: rally_scorer.cancel_rally()
	if doubles_mode and not preserve_positions: doubles_controller.cancel_rally()
	selected_movement_intent = "AUTO"
	for player in get_players():
		if player.ai_brain: player.ai_brain.cancel_execution_commit()
		if player.erne_action: player.erne_action.reset()
		if player.special_reach_driver: player.special_reach_driver.reset()
	scoreboard_ui.clear_rally_result()
	# A reset starts a new rally/drill context; dismiss the previous fault and timer.
	scoreboard_ui.clear_fault()
	if movement_guide: movement_guide.cancel()
	if aim_focus: aim_focus.cancel()
	if court_audio and court_audio.has_method("reset_contacts"): court_audio.reset_contacts()
	var handover_position: Vector3 = ball.global_position
	if between_point_controller: between_point_controller.cancel()
	_point_reset_generation += 1
	game_serve.cleanup()
	if get("mobile_controls") and mobile_controls.has_method("cancel_all"):
		mobile_controls.cancel_all()
	if input_handler and input_handler.has_method("cancel_charge_input"):
		input_handler.cancel_charge_input()
	if aim_controller: aim_controller.reset()
	_pending_shot_type = ""
	_pending_auto_shot_type = ""
	clear_frozen_spin_selection()
	ball.freeze = false
	ball.set_time_frozen(false)
	ball.reset()
	ball.reset_rally_state()
	if contact_authority: contact_authority.reset()
	ball_has_bounced = false
	_set_game_state(GameState.WAITING)
	serve_charge_time = 0.0
	serve_is_charging = false
	serve_aim_offset_x = 0.0
	trajectory_arc_offset = 0.0
	ai_serve_timer = 0.0
	_service_fault_triggered = false
	_serve_was_hit = false
	game_shots.cleanup()
	game_trajectory.clear()
	var trail = get_node_or_null("BallTrail")
	if trail: trail.reset()
	if not preserve_positions: _reset_player_positions()
	if player_left and player_left.posture:
		player_left.posture.reset_incoming_highlight()
	if player_left and player_left.hitting:
		player_left.hitting.clear_charge_visual()
	if player_right and player_right.posture:
		player_right.posture.reset_incoming_highlight()
	if player_right and player_right.hitting:
		player_right.hitting.clear_charge_visual()
	set_ai_movement_for_roster(false)
	if preserve_positions and game_serve.has_method("accept_handover"):
		game_serve.accept_handover(handover_position)



	for player in get_players():
		player._between_pose_active = false
		player._between_last_pose = null
		player._ai_guard_active = false
		player._ai_incoming_active = false
		if player.ai_brain: player.ai_brain.incoming_pose_override = null
		if not preserve_positions:
			player.leg_ik.feet_initialized = false
			if player.has_meta("carried_cup_continuity"): player.remove_meta("carried_cup_continuity")
		var ready: PostureDefinition = PostureLibrary.instance().get_def(player.PaddlePosture.READY)
		if player == get_server_actor():
			game_serve._prepare_server(0.0)
			ready = player.posture.transition_pose_blend
		else:
			player.posture.transition_pose_blend = ready
			player.posture.force_posture_update(ready)
		if player.posture.human_contact: player.posture.human_contact.visual_pose = ready
	_update_held_ball_position()
	scoreboard_ui.hide_out()
	var serve_call: String = _format_serve_call()
	if serving_team == 0:
		scoreboard_ui.set_state_text("Hold SPACE to charge serve\n%s  Aim: %s  Arc: %s" % [serve_call, game_trajectory.get_aim_label(), game_trajectory.get_arc_label()])
	else:
		scoreboard_ui.set_state_text("%s..." % serve_call)

func _reset_match() -> void :
	match_reset.emit([score_left, score_right])
	for actor in get_players(): actor.stamina.reset_match()
	match_format_id = _read_match_format()   # a new format applies from the next game, never mid-game
	_serves_this_match = 0
	if doubles_mode:
		doubles_controller.restart(match_format_id)
		for actor in get_players(): actor.configure_identity(actor.actor_id, actor.team_id, 0 if doubles_state.court_ends[actor.team_id] == 1 else 1)
	match_over = false
	match_winner = -1
	score_left = 0
	score_right = 0
	serving_team = 0
	scoreboard_ui.update_score(score_left, score_right)
	_reset_ball()

func _reset_player_positions() -> void :
	if doubles_mode and doubles_controller != null:
		for actor in get_players():
			actor.global_position = doubles_controller.reset_spawn_position(actor)
			actor.reset_physics_interpolation()
			actor.velocity = Vector3.ZERO
			actor.current_velocity = Vector3.ZERO
			actor.cancel_contextual_jump()
			actor.vertical_velocity = 0.0
			actor.is_jumping = false
			actor.jump_landing_remaining = 0.0
			actor._jump_was_airborne = false
			actor._jump_position_initialized = false
		return
	var server_score: int = get_server_score()
	var serve_from_right: bool = (server_score % 2) == 0
	var blue_x: float = 1.5 if serve_from_right else -1.5
	player_left.global_position = Vector3(blue_x, 1.0, SERVE_RESET_DEPTH)
	var red_x: float = -1.5 if serve_from_right else 1.5
	player_right.global_position = Vector3(red_x, 1.0, -SERVE_RESET_DEPTH)
	player_left.reset_physics_interpolation(); player_right.reset_physics_interpolation()
	for player in get_players():
		player.velocity = Vector3.ZERO
		player.current_velocity = Vector3.ZERO
		player.cancel_contextual_jump()
		player.vertical_velocity = 0.0
		player.is_jumping = false
		player.jump_landing_remaining = 0.0
		player._jump_was_airborne = false
		player._jump_position_initialized = false
	if RuntimePolicy.developer_tools: print("[SPAWN] score=", server_score, " serve_from_right=", serve_from_right, 
		" Blue@X=", blue_x, " Red@X=", red_x)

func _update_held_ball_position() -> void :
	if ball == null:
		return
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	var held: Vector3 = game_serve.get_held_ball_position()
	var jump: bool = ball.global_position.distance_to(held) > 0.5
	ball.global_position = held
	# A reset places the ball at its default spot first; moving it into the hand
	# is a teleport, so don't draw it sliding across the court (visual only).
	if jump: ball.reset_physics_interpolation()




func _on_any_paddle_hit(_player_num: int) -> void :
	if game_state != GameState.PLAYING:
		return
	if ball != null:
		scoreboard_ui.show_speed(ball.linear_velocity.length() * 2.23694)
		var shot: String = game_shots._classify_trajectory(ball.linear_velocity)
		scoreboard_ui.show_shot_type(shot)
		# Camera shake by ball speed (visual only): none for soft and medium shots,
		# light from 12.5 m/s, full at 17 m/s; a hard downward hit (smash) adds more.
		# (The "FAST" shot type almost never comes up, so it gave no shake at all.)
		var hit_speed: float = ball.linear_velocity.length()
		if camera_rig != null and hit_speed >= 12.5:
			var smash: float = 0.15 if ball.linear_velocity.y < -2.0 else 0.0
			camera_rig.add_shake(remap(minf(hit_speed, 17.0), 12.5, 17.0, 0.45, 0.85) + smash)

func _on_ball_bounced(bounce_pos: Vector3) -> void :
	if game_state == GameState.SERVING and game_serve.is_release_pending() and not ball.is_in_play: return
	_spawn_bounce_spot(bounce_pos)
	if between_point_controller and between_point_controller.is_active(): return
	ball.record_bounce_side(bounce_pos.z)
	if practice_launcher and practice_launcher.is_wall(): return
	# Every actor observes the actual bounce; court-side filtering belongs to
	# Player.notify_ball_bounced so team identity survives an end change.
	for actor in get_players():
		actor.notify_ball_bounced(bounce_pos)
	game_shots.on_ball_bounced(bounce_pos)




func _set_debug_visuals_visible_deferred(v: bool) -> void :
	_set_debug_visuals_visible(v)

func _set_debug_visuals_visible(v: bool) -> void :
	if not RuntimePolicy.developer_tools: v = false
	if ball and ball.has_method("set_spin_debug_visible"): ball.set_spin_debug_visible(v)
	if game_debug_ui: game_debug_ui.set_debug_visible(v)
	if not v:
		_set_debug_zones_visible(false)
	if scoreboard_ui:
		scoreboard_ui.set_debug_visuals_active(v)
	if RuntimePolicy.developer_tools: print("[DEBUG] visuals ", "ON" if v else "OFF")

func _set_debug_zones_visible(v: bool) -> void :
	var dz_node: Node = find_child("DebugZones", true, false)
	if dz_node:
		dz_node.visible = v



func _cycle_debug_visuals() -> void :

	if game_debug_ui and game_debug_ui.has_method("cycle_debug_visuals"):
		game_debug_ui.cycle_debug_visuals()

func _toggle_intent_indicators() -> void :

	if game_debug_ui and game_debug_ui.has_method("toggle_intent_indicators"):
		game_debug_ui.toggle_intent_indicators()

func _cycle_difficulty() -> void :

	if game_debug_ui and game_debug_ui.has_method("cycle_difficulty"):
		game_debug_ui.cycle_difficulty()

func _start_drop_test() -> void :

	if game_drop_test and game_drop_test.has_method("start"):
		game_drop_test.start()

func _toggle_ball_freeze() -> void :
	if game_serve and game_serve.is_release_pending():
		game_serve.cleanup()
	_ball_frozen = not _ball_frozen
	if _ball_frozen:
		if RuntimePolicy.developer_tools: print("[FREEZE] Ball frozen")
		if ball:
			ball.set_frozen_state(ball.global_position, ball.linear_velocity, ball.angular_velocity)
			ball.set_time_frozen(true)
		if player_left and player_left.debug_visual:
			player_left.debug_visual.set_trajectory_visible(true)
			if player_left.debug_visual.incoming_traj_instance:
				player_left.debug_visual.incoming_traj_instance.visible = true
			_frozen_trajectory_points = player_left.debug_visual._last_trajectory_points.duplicate()
		_feed_frozen_trajectory()
		if hud and hud.get("freeze_indicator"):
			hud.freeze_indicator.visible = true
	else:
		if RuntimePolicy.developer_tools: print("[FREEZE] Ball unfrozen")
		if ball:
			ball.set_time_frozen(false)
		_frozen_trajectory_points.clear()
		if hud and hud.get("freeze_indicator"):
			hud.freeze_indicator.visible = false

func _feed_frozen_trajectory() -> void :
	for p in [player_left, player_right]:
		if p and p.posture:
			p.posture.set_trajectory_points(_frozen_trajectory_points.duplicate())
		if p and p.awareness_grid:
			p.awareness_grid.set_trajectory_points(_frozen_trajectory_points.duplicate())

func _refresh_sound_tune_panel() -> void :

	if game_sound_tune and game_sound_tune.has_method("_refresh_sound_tune_panel"):
		game_sound_tune._refresh_sound_tune_panel()

func _print_sound_tunings() -> void :
	if ball and ball.has_method("get_sound_tunings"):
		var tunings: Dictionary = ball.get_sound_tunings()
		if RuntimePolicy.developer_tools: print("[SOUND TUNINGS] ", tunings)



# camera_rig.set_gameplay_camera_mode still writes this when orbit mode 3 is active.
var _editor_previous_camera_mode: int = 0




func compute_shot_velocity(ball_pos: Vector3, charge_ratio: float, player_num: int, shot_type: String) -> Vector3:
	return shot_physics.compute_shot_velocity(ball_pos, charge_ratio, player_num, shot_type, ai_level_for(player_right) if player_num != 0 else ai_difficulty)

func solve_ai_launch(ball_pos: Vector3, charge: float, posture: int, paddle_pos: Vector3,
		paddle_velocity: Vector3, transfer: float, actor = null) -> Dictionary:
	if actor == null: actor = player_right
	if actor not in get_players() or actor.ai_brain == null: return {}
	if practice_launcher and practice_launcher.is_exchange():
		if not practice_launcher.allow_attacks or practice_launcher.demo_enabled:
			return practice_launcher.solve_exchange_launch(ball_pos, actor.team_id)
		return actor.ai_brain.solve_practice_launch(ball_pos)
	return actor.ai_brain.solve_match_launch(ball_pos)

func compute_shot_spin(shot_type: String, vel: Vector3, charge_ratio: float, player_num: int, posture: int = -1) -> Vector3:
	return shot_physics.compute_shot_spin(shot_type, vel, charge_ratio, player_num, posture)

func compute_sweet_spot_spin(ball_pos: Vector3, paddle_center: Vector3, shot_vel: Vector3) -> Vector3:
	return shot_physics.compute_sweet_spot_spin(ball_pos, paddle_center, shot_vel)

func compute_sweet_spot_speed(ball_pos: Vector3, paddle_center: Vector3, shot_vel: Vector3) -> float:
	return shot_physics.compute_sweet_spot_speed(ball_pos, paddle_center, shot_vel)




func _spawn_bounce_spot(spot_pos: Vector3) -> void :
	if not debug_visuals_visible:
		return
	var spot: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.12
	mesh.bottom_radius = 0.12
	mesh.height = 0.012
	spot.mesh = mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.92, 0.2, 0.95)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.9, 0.25, 1.0)
	material.emission_energy_multiplier = 0.9
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	spot.material_override = material
	spot.position = spot_pos + Vector3(0.0, 0.09, 0.0)
	spot.add_to_group("bounce_spots")
	add_child(spot)
	var tween: Tween = create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 2.0)
	tween.parallel().tween_property(material, "emission_energy_multiplier", 0.0, 2.0)
	tween.finished.connect(spot.queue_free)




func _on_drop_test_complete() -> void :
	pass

func _exit_tree() -> void :
	CourtMode.clear()   # a Rated court's overrides never outlive its match







	if _court_helper != null:
		_court_helper.free()
		_court_helper = null
	if _net_helper != null:
		_net_helper.free()
		_net_helper = null


var _tool_suspended_nodes: Dictionary = {}
var _tool_ball_was_frozen: bool = false

## Pose Studio "Test": the real game runs on the studio's working pose while the studio (and the
## editor under it) stays open but hidden. The editor then no longer counts as an open tool.
var pose_test_active := false
func _tool_state_active() -> bool:
	return (is_instance_valid(mobile_pose_editor) and not pose_test_active) or (game_sound_tune != null and game_sound_tune.sound_tune_panel != null and game_sound_tune.sound_tune_panel.visible) \
		or (_open_play_is_open and is_instance_valid(open_play_node) and open_play_node.is_open())

func close_active_tool() -> bool:
	if _open_play_back and is_instance_valid(open_play_node) and open_play_node.handle_back():
		return true
	if movement_actions != null and movement_actions.is_open():
		movement_actions.close_picker()
		return true
	if is_instance_valid(mobile_pose_editor):
		mobile_pose_editor.close()
		return true
	if game_sound_tune and game_sound_tune.sound_tune_panel.visible:
		_toggle_sound_panel()
		return true
	if hud and hud._guide and hud._guide.visible:
		hud._guide.hide()
		return true
	return false

func _toggle_sound_panel() -> void :
	if game_sound_tune == null: return
	var panel: Control = game_sound_tune.sound_tune_panel
	panel.visible = not panel.visible
	if panel.visible:
		_suspend_tool_gameplay()
		scoreboard_ui.hide_all_hud()
		reaction_button.hide()
		game_sound_tune._refresh_sound_tune_panel()
	else:
		_resume_tool_gameplay()
		scoreboard_ui.show_all_hud()
		scoreboard_ui.set_debug_visuals_active(debug_visuals_visible)
		if assist_level() == 0:
			reaction_button.enter_idle()

func _suspend_tool_gameplay() -> void :
	if aim_focus: aim_focus.cancel()
	if movement_guide: movement_guide.cancel()
	if between_point_controller and between_point_controller.is_active():
		between_point_controller.cancel()
		_reset_ball()
	if aim_controller: aim_controller.reset()
	if game_trajectory: game_trajectory.clear()
	if not _tool_suspended_nodes.is_empty():
		return
	game_serve.cleanup()
	serve_charge_time = 0.0
	serve_is_charging = false
	if player_left and player_left.hitting:
		player_left.hitting.clear_charge_visual()
	_tool_ball_was_frozen = ball.freeze
	ball.freeze = true
	if ball.has_method("refresh_scene_contact_owner"): ball.refresh_scene_contact_owner()
	for node in [ball, player_left, player_right, rally_scorer, practice_launcher]:
		if node:
			_tool_suspended_nodes[node] = {"physics": node.is_physics_processing(), "process": node.is_processing()}
			node.set_physics_process(false)
			if node == practice_launcher:
				node.set_process(false)

func _resume_tool_gameplay() -> void :
	if ball.has_method("refresh_scene_contact_owner"): ball.refresh_scene_contact_owner()
	ball.freeze = _tool_ball_was_frozen
	for node in _tool_suspended_nodes:
		if is_instance_valid(node):
			node.set_physics_process(_tool_suspended_nodes[node]["physics"])
			node.set_process(_tool_suspended_nodes[node]["process"])
	_tool_suspended_nodes.clear()


func select_drop_shot() -> void :
	selected_shot_intent = "DROP"
	selected_spin_mode = 0
	_update_spin_selection_ui()

func cycle_spin_mode() -> void :
	if selected_shot_intent == "DROP":
		selected_shot_intent = "AUTO"
		selected_spin_mode = 0
	else:
		selected_spin_mode = _ShotProfile.next_mode(selected_spin_mode)
	_update_spin_selection_ui()

func freeze_spin_selection(mode: int, intent: String = "AUTO") -> void :
	_frozen_shot_intent = intent
	_frozen_spin_mode = _ShotProfile.valid_mode(mode)
	_update_spin_selection_ui()

func clear_frozen_spin_selection() -> void :
	_frozen_shot_intent = ""
	_frozen_spin_mode = -1
	_update_spin_selection_ui()

func _update_spin_selection_ui() -> void :
	if scoreboard_ui and scoreboard_ui.has_method("set_spin_selection"):
		var locked: String = _ShotProfile.mode_name(_frozen_spin_mode) if _frozen_spin_mode >= 0 else ""
		scoreboard_ui.set_spin_selection(_ShotProfile.mode_name(selected_spin_mode), locked, selected_shot_intent, _frozen_shot_intent)


func capture_aim_target() -> Vector3:
	return aim_controller.capture() if aim_controller else Vector3.INF

func release_aim_target() -> void :
	if aim_controller: aim_controller.release()

func request_match_reset() -> void :

	if aim_focus: aim_focus.cancel()
	_exit_slow_mo()
	if practice_launcher and practice_launcher.is_active: practice_launcher.stop_practice()
	if practice_panel:
		practice_panel._picker_open = false
		practice_panel._shown_result = false
		practice_panel.hide()
	_reset_match()

func cancel_aim_focus() -> void :
	if aim_focus: aim_focus.cancel()

# Mobile editor is an explicit, lazy Pause-menu workspace. No live rig is edited.
## Phone Pose Studio (AutoPose, notes, stars; saves queue for the Mac sync, tools/phone_sync.sh).
## It opens the mobile pose editor below as its engine (scripts/studio/pose_studio.gd, phone mode).
const _RuntimePolicyForPose = preload("res://scripts/runtime_policy.gd")
var pose_studio_phone
var pose_studio_from_title := false   # opened from the main menu: leaving the studio returns there
func open_pose_studio_phone() -> void:
	if is_instance_valid(pose_studio_phone): return
	var s = load("res://scripts/studio/pose_studio.gd").new()
	s.phone = true
	pose_studio_phone = s
	add_child(s)

func open_mobile_pose_editor() -> void:
	if is_instance_valid(mobile_pose_editor): return
	if not get_tree().paused: PauseController.open()
	mobile_pose_editor = load("res://scripts/ui/mobile_pose_editor.gd").new()
	mobile_pose_editor.editor_closed.connect(_close_mobile_pose_editor)
	mobile_pose_editor.poses_saved.connect(func(): _mobile_poses_saved = true)
	add_child(mobile_pose_editor)
	if is_instance_valid(PauseController._menu): PauseController._menu.hide()

func _close_mobile_pose_editor() -> void:
	if not is_instance_valid(mobile_pose_editor): return
	mobile_pose_editor.queue_free()
	mobile_pose_editor = null
	if _mobile_poses_saved:
		# Refresh cached selection zones only after successful persistence.
		for player in get_players():
			if player and player.posture: player.posture.refresh_posture_zones()
			if player and player.pose_controller:
				player.pose_controller._library.load_or_default()
				player.pose_controller.invalidate_cache()
		_mobile_poses_saved = false
	if is_instance_valid(PauseController._menu):
		PauseController._menu.show()
		PauseController._menu.focus_pose_editor()
