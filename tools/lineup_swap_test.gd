extends SceneTree
## CHECK 2 (docs/GAME_INTERFACE_UPDATE.md Stage 2): change all four players between games
## without the loading step. Loads scenes/game.tscn as doubles with tree meta
## "open_play_lineup" = lineup A, waits for the first serve, ends the match through the
## ledger and the real rally path, then game.start_next_game(lineup B / A ...) five times:
## same game instance, styles / looks / names / format applied, 0-0, four card rigs, no node
## leak, and a serve and a rally with paddle hits after every swap. Prints the timings.
## Runs under RuntimePolicy.autoplay (all four seats AI, no play log), never writes user://.
## Run: godot --headless --path . --fixed-fps 60 -s tools/lineup_swap_test.gd -- --mobile-runtime

const MatchFormat = preload("res://scripts/match_format.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const SWAPS := 5

const LINEUP_A := {"format": 1, "actors": {
	1: {"id": "dex", "name": "Dex", "look": "bruiser", "style": 1},
	2: {"id": "mila", "name": "Mila", "look": "ace", "style": 2},
	3: {"id": "rio", "name": "Rio", "look": "speedster", "style": 3}}}
const LINEUP_B := {"format": 2, "actors": {
	1: {"id": "nana", "name": "Nana", "look": "veteran", "style": 4},
	2: {"id": "kit", "name": "Kit", "look": "rookie", "style": 0},
	3: {"id": "bo", "name": "Bo", "look": "power", "style": 2}}}

var _fails := 0
var _checks := 0
var _game: Node
var _hits := 0
var _serves := 0
var _rally_ends := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT)

func _rigs() -> Array:
	var out: Array = []
	for c in _game.get_children():
		if str(c.name).begins_with("PixelCards_") and not c.is_queued_for_deletion(): out.append(c)
	return out

func _rig_of(actor) -> Node:
	return _game.get_node_or_null("PixelCards_%d" % actor.get_instance_id())

func _count_nodes(n: Node) -> int:
	var total := 1
	for c in n.get_children(): total += _count_nodes(c)
	return total

func _wait_frames(n: int) -> void:
	for i in n: await process_frame

## Waits until the next serve leaves the hand (or times out).
func _wait_serve(max_frames: int) -> bool:
	var before := _serves
	for i in max_frames:
		await process_frame
		if _serves > before: return true
	return false

## Ends the match through the ledger: the serving team stands one point from the target,
## then wins the live rally through the real scorer.
func _force_match_over() -> bool:
	var ds = _game.doubles_state
	for i in 60 * 60:
		await process_frame
		if _game.match_over: return true
		if _game.game_state == _game.GameState.PLAYING and _game.rally_scorer.get("_active") == true:
			var t: int = int(ds.serving_team)
			ds.scores[t] = int(ds.target_score) - 1
			ds.scores[1 - t] = 0
			ds.ends_changed = true
			_game.rally_scorer._emit({"valid": false, "winner": t, "reason": "OUT_OF_BOUNDS", "detail": "lineup swap test"})
			for k in 30:
				await process_frame
				if _game.match_over: return true
	return _game.match_over

## After a swap: a serve, then natural play until a rally that had paddle hits after its serve.
func _rally_with_hits() -> bool:
	for attempt in 6:
		if not await _wait_serve(60 * 30): return false
		var hits_at_serve := _hits
		var ends := _rally_ends
		for i in 60 * 40:
			await process_frame
			if _rally_ends > ends: break
		if _hits - hits_at_serve >= 1: return true
	return false

func _applied(l: Dictionary, tag: String) -> void:
	var looks_ok := true
	var styles_ok := true
	var names_ok := true
	var tags: Array = []
	for actor_id in [1, 2, 3]:
		var entry: Dictionary = l.actors[actor_id]
		var actor = _game.get_player_by_actor_id(actor_id)
		var rig := _rig_of(actor)
		if rig == null or str(rig.get_meta("sprite_profile", "")) != str(entry.look): looks_ok = false
		if int(actor.ai_brain.playing_style_id) != int(entry.style): styles_ok = false
		if _game.actor_label(actor) != str(entry.name): names_ok = false
	for row in _game.identity_cues.rows:
		tags.append(row.names[0])
	for actor_id in [1, 2, 3]:
		if not tags.has(str(l.actors[actor_id].name).to_upper()): names_ok = false
	_check(looks_ok, "%s: looks applied (rig sprite_profile)" % tag)
	_check(styles_ok, "%s: styles applied" % tag)
	_check(names_ok, "%s: names applied (labels and tags %s)" % [tag, str(tags)])
	_check(int(_game.match_format_id) == int(l.format) and int(_game.doubles_state.target_score) == MatchFormat.target(int(l.format)) and bool(_game.doubles_state.rally_scoring) == MatchFormat.rally_scoring(int(l.format)), "%s: format %d applied" % [tag, int(l.format)])

func _run() -> void:
	var was_autoplay: bool = RuntimePolicy.autoplay
	RuntimePolicy.autoplay = true
	MatchFormat.override = -1
	set_meta("local_doubles", true)
	set_meta("open_play_lineup", LINEUP_A.duplicate(true))
	var t_load := Time.get_ticks_usec()
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	current_scene = _game
	_game.game_serve.serve_launched.connect(func(_t): _serves += 1)
	_game.ball.hit_by_paddle.connect(func(_n): _hits += 1)
	_game.rally_scorer.rally_ended.connect(func(_w, _r, _d): _rally_ends += 1)
	var first_serve := await _wait_serve(60 * 30)
	var cold_ms := (Time.get_ticks_usec() - t_load) / 1000.0
	_check(first_serve, "first serve after a cold load")
	_check(bool(_game.open_play_active) and not has_meta("open_play_lineup"), "open play on, tree meta consumed")
	_check((_game.open_play_node == null) == (not ResourceLoader.exists("res://scripts/open_play/open_play_match.gd")), "no OpenPlay node without scripts/open_play/open_play_match.gd" if not ResourceLoader.exists("res://scripts/open_play/open_play_match.gd") else "OpenPlay node present")
	_applied(LINEUP_A, "lineup A at load")
	_check(_rigs().size() == 4, "four card rigs at load")
	var instance_id: int = _game.get_instance_id()
	var swap_usec: Array = []
	var worst_ms: Array = []
	var node_counts: Array = []
	var objects: Array = []
	for i in SWAPS:
		var l: Dictionary = (LINEUP_B if i % 2 == 0 else LINEUP_A).duplicate(true)
		var tag := "swap %d" % (i + 1)
		_check(await _force_match_over(), "%s: match over through the ledger" % tag)
		var refused: bool = not _game.start_next_game({"actors": {}})
		_check(refused, "%s: an invalid lineup is refused" % tag)
		var began := Time.get_ticks_usec()
		var ok: bool = _game.start_next_game(l)
		swap_usec.append(Time.get_ticks_usec() - began)
		_check(ok, "%s: start_next_game accepted" % tag)
		_check(is_instance_valid(_game) and _game.get_instance_id() == instance_id and current_scene == _game, "%s: same game instance, no scene change" % tag)
		_check(_game.score_left == 0 and _game.score_right == 0 and not _game.match_over, "%s: score 0-0" % tag)
		# Worst frame in the 60 frames after the swap.
		var worst := 0.0
		var last := Time.get_ticks_usec()
		for f in 60:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
		worst_ms.append(worst)
		_check(_rigs().size() == 4, "%s: exactly four PixelCards_* rigs (%d)" % [tag, _rigs().size()])
		_applied(l, tag)
		node_counts.append(_count_nodes(_game))
		objects.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		_check(await _rally_with_hits(), "%s: a serve and a rally with paddle hits follow" % tag)
		_check(_game.match_over or not _game.start_next_game(l), "%s: no swap in the middle of a game" % tag)
	# No leak: the scene's node count after each swap's settle stays flat.
	var spread: int = int(node_counts.max()) - int(node_counts.min())
	_check(spread <= 4, "node count stable over %d swaps %s" % [SWAPS, str(node_counts)])
	var mean := 0.0
	for u in swap_usec: mean += float(u)
	mean /= maxf(1.0, swap_usec.size())
	print("CHECK2 cold_load_ms=%.1f swap_usec_mean=%.0f swap_usec_max=%d worst_frame_ms_after_swap=%s node_counts=%s objects=%s" % [cold_ms, mean, int(swap_usec.max()), str(worst_ms.map(func(x): return snappedf(x, 0.1))), str(node_counts), str(objects)])
	_game.queue_free()
	await process_frame
	await process_frame
	remove_meta("local_doubles")
	RuntimePolicy.autoplay = was_autoplay
	print("%d/%d checks passed" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)
