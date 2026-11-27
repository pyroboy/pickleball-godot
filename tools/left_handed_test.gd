extends SceneTree
## Left-handed controls (docs/GAME_INTERFACE_UPDATE.md Stage 5; docs/CONTROLS_PLAN.md section 5).
## Loads a doubles match and, at 720x1280 and at a phone 375x667:
## - setting off (gameplay.left_handed false, today): the pad centres, zones, timing caption,
##   CANCEL, shot-button ring and PHOTO / REC / save-rally places equal today's numbers (golden,
##   measured on the base tree before this package);
## - setting on: every one of them mirrored about the deck centre (same y), switched at run time
##   through Settings.set_session_override (the pads and the photo buttons re-lay out);
## - pads, captions, PHOTO / REC / save-rally and the timing caption inside the viewport and the
##   safe area and clear of each other; the pads' touch targets >= 44 pt (PHOTO, CANCEL, REC are
##   under 44 pt today and keep their size: printed as NOTE lines);
## - a press on the left HIT pad starts a charge, a drag toward +x gives a +x flick (the gesture
##   meaning does not change), and the move stick on the right answers (move_right).
## - team colours (video.team_colours) switched at run time: HUD team words, your ring and the
##   accented cards repaint, and setting 0 brings today's colours back.
## --dump prints the measured numbers (used once to take the golden on the base tree).
## Run: godot --headless --path . --fixed-fps 60 -s tools/left_handed_test.gd -- --mobile-runtime

const KEY := "gameplay.left_handed"
const ControlsLesson = preload("res://scripts/ui/controls_lesson.gd")
const PHONE_PT_WIDTH := 375.0
const EPS := 0.01

## Today's numbers (base tree swarm/integration a214c53, setting off, taken with --dump).
const GOLDEN_720 := {"stick": Vector2(138, 1112), "charge": Vector2(568, 1112), "caption": Vector2(468, 866), "cancel": Vector2(632, 818),
	"stick_zone": Rect2(36, 1010, 204, 236), "hit_zone": Rect2(484, 1028, 168, 202),
	"guide0": Vector2(396.64343, 1081.7852), "guide1": Vector2(456.15497, 978.70825), "guide2": Vector2(568, 938),
	"photo": Rect2(588, 921, 78, 78), "rec": Rect2(588, 864, 78, 48), "save": Rect2(368, 864, 211, 48)}
## The canvas stays 720 wide (stretch), so the phone 375x667 window lays out the same canvas numbers.
const GOLDEN := {"720x1280": GOLDEN_720, "375x667": GOLDEN_720}

var _game: Node
var _t := 0.0
var _step := 0
var _wait := 0.0
var _fails := 0
var _checks := 0
var _dump := false
var _sizes := [Vector2i(720, 1280), Vector2i(375, 667)]
var _size_index := 0
var _off: Dictionary = {}

class Driver extends Node:
	var bench
	func _process(delta: float) -> void: bench._tick(delta)

func _initialize() -> void:
	_dump = "--dump" in OS.get_cmdline_user_args() or "--dump" in OS.get_cmdline_args()
	# Doubles, as the title starts it (scripts/game.gd reads the tree meta): rings and accents show.
	set_meta("local_doubles", true)
	_game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	root.add_child.call_deferred(_game)
	var d := Driver.new()
	d.bench = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _settings() -> Node: return root.get_node_or_null("Settings")

func _set_left(on: bool) -> void:
	var s := _settings()
	if s != null and s.has_method("set_session_override"): s.set_session_override(KEY, on)

func _controls(): return _game.mobile_controls
func _tag() -> String: return "%dx%d" % [_sizes[_size_index].x, _sizes[_size_index].y]

## Every place this package moves, in canvas units.
func _measure() -> Dictionary:
	var c = _controls()
	var hud = _game.hud
	var m := {"stick": c._stick_center, "charge": c._charge_center, "caption": c._timing_caption_center, "cancel": c._cancel_center,
		"stick_zone": c.stick_zone, "hit_zone": c.hit_zone, "deck": c._deck_rect, "caption_rect": c._timing_caption_rect,
		"charge_radius": c._charge_radius, "stick_radius": c._stick_radius, "cancel_radius": c._cancel_radius}
	for i in c._guide_nodes.size(): m["guide%d" % i] = c._guide_nodes[i]
	for pair in [["photo", hud._photo_button], ["rec", hud._rec_button], ["save", hud._save_rally_button]]:
		var b: Control = pair[1]
		m[pair[0]] = Rect2(b.global_position, b.size) if b != null else Rect2()
	return m

func _close(a, b) -> bool:
	if a is Vector2: return a.distance_to(b) <= EPS * 10.0
	if a is Rect2: return a.position.distance_to(b.position) <= EPS * 10.0 and a.size.distance_to(b.size) <= EPS * 10.0
	return absf(float(a) - float(b)) <= EPS

func _mirror_x(x: float, deck: Rect2) -> float: return deck.position.x + deck.end.x - x
func _mirror_point(p: Vector2, deck: Rect2) -> Vector2: return Vector2(_mirror_x(p.x, deck), p.y)
func _mirror_rect(r: Rect2, deck: Rect2) -> Rect2: return Rect2(Vector2(_mirror_x(r.end.x, deck), r.position.y), r.size)

func _golden_check(m: Dictionary) -> void:
	var tag := _tag()
	if _dump:
		var keys := ["stick", "charge", "caption", "cancel", "stick_zone", "hit_zone", "guide0", "guide1", "guide2", "photo", "rec", "save"]
		var parts: Array = []
		for k in keys: parts.append("\"%s\": %s" % [k, var_to_str(m[k])])
		print("DUMP %s {%s}" % [tag, ", ".join(parts)])
		return
	var want: Dictionary = GOLDEN.get(tag, {})
	_check(not want.is_empty(), "%s golden exists" % tag)
	for k in want:
		_check(_close(m[k], want[k]), "%s off: %s %s == today %s" % [tag, k, m[k], want[k]])

func _mirror_check(off: Dictionary, on: Dictionary) -> void:
	var tag := _tag()
	var deck: Rect2 = off.deck
	_check(_close(on.deck, deck), "%s deck unchanged" % tag)
	for k in ["stick", "charge", "caption", "cancel", "guide0", "guide1", "guide2"]:
		_check(_close(on[k], _mirror_point(off[k], deck)), "%s on: %s %s mirrors %s" % [tag, k, on[k], off[k]])
	for k in ["stick_zone", "hit_zone"]:
		_check(_close(on[k], _mirror_rect(off[k], deck)), "%s on: %s %s mirrors %s" % [tag, k, on[k], off[k]])
	_check(on.charge.x < deck.get_center().x and on.stick.x > deck.get_center().x, "%s on: HIT on the left, MOVE on the right" % tag)
	# PHOTO / REC sit beside the pad on the other side; clamps may differ, so: mirrored unless clamped.
	_check(on.photo.size == off.photo.size and on.rec.size == off.rec.size, "%s on: PHOTO / REC keep their size" % tag)
	_check(absf(on.photo.position.y - off.photo.position.y) < 0.5 and absf(on.rec.position.y - off.rec.position.y) < 0.5, "%s on: PHOTO / REC keep their height" % tag)
	_check(on.photo.get_center().x < on.charge.x + on.charge_radius and on.photo.position.x <= on.charge.x, "%s on: PHOTO left of the HIT pad (%s, pad %s)" % [tag, on.photo, on.charge])
	_check(on.save.position.x >= on.rec.end.x, "%s on: save-rally to the right of REC" % tag)

## Inside the viewport and safe area, clear of each other, targets >= 44 pt.
func _layout_check(m: Dictionary, label: String) -> void:
	var tag := "%s %s" % [_tag(), label]
	var c = _controls()
	var view: Rect2 = c.get_viewport().get_visible_rect()
	var safe: Rect2 = preload("res://scripts/ui/mobile_layout.gd").safe_rect(c.get_viewport())
	var pt: float = PHONE_PT_WIDTH / view.size.x
	var stick_disc := Rect2(m.stick - Vector2.ONE * m.stick_radius, Vector2.ONE * m.stick_radius * 2.0)
	var hit_disc := Rect2(m.charge - Vector2.ONE * m.charge_radius, Vector2.ONE * m.charge_radius * 2.0)
	var items := {"stick pad": stick_disc, "HIT pad": hit_disc, "stick zone": m.stick_zone, "hit zone": m.hit_zone,
		"timing caption": m.caption_rect, "PHOTO": m.photo, "REC": m.rec, "save-rally": m.save}
	for i in 3: items["shot button %d" % i] = Rect2(m["guide%d" % i] - Vector2.ONE * c._shot_button_radius, Vector2.ONE * c._shot_button_radius * 2.0)
	items["CANCEL"] = Rect2(m.cancel - Vector2.ONE * m.cancel_radius, Vector2.ONE * m.cancel_radius * 2.0)
	for k in items:
		_check(view.grow(0.5).encloses(items[k]), "%s %s inside viewport %s (%s)" % [tag, k, view.size, items[k]])
		_check(safe.grow(0.5).encloses(items[k]), "%s %s inside safe area" % [tag, k])
	var apart := [["stick zone", "hit zone"], ["PHOTO", "REC"], ["REC", "save-rally"], ["PHOTO", "save-rally"], ["PHOTO", "HIT pad"], ["PHOTO", "stick zone"],
		["REC", "stick zone"], ["save-rally", "stick zone"], ["timing caption", "PHOTO"], ["timing caption", "REC"], ["timing caption", "HIT pad"], ["timing caption", "stick zone"]]
	for pair in apart:
		_check(not items[pair[0]].grow(-0.5).intersects(items[pair[1]].grow(-0.5)), "%s %s clear of %s" % [tag, pair[0], pair[1]])
	for k in ["stick pad", "HIT pad", "stick zone", "hit zone"]:
		var r: Rect2 = items[k]
		_check(minf(r.size.x, r.size.y) * pt >= 44.0, "%s %s touch target %.1f pt" % [tag, k, minf(r.size.x, r.size.y) * pt])
	# The timing ring clips at the screen edge on the pad's side and the bottom (both layouts).
	var ts: Rect2 = c._timing_safe
	for radius in [m.charge_radius, c._timing_ring_max, c._timing_ring_max * 1.3]:
		var inside := true
		for angles in [c._timing_arc_angles(radius), c._timing_corner_arc_angles(radius)]:
			if angles.y <= angles.x: continue
			for i in 65:
				var p: Vector2 = m.charge + Vector2.from_angle(lerpf(angles.x, angles.y, float(i) / 64.0)) * radius
				if p.x < ts.position.x - 1.0 or p.x > ts.end.x + 1.0 or p.y > ts.end.y + 1.0: inside = false
		_check(inside, "%s timing ring r=%.0f stays inside the screen edges" % [tag, radius])
	var full: Vector2 = c._timing_arc_angles(m.charge_radius)
	_check(full.y - full.x >= TAU - 0.001, "%s timing ring at the pad is a full circle" % tag)
	# PHOTO (78 units), CANCEL (80) and REC / save-rally (48 tall) are under 44 pt today. Off must
	# stay today's layout, and on keeps the same sizes, so they are reported, not judged here
	# (docs/swarm/packages/s5-accessibility.md, Plan corrections).
	for k in ["PHOTO", "CANCEL", "REC", "save-rally"]:
		var r: Rect2 = items[k]
		print("NOTE  %s %s %.1f pt (today's size)" % [tag, k, minf(r.size.x, r.size.y) * pt])

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const TEAM_KEY := "video.team_colours"
var _accents_before: Dictionary = {}

## accent_color of every card rig that wears an accent: {instance id: colour}.
func _accents() -> Dictionary:
	var out := {}
	for n in _game.find_children("*", "", true, false):
		var sc = n.get_script()
		if sc == null or not str(sc.resource_path).ends_with("pixel_card_rig.gd") or not bool(n.get("_accent_on")): continue
		var mat = n.get("_mat")
		if mat is ShaderMaterial: out[n.get_instance_id()] = mat.get_shader_parameter("accent_color")
	return out

## Your ring's colour (doubles only), else null.
func _ring_colour() -> Variant:
	var cues = _game.get_node_or_null("DoublesIdentityCues")
	if cues == null: return null
	for row in cues.rows:
		if not row.actor.is_ai: return row.material.albedo_color
	return null

func _touch(index: int, at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index; e.position = at; e.pressed = pressed
	_controls()._input(e)

func _drag(index: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index; e.position = at
	_controls()._input(e)

func _tick(delta: float) -> void:
	_t += delta
	if current_scene != _game and is_instance_valid(_game) and _game.is_inside_tree(): current_scene = _game
	if _wait > 0: _wait -= delta; return
	match _step:
		0:
			if _t < 1.5: return
			_set_left(false)
			root.size = _sizes[_size_index]; _wait = 0.4; _step = 1
		1:
			var c = _controls()
			_check(c != null and c.enabled, "%s touch controls on" % _tag())
			if c == null or not c.enabled: _end(); return
			_check(c.get("left_handed") != true, "%s setting off reads off" % _tag())
			# The first placement of the match runs before REC's font is set (REC comes out larger
			# once); place again so the numbers are the settled ones, as after any resize.
			_game.hud._place_photo_button()
			_off = _measure()
			_golden_check(_off)
			if _dump:
				_size_index += 1
				if _size_index >= _sizes.size(): _end(); return
				root.size = _sizes[_size_index]; _wait = 0.4; return
			_layout_check(_off, "off")
			_words_check(false)
			_set_left(true); _wait = 0.3; _step = 2
		2:
			var c = _controls()
			_check(c.left_handed, "%s switching the setting at run time re-lays out" % _tag())
			var on := _measure()
			_mirror_check(_off, on)
			_layout_check(on, "on")
			_words_check(true)
			_step = 3
		3:
			# Gestures (left-handed): HIT on the left, drag +x -> +x flick; the stick on the right moves right.
			var c = _controls()
			if c._blocked() and _t < 60.0: return
			_check(not c._blocked(), "%s controls take touches" % _tag())
			var at: Vector2 = c._charge_center
			_touch(7, at, true)
			_check(c._charge_id == 7, "%s press on the left HIT pad starts a charge" % _tag())
			_drag(7, at + Vector2(c._charge_radius * 0.8, 0.0))
			_touch(7, at + Vector2(c._charge_radius * 0.8, 0.0), false)
			var flick: Dictionary = c.last_flick
			_check(not flick.is_empty() and Vector2(flick.get("dir", Vector2.ZERO)).x > 0.5, "%s drag toward +x gives a +x flick %s" % [_tag(), flick])
			var stick: Vector2 = c._stick_center
			_touch(8, stick, true)
			_drag(8, stick + Vector2(c._stick_radius * 0.8, 0.0))
			_check(c._stick_id == 8 and Input.is_action_pressed("move_right") and not Input.is_action_pressed("move_left"), "%s the move stick answers on the right (move_right)" % _tag())
			_touch(8, stick + Vector2(c._stick_radius * 0.8, 0.0), false)
			_check(c._stick_id == -1 and not Input.is_action_pressed("move_right"), "%s stick release stops moving" % _tag())
			# A press where the HIT pad is today (right side) is no longer a charge: it is the stick.
			_set_left(false); _wait = 0.3; _step = 4
		4:
			var c = _controls()
			_check(not c.left_handed and _close(c._charge_center, _off.charge), "%s switching back restores today's layout" % _tag())
			var back := _measure()
			for k in ["photo", "rec", "save"]: _check(_close(back[k], _off[k]), "%s back: %s %s == %s" % [_tag(), k, back[k], _off[k]])
			_words_check(false)
			_size_index += 1
			if _size_index >= _sizes.size():
				_accents_before = _accents()
				_settings().set_session_override(TEAM_KEY, 1); _wait = 0.2; _step = 5
				return
			root.size = _sizes[_size_index]; _wait = 0.4; _step = 1
		5:
			# Team colours at run time (video.team_colours, visual only): HUD words, your ring, card accents.
			_check(UiTheme.team_colours_mode() == 1, "team colours setting 1 reads 1 in the match")
			var hud = _game.hud
			_check(hud._blue_label.get_theme_color("font_color") == UiTheme.TEAM_TEXT_SAFE[0] and hud._red_label.get_theme_color("font_color") == UiTheme.TEAM_TEXT_SAFE[1], "team words switch to the safe pair")
			_check(hud._board.team_box_colour(0) == UiTheme.TEAM_TEXT_SAFE[0] and hud._board.team_box_colour(1) == UiTheme.TEAM_TEXT_SAFE[1], "LED scoreboard team boxes switch to the safe pair")
			_check(_ring_colour() == UiTheme.TEAM_FILL_SAFE[0], "your ring switches to the safe blue (%s)" % _ring_colour())
			var after := _accents()
			var changed := false
			for k in after: if after[k] != _accents_before.get(k): changed = true
			_check(changed, "accented cards repaint (%d accented)" % after.size())
			_settings().set_session_override(TEAM_KEY, 0); _wait = 0.2; _step = 6
		6:
			var hud = _game.hud
			_check(hud._blue_label.get_theme_color("font_color") == UiTheme.BLUE and hud._red_label.get_theme_color("font_color") == UiTheme.RED, "setting 0: team words back to today's BLUE / RED")
			_check(hud._board.team_box_colour(0) == Color("4eb8ff") and hud._board.team_box_colour(1) == Color("ff6278"), "setting 0: LED scoreboard boxes back to today's 4eb8ff / ff6278")
			_check(_ring_colour() == UiTheme.TEAM_BLUE, "setting 0: your ring back to TEAM_BLUE")
			var back := _accents()
			var same := true
			for k in back: if back[k] != _accents_before.get(k): same = false
			_check(same and not back.is_empty(), "setting 0: card accents back to today's (%d accented)" % back.size())
			_end()

## The words that name a pad's side follow the setting: the phone guide (tap / hold and classic),
## the portrait hint line and the controls lesson's move step. Off = today's words exactly.
const TODAY_GUIDE_SIDE_WORDS := ["Drag the left stick to move", "The left stick still moves you"]
func _words_check(on: bool) -> void:
	var hud = _game.hud
	var tag := "%s %s" % [_tag(), "on" if on else "off"]
	var guide: String = hud._guide_text(true)
	var tap_hold: String = hud._handed_words(hud.GUIDE.controls_phone)
	var classic: String = hud._handed_words(hud.GUIDE.controls_phone_classic)
	if not on:
		_check(tap_hold == hud.GUIDE.controls_phone and classic == hud.GUIDE.controls_phone_classic, "%s: phone guide words are today's exactly" % tag)
		for w in TODAY_GUIDE_SIDE_WORDS: _check(guide.contains(w) or not hud.HumanShotChoice.ENABLED, "%s: guide says '%s'" % [tag, w])
	else:
		for text in [tap_hold, classic, guide]:
			_check(not text.contains("left stick") and not text.contains("right thumb") and not text.contains("right button") and not text.contains("upper-left"), "%s: guide names no right-hand side" % tag)
		_check(tap_hold.contains("Drag the right stick to move") and tap_hold.contains("The right stick still moves you"), "%s: guide puts the stick on the right" % tag)
		_check(classic.contains("Hold the left button") and classic.contains("HIT with your left thumb") and classic.contains("upper-right of HIT"), "%s: classic guide puts HIT on the left" % tag)
	for mode in ["MOVE", "PREPARE", "AIM"]:
		hud.set_aim_state(mode)
		var hint: String = hud._controls_hint.text
		if hud._portrait and hint.contains("stick"):
			_check(hint.contains("right stick" if on else "left stick") and not hint.contains("left stick" if on else "right stick"), "%s: %s hint '%s' names the stick's side" % [tag, mode, hint])
	hud.set_aim_state("MOVE")
	var lesson = ControlsLesson.new()
	root.add_child(lesson)   # not set up: only its words are read
	var words: Array = lesson.prompt_words("move")
	_check(words == ([ControlsLesson.WORDS.move_left_handed, ControlsLesson.WORDS.move_hint_left_handed] if on else [ControlsLesson.WORDS.move, ControlsLesson.WORDS.move_hint]), "%s: lesson move words %s" % [tag, words])
	_check(lesson.prompt_words("tap") == [ControlsLesson.WORDS.tap, ControlsLesson.WORDS.tap_hint], "%s: other lesson steps unchanged" % tag)
	lesson.free()

func _end() -> void:
	var s := _settings()
	# Left as an in-memory override set to off (never saved): clearing a key that Settings has
	# no default for yet (s5-foundation adds it) would log an error.
	if s != null and s.has_method("set_session_override"):
		s.set_session_override(KEY, false)
		s.set_session_override(TEAM_KEY, 0)
	print("left_handed_test: %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
