extends SceneTree
## Headless tests for the adaptive match music: the mood rules (scripts/audio/music_director.gd)
## and the stems from tools/make_music.py (all present, same length, so they stay in sync).
## (.import files are not tracked; game_music.gd sets the loop when it loads a stem.)
## Run: godot --headless --path . -s tools/music_director_tests.gd

const Director = preload("res://scripts/audio/music_director.gd")
const M = Director.Mood

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print(("ok    " if cond else "FAIL  ") + label)

func _rms(playback: AudioStreamPlayback, seconds: float) -> float:
	var frames := int(AudioServer.get_mix_rate() * seconds)
	var total := 0.0
	var count := 0
	while count < frames:
		var buf: PackedVector2Array = playback.mix_audio(1.0, 512)
		for v in buf: total += v.x * v.x
		count += buf.size()
	return sqrt(total / maxf(count, 1))

func _initialize() -> void:
	var d := Director.new()
	_check(d.mood(Director.WAITING, 0.0) == M.SERVE, "waiting to serve: SERVE")
	_check(d.mood(Director.SERVING, 0.0) == M.SERVE, "serve motion: SERVE")
	d.on_hit(11.0, 11.0, 1.0)   # serve
	d.on_hit(9.0, 10.5, 2.0)    # return
	_check(d.mood(Director.PLAYING, 2.1) == M.RALLY, "serve and return: RALLY")
	d.on_hit(6.0, 2.8, 3.0)     # third shot drop into the kitchen
	_check(d.mood(Director.PLAYING, 3.1) == M.RALLY, "one soft shot is a drop, not a dink exchange")
	d.on_hit(8.0, 2.2, 4.2)     # a firm dink still counts
	_check(d.mood(Director.PLAYING, 4.3) == M.DINK, "two soft shots at the kitchen: DINK")
	d.on_hit(5.0, 2.0, 5.4)
	d.on_hit(4.8, 2.1, 6.6)
	_check(d.mood(Director.PLAYING, 6.7) == M.DINK, "a long dink exchange stays DINK (not heat by length)")
	d.on_hit(16.0, 2.0, 7.0)    # speed-up
	_check(d.mood(Director.PLAYING, 7.1) == M.HEAT, "a speed-up out of the dinks: HEAT")
	_check(d.mood(Director.PLAYING, 7.0 + Director.HARD_HIT_HOLD - 0.1) == M.HEAT, "heat holds after the hard hit")
	d.on_hit(12.0, 2.5, 7.8)    # the counter: the eighth shot
	_check(d.mood(Director.PLAYING, 7.0 + Director.HARD_HIT_HOLD + 0.1) == M.HEAT, "rally past 8 shots keeps the heat")
	d.on_hit(4.0, 2.0, 11.0)
	d.on_hit(4.0, 2.0, 12.0)
	_check(d.mood(Director.PLAYING, 12.1) == M.DINK, "back to dinking after the hands battle: DINK")
	d.on_hit(5.0, 8.0, 13.0)    # soft but from the baseline
	_check(d.dink_streak == 0, "a soft shot from deep breaks the dink streak")
	_check(d.mood(Director.POINT_SCORED, 14.0) == M.POINT, "point over: POINT")
	_check(d.mood(Director.POINT_SCORED, 14.0 + Director.POINT_HOLD + 0.1) == M.BREAK, "the walk back after the jingle: BREAK")
	_check(Director.cutoff_hz(M.BREAK) == Director.OPEN_HZ, "the break is not muffled")
	_check(d.mood(Director.WAITING, 15.0) == M.SERVE and d.rally_shots == 0, "next serve: SERVE, rally counted from zero")
	d.match_over = true
	_check(d.mood(Director.WAITING, 16.0) == M.MATCH_END, "match over: MATCH_END")

	for m in Director.MIX:
		_check((Director.MIX[m] as Array).size() == Director.STEMS.size(), "mix row %s has one level per stem" % Director.mood_name(m))
	_check(Director.cutoff_hz(M.SERVE) < 3000.0 and Director.cutoff_hz(M.RALLY) == Director.OPEN_HZ, "serve wait muffled, rally open")

	var length := -1.0
	for stem in Director.STEMS:
		var path := "res://assets/audio/music/match_%s.wav" % stem
		var stream := load(path) as AudioStreamWAV
		_check(stream != null, "stem %s loads" % stem)
		if stream == null: continue
		if length < 0.0: length = stream.get_length()
		_check(absf(stream.get_length() - length) < 0.001, "stem %s is as long as the others (%.3f s)" % [stem, stream.get_length()])
	_check(absf(length - 16 * 4 * 60.0 / 100.0) < 0.01, "stems are 16 bars at 100 BPM")
	# the mixer reads each stem's level live, so a fade during playback is heard at once
	var sync := AudioStreamSynchronized.new()
	sync.stream_count = Director.STEMS.size()
	for i in Director.STEMS.size():
		sync.set_sync_stream(i, load("res://assets/audio/music/match_%s.wav" % Director.STEMS[i]))
		sync.set_sync_stream_volume(i, Director.SILENT)
	sync.set_sync_stream_volume(0, 0.0)
	var playback := sync.instantiate_playback()
	playback.start(0.0)
	var bed_only := _rms(playback, 0.6)
	sync.set_sync_stream_volume(0, Director.SILENT)
	var none := _rms(playback, 0.6)
	sync.set_sync_stream_volume(1, 0.0)
	sync.set_sync_stream_volume(2, 0.0)
	var groove := _rms(playback, 0.6)
	_check(bed_only > 0.005 and none < bed_only * 0.01, "muting a stem mid-play silences it (%.4f -> %.5f)" % [bed_only, none])
	_check(groove > 0.005, "bringing stems in mid-play is heard (%.4f)" % groove)
	var title := load("res://assets/audio/music/title_theme.wav") as AudioStreamWAV
	_check(title != null, "title theme loads")

	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
