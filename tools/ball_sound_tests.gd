extends SceneTree
## Headless tests for the baked paddle-hit and court-bounce sounds (scripts/ball_audio_synth.gd,
## sounds from tools/make_ball_sounds.py). Measures the imported sounds, i.e. what the game
## plays after import compression: paddle cores, balls, venues, attack and the room parts.
## Run: godot --headless --path . -s tools/ball_sound_tests.gd


var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print(("ok    " if cond else "FAIL  ") + label)

## Decodes a playable stream into mono floats at the mixer rate (44.1 kHz here).
func _render(stream: AudioStream, seconds: float = 3.0) -> PackedFloat32Array:
	var playback := stream.instantiate_playback()
	playback.start(0.0)
	var frames := int(AudioServer.get_mix_rate() * seconds)   # the mixer's rate, not the file's
	var out := PackedFloat32Array()
	while out.size() < frames and playback.is_playing():
		var buf: PackedVector2Array = playback.mix_audio(1.0, 512)
		for v in buf: out.append(v.x)
	return out

## Energy at one frequency over the first 30 ms (Goertzel, flat window from the onset: a hit's
## pop is front-loaded, a tapered window would weigh the longer-ringing body over it).
func _power(x: PackedFloat32Array, hz: float, rate: float = 44100.0, window: float = 0.03) -> float:
	var n := mini(x.size(), int(rate * window))
	var c := 2.0 * cos(TAU * hz / rate)
	var s1 := 0.0
	var s2 := 0.0
	for i in n:
		var s0 := x[i] + c * s1 - s2
		s2 = s1
		s1 = s0
	return s1 * s1 + s2 * s2 - c * s1 * s2

func _band_peak(x: PackedFloat32Array, lo: float, hi: float, window: float = 0.03) -> Vector2:
	var best := Vector2(lo, 0.0)
	var f := lo
	while f <= hi:
		var p := _power(x, f, 44100.0, window)
		if p > best.y: best = Vector2(f, p)
		f += 10.0
	return best

## A-weighted loudness of the first 125 ms (a sound meter's fast window), in dB: what the
## generator calibrates the paddle cores to and what Blue List dBA levels mean.
func _dba(x: PackedFloat32Array) -> float:
	var total := 0.0
	var f := 80.0
	while f <= 6000.0:
		var f2 := f * f
		var ra := (12194.0 * 12194.0 * f2 * f2) / ((f2 + 20.6 * 20.6) * sqrt((f2 + 107.7 * 107.7) * (f2 + 737.9 * 737.9)) * (f2 + 12194.0 * 12194.0))
		total += _power(x, f, 44100.0, 0.125) * ra * ra
		f += 20.0
	return _db(total)

func _energy(x: PackedFloat32Array, from: int = 0, to: int = -1) -> float:
	var e := 0.0
	for i in range(from, x.size() if to < 0 else mini(to, x.size())): e += x[i] * x[i]
	return e

func _db(r: float) -> float:
	return 10.0 * log(maxf(r, 1e-12)) / log(10.0)

func _initialize() -> void:
	var PaddleSkin = load("res://scripts/graphics/paddle_skin.gd")   # at run time: it needs the Settings autoload
	var synth = load("res://scripts/ball_audio_synth.gd").new()
	root.add_child(synth)
	await process_frame
	_check(synth.hit_speed_bucket(3.0) == 0 and synth.hit_speed_bucket(3.1) == 1 and synth.hit_speed_bucket(10.0) == 2
		and synth.hit_speed_bucket(11.0) == 3 and synth.hit_speed_bucket(30.0) == 4, "speeds go to the nearest bucket on a log scale")

	# Every paddle design names a core the synth has.
	var designs: Dictionary = PaddleSkin.designs()
	var cores_ok := not designs.is_empty()
	for id in designs: cores_ok = cores_ok and synth.CORES.has(str(designs[id].get("core", "")))
	_check(cores_ok, "every paddle design in data/paddles.json has a known sound core")
	_check(PaddleSkin.sound_core(null) == "", "no player: no core (the synth plays its default)")
	var room_seconds := {}
	var room_ratio := {}
	for venue in ["outdoor", "indoor"]:
		synth.load_venue(venue)
		var all_loaded := true
		for core in synth.CORES:
			for bucket in synth._hits[core]:
				all_loaded = all_loaded and bucket.size() == synth.HIT_VARIANTS and not bucket.has(null)
			all_loaded = all_loaded and not synth._rooms[core].has(null)
		all_loaded = all_loaded and not synth._court_pool.has(null) and not synth._bounce_rooms.has(null)
		_check(all_loaded, "%s: every hit, room part and bounce loads" % venue)

		# Paddle cores, sweet-spot soft hit (4.5 m/s; harder hits are held by the bake limiter): main pitch and loudness against the Blue List reference
		# (13 mm polymer, fibreglass). Only full-volume paddles: none more than 2 dB under it;
		# the thermoformed pros (Boomstik / Pro IV class) crack louder than the reference.
		var pitch := {}
		var loud := {}
		for core in synth.CORES:
			var x := _render(synth._hits[core][1][0], 0.2)   # 4.5 m/s: below the bake limiter, the paddles as in build 236
			pitch[core] = _band_peak(x, 550.0, 1600.0).x
			loud[core] = _dba(x)
			# attack: abrupt onset, most of the energy in the first 5 ms
			var peak := 0.0
			for v in x: peak = maxf(peak, absf(v))
			var rise := 0
			while absf(x[rise]) < peak * 0.9: rise += 1
			var first5 := _energy(x, 0, int(44100 * 0.005)) / _energy(x)
			# (the hit file carries the clean room's first 2-30 ms, so a little less sits in the first 5 ms)
			_check(rise < int(44100 * 0.0006) and first5 > 0.45, "%s %s: rises in %.2f ms, %d%% of its energy in the first 5 ms" % [venue, core, rise / 44.1, int(first5 * 100.0)])
		_check(pitch["nomex"] > pitch["thermo_foam"] and pitch["thermo_foam"] > pitch["polymer13"] and pitch["polymer13"] > pitch["thermo16"]
			and pitch["thermo16"] > pitch["polymer16"] and pitch["polymer16"] > 900.0 and pitch["wood"] < 750.0,
			"%s: main pitch nomex %d > thermo_foam %d > polymer13 %d > thermo16 %d > polymer16 %d ; wood %d Hz" % [venue, pitch["nomex"], pitch["thermo_foam"], pitch["polymer13"], pitch["thermo16"], pitch["polymer16"], pitch["wood"]])
		var ref: float = loud["polymer13"]
		var softest := 99.0
		for core in synth.CORES: softest = minf(softest, loud[core] - ref)
		# build 236's levels (set on 8 m/s drives), read on a soft hit: old Nomex the loudest, the
		# Boomstik / Pro IV-class crack over the reference, none far under it
		_check(loud["nomex"] > ref + 2.5 and loud["thermo_foam"] > ref and softest > -4.5,
			"%s: dBA vs polymer13: thermo_foam %+.1f, thermo16 %+.1f, polymer16 %+.1f, nomex %+.1f, wood %+.1f (softest %+.1f)" % [venue, loud["thermo_foam"] - ref, loud["thermo16"] - ref, loud["polymer16"] - ref, loud["nomex"] - ref, loud["wood"] - ref, softest])
		# A sweet-spot drive pops over the body; an off-centre dink thuds.
		var drive := _render(synth._hits["thermo16"][2][0], 0.2)
		_check(_band_peak(drive, 800.0, 1300.0).y > _band_peak(drive, 180.0, 560.0).y, "%s: a sweet-spot drive pops over its body" % venue)
		# an off-centre dink has clearly more body (paddle bending) than a sweet-spot one
		var dink_off := _render(synth._hits["thermo16"][0][2], 0.2)
		var dink_sweet := _render(synth._hits["thermo16"][0][0], 0.2)
		var body_off := _db(_band_peak(dink_off, 180.0, 560.0).y / _band_peak(dink_off, 800.0, 1300.0).y)
		var body_sweet := _db(_band_peak(dink_sweet, 180.0, 560.0).y / _band_peak(dink_sweet, 800.0, 1300.0).y)
		_check(body_off > body_sweet + 3.0, "%s: an off-centre dink thuds more (body vs pop %+.1f dB, sweet spot %+.1f dB)" % [venue, body_off, body_sweet])
		# The room part: silent at first (no doubled direct sound), then the venue's echoes and tail.
		var room := _render(synth._rooms["thermo16"][1])
		var early := 0.0
		for i in int(44100 * 0.012): early = maxf(early, absf(room[i]))
		var head := _render(synth._hits["thermo16"][2][1], 0.2)
		var head_peak := 0.0
		for v in head: head_peak = maxf(head_peak, absf(v))
		_check(early < head_peak * 0.01, "%s: the room part waits for the first reflection" % venue)
		# both parts come out of the mixer at its rate, whatever rate the file was baked at
		# no ghost hits: after 30 ms the room never jumps up by more than 15 dB within 8 ms (the
		# old hall's flutter echo did, by ~25 dB)
		var steps := PackedFloat32Array()
		for i in range(int(44100 * 0.03), mini(room.size(), int(44100 * 0.25)) - 88, 88):
			steps.append(_db(_energy(room, i, i + 88) / 88.0 + 1e-12))
		var jump := 0.0
		for i in range(4, steps.size()): jump = maxf(jump, steps[i] - steps[i - 4])
		_check(jump < 15.0, "%s: the room is smooth, no echo trains (largest 8 ms rise %.1f dB)" % [venue, jump])
		room_seconds[venue] = synth._rooms["thermo16"][1].get_length()
		room_ratio[venue] = _db(_energy(room) / _energy(head))

		# Net: ball into the mesh is a dull push; clipping the tape knocks the shell (brighter).
		_check(synth._net_mesh_pool.size() == 3 and synth._net_tape_pool.size() == 3 and not synth._net_mesh_pool.has(null) and not synth._net_tape_pool.has(null), "%s: net sounds load" % venue)
		var mesh := _render(synth._net_mesh_pool[1], 0.3)
		var tape := _render(synth._net_tape_pool[1], 0.3)
		_check(_band_peak(tape, 1100.0, 2400.0).y / _band_peak(tape, 150.0, 500.0).y > _band_peak(mesh, 1100.0, 2400.0).y / _band_peak(mesh, 150.0, 500.0).y,
			"%s: a tape hit is brighter than a ball into the mesh" % venue)

		# Ball on the floor: the hollow shell rings, an outdoor ball higher than a soft indoor one.
		var bounce := _render(synth._court_pool[4 * synth.BOUNCE_VARIANTS], 0.2)
		var shell := _band_peak(bounce, 1100.0, 2400.0)
		if venue == "outdoor":
			_check(shell.x > 1650.0 and shell.x < 1950.0, "outdoor ball bounce rings at %d Hz" % shell.x)
		else:
			_check(shell.x > 1200.0 and shell.x < 1500.0, "indoor ball bounce rings at %d Hz (softer, bigger holes)" % shell.x)

	# Court sounds (court_audio.gd): shoes, partner taps, body hits, per court.
	var court = load("res://scripts/court_audio.gd").new()
	root.add_child(court)
	await process_frame
	var squeak_len := {}
	var tonal := {}
	for venue in ["outdoor", "indoor"]:
		court._indoor = venue == "indoor"
		court._load_court_fx()
		var indoor: bool = venue == "indoor"
		var ok: bool = court._steps.size() == (court.REAL_STEP_TAKES if indoor else 4) and court._squeaks.size() == court.SQUEAK_TAKES \
			and court._scuffs.size() == (court.CHIRP_TAKES if indoor else 3) and court._taps.size() == 3 and court._bodies.size() == 2
		if indoor: ok = ok and court._squeaks_short.size() == court.SQUEAK_TAKES and not court._squeaks_short.has(null)
		for list in [court._steps, court._squeaks, court._scuffs, court._taps, court._bodies]: ok = ok and not list.has(null)
		_check(ok, "%s: shoe, tap and body sounds load" % venue)
		if indoor:
			# real court-shoe contacts: light rubber, no floor boom (the old baked steps thudded at
			# ~100 Hz): under 20 % of each take's energy below 250 Hz
			var worst_low := 0.0
			for take in court._steps:
				var step := _render(take, 0.2)
				var low := 0.0
				var total := 0.0
				var f := 60.0
				while f <= 7000.0:
					var p := _power(step, f, 44100.0, 0.2)
					total += p
					if f < 250.0: low += p
					f += 50.0
				worst_low = maxf(worst_low, low / maxf(total, 1e-12))
			_check(worst_low < 0.2, "indoor: every footstep is a light rubber touch, not a thud (most low energy in a take %d%%)" % int(worst_low * 100.0))
		var tap := _render(court._taps[0], 0.1)
		_check(absf(_band_peak(tap, 700.0, 1600.0).x - 1080.0) < 120.0, "%s: a partner paddle tap knocks at %d Hz (the paddle faces)" % [venue, _band_peak(tap, 700.0, 1600.0).x])
		var squeak := _render(court._squeaks[0], 0.5)
		var tone := _band_peak(squeak, 1500.0, 5000.0)
		var floor_avg := (_power(squeak, 700.0) + _power(squeak, 1000.0)) * 0.5
		tonal[venue] = tone.y / floor_avg
		if venue == "indoor":
			_check(tone.x > 2000.0 and tone.x < 2700.0, "indoor: the real recorded squeak sings at %d Hz (2.2-2.4 kHz in the recording)" % tone.x)
		_check(tonal[venue] > (20.0 if venue == "indoor" else 5.0), "%s: a squeak is a tone at %d Hz, not a hiss (tone/floor %.0f)" % [venue, tone.x, tonal[venue]])
		var dry_len := 0.0
		for i in mini(squeak.size(), int(44100 * 0.5)):
			if absf(squeak[i]) > 0.1: dry_len = i / 44100.0
		squeak_len[venue] = dry_len
	# purity over whole takes (tone vs the median of its 1.5-6 kHz band): the clean floor's real
	# squeaks ring purer than the rough open-air versions in most takes
	var purer := 0
	for v in court.SQUEAK_TAKES:
		var p := {}
		for venue in ["indoor", "outdoor"]:
			court._indoor = venue == "indoor"
			court._fx_set = ""
			court._load_court_fx()
			var take := _render(court._squeaks[v], 0.6)
			var peak := _band_peak(take, 2000.0, 2700.0, 0.6).y
			var band := PackedFloat32Array()
			var f := 1500.0
			while f <= 6000.0:
				band.append(_power(take, f, 44100.0, 0.6))
				f += 113.0
			band.sort()
			p[venue] = peak / maxf(band[band.size() / 2], 1e-12)
		if p["indoor"] > p["outdoor"]: purer += 1
	_check(purer >= 7, "the clean floor's real squeaks are purer than the gritty cement ones in %d of %d takes" % [purer, court.SQUEAK_TAKES])
	_check(squeak_len["indoor"] > squeak_len["outdoor"], "a clean maple floor squeaks longer (%.2f s) than gritty cement (%.2f s)" % [squeak_len["indoor"], squeak_len["outdoor"]])
	court.free()

	_check(room_seconds["outdoor"] < 0.8 and room_seconds["indoor"] > room_seconds["outdoor"] * 1.5, "room tail: outdoor %.2f s, indoor hall %.2f s" % [room_seconds["outdoor"], room_seconds["indoor"]])
	_check(room_ratio["outdoor"] < -6.0 and room_ratio["indoor"] < -3.0, "room under the hit (fitted to the real decay): outdoor %.1f dB, indoor %.1f dB" % [room_ratio["outdoor"], room_ratio["indoor"]])

	# Louder by speed: at game volume every speed bucket is louder than the one below.
	synth.load_venue("outdoor")
	var last := -999.0
	var rising := true
	var levels := []
	for i in synth.HIT_SPEEDS.size():
		var x := _render(synth._hits["thermo16"][i][0], 0.1)
		var lvl: float = _db(_energy(x, 0, 2205) / 2205.0) + synth.impact_volume_db(synth.HIT_SPEEDS[i])
		levels.append("%.1f" % lvl)
		rising = rising and lvl > last + 1.0
		last = lvl
	_check(rising, "harder hits are louder (50 ms level at game volume: %s dB)" % ", ".join(levels))

	# Far hits: the direct part drops by inverse distance, the hall barely changes.
	_check(synth._distance_drop_db() == 0.0, "no camera: no distance drop")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	var holder := Node3D.new()
	root.add_child(holder)
	synth.reparent(holder)
	holder.global_position = Vector3(0, 0, 3)
	_check(synth._distance_drop_db() == 0.0, "a hit 3 m from the camera plays at full level")
	holder.global_position = Vector3(0, 0, 15)
	var far: float = synth._distance_drop_db()
	_check(absf(far - 6.68) < 0.1, "a hit 15 m away plays %.1f dB quieter, same shape (room drops with it)" % far)
	synth.load_venue("indoor")
	synth._venue = "indoor"
	holder.global_position = Vector3(0, 0, 200)
	_check(synth._distance_drop_db() == synth.FAR_HIT_MAX_DROP_DB, "the drop is capped")

	# Playing: no errors, both parts start, the pitch does not follow speed.
	holder.global_position = Vector3(0, 0, 3)
	synth.on_paddle_hit(2.0, "wood")
	var soft_pitch: float = synth.paddle_hit_player.pitch_scale
	synth.on_paddle_hit(20.0, "nomex")
	_check(absf(synth.paddle_hit_player.pitch_scale - soft_pitch) < 0.03, "hit pitch does not follow speed")
	_check(synth.room_player.playing and synth.paddle_hit_player.playing, "a hit starts its direct and room parts")
	synth.on_paddle_hit(8.0, "no-such-core")
	synth.on_floor_bounce(6.0)
	synth.play_serve_sound(8.0, "thermo_foam")
	var limited := false
	var sfx := AudioServer.get_bus_index("SFX")
	for i in AudioServer.get_bus_effect_count(sfx): limited = limited or AudioServer.get_bus_effect(sfx, i) is AudioEffectHardLimiter
	_check(limited, "the SFX bus has a limiter (louder hits never clip)")
	synth.play_test_paddle_sound(2)
	synth.play_test_court_sound(1)

	holder.free()
	cam.free()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
