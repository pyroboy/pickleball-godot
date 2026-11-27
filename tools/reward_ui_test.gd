extends SceneTree
## Headless check of the Stage 4 interface parts (docs/GAME_INTERFACE_UPDATE.md rules 7 and 9, the
## tab bar): reward toasts, the full-screen reward pop-up, the red badge and the tab bar, each at
## 720x1280 and a 375x667 pt phone, on a plain SceneTree (no game scene).
## Toasts: only small rewards, one at a time, inside the safe area below the top bar, never take
## input (a tap through the toast reaches the button under it), stop while the tree is paused, free
## themselves. Pop-up: actions inside the viewport and safe area, Nice docked at the bottom and
## lime, >= 44 pt, text >= 14 pt, the tier word, Nice closes, the second action emits, queue shows
## two bigs in order. Red dot: text present, inside the target, clear of its caption, idempotent,
## clear removes it. Tab bar: three equal targets >= 44 pt, selection shown by plate + underline +
## ink (more than colour), taps emit the ids, dots through the red dot.
## Writes nothing to disk.
## Run: godot --headless --path . --fixed-fps 60 -s tools/reward_ui_test.gd -- --mobile-runtime

const UiTheme := preload("res://scripts/ui/game_ui_theme.gd")
const Layout := preload("res://scripts/ui/mobile_layout.gd")
const CourtBoard := preload("res://scripts/ui/court_board.gd")
const RewardToast := preload("res://scripts/ui/reward_toast.gd")
const RewardPopup := preload("res://scripts/ui/reward_popup.gd")
const RedDot := preload("res://scripts/ui/red_dot.gd")
const TabStrip := preload("res://scripts/ui/tab_bar.gd")
const SIZES := [Vector2i(720, 1280), Vector2i(375, 667)]
const PHONE_PT_WIDTH := 375.0
const FILES := ["res://scripts/ui/reward_toast.gd", "res://scripts/ui/reward_popup.gd",
	"res://scripts/ui/red_dot.gd", "res://scripts/ui/tab_bar.gd"]

var _fails := 0
var _checks := 0
var _frames := 0


class Driver extends Node:
	var test
	func _process(_d: float) -> void: test._frames += 1


func _initialize() -> void:
	var d := Driver.new()
	d.test = self
	d.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child.call_deferred(d)
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)


func _wait(n: int) -> void:
	var target := _frames + n
	while _frames < target:
		await process_frame


func _pt(units: float, view: Rect2) -> float:
	return units * PHONE_PT_WIDTH / view.size.x


func _visible(node: Node, cls: String, out: Array) -> Array:
	for c in node.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible: continue
		if c.is_class(cls): out.append(c)
		_visible(c, cls, out)
	return out


func _all(node: Node, cls: String, out: Array) -> Array:
	for c in node.get_children():
		if c.is_class(cls): out.append(c)
		_all(c, cls, out)
	return out


func _tap(c: Control) -> void:
	await _tap_at(c.get_global_rect().get_center())


func _tap_at(at: Vector2) -> void:
	var screen := root.get_final_transform() * at
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = screen
		e.global_position = screen
		root.push_input(e)
		await _wait(1)


func _text_checks(tag: String, node: Node, view: Rect2) -> void:
	var pixel := UiTheme.pixel_font()
	var smallest := 999.0
	var bad_font: Array = []
	for l: Label in _visible(node, "Label", []):
		if l.text.is_empty(): continue
		var font := l.get_theme_font("font")
		if font == pixel and not l.has_meta("pixel_px"): bad_font.append(l.text)
		if font != pixel: smallest = minf(smallest, _pt(float(l.get_theme_font_size("font_size")), view))
	_check(bad_font.is_empty(), "%s pixel font on headings only %s" % [tag, bad_font])
	_check(smallest >= 14.0, "%s body text >= 14 pt (smallest %.1f pt)" % [tag, smallest])


func _action_checks(tag: String, buttons: Array, view: Rect2, safe: Rect2) -> void:
	for b: Button in buttons:
		var r := b.get_global_rect()
		_check(view.grow(0.5).encloses(r) and safe.grow(0.5).encloses(r),
			"%s '%s' inside viewport and safe area %s" % [tag, b.name, r])
		_check(_pt(r.size.y, view) >= 44.0 and _pt(r.size.x, view) >= 44.0,
			"%s '%s' touch target %.1f x %.1f pt" % [tag, b.name, _pt(r.size.x, view), _pt(r.size.y, view)])
		if b.text != "":
			var font := b.get_theme_font("font")
			var w := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			var box := b.get_theme_stylebox("normal")
			_check(w <= r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) + 0.5,
				"%s '%s' caption fits (%.0f of %.0f)" % [tag, b.text, w, r.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)])


func _reward(kind: String, id: String, big: bool, tier := 0) -> Dictionary:
	return {"kind": kind, "id": id, "big": big, "title": id.to_upper().replace("_", " "),
		"line": "You earned %s on this court." % id.replace("_", " "), "tier": tier}


# --- Toasts -----------------------------------------------------------------------------------

func _toast_case(size: Vector2i) -> void:
	var tag := "toast %dx%d" % [size.x, size.y]
	var view := root.get_visible_rect()
	var safe := Layout.safe_rect(root)
	var s := CourtBoard.scale_of(view.size)
	# A full-screen button under the toast: taps through the toast must reach it.
	var under := Button.new()
	under.name = "Under"
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(under)
	var under_n := [0]
	under.pressed.connect(func() -> void: under_n[0] += 1)
	var host := Node.new()
	host.name = "ToastHost"
	root.add_child(host)
	var a := _reward("xp", "first_win_bonus", false)
	var b := _reward("level", "level_3", true)
	var c := _reward("badge", "rally_10_bronze", false, 1)
	var layer: Node = RewardToast.show_rewards(host, [a, b, c, "junk"])
	_check(layer != null and layer is CanvasLayer, "%s show_rewards returns a layer" % tag)
	_check(RewardToast.show_rewards(host, [b]) == null, "%s only big rewards: no toast layer" % tag)
	_check(layer.layer > 95 and layer.layer < 100, "%s layer %d above open play (95), below the pause menu (100)" % [tag, layer.layer])
	var shown: Array = (layer.rewards as Array).map(func(r): return r.id)
	_check(shown == ["first_win_bonus", "rally_10_bronze"], "%s only the small rewards queued %s" % [tag, shown])
	await _wait(20)
	_check(layer.current().get("id", "") == "first_win_bonus", "%s first toast shows the first small reward" % tag)
	var plates := _all(layer, "PanelContainer", [])
	_check(plates.size() == 1, "%s one toast at a time (%d plates)" % [tag, plates.size()])
	var plate: Control = layer._plate
	var r := plate.get_global_rect()
	_check(view.grow(0.5).encloses(r) and safe.grow(0.5).encloses(r), "%s toast inside viewport and safe area %s" % [tag, r])
	var bar_bottom := safe.position.y + (24.0 + 112.0) * s
	_check(r.position.y >= bar_bottom - 0.5, "%s toast below the top bar (top %.0f, bar ends %.0f)" % [tag, r.position.y, bar_bottom])
	_check(r.position.y <= safe.position.y + safe.size.y * 0.3, "%s toast near the top (%.0f)" % [tag, r.position.y])
	var inside: Array = []
	for ch: Control in _visible(plate, "Control", []):
		if not r.grow(0.5).encloses(ch.get_global_rect()): inside.append(str(ch.name))
	_check(inside.is_empty(), "%s toast text inside its plate %s" % [tag, inside])
	_check((plate.get_theme_stylebox("panel") as StyleBoxFlat).border_color == UiTheme.GOLD, "%s gold frame" % tag)
	_check(_all(layer, "Button", []).is_empty(), "%s toast has no button" % tag)
	var grabbing: Array = []
	for ch: Control in _all(layer, "Control", []):
		if ch.mouse_filter != Control.MOUSE_FILTER_IGNORE: grabbing.append(str(ch.name))
	_check(grabbing.is_empty(), "%s every toast Control ignores input %s" % [tag, grabbing])
	_check((layer._title as Label).text == a.title and (layer._line as Label).text == a.line, "%s title and line shown" % tag)
	_text_checks(tag, layer, view)
	await _tap_at(r.get_center())
	_check(under_n[0] == 1, "%s a tap on the toast reaches the screen under it (%d)" % [tag, under_n[0]])
	# Pause mid-toast: its time does not advance, the same toast stays.
	await _wait(10)
	paused = true
	await _wait(2)
	var e0: float = layer.elapsed()
	var alpha0: float = plate.modulate.a
	await _wait(90)
	_check(is_equal_approx(layer.elapsed(), e0) and layer.current().get("id", "") == "first_win_bonus" and is_equal_approx(plate.modulate.a, alpha0),
		"%s paused 1.5 s: toast time stays at %.2f s (now %.2f), same toast" % [tag, e0, layer.elapsed()])
	paused = false
	# Follow the rest: one at a time, in order, then the layer frees itself.
	var order: Array = ["first_win_bonus"]
	var start := _frames
	var max_plates := 1
	while is_instance_valid(layer) and _frames - start < 600:
		var id: String = layer.current().get("id", "")
		if id != "" and id != order[-1]: order.append(id)
		max_plates = maxi(max_plates, _all(layer, "PanelContainer", []).size())
		await _wait(1)
	var secs := float(_frames - start) / 60.0
	_check(not is_instance_valid(layer), "%s layer frees itself when done (%.2f s after the pause)" % [tag, secs])
	_check(order == ["first_win_bonus", "rally_10_bronze"] and max_plates == 1, "%s shown in order, one at a time %s" % [tag, order])
	_check(secs > 2.0 and secs < 4.0, "%s about 2 s per toast (%.2f s for the rest of the first and the second)" % [tag, secs])
	# A second batch while a layer runs joins its queue (never two toasts at once).
	var l1: Node = RewardToast.show_rewards(host, [a])
	var l2: Node = RewardToast.show_rewards(host, [c])
	_check(l1 == l2 and (l1.rewards as Array).size() == 2, "%s a second batch joins the running layer" % tag)
	host.queue_free()
	under.queue_free()
	await _wait(2)


# --- Pop-up -----------------------------------------------------------------------------------

func _popup_case(size: Vector2i) -> void:
	var tag := "popup %dx%d" % [size.x, size.y]
	var view := root.get_visible_rect()
	var safe := Layout.safe_rect(root)
	var gold := _reward("badge", "long_rally", true, 3)
	var pop: Control = RewardPopup.new()
	pop.setup(gold, {"action_caption": "See shot", "action_id": "roll_dink"})
	root.add_child(pop)
	await _wait(5)
	var buttons := _visible(pop, "Button", [])
	_check(buttons.size() == 2, "%s two actions (Nice and the quiet one), found %d" % [tag, buttons.size()])
	_action_checks(tag, buttons, view, safe)
	var nice: Button = pop._nice
	var act: Button = pop._action
	var nr := nice.get_global_rect()
	_check(nice.text == RewardPopup.WORDS.nice, "%s main action says '%s'" % [tag, nice.text])
	_check(nr.end.y >= safe.end.y - safe.size.y * 0.15 and nr.position.y >= act.get_global_rect().end.y,
		"%s Nice docked at the bottom, the quiet action above it (Nice ends %.0f of %.0f)" % [tag, nr.end.y, safe.end.y])
	_check((nice.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == UiTheme.ACCENT, "%s Nice is the lime main action" % tag)
	_check((act.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.a < 0.5, "%s the second action is quiet" % tag)
	_check((pop._title as Label).text == gold.title and (pop._title as Label).get_theme_font("font") == UiTheme.pixel_font(),
		"%s big title in the pixel font" % tag)
	_check((pop._title as Label).get_theme_font_size("font_size") > (pop._eyebrow as Label).get_theme_font_size("font_size"), "%s title bigger than the eyebrow" % tag)
	_check((pop._tier as Label).visible and (pop._tier as Label).text.contains("Gold"), "%s tier word '%s'" % [tag, (pop._tier as Label).text])
	_check((pop._eyebrow as Label).text == RewardPopup.WORDS.kinds.badge, "%s says what it is: '%s'" % [tag, (pop._eyebrow as Label).text])
	_check(RewardPopup.kind_word("level_up") == "LEVEL UP", "%s ProgressBook's level_up kind reads LEVEL UP" % tag)
	_check(RewardPopup.kind_word("shot_tier") != RewardPopup.WORDS.kind_fallback, "%s a gold shot tier names its kind" % tag)
	_check((pop._line as Label).text == gold.line, "%s the reward's line" % tag)
	var col: Rect2 = pop._column.get_global_rect()
	_check(view.grow(0.5).encloses(col) and safe.grow(0.5).encloses(col), "%s column inside the safe area" % tag)
	for l: Label in _visible(pop, "Label", []):
		_check(col.grow(0.5).encloses(l.get_global_rect()), "%s '%s' inside the column" % [tag, l.text])
	_text_checks(tag, pop, view)
	_check(pop.mouse_filter == Control.MOUSE_FILTER_STOP and pop._backdrop.mouse_filter == Control.MOUSE_FILTER_STOP, "%s backdrop takes the touches" % tag)
	var closed := [0]
	var acted: Array = []
	pop.closed.connect(func() -> void: closed[0] += 1)
	pop.action_pressed.connect(func(k: String, i: String) -> void: acted.append([k, i]))
	await _tap(nice)
	await _wait(2)
	_check(closed[0] == 1 and acted.is_empty() and not is_instance_valid(pop), "%s Nice closes once and frees" % tag)
	# The second action emits (kind, id), then closes.
	var pop2: Control = RewardPopup.new()
	var shot := _reward("shot", "roll_dink", true)
	pop2.setup(shot, {"action_caption": "See shot"})
	var meta_closed := [0]
	pop2.set_meta("on_close", func() -> void: meta_closed[0] += 1)
	root.add_child(pop2)
	await _wait(5)
	var acted2: Array = []
	var closed2 := [0]
	pop2.action_pressed.connect(func(k: String, i: String) -> void: acted2.append([k, i]))
	pop2.closed.connect(func() -> void: closed2[0] += 1)
	await _tap(pop2._action)
	await _wait(2)
	_check(acted2 == [["shot", "roll_dink"]], "%s second action emits action_pressed %s" % [tag, acted2])
	_check(closed2[0] == 1 and meta_closed[0] == 1 and not is_instance_valid(pop2), "%s then closes (signal and meta on_close once)" % tag)
	# A level up without a second action: one button; _on_close twice is one close.
	var pop3: Control = RewardPopup.new()
	pop3.setup(_reward("level", "level_4", true))
	root.add_child(pop3)
	await _wait(5)
	_check(_visible(pop3, "Button", []).size() == 1 and not (pop3._tier as Label).visible, "%s level up: Nice only, no tier" % tag)
	var closed3 := [0]
	pop3.closed.connect(func() -> void: closed3[0] += 1)
	pop3._on_close()
	if is_instance_valid(pop3): pop3._on_close()
	await _wait(2)
	_check(closed3[0] == 1 and not is_instance_valid(pop3), "%s _on_close closes once" % tag)
	# queue: two bigs, one after another, in order.
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var done := [0]
	var queued_acts: Array = []
	RewardPopup.queue(host, [_reward("level", "level_5", true), "junk", _reward("shot", "punch_volley", true)],
		{"actions": {"shot": {"action_caption": "See shot"}},
		 "on_action": func(k: String, i: String) -> void: queued_acts.append([k, i]),
		 "on_done": func() -> void: done[0] += 1})
	await _wait(5)
	var pops := host.get_children().filter(func(n): return n.get_script() == RewardPopup and not n.is_queued_for_deletion())
	_check(pops.size() == 1 and (pops[0]._title as Label).text == "LEVEL 5", "%s queue shows the first big alone (%d open)" % [tag, pops.size()])
	if pops.size() == 1:
		_check(not (pops[0]._action as Button).visible, "%s level up has no second action in the queue" % tag)
		await _tap(pops[0]._nice)
	await _wait(5)
	pops = host.get_children().filter(func(n): return n.get_script() == RewardPopup and not n.is_queued_for_deletion())
	_check(pops.size() == 1 and (pops[0]._title as Label).text == "PUNCH VOLLEY" and done[0] == 0, "%s then the second big" % tag)
	if pops.size() == 1:
		_check((pops[0]._action as Button).visible, "%s new shot gets the queue's 'See shot'" % tag)
		await _tap(pops[0]._action)
	await _wait(5)
	pops = host.get_children().filter(func(n): return n.get_script() == RewardPopup and not n.is_queued_for_deletion())
	_check(pops.is_empty() and done[0] == 1 and queued_acts == [["shot", "punch_volley"]], "%s queue done, action id defaults to the reward id %s" % [tag, queued_acts])
	host.queue_free()
	await _wait(2)


# --- Red dot ----------------------------------------------------------------------------------

func _dot_case(size: Vector2i) -> void:
	var tag := "red dot %dx%d" % [size.x, size.y]
	var view := root.get_visible_rect()
	var s := CourtBoard.scale_of(view.size)
	var b := Button.new()
	b.text = "Locker"
	b.theme = UiTheme.create()
	UiTheme.use_pixel(b, 27.0 * s)
	b.position = Vector2(40, 200) * s
	b.size = Vector2(230, 104) * s
	root.add_child(b)
	await _wait(2)
	var dot: Control = RedDot.attach(b, 1)
	await _wait(2)
	var label: Label = dot.get_node("Text")
	_check(label.text == "NEW", "%s one thing reads 'NEW'" % tag)
	_check(b.get_global_rect().grow(0.5).encloses(dot.get_global_rect()), "%s inside the target %s in %s" % [tag, dot.get_global_rect(), b.get_global_rect()])
	var cap := RedDot.caption_rect(b)
	cap.position += b.global_position
	_check(not dot.get_global_rect().intersects(cap), "%s clear of the caption %s vs %s" % [tag, dot.get_global_rect(), cap])
	_check(dot.mouse_filter == Control.MOUSE_FILTER_IGNORE and label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s takes no input" % tag)
	# A tight corner (caption close to the top-right): the plate shrinks rather than cover it.
	var tight_pt := _pt(float(label.get_theme_font_size("font_size")), view)
	_check(tight_pt >= 9.0, "%s tight corner: text shrinks to %.1f pt (>= 9) to keep the caption clear" % [tag, tight_pt])
	_check(label.get_theme_color("font_color") == Color.WHITE, "%s white text" % tag)
	# With room in the corner the text is full size (14 pt).
	var wide := Button.new()
	wide.text = "Locker"
	wide.theme = UiTheme.create()
	UiTheme.use_pixel(wide, 27.0 * s)
	wide.position = Vector2(40, 400) * s
	wide.size = Vector2(340, 104) * s
	root.add_child(wide)
	await _wait(1)
	var wd: Control = RedDot.attach(wide, 1)
	await _wait(2)
	var wcap := RedDot.caption_rect(wide)
	wcap.position += wide.global_position
	var wpt := _pt(float((wd.get_node("Text") as Label).get_theme_font_size("font_size")), view)
	_check(wpt >= 14.0 and wide.get_global_rect().grow(0.5).encloses(wd.get_global_rect()) and not wd.get_global_rect().intersects(wcap),
		"%s roomy corner: text %.1f pt, inside, clear of the caption" % [tag, wpt])
	wide.queue_free()
	var again: Control = RedDot.attach(b, 3)
	await _wait(1)
	var dots := b.get_children().filter(func(n): return n.name == RedDot.NODE_NAME)
	_check(again == dot and dots.size() == 1 and label.text == "3", "%s attach again updates the same dot ('%s', %d dots)" % [tag, label.text, dots.size()])
	_check(RedDot.text_for(150) == "99+", "%s large counts cap at 99+" % tag)
	var taps := [0]
	b.pressed.connect(func() -> void: taps[0] += 1)
	await _tap_at(dot.get_global_rect().get_center())
	_check(taps[0] == 1, "%s a tap on the dot reaches the target" % tag)
	b.size = Vector2(300, 120) * s
	await _wait(2)
	_check(b.get_global_rect().grow(0.5).encloses(dot.get_global_rect()), "%s follows the target when it resizes" % tag)
	RedDot.clear(b)
	await _wait(1)
	_check(not RedDot.has_dot(b) and not is_instance_valid(dot), "%s clear removes it" % tag)
	RedDot.clear(b)
	_check(RedDot.attach(b, 0) == null and not RedDot.has_dot(b), "%s attach(0) and a second clear are no-ops" % tag)
	# A small target (an icon button): the plate shrinks to stay inside.
	var small := Button.new()
	small.position = Vector2(400, 200) * s
	small.size = Vector2(44, 30)
	root.add_child(small)
	await _wait(1)
	var sd: Control = RedDot.attach(small, 12)
	await _wait(2)
	_check(small.get_global_rect().grow(0.5).encloses(sd.get_global_rect()), "%s inside a small target %s" % [tag, sd.get_global_rect()])
	b.queue_free()
	small.queue_free()
	await _wait(2)
	await _dot_container_case(tag, s)


## Container targets (review fix): a PanelContainer card must not stretch the badge over its
## caption, and a BoxContainer row must not give the badge a layout slot.
func _dot_container_case(tag: String, s: float) -> void:
	var card := PanelContainer.new()
	card.theme = UiTheme.create()
	card.position = Vector2(40, 200) * s
	card.size = Vector2(300, 120) * s
	var cap_label := Label.new()
	cap_label.text = "Locker"
	cap_label.add_theme_font_size_override("font_size", roundi(27.0 * s))
	card.add_child(cap_label)
	root.add_child(card)
	await _wait(2)
	var cd: Control = RedDot.attach(card, 1)
	await _wait(2)
	_check(cd != null and RedDot.dot_of(card) == cd and RedDot.has_dot(card), "%s PanelContainer: dot_of finds the badge" % tag)
	var card_rect := card.get_global_rect()
	_check(cd.get_global_rect().size.x < card_rect.size.x * 0.5 and cd.get_global_rect().size.y < card_rect.size.y * 0.5,
		"%s PanelContainer: badge %s not stretched over the card %s" % [tag, cd.get_global_rect().size, card_rect.size])
	_check(card_rect.grow(0.5).encloses(cd.get_global_rect()), "%s PanelContainer: badge inside the card" % tag)
	var ccap := RedDot.caption_rect(card)
	ccap.position += card.global_position
	_check(ccap.has_area() and not cd.get_global_rect().intersects(ccap), "%s PanelContainer: badge clear of 'Locker' %s vs %s" % [tag, cd.get_global_rect(), ccap])
	_check((cd.get_node("Text") as Label).text == "NEW", "%s PanelContainer: reads 'NEW'" % tag)
	_check(RedDot.attach(card, 4) == cd and (cd.get_node("Text") as Label).text == "4", "%s PanelContainer: attach again updates the same badge" % tag)
	card.size = Vector2(340, 130) * s
	await _wait(2)
	_check(card.get_global_rect().grow(0.5).encloses(cd.get_global_rect()) and cd.get_global_rect().size.x < card.size.x * 0.5,
		"%s PanelContainer: follows a resize, still small" % tag)
	RedDot.clear(card)
	await _wait(1)
	_check(not RedDot.has_dot(card) and card.get_child_count() == 1 and not is_instance_valid(cd), "%s PanelContainer: clear removes badge and anchor" % tag)
	card.queue_free()
	# A row of three buttons in an HBoxContainer: the badge shifts nothing.
	var row := HBoxContainer.new()
	row.position = Vector2(40, 400) * s
	row.size = Vector2(600, 90) * s
	for i in 3:
		var rb := Button.new()
		rb.text = "Row %d" % i
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(rb)
	root.add_child(row)
	await _wait(3)
	var before: Array = row.get_children().map(func(c): return (c as Control).get_rect())
	var rd: Control = RedDot.attach(row, 2)
	await _wait(3)
	var after: Array = row.get_children().filter(func(c): return c is Control).map(func(c): return (c as Control).get_rect())
	_check(after == before, "%s HBoxContainer: children keep their rects %s -> %s" % [tag, before, after])
	_check(row.get_global_rect().grow(0.5).encloses(rd.get_global_rect()) and rd.get_global_rect().size.x < row.size.x * 0.25,
		"%s HBoxContainer: badge small and inside the row %s" % [tag, rd.get_global_rect()])
	var rcap := RedDot.caption_rect(row)
	rcap.position += row.global_position
	_check(rcap.has_area() and not rd.get_global_rect().intersects(rcap), "%s HBoxContainer: badge clear of the first caption" % tag)
	var rtaps := [0]
	(row.get_child(2) as Button).pressed.connect(func() -> void: rtaps[0] += 1)
	await _tap_at(rd.get_global_rect().get_center())
	_check(rtaps[0] == 1, "%s HBoxContainer: a tap on the badge reaches the button under it" % tag)
	RedDot.clear(row)
	await _wait(1)
	_check(not RedDot.has_dot(row) and row.get_child_count() == 3, "%s HBoxContainer: clear removes it" % tag)
	row.queue_free()
	await _wait(2)


# --- Tab bar ----------------------------------------------------------------------------------

func _tab_case(size: Vector2i) -> void:
	var tag := "tab bar %dx%d" % [size.x, size.y]
	var view := root.get_visible_rect()
	var safe := Layout.safe_rect(root)
	var s := CourtBoard.scale_of(view.size)
	var column := VBoxContainer.new()
	root.add_child(column)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	var tabs: Control = TabStrip.new()
	tabs.setup("you", {"locker": 2})
	column.add_child(tabs)
	CourtBoard.place_column(column, root, s)
	await _wait(4)
	_check(TabStrip.TABS == ["play", "you", "locker"], "%s tabs %s" % [tag, TabStrip.TABS])
	var buttons: Array = TabStrip.TABS.map(func(id): return tabs.tab_button(id))
	var captions: Array = buttons.map(func(b): return b.text)
	_check(captions == ["Play", "You", "Locker"], "%s captions %s" % [tag, captions])
	_check(absf(tabs.size.y - tabs.bar_height(s)) <= 1.0, "%s height %.0f = bar_height(%.2f)" % [tag, tabs.size.y, s])
	_action_checks(tag, buttons, view, safe)
	var w0: float = buttons[0].size.x
	_check(buttons.all(func(b): return absf(b.size.x - w0) <= 1.0 and absf(b.size.y - buttons[0].size.y) <= 0.5), "%s three equal targets (%.0f wide)" % [tag, w0])
	_check(tabs.get_global_rect().grow(0.5).encloses(buttons[2].get_global_rect()) and buttons[0].get_global_rect().end.x <= buttons[1].get_global_rect().position.x,
		"%s tabs side by side inside the bar" % tag)
	for i in 3:
		var b: Button = buttons[i]
		var on: bool = TabStrip.TABS[i] == "you"
		var plate := b.get_theme_stylebox("normal") as StyleBoxFlat
		var mark: ColorRect = b.get_node("Mark")
		var ink := b.get_theme_color("font_color")
		if on:
			_check(plate.bg_color.a > 0.5 and mark.visible and ink == UiTheme.INK and bool(b.get_meta("selected")),
				"%s selected '%s': filled plate, underline bar, INK word" % [tag, b.text])
			var cap := RedDot.caption_rect(b)
			_check(mark.position.y >= cap.end.y and Rect2(Vector2.ZERO, b.size).encloses(Rect2(mark.position, mark.size)),
				"%s underline under the caption, inside the tab" % tag)
		else:
			_check(plate.bg_color.a < 0.5 and not mark.visible and ink == UiTheme.MUTED and not bool(b.get_meta("selected")),
				"%s quiet '%s': no plate, no bar, muted word" % [tag, b.text])
	var locker: Button = buttons[2]
	_check(RedDot.has_dot(locker) and not RedDot.has_dot(buttons[0]) and not RedDot.has_dot(buttons[1]), "%s dot only on Locker" % tag)
	var dot: Control = locker.get_node(RedDot.NODE_NAME)
	_check((dot.get_node("Text") as Label).text == "2", "%s Locker dot reads '2'" % tag)
	_check(locker.get_global_rect().grow(0.5).encloses(dot.get_global_rect()), "%s dot inside the tab" % tag)
	var cap2 := RedDot.caption_rect(locker)
	cap2.position += locker.global_position
	_check(not dot.get_global_rect().intersects(cap2), "%s dot clear of 'Locker'" % tag)
	var dot_pt := _pt(float((dot.get_node("Text") as Label).get_theme_font_size("font_size")), view)
	_check(dot_pt >= 14.0, "%s count dot text %.1f pt" % [tag, dot_pt])
	tabs.set_dots({"locker": 1})
	await _wait(1)
	var new_dot: Control = locker.get_node(RedDot.NODE_NAME)
	var new_pt := _pt(float((new_dot.get_node("Text") as Label).get_theme_font_size("font_size")), view)
	_check(locker.get_global_rect().grow(0.5).encloses(new_dot.get_global_rect()) and not new_dot.get_global_rect().intersects(cap2) and new_pt >= 9.0,
		"%s 'NEW' on Locker: inside, clear of the caption, %.1f pt" % [tag, new_pt])
	_text_checks(tag, tabs, view)
	var got: Array = []
	tabs.tab_pressed.connect(func(id: String) -> void: got.append(id))
	for b: Button in buttons: await _tap(b)
	_check(got == ["play", "you", "locker"], "%s taps emit %s" % [tag, got])
	tabs.set_dots({"locker": 0, "play": 1})
	await _wait(1)
	_check(not RedDot.has_dot(locker) and RedDot.has_dot(buttons[0]), "%s set_dots clears Locker, marks Play" % tag)
	tabs.set_selected("locker")
	await _wait(1)
	_check(locker.get_node("Mark").visible and not buttons[1].get_node("Mark").visible, "%s set_selected moves the mark" % tag)
	column.queue_free()
	await _wait(2)


func _run() -> void:
	await _wait(2)
	var sp: Dictionary = RewardToast.split([_reward("a", "a", false), _reward("b", "b", true), 7, _reward("c", "c", false)])
	_check(sp.small.size() == 2 and sp.big.size() == 1 and sp.big[0].id == "b", "split: 2 small, 1 big, junk dropped")
	_check(RewardPopup.tier_word(3) == "Gold" and RewardPopup.tier_word(1) == "Bronze" and RewardPopup.tier_word(0) == "", "tier words")
	for path in FILES:
		var src := FileAccess.get_file_as_string(path)
		_check(not src.contains("func _process") and not src.contains("func _physics_process") and not src.contains("print("),
			"%s: no _process, _physics_process or print" % path.get_file())
		_check(src.contains("const WORDS"), "%s: words in one WORDS const" % path.get_file())
	for size in SIZES:
		root.size = size
		await _wait(3)
		await _toast_case(size)
		await _popup_case(size)
		await _dot_case(size)
		await _tab_case(size)
	print("REWARD UI  %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
