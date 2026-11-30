class_name BallAudioSynth extends Node
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")





const AUDIO_SAMPLE_RATE: = 44100.0
const POP_FREQ: = 1200.0
const POP_UPPER_FREQ: = 1720.0
const COURT_BOUNCE_FREQ: = 620.0
const COURT_BOUNCE_UPPER_FREQ: = 780.0
const COURT_BOUNCE_BODY_FREQ: = 150.0
const NET_AUDIO_COOLDOWN: = 0.08

const PADDLE_MODE_FREQ: = 1060.0   # face mode of the default (thermoformed 16 mm) paddle
const PADDLE_MODE_UPPER_FREQ: = 1425.0
const PADDLE_RING_FREQ: = 1800.0
const BALL_STRIKE_FREQ: = 910.0
const BALL_HELMHOLTZ_FREQ: = 1399.0
const BALL_SHELL_FREQ: = 1804.0
const CONTACT_CHIRP_RANGE: = 429.0

const BODY_LOW_FREQ: = 200.0
const BODY_FREQ: = 236.0
const BODY_MID_FREQ: = 323.0
const BODY_UPPER_FREQ: = 410.0
const BODY_HIGH_FREQ: = 368.0
const BRIGHTNESS_FREQ: = 2870.0


var paddle_hit_player: AudioStreamPlayer
var bounce_player: AudioStreamPlayer3D
var net_hit_player: AudioStreamPlayer3D
var net_audio_cooldown: = 0.0

var _audio_rng: = RandomNumberGenerator.new()


# Paddle hits and court bounces are baked by tools/make_ball_sounds.py: a contact force on
# the paddle core's and ball's resonant modes. Each venue has its own set (its ball, its floor,
# its room), and every hit is two sounds played together: the direct hit and the room's answer
# (echoes and tail). A far hit loses direct sound but keeps the room, as in a real hall.
# The paddle's resonances do not change pitch with speed: harder hits are louder and brighter.
const BAKED_DIR: = "res://assets/audio/ball/"
const Courts = preload("res://scripts/environment/courts.gd")
const VENUE_SOUNDS: = {"barangay": "outdoor", "club": "indoor"}   # court id -> sound set
const CORES: = ["thermo_foam", "thermo16", "polymer16", "polymer13", "nomex", "wood"]  # data/paddles.json "core"
const DEFAULT_CORE: = "thermo16"
const HIT_SPEEDS: = [2.0, 4.5, 8.0, 13.0, 19.0]
const HIT_VARIANTS: = 3            # where the ball met the face: sweet spot .. off centre
const HIT_ROOM_GROUP: = [0, 0, 1, 2, 2]
const BOUNCE_VARIANTS: = 2
const BOUNCE_ROOM_GROUP: = [0, 0, 1, 1, 2, 2]
const BOUNCE_ROOM_DB: = -6.0       # the bounce's 3D voice sits about this far under its volume
const NEAR_HIT_DISTANCE: = 5.0     # metres from the camera where a hit plays at full level
const FAR_HIT_FALLOFF: = 0.7       # share of the inverse-distance drop
const FAR_HIT_MAX_DROP_DB: = 8.0

# The room part drops with the direct part: a far hit keeps its clean shape, just quieter (a
# room that stayed loud while the hit faded made opponents' hits sound smeared and ghostly).
const ROOM_DROP_SHARE: = {"indoor": 1.0, "outdoor": 1.0}
var room_player: AudioStreamPlayer
var _venue: = ""                    # the loaded sound set ("outdoor" / "indoor")
var _hits: = {}                     # core -> [speed bucket] -> Array[AudioStreamWAV]
var _rooms: = {}                    # core -> [room group] -> AudioStreamWAV
var _bounce_rooms: Array[AudioStreamWAV] = []
var _last_hit_idx: = -1
var _rim_pool: Array[AudioStreamWAV] = []
var _frame_pool: Array[AudioStreamWAV] = []
var _court_pool: Array[AudioStreamWAV] = []
var _net_tape_pool: Array[AudioStreamWAV] = []
var _net_mesh_pool: Array[AudioStreamWAV] = []
const COURT_SPEEDS: = [1.0, 3.0, 5.0, 7.0, 10.0, 14.0]
const NET_SPEEDS: = [2.0, 7.0, 14.0]
var _last_rim_idx: = -1
var _last_frame_idx: = -1


var paddle_attack_tune: = 0.1
var paddle_metallic_tune: = -0.35
var paddle_pitch_tune: = 0.05
var paddle_sub_pitch_tune: = 0.0
var paddle_pitch_blend_tune: = 0.0
var paddle_upper_pitch_tune: = 0.1
var paddle_body_pitch_tune: = -0.05
var paddle_hollow_pitch_tune: = -0.2
var paddle_ring_tune: = -0.35
var paddle_body_tune: = -0.15
var paddle_tail_tune: = -0.35
var paddle_wood_tune: = -0.25
var paddle_echo_tune: = -0.6
var paddle_damp_tune: = 0.35
var paddle_noise_tune: = -0.7
var paddle_hollow_tune: = -0.55
var paddle_clack_tune: = 0.1
var paddle_compress_tune: = 0.35
var paddle_dead_tune: = 0.35
var paddle_presence_tune: = 0.15
var paddle_rumble_tune: = -0.7
var paddle_crackle_tune: = -0.9
var paddle_reflection_tune: = -0.2
var paddle_sweet_spot_tune: = 0.35
var paddle_core_softness_tune: = 0.55
var paddle_variation_tune: = -0.35
var court_weight_tune: = 0.0
var court_snap_tune: = 0.0
var court_decay_tune: = 0.0
var court_hardness_tune: = 0.0
var court_surface_tune: = 0.0
var paddle_chirp_tune: = 0.15
var paddle_helmholtz_tune: = 0.0

func _ready() -> void :
	RuntimePolicy.seed_rng(_audio_rng, 12)
	_setup_audio()

func _exit_tree() -> void :

	if is_instance_valid(paddle_hit_player):
		paddle_hit_player.stream_paused = false
		paddle_hit_player.stop()
		paddle_hit_player.stream = null
	if is_instance_valid(bounce_player):
		bounce_player.stream_paused = false
		bounce_player.stop()
		bounce_player.stream = null
	if is_instance_valid(net_hit_player):
		net_hit_player.stream_paused = false
		net_hit_player.stop()
		net_hit_player.stream = null
	if is_instance_valid(room_player):
		room_player.stream_paused = false
		room_player.stop()
		room_player.stream = null

func _notification(what: int) -> void :
	if what != NOTIFICATION_PAUSED and what != NOTIFICATION_APPLICATION_PAUSED and what != NOTIFICATION_APPLICATION_FOCUS_OUT: return
	if is_instance_valid(paddle_hit_player): paddle_hit_player.stop()
	if is_instance_valid(bounce_player): bounce_player.stop()
	if is_instance_valid(net_hit_player): net_hit_player.stop()
	if is_instance_valid(room_player): room_player.stop()

func _setup_audio() -> void :

	var bus_index: = AudioServer.get_bus_index("SFX")
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus_index, "SFX")
		AudioServer.set_bus_send(bus_index, "Master")
	var settings: = get_node_or_null("/root/Settings")
	if settings != null:
		var level: float = float(settings.get_value("audio.sfx", 1.0))
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(level, 0.0001)))
	_ensure_limiter(bus_index)


	paddle_hit_player = AudioStreamPlayer.new()
	paddle_hit_player.process_mode = Node.PROCESS_MODE_ALWAYS
	paddle_hit_player.name = "PaddleHitAudio"
	paddle_hit_player.bus = "SFX"
	paddle_hit_player.max_polyphony = 2
	paddle_hit_player.volume_db = 0.0
	add_child(paddle_hit_player)

	room_player = AudioStreamPlayer.new()
	room_player.process_mode = Node.PROCESS_MODE_ALWAYS
	room_player.name = "CourtRoomAudio"
	room_player.bus = "SFX"
	room_player.max_polyphony = 4   # a hall's tail rings through the next hit and bounce
	add_child(room_player)

	bounce_player = AudioStreamPlayer3D.new()
	bounce_player.process_mode = Node.PROCESS_MODE_ALWAYS
	bounce_player.name = "BounceAudio"
	bounce_player.bus = "SFX"
	bounce_player.max_polyphony = 2
	bounce_player.volume_db = -6.0
	bounce_player.max_db = -2.0     # a hard ball on a hard court is loud
	bounce_player.unit_size = 8.0
	bounce_player.max_distance = 50.0
	bounce_player.panning_strength = 0.65
	bounce_player.attenuation_filter_cutoff_hz = 12000.0
	bounce_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(bounce_player)

	net_hit_player = AudioStreamPlayer3D.new()
	net_hit_player.process_mode = Node.PROCESS_MODE_ALWAYS
	net_hit_player.name = "NetHitAudio"
	net_hit_player.bus = "SFX"
	net_hit_player.max_polyphony = 2
	net_hit_player.volume_db = -8.0
	net_hit_player.max_db = -4.0
	net_hit_player.unit_size = 8.0
	net_hit_player.max_distance = 50.0
	net_hit_player.panning_strength = 0.65
	net_hit_player.attenuation_filter_cutoff_hz = 10000.0
	net_hit_player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(net_hit_player)


	_create_procedural_sounds()

func _create_procedural_sounds() -> void :
	_rim_pool.clear()
	_frame_pool.clear()
	_venue = ""
	_ensure_venue()

	var edge_qualities: = [0.1, 0.38, 0.65, 0.9]
	for q in edge_qualities:
		_rim_pool.append(_create_rim_hit_sound_at(q))
		_frame_pool.append(_create_frame_hit_sound_at(q))
	bounce_player.stream = _court_take(3)

## Louder hits without clipping: one hard limiter at the end of the SFX bus (added once; a
## smash with a far bounce and a squeak on top can pass full scale).
static func _ensure_limiter(bus_index: int) -> void:
	for i in AudioServer.get_bus_effect_count(bus_index):
		if AudioServer.get_bus_effect(bus_index, i) is AudioEffectHardLimiter: return
	var limiter: = AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	limiter.release = 0.08
	AudioServer.add_bus_effect(bus_index, limiter)

## The sound set of the court being played (Courts.current_id(), as court_arena_visual.gd).
static func venue_sounds() -> String:
	return str(VENUE_SOUNDS.get(Courts.current_id(), "outdoor"))

## Loads the court's sounds when the court changed (the first hit of a match on a new court).
func _ensure_venue() -> void:
	var want: = venue_sounds()
	if want != _venue: load_venue(want)

## Loads one venue's sound set ("outdoor" / "indoor").
func load_venue(venue: String) -> void:
	_venue = venue
	var dir: = BAKED_DIR + venue + "/"
	_hits.clear()
	_rooms.clear()
	for core in CORES:
		var buckets: Array = []
		for speed in HIT_SPEEDS:
			var takes: Array[AudioStreamWAV] = []
			for v in HIT_VARIANTS:
				takes.append(load(dir + "hit_%s_%03d_%d.wav" % [core, int(speed * 10.0), v]))
			buckets.append(takes)
		_hits[core] = buckets
		var rooms: Array[AudioStreamWAV] = []
		for g in 3: rooms.append(load(dir + "room_%s_%d.wav" % [core, g]))
		_rooms[core] = rooms
	_court_pool.clear()
	for speed in COURT_SPEEDS:
		for v in BOUNCE_VARIANTS:
			_court_pool.append(load(dir + "bounce_%03d_%d.wav" % [int(speed * 10.0), v]))
	_bounce_rooms.clear()
	for g in 3: _bounce_rooms.append(load(dir + "bounce_room_%d.wav" % g))
	# net: ball into the mesh / ball clipping the tape, one take per NET_SPEEDS bucket
	_net_mesh_pool.clear()
	_net_tape_pool.clear()
	for i in NET_SPEEDS.size():
		_net_mesh_pool.append(load(dir + "net_mesh_%d.wav" % i))
		_net_tape_pool.append(load(dir + "net_tape_%d.wav" % i))

func play_serve_sound(speed: float = 8.0, core: String = "") -> void :
	on_paddle_hit(speed, core)

func play_test_paddle_sound(test_index: int) -> void :
	var sound_wave: AudioStreamWAV
	match test_index:
		0: sound_wave = _hits[DEFAULT_CORE][1][_audio_rng.randi() % HIT_VARIANTS]
		1: sound_wave = _hits[DEFAULT_CORE][2][_audio_rng.randi() % HIT_VARIANTS]
		2: sound_wave = _hits[DEFAULT_CORE][4][_audio_rng.randi() % HIT_VARIANTS]
		3: sound_wave = _create_rim_hit_sound_at(_audio_rng.randf_range(0.3, 0.8))
		4: sound_wave = _create_frame_hit_sound_at(_audio_rng.randf_range(0.2, 0.9))
		_: return
	paddle_hit_player.stream = sound_wave
	paddle_hit_player.volume_db = 0.0
	paddle_hit_player.pitch_scale = 1.0
	paddle_hit_player.play()

func play_test_court_sound(test_index: int) -> void :
	var speed: = 5.0
	var volume_db: = -8.5

	match test_index:
		0:
			speed = 3.5
			volume_db = -9.0 + court_weight_tune * 1.2
		1:
			speed = 6.0
			volume_db = -6.0 + court_weight_tune * 1.2
		2:
			speed = 9.5
			volume_db = -3.5 + court_weight_tune * 1.2
		_:
			return

	_ensure_venue()
	bounce_player.stream = _court_take(_court_speed_bucket(speed))
	bounce_player.volume_db = volume_db
	bounce_player.pitch_scale = 1.0
	bounce_player.play()

func set_sound_tuning(setting: String, value: float) -> void :
	var clamped_value = clamp(value, -1.0, 1.0)
	match setting:
		"paddle_attack":
			paddle_attack_tune = clamped_value
		"paddle_metallic":
			paddle_metallic_tune = clamped_value
		"paddle_pitch":
			paddle_pitch_tune = clamped_value
		"paddle_sub_pitch":
			paddle_sub_pitch_tune = clamped_value
		"paddle_pitch_blend":
			paddle_pitch_blend_tune = clamped_value
		"paddle_upper_pitch":
			paddle_upper_pitch_tune = clamped_value
		"paddle_body_pitch":
			paddle_body_pitch_tune = clamped_value
		"paddle_hollow_pitch":
			paddle_hollow_pitch_tune = clamped_value
		"paddle_ring":
			paddle_ring_tune = clamped_value
		"paddle_body":
			paddle_body_tune = clamped_value
		"paddle_tail":
			paddle_tail_tune = clamped_value
		"paddle_wood":
			paddle_wood_tune = clamped_value
		"paddle_echo":
			paddle_echo_tune = clamped_value
		"paddle_damp":
			paddle_damp_tune = clamped_value
		"paddle_noise":
			paddle_noise_tune = clamped_value
		"paddle_hollow":
			paddle_hollow_tune = clamped_value
		"paddle_clack":
			paddle_clack_tune = clamped_value
		"paddle_compress":
			paddle_compress_tune = clamped_value
		"paddle_dead":
			paddle_dead_tune = clamped_value
		"paddle_presence":
			paddle_presence_tune = clamped_value
		"paddle_rumble":
			paddle_rumble_tune = clamped_value
		"paddle_crackle":
			paddle_crackle_tune = clamped_value
		"paddle_reflection":
			paddle_reflection_tune = clamped_value
		"paddle_sweet_spot":
			paddle_sweet_spot_tune = clamped_value
		"paddle_core_softness":
			paddle_core_softness_tune = clamped_value
		"paddle_variation":
			paddle_variation_tune = clamped_value
		"court_weight":
			court_weight_tune = clamped_value
		"court_snap":
			court_snap_tune = clamped_value
		"court_decay":
			court_decay_tune = clamped_value
		"court_hardness":
			court_hardness_tune = clamped_value
		"court_surface":
			court_surface_tune = clamped_value
		"paddle_chirp":
			paddle_chirp_tune = clamped_value
		"paddle_helmholtz":
			paddle_helmholtz_tune = clamped_value

func get_sound_tunings() -> Dictionary:
	return {
		"paddle_attack": paddle_attack_tune, 
		"paddle_metallic": paddle_metallic_tune, 
		"paddle_pitch": paddle_pitch_tune, 
		"paddle_sub_pitch": paddle_sub_pitch_tune, 
		"paddle_pitch_blend": paddle_pitch_blend_tune, 
		"paddle_upper_pitch": paddle_upper_pitch_tune, 
		"paddle_body_pitch": paddle_body_pitch_tune, 
		"paddle_hollow_pitch": paddle_hollow_pitch_tune, 
		"paddle_ring": paddle_ring_tune, 
		"paddle_body": paddle_body_tune, 
		"paddle_tail": paddle_tail_tune, 
		"paddle_wood": paddle_wood_tune, 
		"paddle_echo": paddle_echo_tune, 
		"paddle_damp": paddle_damp_tune, 
		"paddle_noise": paddle_noise_tune, 
		"paddle_hollow": paddle_hollow_tune, 
		"paddle_clack": paddle_clack_tune, 
		"paddle_compress": paddle_compress_tune, 
		"paddle_dead": paddle_dead_tune, 
		"paddle_presence": paddle_presence_tune, 
		"paddle_rumble": paddle_rumble_tune, 
		"paddle_crackle": paddle_crackle_tune, 
		"paddle_reflection": paddle_reflection_tune, 
		"paddle_sweet_spot": paddle_sweet_spot_tune, 
		"paddle_core_softness": paddle_core_softness_tune, 
		"paddle_variation": paddle_variation_tune, 
		"court_weight": court_weight_tune, 
		"court_snap": court_snap_tune, 
		"court_decay": court_decay_tune, 
		"court_hardness": court_hardness_tune, 
		"court_surface": court_surface_tune, 
		"paddle_chirp": paddle_chirp_tune, 
		"paddle_helmholtz": paddle_helmholtz_tune
	}

func get_paddle_pitch_frequency() -> float:
	return PADDLE_MODE_FREQ * (1.0 + paddle_pitch_tune * 0.24 - max(paddle_sub_pitch_tune, 0.0) * 0.1)

func get_paddle_pitch_note() -> String:
	var frequency: = get_paddle_pitch_frequency()
	var midi: = int(round(69.0 + 12.0 * (log(frequency / 440.0) / log(2.0))))
	var note_names: = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
	var note_index: = posmod(midi, 12)
	var octave: = int(floor(float(midi) / 12.0)) - 1
	return note_names[note_index] + str(octave)



## `core`: the hitter's paddle core (data/paddles.json, PaddleSkin.sound_core); "" = default.
func on_paddle_hit(speed: float, core: String = "") -> void :
	if not is_finite(speed) or speed <= 0.0 or not can_process():
		return
	_ensure_venue()
	if not _hits.has(core): core = DEFAULT_CORE
	var bucket: = hit_speed_bucket(speed)
	var pool: Array = _hits[core][bucket]
	# where the ball met the face (sweet spot .. off centre); never the same take twice in a row
	var idx: = _audio_rng.randi() % pool.size()
	if idx == _last_hit_idx:
		idx = (idx + 1 + _audio_rng.randi() % (pool.size() - 1)) % pool.size()
	_last_hit_idx = idx
	var volume: = impact_volume_db(speed)
	var drop: = _distance_drop_db()
	var pitch: = _audio_rng.randf_range(0.99, 1.01)
	paddle_hit_player.stream = pool[idx]
	paddle_hit_player.volume_db = clampf(volume - drop, -40.0, 16.0)
	paddle_hit_player.pitch_scale = pitch
	paddle_hit_player.play()
	room_player.stream = _rooms[core][HIT_ROOM_GROUP[bucket]]
	room_player.volume_db = clampf(volume - drop * float(ROOM_DROP_SHARE.get(_venue, 0.4)), -40.0, 16.0)
	room_player.pitch_scale = pitch
	room_player.play()

## Nearest baked speed bucket, on a log scale (hit loudness and brightness follow speed ratios).
static func hit_speed_bucket(speed: float) -> int:
	var best: = 0
	for i in HIT_SPEEDS.size():
		if absf(log(speed / HIT_SPEEDS[i])) < absf(log(speed / HIT_SPEEDS[best])):
			best = i
	return best

## A hit across the net is quieter (part of the inverse-distance drop, capped), the same shape.
func _distance_drop_db() -> float:
	var ball: = get_parent() as Node3D
	var camera: = get_viewport().get_camera_3d() if is_inside_tree() else null
	if ball == null or camera == null:
		return 0.0
	var distance: = camera.global_position.distance_to(ball.global_position)
	if distance <= NEAR_HIT_DISTANCE:
		return 0.0
	return minf(20.0 * log(distance / NEAR_HIT_DISTANCE) / log(10.0) * FAR_HIT_FALLOFF, FAR_HIT_MAX_DROP_DB)

## Loudness by shot speed: build 236's curve made louder (player choice): +6 dB on a dink
## rising to +10 dB from a drive up. Must match game_volume_db in tools/make_ball_sounds.py,
## which holds each baked hit just under full scale at this volume (hard hits come out denser).
static func impact_volume_db(speed: float) -> float:
	var base: = lerpf(-7.0, 5.0, pow(clampf(speed / 18.0, 0.0, 1.0), 0.62))
	return base + 6.0 + 4.0 * smoothstep(2.0, 8.0, speed)

func on_floor_bounce(speed: float) -> void :

	if not is_finite(speed) or speed <= 0.0 or not can_process(): return
	_ensure_venue()
	if bounce_player and not _court_pool.is_empty():
		var volume = clamp(-5.0 + (speed / 15.0) * 8.0 + court_weight_tune * 1.2, -9.0, 3.0)
		var bucket: = _court_speed_bucket(speed)
		bounce_player.stream = _court_take(bucket)
		bounce_player.volume_db = volume
		bounce_player.pitch_scale = _audio_rng.randf_range(0.995, 1.005)
		_place_impact_player(bounce_player)
		bounce_player.play()
		room_player.stream = _bounce_rooms[BOUNCE_ROOM_GROUP[bucket]]
		room_player.volume_db = volume + BOUNCE_ROOM_DB
		room_player.pitch_scale = bounce_player.pitch_scale
		room_player.play()

func _court_take(bucket: int) -> AudioStreamWAV:
	return _court_pool[bucket * BOUNCE_VARIANTS + _audio_rng.randi() % BOUNCE_VARIANTS]

static func _court_speed_bucket(speed: float) -> int:
	if speed < 2.0: return 0
	if speed < 4.0: return 1
	if speed < 6.0: return 2
	if speed < 8.5: return 3
	if speed < 12.0: return 4
	return 5

func on_body_entered(body: Node, ball_position_y: float, ball_velocity: Vector3) -> void :
	if net_audio_cooldown > 0.0 or not can_process():
		return
	if body == null or not (body is Node3D):
		return
	if not _is_net_body(body):
		return

	var speed = ball_velocity.length()
	if not is_finite(speed) or speed <= 0.0: return
	_ensure_venue()
	var is_tape_hit = ball_position_y >= 0.82
	var bucket: = 0 if speed < 4.5 else (1 if speed < 10.5 else 2)
	var pool: = _net_tape_pool if is_tape_hit else _net_mesh_pool
	if pool.is_empty(): return
	net_hit_player.stream = pool[bucket]
	net_hit_player.volume_db = clamp(-8.0 + speed * 0.55, -9.0, 0.0)
	net_hit_player.pitch_scale = _audio_rng.randf_range(0.995, 1.005)
	_place_impact_player(net_hit_player)
	net_hit_player.play()
	net_audio_cooldown = NET_AUDIO_COOLDOWN

func _place_impact_player(player: AudioStreamPlayer3D) -> void :


	var ball: = get_parent() as Node3D
	if ball: player.global_position = ball.global_position

func update_cooldown(delta: float) -> void :
	if net_audio_cooldown > 0.0:
		net_audio_cooldown = max(net_audio_cooldown - delta, 0.0)

func _is_net_body(body: Node) -> bool:
	return body.name == "Net" or body.name.to_lower().contains("net")



func _new_wave() -> AudioStreamWAV:
	var wave = AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.stereo = false
	wave.mix_rate = int(AUDIO_SAMPLE_RATE)
	return wave

func _append_sample(samples: PackedByteArray, value: float) -> void :
	var sample = int(clamp(value * 32767.0, -32768.0, 32767.0))
	samples.append(sample & 255)
	samples.append((sample >> 8) & 255)

func _create_rim_hit_sound_at(hit_quality: float) -> AudioStreamWAV:


	var wave: = _new_wave()
	var samples: = PackedByteArray()
	var duration: float = lerp(0.025, 0.04, hit_quality)
	var num_samples: = int(duration * AUDIO_SAMPLE_RATE)
	var pitch_var: float = lerp(0.76, 0.94, hit_quality)
	var body_pitch_v: float = lerp(0.7, 0.9, hit_quality)
	var mode_decay: float = lerp(42.0, 70.0, hit_quality)
	var body_decay: float = lerp(22.0, 52.0, hit_quality)

	for i in range(num_samples):
		var t: float = float(i) / AUDIO_SAMPLE_RATE
		var strike_env: = exp( - t * 88.0)
		var mode_env: = exp( - t * mode_decay)
		var body_env: = exp( - t * body_decay)
		var rim_env: = exp( - t * 125.0)
		var helm_env: = exp( - t * 105.0)
		var click_env: = exp( - t * 420.0)


		var strike: = sin(t * BALL_STRIKE_FREQ * pitch_var * TAU) * 0.26


		var pmode: = sin(t * PADDLE_MODE_FREQ * pitch_var * 0.88 * TAU) * 0.09
		var pmode_s: = sin(t * PADDLE_MODE_FREQ * pitch_var * 0.44 * TAU) * 0.04


		var body1: = sin(t * 250.0 * body_pitch_v * TAU) * 0.16
		var body2: = sin(t * 185.0 * body_pitch_v * TAU) * 0.1


		var rim_ring: = sin(t * 2050.0 * pitch_var * TAU) * 0.18
		var rim_harm: = sin(t * 3100.0 * pitch_var * TAU) * 0.06


		var helmholtz: = sin(t * BALL_HELMHOLTZ_FREQ * pitch_var * TAU) * 0.2


		var click: = (_audio_rng.randf() * 2.0 - 1.0) * 0.1 * click_env

		var combined: = (
			strike * strike_env + 
			(pmode + pmode_s) * mode_env + 
			(body1 + body2) * body_env + 
			(rim_ring + rim_harm) * rim_env + 
			helmholtz * helm_env + 
			click
		)
		_append_sample(samples, combined * 0.5)

	wave.data = samples
	return wave



func _create_frame_hit_sound_at(hit_quality: float) -> AudioStreamWAV:


	var wave: = _new_wave()
	var samples: = PackedByteArray()
	var duration: float = lerp(0.018, 0.032, hit_quality)
	var num_samples: = int(duration * AUDIO_SAMPLE_RATE)
	var pitch_var: float = lerp(0.8, 1.06, hit_quality)
	var ring_decay: float = lerp(165.0, 115.0, hit_quality)

	for i in range(num_samples):
		var t: float = float(i) / AUDIO_SAMPLE_RATE
		var ring_env: = exp( - t * ring_decay)
		var body_env: = exp( - t * 130.0)
		var click_env: = exp( - t * 520.0)


		var frame_primary: = sin(t * 2800.0 * pitch_var * TAU) * 0.55
		var frame_harm2: = sin(t * 4200.0 * pitch_var * TAU) * 0.14
		var frame_harm3: = sin(t * 5600.0 * pitch_var * TAU) * 0.07


		var body_thud: = sin(t * 310.0 * TAU) * 0.11


		var click: = (_audio_rng.randf() * 2.0 - 1.0) * 0.2 * click_env

		var combined: = (
			(frame_primary + frame_harm2 + frame_harm3) * ring_env + 
			body_thud * body_env * 0.38 + 
			click
		)
		_append_sample(samples, combined * 0.46)

	wave.data = samples
	return wave
