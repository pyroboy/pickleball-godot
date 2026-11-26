extends VBoxContainer
## Phone Pose Studio "Shot" tab (docs/SHOT_STYLES_PLAN.md): the trigger and the ball effect of a
## shot style pose (ids 30-69), as touch controls. Every change goes through PoseStudio.set_field,
## so undo, the unsaved dot and Save work as for any other field. Shown only for style poses.
const Ui = preload("res://scripts/ui/game_ui_theme.gd")
const Fields = preload("res://scripts/ui/mobile_pose_fields.gd")
const ShotStyle = preload("res://scripts/shot_style.gd")
const FONT := 28
const SMALL := 23
const TAP := 80          # 44 pt touch target (720-wide canvas)
const STEP_W := 84

var studio
var _syncing := false
var _summary: Label
var _sliders: Dictionary = {}   # field -> [HSlider, value Label, descriptor]
var _options: Dictionary = {}   # field -> [buttons]
var _body: VBoxContainer
var _empty: Label

## Short labels for this screen (the editor's own field list keeps its long ones).
const SLIDER_ROWS := [
	["head", "BALL EFFECT"],
	["style_effect_strength", "Effect strength", "0 = none · 1 = as set · 2 = double"],
	["option", "style_spin", "Spin", ["Keep", "Flat", "Topspin", "Slice"]],
	["style_spin_amount", "Spin amount", "x the usual spin"],
	["style_speed", "Speed", "- softer · + harder"],
	["style_arc", "Trajectory", "- flatter · + higher (not on tap shots)"],
	["head", "WHEN IT PLAYS"],
	["option", "style_trigger", "Trigger", ["On", "Off"]],
	["option", "style_kind", "Shot", ["Any", "Soft", "Hard", "Return", "Lob", "Pressure lob", "Smash", "Poach", "Body ball"]],
	["option", "style_air", "Ball", ["Any", "Volley", "After bounce"]],
	["option", "style_zone", "Court", ["Any", "Kitchen", "Mid", "Back", "Off kitchen", "Outside post"]],
	["option", "style_side", "Met at", ["Any", "Paddle side", "Backhand", "Body"]],
	["style_height_min", "Contact height from (m)", "ankle 0.1 · knee 0.5 · waist 1.0 · chest 1.3 · head 1.65"],
	["style_height_max", "Contact height to (m)", ""],
	["style_pace_min", "Incoming speed from (m/s)", "dink about 4 · drive about 12"],
	["style_pace_max", "Incoming speed to (m/s)", ""],
	["style_charge_min", "Hold from", "0 = tap · 1 = full hold"],
	["style_charge_max", "Hold to", ""],
	["style_aim_wide_min", "Aimed this far from centre (m)", "0 = any"],
	["option", "style_favoured_by", "Favoured by", ["Nobody", "Roller", "Slicer", "Plain", "Banger", "Trickster", "Poacher", "Lobber"]],
	["option", "style_only_favoured", "Who may play it", ["Anyone", "Only that trait"]],
	["style_priority", "Priority", "the highest fitting style plays"],
	["option", "style_contact_body", "Body carried over", ["Wind-up + Finish", "Also at contact"]],
]
## from-field -> to-field: the pair is kept in order (from <= to).
const RANGES := {"style_height_min": "style_height_max", "style_pace_min": "style_pace_max", "style_charge_min": "style_charge_max"}

func build(owner_studio) -> void:
	studio = owner_studio
	add_theme_constant_override("separation", 10)
	_empty = _label("Pick a \"Style: ...\" pose from the pose list to edit its trigger and ball effect.", SMALL, Ui.MUTED)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_empty)
	_body = VBoxContainer.new(); _body.add_theme_constant_override("separation", 10); add_child(_body)
	_summary = _label("", SMALL, Ui.INK); _summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _summary.name = "ShotSummary"
	_body.add_child(_summary)
	var descriptors: Dictionary = {}
	for d in Fields.style_fields(): descriptors[d.field] = d
	for row in SLIDER_ROWS:
		if row[0] == "head":
			_body.add_child(_label(str(row[1]), SMALL, Ui.MUTED))
		elif row[0] == "option":
			_add_option(str(row[1]), str(row[2]), row[3])
		elif descriptors.has(row[0]):
			_add_slider(descriptors[row[0]], str(row[1]), str(row[2]))
	_build_tester()

# ------------------------------------------------------------------ situation tester
## "Who plays it": set a situation and see which style answers it and which ones lose on
## priority. Reads the working copies' triggers through the pose library, so it shows what the
## game would do with what is saved or being edited in the library. Nothing here is saved.
var _test := {"kind": 1, "air": 0, "zone": 1, "side": 1, "h": 0.5, "pace": 5.0, "charge": 0.3, "trait": 0}
var _test_result: Label
var _test_ctl: Dictionary = {}
const TEST_KINDS := [["Soft", 1], ["Hard", 2], ["Return", 3], ["Lob", 4], ["Pressure lob", 5], ["Smash", 6], ["Poach", 7], ["Body ball", 8]]
const TEST_TRAITS := ["All-round", "Roller", "Slicer", "Plain", "Banger", "Trickster", "Poacher", "Lobber"]

func _build_tester() -> void:
	_body.add_child(_label("WHO PLAYS IT · try a situation (nothing here is saved)", SMALL, Ui.MUTED))
	_test_result = _label("", SMALL, Ui.ACCENT); _test_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _test_result.name = "TesterResult"
	_body.add_child(_test_result)
	var kinds: Array = []
	for k in TEST_KINDS: kinds.append(k[0])
	_test_options("kind", "Shot", kinds, func(i): _test.kind = int(TEST_KINDS[i][1]))
	_test_options("air", "Ball", ["After bounce", "Volley"], func(i): _test.air = i)
	_test_options("zone", "Court", ["Kitchen", "Mid", "Back", "Outside post"], func(i): _test.zone = i + 1)
	_test_options("side", "Met at", ["Paddle side", "Backhand", "Body"], func(i): _test.side = i + 1)
	_test_options("trait", "Player", TEST_TRAITS, func(i): _test.trait = i)
	_test_slider("h", "Contact height (m)", 0.0, 2.5, 0.05)
	_test_slider("pace", "Incoming speed (m/s)", 0.0, 20.0, 0.5)
	_test_slider("charge", "Hold", 0.0, 1.0, 0.05)

func _test_options(id: String, title: String, items: Array, apply: Callable) -> void:
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 4); box.name = "Test_" + id
	box.add_child(_label(title, SMALL))
	var flow := HFlowContainer.new(); flow.add_theme_constant_override("h_separation", 8); flow.add_theme_constant_override("v_separation", 8)
	var buttons: Array = []
	for i in items.size():
		var b := Button.new(); b.text = str(items[i]); b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, TAP - 12); b.add_theme_font_size_override("font_size", SMALL)
		b.pressed.connect(func():
			apply.call(i)
			for j in buttons.size(): _tint(buttons[j], j == i)
			_run_test())
		buttons.append(b); flow.add_child(b)
	box.add_child(flow); _body.add_child(box)
	_test_ctl[id] = buttons

func _test_slider(id: String, title: String, lo: float, hi: float, step: float) -> void:
	var box := VBoxContainer.new(); box.name = "Test_" + id
	var head := HBoxContainer.new()
	var name_l := _label(title, SMALL); name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(name_l)
	var value_l := _label("", FONT, Ui.ACCENT); head.add_child(value_l)
	box.add_child(head)
	var slider := HSlider.new(); slider.min_value = lo; slider.max_value = hi; slider.step = step
	slider.custom_minimum_size.y = TAP; slider.focus_mode = Control.FOCUS_NONE; slider.value = float(_test[id])
	value_l.text = "%.2f" % slider.value
	slider.value_changed.connect(func(v):
		_test[id] = v
		value_l.text = "%.2f" % v
		_run_test())
	box.add_child(slider); _body.add_child(box)
	_test_ctl[id] = slider

func _run_test() -> void:
	if _test_result == null: return
	var outside: bool = int(_test.zone) == 4
	var zone: int = 3 if outside else int(_test.zone)
	var Traits = preload("res://scripts/player_traits.gd")
	var ranked: Array = ShotStyle.candidates(int(_test.kind), int(_test.air) == 1, zone, int(_test.side), outside,
		float(_test.h), float(_test.pace), float(_test.charge), 0.0, Traits.bit(int(_test.trait)))
	if ranked.is_empty():
		_test_result.text = "No style fits: the contact pose's own swing plays."
		return
	var parts: PackedStringArray = []
	for i in mini(ranked.size(), 4):
		parts.append("%s (%d)" % [ShotStyle.display(str(ranked[i][0])), int(ranked[i][1])])
	var mine: String = ""
	if studio != null and is_style_key(str(studio.key)):
		var id: int = int(str(studio.key).substr(1))
		var place := -1
		for i in ranked.size():
			if int(ShotStyle.STYLES[ranked[i][0]][0]) == id: place = i
		mine = "  This pose: " + ("plays." if place == 0 else ("fits, but loses on priority." if place > 0 else "does not fit this situation."))
	_test_result.text = "Plays: " + parts[0] + ((" · then " + ", ".join(parts.slice(1))) if parts.size() > 1 else "") + mine

## Is this pose a shot style (its trigger / effect fields are read in play)?
static func is_style_key(key: String) -> bool:
	return key.begins_with("s") and key.substr(1).is_valid_int() and int(key.substr(1)) >= 30 and int(key.substr(1)) < 70

func available() -> bool:
	return studio != null and is_style_key(str(studio.key))

func refresh() -> void:
	var on: bool = available() and studio.engine != null and studio.engine._current != null
	_empty.visible = not on
	_body.visible = on
	if not on: return
	var def = studio.engine._current
	_syncing = true
	_summary.text = ShotStyle.describe(def) + "\nThe Contact key is not used in play: contact comes from the pose the ball picks. Shape Wind-up and Finish."
	for field in _sliders:
		var s: HSlider = _sliders[field][0]
		s.value = float(def.get(field))
		_sliders[field][1].text = _format(_sliders[field][2], s.value)
	for field in _options:
		var value: int = int(def.get(field))
		var buttons: Array = _options[field]
		for i in buttons.size(): _tint(buttons[i], i == value)
	_syncing = false
	for id in ["kind", "air", "zone", "side", "trait"]:
		var chosen: int = int(_test[id]) - (1 if id in ["zone", "side"] else 0)
		if id == "kind":
			for i in TEST_KINDS.size():
				if int(TEST_KINDS[i][1]) == int(_test.kind): chosen = i
		var buttons: Array = _test_ctl.get(id, [])
		for j in buttons.size(): _tint(buttons[j], j == chosen)
	_run_test()

func _format(d: Dictionary, value: float) -> String:
	return ("%d" % int(round(value))) if float(d.step) >= 1.0 else (("%.1f" % value) if float(d.step) >= 0.1 else ("%.2f" % value))

func _label(text: String, size_px := FONT, color := Ui.INK) -> Label:
	var l := Label.new(); l.text = text
	l.add_theme_font_size_override("font_size", size_px); l.add_theme_color_override("font_color", color)
	return l

## Selected = filled, like the studio's tabs and stage keys.
func _tint(b: Button, on: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Ui.ACCENT if on else Ui.SURFACE; box.border_color = Ui.ACCENT if on else Ui.BORDER
	box.set_border_width_all(2); box.set_corner_radius_all(16)
	box.content_margin_left = 18; box.content_margin_right = 18
	for st in ["normal", "hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(st, box)
	var ink: Color = Ui.PANEL if on else Ui.INK
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, ink)

func _write(field: String, value) -> void:
	if _syncing or studio == null: return
	studio.set_field(field, null, value)
	# Keep a from / to pair in order by moving the other end along.
	var def = studio.engine._current
	if RANGES.has(field) and float(def.get(RANGES[field])) < float(def.get(field)):
		studio.set_field(RANGES[field], null, float(def.get(field)))
	for low in RANGES:
		if RANGES[low] == field and float(def.get(low)) > float(def.get(field)):
			studio.set_field(low, null, float(def.get(field)))
	refresh()

func _add_slider(d: Dictionary, title: String, hint: String) -> void:
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 2); box.name = "Row_" + str(d.field)
	var head := HBoxContainer.new()
	var name_l := _label(title, SMALL); name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; head.add_child(name_l)
	var value_l := _label("", FONT, Ui.ACCENT); value_l.name = "Value"; head.add_child(value_l)
	box.add_child(head)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 8)
	var slider := HSlider.new(); slider.name = "Slider"
	slider.min_value = float(d.min); slider.max_value = float(d.max); slider.step = float(d.step)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL; slider.custom_minimum_size.y = TAP
	slider.focus_mode = Control.FOCUS_NONE
	# One undo step per drag, not one per tick of the slider.
	slider.drag_started.connect(func(): if studio != null: studio.begin_edit(title))
	slider.drag_ended.connect(func(_changed): if studio != null: studio.end_edit())
	slider.value_changed.connect(func(v): _write(str(d.field), v))
	var minus := _step_button("−", slider, -1.0)
	var plus := _step_button("+", slider, 1.0)
	row.add_child(minus); row.add_child(slider); row.add_child(plus)
	box.add_child(row)
	if hint != "": box.add_child(_label(hint, 20, Ui.MUTED))
	_body.add_child(box)
	_sliders[str(d.field)] = [slider, value_l, d]

func _step_button(text: String, slider: HSlider, dir: float) -> Button:
	var b := Button.new(); b.text = text; b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(STEP_W, TAP)
	b.pressed.connect(func(): slider.value = clampf(slider.value + dir * slider.step, slider.min_value, slider.max_value))
	return b

func _add_option(field: String, title: String, items: Array) -> void:
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 4); box.name = "Row_" + field
	box.add_child(_label(title, SMALL))
	var flow := HFlowContainer.new(); flow.add_theme_constant_override("h_separation", 8); flow.add_theme_constant_override("v_separation", 8)
	var buttons: Array = []
	for i in items.size():
		var b := Button.new(); b.text = str(items[i]); b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, TAP - 12)
		b.add_theme_font_size_override("font_size", SMALL)
		b.pressed.connect(_write.bind(field, i))
		buttons.append(b); flow.add_child(b)
	box.add_child(flow)
	_body.add_child(box)
	_options[field] = buttons
