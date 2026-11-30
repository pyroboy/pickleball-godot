extends Node
## Background music. Menus play the title theme; a match plays the match theme as five stems in
## sync (bed, bass, drums, dink, heat) and mixes them by the moment on court: the serve wait, the
## rally, a dink exchange, a speed-up or long rally, the point (scripts/audio/music_director.gd).
## Mood changes land on the next eighth note, so layers come in on the beat. A low-pass on the
## Music bus muffles the serve wait and opens on the serve.
## Added once by the Settings autoload. Drops under the pause menu and pauses while the app is
## in the background. The files come from tools/make_music.py; their level follows the Music
## slider (the "Music" bus). Reads the match, never changes it.
##
## `--music-trace=<path>` keeps the director running in a headless run (bench, tools) and writes
## one JSON line per mood change, so the moods can be checked against real rallies.

const Director = preload("res://scripts/audio/music_director.gd")
const TITLE_PATH: = "res://assets/audio/music/title_theme.wav"
const STEM_PATH: = "res://assets/audio/music/match_%s.wav"
const MATCH_SCENE: = "res://scenes/game.tscn"
const MATCH_BPM: = 100.0
const TITLE_DB: = -6.0           # the old chip theme sat at -9 and was 3 dB louder in the phone band
const MATCH_DB: = -13.0          # the rally mix sits where the old groove did (-19), well under the paddle pops
const PAUSED_DROP_DB: = -7.0
const SILENT_DB: = -60.0
const START_DB: = -40.0
const FADE_DB_PER_SEC: = 45.0
const CHECK_SECONDS: = 0.25
const LAYER_IN_SEC: = 0.45       # a layer's fade in, as linear gain 0 -> 1
const LAYER_OUT_SEC: = 0.9
const CUTOFF_SPEED: = 6.0        # log-frequency steps per second for the bus low-pass

var title: AudioStreamPlayer
var groove: AudioStreamPlayer
var director: = Director.new()
var mood: int = Director.Mood.OFF
var _sync: AudioStreamSynchronized
var _layer_gain: = PackedFloat32Array([0, 0, 0, 0, 0])
var _layer_target: = PackedFloat32Array([0, 0, 0, 0, 0])
var _pending_mood: = -1
var _pending_at: = 0.0
var _clock: = 0.0               # seconds since the match theme started: the beat grid
var _check_left: = 0.0
var _title_target: = SILENT_DB
var _groove_target: = SILENT_DB
var _backgrounded: = false
var _game: Node
var _ball: Node
var _hit_frame: = -1
var _hit_net_distance: = 0.0
var _lowpass: AudioEffectLowPassFilter
var _lowpass_index: = -1
var _cutoff: = Director.OPEN_HZ
var _trace_path: = ""
var _trace: FileAccess
var _time: = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		var bus: = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "Music")
		AudioServer.set_bus_send(bus, "Master")
	_add_lowpass()
	title = _player("TitleTheme", _looped(TITLE_PATH))
	_sync = AudioStreamSynchronized.new()
	_sync.stream_count = Director.STEMS.size()
	for i in Director.STEMS.size():
		_sync.set_sync_stream(i, _looped(STEM_PATH % Director.STEMS[i]))
		_sync.set_sync_stream_volume(i, Director.SILENT)
	groove = _player("MatchTheme", _sync)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--music-trace="): _trace_path = arg.get_slice("=", 1)
	# Nothing to hear in a headless run (bench, tools), so nothing to drive either.
	if DisplayServer.get_name() == "headless" and _trace_path == "": set_process(false)

func _looped(path: String) -> AudioStreamWAV:
	if not ResourceLoader.exists(path): return null
	var stream: = load(path) as AudioStreamWAV
	if stream != null and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	return stream

func _player(player_name: String, stream: AudioStream) -> AudioStreamPlayer:
	var player: = AudioStreamPlayer.new()
	player.name = player_name
	player.bus = "Music"
	player.volume_db = SILENT_DB
	player.stream = stream
	add_child(player)
	return player

func _add_lowpass() -> void:
	var bus: = AudioServer.get_bus_index("Music")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectLowPassFilter:
			_lowpass = AudioServer.get_bus_effect(bus, i)
			_lowpass_index = i
	if _lowpass == null:
		_lowpass = AudioEffectLowPassFilter.new()
		_lowpass.resonance = 0.6
		AudioServer.add_bus_effect(bus, _lowpass)
		_lowpass_index = AudioServer.get_bus_effect_count(bus) - 1
	_lowpass.cutoff_hz = Director.OPEN_HZ
	AudioServer.set_bus_effect_enabled(bus, _lowpass_index, false)

func _process(delta: float) -> void:
	if _backgrounded: return
	_time += delta
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_pick_targets()
	_read_hit()
	_update_mood(delta)
	_fade(title, _title_target, delta)
	_fade(groove, _groove_target, delta)
	_fade_layers(delta)
	_update_cutoff(delta)

func _pick_targets() -> void:
	var scene: = get_tree().current_scene
	if scene == null: return   # between scenes: keep what is playing
	var in_match: = scene.scene_file_path == MATCH_SCENE
	if in_match and scene != _game: _watch_match(scene)
	elif not in_match and _game != null: _game = null
	var drop: = PAUSED_DROP_DB if get_tree().paused else 0.0
	_title_target = SILENT_DB if in_match else TITLE_DB + drop
	_groove_target = MATCH_DB + drop if in_match else SILENT_DB

## A new match scene: listen for its paddle hits and its end.
func _watch_match(scene: Node) -> void:
	_game = scene
	director.match_over = false
	director.reset_rally()
	_ball = scene.get("ball")
	if _ball != null and _ball.has_signal("hit_by_paddle") and not _ball.hit_by_paddle.is_connected(_on_hit):
		_ball.hit_by_paddle.connect(_on_hit)
	if scene.has_signal("match_finished") and not scene.match_finished.is_connected(_on_match_finished):
		scene.match_finished.connect(_on_match_finished)
	if scene.has_signal("match_reset") and not scene.match_reset.is_connected(_on_match_reset):
		scene.match_reset.connect(_on_match_reset)

func _on_hit(_player_num: int) -> void:
	if not is_instance_valid(_ball): return
	_hit_frame = Engine.get_physics_frames()
	_hit_net_distance = absf((_ball as Node3D).global_position.z)

## The launch speed is set in the physics step of the contact; read it a step later.
func _read_hit() -> void:
	if _hit_frame < 0 or Engine.get_physics_frames() <= _hit_frame: return
	_hit_frame = -1
	if not is_instance_valid(_ball): return
	var velocity: Variant = _ball.get("linear_velocity")
	var speed: = (velocity as Vector3).length() if velocity is Vector3 else 0.0
	director.on_hit(speed, _hit_net_distance, _time)
	_write_trace({"hit": snappedf(speed, 0.1), "net": snappedf(_hit_net_distance, 0.1), "shots": director.rally_shots, "dinks": director.dink_streak})

func _on_match_finished(_winner: int, _score: Array) -> void:
	director.match_over = true

func _on_match_reset(_score_before: Array) -> void:
	director.match_over = false
	director.reset_rally()

func _update_mood(delta: float) -> void:
	if groove.playing: _clock += delta
	var want: int = Director.Mood.OFF
	if is_instance_valid(_game) and _groove_target > SILENT_DB:
		want = director.mood(int(_game.get("game_state")), _time)
	if want != mood and want != _pending_mood:
		_pending_mood = want
		# the point and the menus cut in at once; everything else waits for the next eighth note
		var eighth: = 30.0 / MATCH_BPM
		_pending_at = _clock if want in [Director.Mood.POINT, Director.Mood.OFF] else ceilf(_clock / eighth) * eighth
	if _pending_mood >= 0 and _clock >= _pending_at:
		_write_trace({"mood": Director.mood_name(_pending_mood), "from": Director.mood_name(mood)})
		mood = _pending_mood
		_pending_mood = -1
		var mix: Array = Director.MIX[mood]
		for i in mix.size(): _layer_target[i] = db_to_linear(mix[i]) if mix[i] > Director.SILENT else 0.0

func _fade_layers(delta: float) -> void:
	if _sync == null: return
	for i in _layer_gain.size():
		var target: = _layer_target[i]
		var gain: = _layer_gain[i]
		if is_equal_approx(gain, target): continue
		var rate: = (1.0 / LAYER_IN_SEC) if target > gain else (1.0 / LAYER_OUT_SEC)
		gain = move_toward(gain, target, rate * delta)
		_layer_gain[i] = gain
		_sync.set_sync_stream_volume(i, linear_to_db(gain) if gain > 0.0001 else Director.SILENT)

## The bus low-pass glides in log-frequency, and switches off once it is fully open.
func _update_cutoff(delta: float) -> void:
	if _lowpass == null: return
	var target: = Director.cutoff_hz(mood) if _groove_target > SILENT_DB else Director.OPEN_HZ
	if is_equal_approx(_cutoff, target): return
	var step: = CUTOFF_SPEED * delta
	_cutoff = exp(move_toward(log(_cutoff), log(target), step))
	if absf(log(_cutoff) - log(target)) < 0.01: _cutoff = target
	_lowpass.cutoff_hz = _cutoff
	var bus: = AudioServer.get_bus_index("Music")
	if bus >= 0 and _lowpass_index < AudioServer.get_bus_effect_count(bus):
		AudioServer.set_bus_effect_enabled(bus, _lowpass_index, _cutoff < Director.OPEN_HZ - 1.0)

func _fade(player: AudioStreamPlayer, target: float, delta: float) -> void:
	if player.stream == null: return
	if target > SILENT_DB and not player.playing:
		player.volume_db = START_DB
		player.play()
		if player == groove: _clock = 0.0
	player.volume_db = move_toward(player.volume_db, target, FADE_DB_PER_SEC * delta)
	if target <= SILENT_DB and player.playing and player.volume_db <= SILENT_DB + 0.5:
		player.stop()

func _write_trace(entry: Dictionary) -> void:
	if _trace_path == "": return
	if _trace == null:
		_trace = FileAccess.open(_trace_path, FileAccess.WRITE)
		if _trace == null:
			_trace_path = ""
			return
	entry["t"] = snappedf(_time, 0.01)
	_trace.store_line(JSON.stringify(entry))
	_trace.flush()

func _notification(what: int) -> void:
	if title == null or groove == null: return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_backgrounded = true
		title.stream_paused = true
		groove.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_backgrounded = false
		title.stream_paused = false
		groove.stream_paused = false
