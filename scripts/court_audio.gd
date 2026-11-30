class_name CourtAudio extends Node




const AIR = preload("res://assets/audio/court/outdoor_air.wav")
# Steps, scuffs, partner paddle taps and body hits are baked per court with its room on them by
# tools/make_ball_sounds.py (assets/audio/ball/<outdoor|indoor>/).
const COURT_FX_DIR: = "res://assets/audio/ball/"
# Shoe squeaks are real: cut from a CC0 recording of court shoes in a hall
# (tools/make_squeak_sounds.py; rough open-air versions for the barangay's cement).
const SQUEAK_DIR: = "res://assets/audio/court_real/"
const SQUEAK_TAKES: = 10
# Indoors the feet are real too (same hall recording): REAL_STEP_TAKES light court-shoe contacts
# and CHIRP_TAKES push-off chirps (a squeak's first bite) replace the baked steps and scuffs.
const REAL_STEP_TAKES: = 12
const CHIRP_TAKES: = 10
var _squeaks_short: Array[AudioStreamWAV] = []   # indoor firm-stop squeaks (squeak_short_*)
var _steps: Array[AudioStreamWAV] = []
var _squeaks: Array[AudioStreamWAV] = []
var _taps: Array[AudioStreamWAV] = []
var _bodies: Array[AudioStreamWAV] = []
var _fx_set: = ""
const POINT_WON = preload("res://assets/audio/cues/point_won.wav")
const POINT_LOST = preload("res://assets/audio/cues/point_lost.wav")
const SIDE_OUT = preload("res://assets/audio/cues/side_out.wav")
const MATCH_WON = preload("res://assets/audio/cues/match_won.wav")
const MATCH_LOST = preload("res://assets/audio/cues/match_lost.wav")
const ParkSounds = preload("res://scripts/audio/park_sounds.gd")
const SfxBank = preload("res://scripts/audio/sfx_bank.gd")
const CLAP_AFTER_SHOTS: = 5       # rally length that earns a few claps
const CHEER_AFTER_SHOTS: = 10     # rally length that earns full applause
const SWELL_AFTER_SHOTS: = 8
const STEP_COOLDOWN: = 0.15       # a foot sound at most every 0.15 s per player
const STEP_MIN_SPEED: = 0.6       # m/s: slower shuffles and weight shifts make no sound
# Squeaks are earned by the move, and rare: a hard stop from a run or a sharp cut. The bigger the
# move, the longer and louder the squeak (a chirp, a short squeak, a full one).
const SQUEAK_COOLDOWN: = 4.0      # per player
const COURT_SQUEAK_GAP: = 1.2     # s between any two squeaks on the court
const BRAKE_FROM: = 2.8           # m/s: a stop from at least this speed ...
const BRAKE_SHARE: = 0.4          # ... down to this share of it
const CUT_SPEED: = 1.8            # m/s before and after a cut ...
const CUT_DOT: = -0.2             # ... that turns the heading by more than ~100 degrees
const PUSH_FROM: = 0.7            # m/s: an explosive start from (nearly) standing ...
const PUSH_TO: = 2.6              # ... to over this within ~0.9 s bites (indoor push-off chirp)
const PUSH_COOLDOWN: = 1.2        # per player
const SHOE_PITCH: = [0.93, 1.05, 0.98, 1.1]   # every player's shoes squeak at their own pitch

var ambience: AudioStreamPlayer
var cue: AudioStreamPlayer
var shoe_voices: Array[AudioStreamPlayer3D] = []
var steps_played: = 0
var squeaks_played: = 0
var pushes_played: = 0
var squeak_sizes: = [0, 0, 0]   # bites, short squeaks, full squeaks played (indoor tiers)
var cues_played: = 0
var _game: Node
var _players: Array[Node3D] = []
# One entry per player on court (two in singles, four in doubles); sized by _track_players.
var _positions: Array[Vector3] = []
var _directions: Array[Vector3] = []
var _speeds: Array[float] = []
var _right_locked: Array[bool] = []
var _left_locked: Array[bool] = []
var _initialized: Array[bool] = []
var _step_remaining: Array[float] = []
var _squeak_remaining: Array[float] = []
var _turn_remaining: Array[float] = []
var _push_remaining: Array[float] = []
var _push_cooldown: Array[float] = []
var _squeak_size: Array[float] = []     # how big the last stop / cut was, 0..1
var _court_squeak_wait: = 0.0
var _last_takes: Array[int] = [-1, -1]  # the court's last two squeak takes (never repeated)
var _recent_max: Array[float] = []     # top speed of the last moments (falls 3 m/s per second)
var _recent_min: Array[float] = []     # lowest speed of the last moments (rises 3 m/s per second)
var _slow_velocity: Array[Vector3] = []   # velocity smoothed over ~0.2 s (the heading before a turn)
var _next_step: Array[int] = []
var _backgrounded: = false
var _ambience_enabled: = true
var _ambience_started: = false
var _resume_ambience_pending: = false
var _footsteps_enabled: = true
var _last_cue_msec: = -1000
var crowd: AudioStreamPlayer
var birds: AudioStreamPlayer
var _chirps: Array[AudioStreamWAV] = []
var _scuffs: Array[AudioStreamWAV] = []
var _park_rng: = RandomNumberGenerator.new()
var _bird_wait: = 3.0
var _rally_shots: = 0
var _crowd_db: = -80.0
var applause: AudioStreamPlayer
var impact: AudioStreamPlayer
var applause_played: = 0
## The venue is the indoor club hall (no audience, no park sounds); set at setup.
var _indoor := false
var _claps_small: AudioStreamWAV
var _claps_big: AudioStreamWAV
var _claps_match: AudioStreamWAV
var accent: AudioStreamPlayer
var _perfect: AudioStreamWAV

func _ready() -> void :

	process_priority = 50
	process_mode = Node.PROCESS_MODE_PAUSABLE
	ambience = AudioStreamPlayer.new()
	ambience.process_mode = Node.PROCESS_MODE_ALWAYS
	ambience.name = "CourtAmbience"
	ambience.bus = "Ambience"
	ambience.max_polyphony = 1
	ambience.volume_db = -8.0
	var loop: AudioStreamWAV = AIR.duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = loop.data.size() / 2
	ambience.stream = loop
	add_child(ambience)
	cue = AudioStreamPlayer.new()
	cue.process_mode = Node.PROCESS_MODE_ALWAYS
	cue.name = "PointCue"
	cue.bus = "SFX"
	cue.max_polyphony = 1
	cue.volume_db = -15.0
	add_child(cue)
	_park_rng.seed = 5150
	for variant in 3: _chirps.append(ParkSounds.chirp(variant))
	_load_court_fx()
	birds = AudioStreamPlayer.new()
	birds.process_mode = Node.PROCESS_MODE_PAUSABLE
	birds.name = "ParkBirds"
	birds.bus = "Ambience"
	birds.volume_db = -27.0
	add_child(birds)
	crowd = AudioStreamPlayer.new()
	crowd.process_mode = Node.PROCESS_MODE_PAUSABLE
	crowd.name = "CrowdSwell"
	crowd.bus = "Ambience"
	crowd.volume_db = -80.0
	crowd.stream = ParkSounds.crowd_loop()
	add_child(crowd)
	_claps_small = SfxBank.applause(2.2, 5, 0.0, 811)
	_claps_big = SfxBank.applause(3.4, 11, 0.5, 812)
	_claps_match = SfxBank.applause(5.0, 14, 0.8, 813)
	applause = AudioStreamPlayer.new()
	applause.process_mode = Node.PROCESS_MODE_PAUSABLE
	applause.name = "CrowdApplause"
	applause.bus = "Ambience"
	add_child(applause)
	impact = AudioStreamPlayer.new()
	impact.process_mode = Node.PROCESS_MODE_PAUSABLE
	impact.name = "ImpactLayer"
	impact.bus = "SFX"
	impact.max_polyphony = 2
	add_child(impact)
	_perfect = SfxBank.chime([1318.5, 1975.5, 2637.0], 0.045, 0.34, 13.0)
	accent = AudioStreamPlayer.new()
	accent.process_mode = Node.PROCESS_MODE_PAUSABLE
	accent.name = "AccentLayer"
	accent.bus = "SFX"
	add_child(accent)
	var settings: = get_node_or_null("/root/Settings")
	if settings:
		settings.settings_changed.connect(_on_setting_changed)
		_ambience_enabled = float(settings.get_value("audio.ambience", 0.55)) > 0.0
		_footsteps_enabled = float(settings.get_value("audio.footsteps", 0.75)) > 0.0
	_sync_ambience()

func setup(game: Node) -> void :
	if _game == game: return
	_game = game
	_indoor = preload("res://scripts/environment/courts.gd").current_id() == "club"
	_load_court_fx()
	_track_players([game.player_left, game.player_right])
	_hook_match.call_deferred()   # partners and match helpers exist once the game finished _ready
	var ball = game.get("ball")
	if ball != null and ball.has_signal("hit_by_paddle") and not ball.hit_by_paddle.is_connected(_on_rally_shot):
		ball.hit_by_paddle.connect(_on_rally_shot)
	if ball != null and ball.has_signal("hit_player_body") and not ball.hit_player_body.is_connected(_on_body_hit):
		ball.hit_player_body.connect(_on_body_hit)
	reset_contacts()
	_sync_ambience()

## Shoes are tracked for every player on court; each gets a positioned voice.
func _track_players(everyone: Array) -> void :
	_players.clear()
	for player in everyone:
		if player is Node3D and not _players.has(player): _players.append(player)
	var count: = _players.size()
	for track in [_positions, _directions, _speeds, _right_locked, _left_locked, _initialized, _step_remaining, _squeak_remaining, _turn_remaining, _next_step, _push_remaining, _recent_max, _recent_min, _slow_velocity, _push_cooldown, _squeak_size]:
		track.resize(count)
	for index in count:
		_positions[index] = Vector3.ZERO
		_directions[index] = Vector3.ZERO
		_speeds[index] = 0.0
		_right_locked[index] = true
		_left_locked[index] = true
		_initialized[index] = false
		_step_remaining[index] = 0.0
		_squeak_remaining[index] = 0.0
		_turn_remaining[index] = 0.0
		_push_remaining[index] = 0.0
		_push_cooldown[index] = 0.0
		_squeak_size[index] = 0.0
		_recent_max[index] = 0.0
		_recent_min[index] = 0.0
		_slow_velocity[index] = Vector3.ZERO
		_next_step[index] = index * 2
	while shoe_voices.size() < count:
		var voice: = AudioStreamPlayer3D.new()
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		voice.name = "ShoeAudio%d" % shoe_voices.size()
		voice.bus = "Footsteps"
		voice.max_polyphony = 2   # a squeak's echo rings under the next step
		voice.unit_size = 10.0
		voice.max_distance = 45.0
		voice.max_db = -4.0
		voice.panning_strength = 0.65
		voice.attenuation_filter_cutoff_hz = 14000.0
		add_child(voice)
		shoe_voices.append(voice)

func _hook_match() -> void :
	if not is_instance_valid(_game): return
	if _game.has_method("get_players"): _track_players(_game.get_players())
	var human = _game.get_human_actor() if _game.has_method("get_human_actor") else null
	if human != null and human.get("posture") != null and human.posture.has_signal("grade_flashed") and not human.posture.grade_flashed.is_connected(_on_grade):
		human.posture.grade_flashed.connect(_on_grade)
	var between = _game.get("between_point_controller")
	if between != null and between.has_signal("partner_tapped") and not between.partner_tapped.is_connected(_on_partner_tap):
		between.partner_tapped.connect(_on_partner_tap)

## A perfectly timed hit rings a small sparkle over the pop.
func _on_grade(grade: String) -> void :
	if grade != "PERFECT" or _backgrounded or not can_process(): return
	accent.stream = _perfect
	accent.pitch_scale = 1.0
	accent.volume_db = -15.0
	accent.play()

## The court's own shoe, tap and body sounds (loaded again when the court changed).
func _load_court_fx() -> void:
	var want: = "indoor" if _indoor else "outdoor"
	if want == _fx_set: return
	_fx_set = want
	var dir: = COURT_FX_DIR + want + "/"
	_steps.clear()
	_squeaks.clear()
	_squeaks_short.clear()
	_scuffs.clear()
	_taps.clear()
	_bodies.clear()
	for v in SQUEAK_TAKES: _squeaks.append(load(SQUEAK_DIR + want + "/squeak_%d.wav" % v))
	if _indoor:
		for v in REAL_STEP_TAKES: _steps.append(load(SQUEAK_DIR + "indoor/step_%d.wav" % v))
		for v in CHIRP_TAKES: _scuffs.append(load(SQUEAK_DIR + "indoor/chirp_%d.wav" % v))
		for v in SQUEAK_TAKES: _squeaks_short.append(load(SQUEAK_DIR + "indoor/squeak_short_%d.wav" % v))
	else:
		for v in 4: _steps.append(load(dir + "step_%d.wav" % v))
		for v in 3: _scuffs.append(load(dir + "scuff_%d.wav" % v))
	for v in 3: _taps.append(load(dir + "tap_%d.wav" % v))
	for v in 2: _bodies.append(load(dir + "body_%d.wav" % v))

## Partners tap paddles between points: two faces meeting lightly, a double knock.
func _on_partner_tap(_at: Vector3) -> void :
	if _backgrounded or not can_process(): return
	accent.stream = _taps[_park_rng.randi() % _taps.size()]
	accent.volume_db = -7.0
	accent.pitch_scale = _park_rng.randf_range(0.98, 1.02)
	accent.play()

func reset_contacts() -> void :
	for index in _players.size():
		_initialized[index] = false
		_speeds[index] = 0.0
		_step_remaining[index] = 0.0
		_turn_remaining[index] = 0.0
		_squeak_remaining[index] = 0.0
		_push_remaining[index] = 0.0
		_recent_max[index] = 0.0
		_recent_min[index] = 0.0
		_slow_velocity[index] = Vector3.ZERO
		if index < shoe_voices.size(): _stop_voice(shoe_voices[index])
	if cue: _stop_voice(cue)
	_last_cue_msec = -1000
	_rally_shots = 0

func _on_rally_shot(_player_num: int) -> void :
	_rally_shots += 1
	# (No "rush of air" on hard hits any more: a real pickleball makes no audible whoosh; it
	# read as a strange extra sound on every drive.)

func _on_body_hit(_player_num: int) -> void :
	if _backgrounded or not can_process(): return
	impact.stream = _bodies[_park_rng.randi() % _bodies.size()]
	impact.volume_db = -6.0
	impact.pitch_scale = 1.0
	impact.play()

## The courtside crowd claps for long rallies and for the end of the match;
## a little quieter when the point went against the player.
func _play_applause(rally_shots: int, player_won: bool, match_finished: bool) -> void :
	if not _ambience_enabled or _indoor: return   # the club hall has no audience
	if match_finished:
		applause.stream = _claps_match
		applause.volume_db = -9.0 if player_won else -15.0
	elif rally_shots >= CHEER_AFTER_SHOTS:
		applause.stream = _claps_big
		applause.volume_db = -13.0 if player_won else -17.0
	elif rally_shots >= CLAP_AFTER_SHOTS:
		applause.stream = _claps_small
		applause.volume_db = -17.0 if player_won else -21.0
	else:
		return
	applause.play()
	applause_played += 1
	PerfMonitor.note("crowd_applause", {"rally": rally_shots, "match": match_finished})

func _update_park(delta: float) -> void :
	if _backgrounded or not _ambience_enabled or not _ambience_started: return
	if _indoor: return   # indoors: no birds, no crowd swell (scripts/environment/courts.gd)
	_bird_wait -= delta
	if _bird_wait <= 0.0:
		_bird_wait = _park_rng.randf_range(3.5, 9.0)
		birds.stream = _chirps[_park_rng.randi() % _chirps.size()]
		birds.pitch_scale = _park_rng.randf_range(0.9, 1.15)
		birds.volume_db = _park_rng.randf_range(-31.0, -25.0)
		birds.play()
	# Crowd swells on long rallies and falls away once the point is over.
	var target: = -80.0
	if _rally_shots > SWELL_AFTER_SHOTS:
		target = lerpf(-38.0, -22.0, clampf(float(_rally_shots - SWELL_AFTER_SHOTS) / 10.0, 0.0, 1.0))
	if absf(target - _crowd_db) > 0.05:
		_crowd_db = move_toward(_crowd_db, target, delta * (14.0 if target > _crowd_db else 24.0))
		crowd.volume_db = _crowd_db
	if _crowd_db > -70.0 and not crowd.playing: crowd.play()
	elif _crowd_db <= -70.0 and crowd.playing: crowd.stop()

func _process(delta: float) -> void:
	var _pt := Time.get_ticks_usec()
	_perf_process(delta)
	PerfMonitor.record("proc.court_audio", Time.get_ticks_usec() - _pt)

func _perf_process(delta: float) -> void:



	if _resume_ambience_pending:
		_resume_ambience_pending = false
		_sync_ambience()
	if _game == null or _players.is_empty() or delta <= 0.0 or _backgrounded: return
	_update_park(delta)

	if not _footsteps_enabled: return
	if _game.has_method("_tool_state_active") and _game._tool_state_active():
		_initialized.fill(false)
		return
	_court_squeak_wait = maxf(0.0, _court_squeak_wait - delta)
	for index in _players.size(): _update_player(index, delta)

func _update_player(index: int, delta: float) -> void :
	var player: Node3D = _players[index]
	if not is_instance_valid(player): return
	var legs = player.get("leg_ik")
	if legs == null or not legs.feet_initialized:
		_initialized[index] = false
		return
	var position_now: = player.global_position
	var displacement: = position_now - _positions[index]
	displacement.y = 0.0
	var velocity: Vector3 = player.current_velocity
	velocity.y = 0.0
	var speed: = velocity.length()
	var right: bool = legs.right_foot_locked
	var left: bool = legs.left_foot_locked
	_step_remaining[index] = maxf(0.0, _step_remaining[index] - delta)
	_squeak_remaining[index] = maxf(0.0, _squeak_remaining[index] - delta)
	_turn_remaining[index] = maxf(0.0, _turn_remaining[index] - delta)

	if not _initialized[index] or displacement.length() > maxf(0.85, speed * delta * 2.5 + 0.1):
		_initialized[index] = true
		_step_remaining[index] = 0.12
		_turn_remaining[index] = 0.0
	else:


		# A squeak comes from a hard stop or a sharp cut: the speed against the top speed of the
		# last moments (a stop spreads over several frames), the heading against the heading of
		# ~0.2 s ago. An explosive start from (nearly) standing bites: a push-off chirp indoors.
		_recent_max[index] = maxf(speed, _recent_max[index] - 3.0 * delta)
		_recent_min[index] = minf(speed, _recent_min[index] + 2.0 * delta)
		_push_cooldown[index] = maxf(0.0, _push_cooldown[index] - delta)
		var slow: Vector3 = _slow_velocity[index]
		var top: float = _recent_max[index]
		var braking: = top > BRAKE_FROM and speed < top * BRAKE_SHARE
		var turn_dot: = velocity.normalized().dot(slow.normalized()) if speed > 0.1 and slow.length() > 0.1 else 1.0
		var cutting: = speed > CUT_SPEED and slow.length() > CUT_SPEED and turn_dot < CUT_DOT
		if braking or cutting:
			# how big the move was: the speed thrown away, or how fast and how sharp the cut
			var size: = clampf((top - BRAKE_FROM) / 2.0, 0.0, 1.0) if braking else \
				clampf((minf(speed, slow.length()) - CUT_SPEED) / 1.5, 0.0, 1.0) * 0.5 + clampf((CUT_DOT - turn_dot) / 0.8, 0.0, 1.0) * 0.5
			_squeak_size[index] = maxf(_squeak_size[index], size)
			_turn_remaining[index] = 0.24
			_recent_max[index] = speed
			_slow_velocity[index] = velocity
		if _recent_min[index] < PUSH_FROM and speed > PUSH_TO and _push_cooldown[index] <= 0.0:
			_push_remaining[index] = 0.24
			_recent_min[index] = speed
		_push_remaining[index] = maxf(0.0, _push_remaining[index] - delta)
		var landed_right: bool = right and not _right_locked[index]
		var landed_left: bool = left and not _left_locked[index]
		var audible_motion: = maxf(speed, _speeds[index]) > STEP_MIN_SPEED
		var wants_squeak: bool = _turn_remaining[index] > 0.0
		if (landed_right or landed_left) and (audible_motion or wants_squeak) and _step_remaining[index] <= 0.0 and not player.is_jumping:
			var contact: Vector3 = legs.right_foot_lock_pos if landed_right else legs.left_foot_lock_pos
			var squeak: bool = wants_squeak and _squeak_remaining[index] <= 0.0 and _court_squeak_wait <= 0.0
			_play_shoe(index, contact, maxf(speed, _speeds[index]), squeak, not squeak and _push_remaining[index] > 0.0)
			_turn_remaining[index] = 0.0
			_push_remaining[index] = 0.0
			_squeak_size[index] = 0.0
	_slow_velocity[index] = _slow_velocity[index].lerp(velocity, minf(1.0, delta * 5.0))
	_positions[index] = position_now
	_right_locked[index] = right
	_left_locked[index] = left
	_speeds[index] = speed
	if speed > 0.1: _directions[index] = velocity / speed

func _play_shoe(index: int, position_now: Vector3, speed: float, squeak: bool, push: bool = false) -> void :
	if _backgrounded or not can_process() or not _footsteps_enabled: return
	var voice: AudioStreamPlayer3D = shoe_voices[index]
	voice.global_position = position_now
	var shoe: float = SHOE_PITCH[index % SHOE_PITCH.size()]
	if squeak:
		var size: float = _squeak_size[index]
		var take: = _fresh_take()
		squeak_sizes[0 if size < 0.35 else (1 if size < 0.75 else 2)] += 1
		if _indoor and size < 0.35:       # a light cut: the shoe just bites
			voice.stream = _scuffs[take % _scuffs.size()]
			voice.volume_db = lerpf(-16.0, -13.0, size / 0.35)
		elif _indoor and size < 0.75:     # a firm stop: a short squeak
			voice.stream = _squeaks_short[take % _squeaks_short.size()]
			voice.volume_db = lerpf(-14.0, -11.0, (size - 0.35) / 0.4)
		else:                             # a hard stop from a sprint or a sharp reversal
			voice.stream = _squeaks[take % _squeaks.size()]
			voice.volume_db = (-11.0 if _indoor else -15.0) + 2.0 * clampf(size - 0.75, 0.0, 0.25) / 0.25
		_squeak_remaining[index] = SQUEAK_COOLDOWN
		_court_squeak_wait = COURT_SQUEAK_GAP
		squeaks_played += 1
		_next_step[index] += 1
		voice.pitch_scale = shoe * _park_rng.randf_range(0.97, 1.03)
		voice.play()
		_step_remaining[index] = STEP_COOLDOWN
		return
	elif _indoor:
		if push:   # a real push-off chirp: the shoe bites the floor
			voice.stream = _scuffs[_park_rng.randi() % _scuffs.size()]
			voice.volume_db = lerpf(-20.0, -15.0, clampf((speed - PUSH_TO) / 1.5, 0.0, 1.0))
			_push_cooldown[index] = PUSH_COOLDOWN
			pushes_played += 1
			_next_step[index] += 1
			voice.pitch_scale = shoe * _park_rng.randf_range(0.97, 1.03)
			voice.play()
			_step_remaining[index] = STEP_COOLDOWN
			return
		else:      # a real court-shoe contact: light rubber, no thud
			voice.stream = _steps[_park_rng.randi() % _steps.size()]
			voice.volume_db = lerpf(-25.0, -16.0, clampf(speed / 5.0, 0.0, 1.0))
		steps_played += 1
	else:
		if speed > 3.2 and _next_step[index] % 3 == 0:
			voice.stream = _scuffs[(_next_step[index] / 3) % _scuffs.size()]   # hard push-off scuff
			voice.volume_db = lerpf(-20.0, -13.0, clampf((speed - 3.2) / 2.0, 0.0, 1.0))
		else:
			voice.stream = _steps[_next_step[index] % _steps.size()]
			voice.volume_db = lerpf(-21.0, -13.0, clampf(speed / 5.0, 0.0, 1.0))
		steps_played += 1
	_next_step[index] += 1
	voice.pitch_scale = 0.985 if _next_step[index] %2 == 0 else 1.015
	voice.play()
	_step_remaining[index] = STEP_COOLDOWN

## A squeak take the court did not play in its last two squeaks.
func _fresh_take() -> int:
	var take: = _park_rng.randi() % SQUEAK_TAKES
	while _last_takes.has(take):
		take = (take + 1) % SQUEAK_TAKES
	_last_takes = [_last_takes[1], take]
	return take

func play_point_cue(winner: int, side_out: bool = false, match_finished: bool = false) -> void :
	if winner not in [0, 1] or _backgrounded or not can_process(): return

	var now: = Time.get_ticks_msec()
	if now - _last_cue_msec < 100: return
	_last_cue_msec = now
	_play_applause(_rally_shots, winner == 0, match_finished)
	_rally_shots = 0
	if match_finished: cue.stream = MATCH_WON if winner == 0 else MATCH_LOST
	elif side_out: cue.stream = SIDE_OUT
	else: cue.stream = POINT_WON if winner == 0 else POINT_LOST
	cue.play()
	cues_played += 1

func _on_setting_changed(key: String, value: Variant) -> void :
	if key == "audio.ambience":
		_ambience_enabled = float(value) > 0.0
		_sync_ambience()
	elif key == "audio.footsteps":
		_footsteps_enabled = float(value) > 0.0
		_initialized.fill(false)
		if not _footsteps_enabled:
			for voice in shoe_voices: _stop_voice(voice)

func _sync_ambience() -> void :
	if ambience == null: return
	var game_available: = is_instance_valid(_game) and not _game.is_queued_for_deletion()
	if not _ambience_enabled or _backgrounded or not game_available:
		_stop_voice(ambience)
		_ambience_started = false
	elif not get_tree().paused and not _ambience_started:
		ambience.play()
		_ambience_started = true



func _stop_voice(player: Node) -> void :


	player.stream_paused = false
	player.stop()

func _exit_tree() -> void :



	if is_instance_valid(ambience):
		_stop_voice(ambience)
		ambience.stream = null
	_ambience_started = false
	_resume_ambience_pending = false
	if is_instance_valid(cue):
		_stop_voice(cue)
		cue.stream = null
	for voice in shoe_voices:
		if is_instance_valid(voice):
			_stop_voice(voice)
			voice.stream = null

func _notification(what: int) -> void :
	if not is_inside_tree(): return
	if what == NOTIFICATION_PAUSED:



		if ambience: _stop_voice(ambience)
		if crowd: _stop_voice(crowd)
		if applause: _stop_voice(applause)
		if impact: _stop_voice(impact)
		if accent: _stop_voice(accent)
		_ambience_started = false
		_resume_ambience_pending = false
		if cue: _stop_voice(cue)
		for voice in shoe_voices: _stop_voice(voice)
	elif what == NOTIFICATION_UNPAUSED:
		_resume_ambience_pending = true
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_backgrounded = true
		_resume_ambience_pending = false
		_sync_ambience()
		if cue: _stop_voice(cue)
		if applause: _stop_voice(applause)
		if impact: _stop_voice(impact)
		for voice in shoe_voices: _stop_voice(voice)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_backgrounded = false
		_initialized.fill(false)
		_resume_ambience_pending = true
