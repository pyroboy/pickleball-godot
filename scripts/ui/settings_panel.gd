extends CanvasLayer








const Layout = preload("res://scripts/ui/mobile_layout.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
## Stage 2 words (docs/GAME_INTERFACE_UPDATE.md): game format and aim speed, in one place.
const S2_WORDS := {
	"format_label": "Game format",
	"format_options": ["To 11 (side-out)", "Side-out to 7", "Rally scoring to 7"],
	"aim_label": "Aim speed",
	"aim_options": ["Casual (slow motion)", "Real speed", "Short window (0.3 s)"],
	"note": "The rally aim window below applies to Casual only. A new game format starts with the next game.",
}
## Stage 3 words: your timing help, the test switches, and the note on a row the Rated court sets.
const S3_WORDS := {
	"assist_label": "Your timing help",
	"assist_options": ["Follow AI difficulty", "Wide (Easy)", "Normal (Medium)", "Tight (Hard)"],
	"assist_note": "How early or late your release may be and still count as good. It applies when AI skill per player is on; otherwise AI Difficulty sets it.",
	"split_label": "AI skill per player (test)",
	"touch_label": "Point stamp after a touch (test)",
	"court_home_label": "Court board as home (test)",
	"v2_home_label": "V2 Home lobby (test)",
	"switch_note": "Test switches. AI skill per player: each AI plays its own level, and your timing help is set above. Point stamp after a touch: a paddle touch that is not a shot names its player in the point stamp. Court board as home: the open play board opens instead of the menu.",
	"override_note": "Set by the Rated court",
}
## Stage 4 words: the shot locks test switch.
const S4_WORDS := {
	"shot_locks_label": "Lock shots until unlocked (test)",
	"switch_note": "Lock shots: a shot the Shot book has not unlocked yet plays as its plain shot in your own play. Off, every shot plays as today and the book only records.",
}
## Stage 5 words: left-handed controls, team colours and the About section (version, the play
## record, support and privacy lines; those two come from scripts/launch_info.gd).
const S5_WORDS := {
	"left_label": "Left-handed controls",
	"left_note": "Move stick on the right, HIT on the left",
	"team_label": "Team colours",
	"team_options": ["Classic", "Colour-blind safe"],
	"about": "About",
	"version": "Pixel Pickleball %s",
	"record_label": "Keep a play record",
	"record_note": "Stays on this phone. Sent only if you press Send report.",
	"lines": "%d lines",
	"one_line": "1 line",
	"confirm_note": "Tap CONFIRM to delete %s.",
	"see": "SEE",
	"delete": "DELETE",
	"confirm": "CONFIRM",
}
const BuildInfo = preload("res://scripts/build_info.gd")
const LaunchInfo = preload("res://scripts/launch_info.gd")
const Analytics = preload("res://scripts/save/analytics.gd")
const AnalyticsView = preload("res://scripts/ui/analytics_view.gd")
var _vbox: VBoxContainer
## The About section's play-record controls.
var _record_toggle: CheckButton
var _record_count: Label
var _record_see: Button
var _record_delete: Button
var _delete_armed := false
var _record_view: CanvasLayer
## Every setting row by key: {"row": the row node, "control": its input}. Used to show a
## session override (the Rated court) as a disabled row with a note.
var _rows: Dictionary = {}
var _override_notes: Dictionary = {}
var _portrait_note: Label
var _panel: Panel
var _closing: = false
var _focus_controls: Dictionary = {}
var _focus_value_labels: Dictionary = {}

func _ready() -> void :
	layer = 101
	# The same overlay opens from the unpaused title and paused gameplay.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	Settings.settings_changed.connect(_on_setting_changed)

func _on_setting_changed(key: String, value: Variant) -> void:
	if key == "video.camera_mode":
		_fit_panel()
	if _rows.has(key) and (Settings.has_session_override(key) or _override_notes.has(key)): _show_override(key, value)
	if not _focus_controls.has(key):
		return
	var control: Control = _focus_controls[key]
	if control is HSlider:
		control.set_value_no_signal(float(value))
		_focus_value_labels[key].text = _format_slider_value(control.value, control.step, key)
	elif control is CheckButton:
		control.set_pressed_no_signal(bool(value))
	elif control is OptionButton:
		control.select(clampi(int(value), 0, control.item_count - 1))

func _build() -> void :

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)


	var panel: Panel = Panel.new()
	_panel = panel
	panel.theme = UiTheme.create()
	UiTheme.crisp(panel)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	get_viewport().size_changed.connect(_fit_panel)
	_fit_panel()
	panel.add_theme_stylebox_override("panel", _panel_stylebox())
	add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	_vbox = vbox
	vbox.anchor_right = 1.0
	vbox.anchor_bottom = 1.0
	vbox.offset_left = 32
	vbox.offset_top = 32
	vbox.offset_right = -32
	vbox.offset_bottom = -32
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)


	var header: HBoxContainer = HBoxContainer.new()
	vbox.add_child(header)

	var title: Label = Label.new()
	title.text = "Settings"
	UiTheme.use_pixel(title, 27)
	title.add_theme_color_override("font_color", UiTheme.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn: Button = Button.new()
	close_btn.text = "Back"
	close_btn.custom_minimum_size = Vector2(88, 44)
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.pressed.connect(_on_close)
	header.add_child(close_btn)
	close_btn.grab_focus()


	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 22)
	vbox.add_child(tabs)

	tabs.add_child(_build_video_tab())
	tabs.add_child(_build_gameplay_tab())
	tabs.add_child(_build_audio_tab())
	tabs.add_child(_build_beta_debug_tab())
	_tabs = tabs
	# Hidden developer section: on the Mac (developer tools), or on the phone after tapping
	# the "Settings" title 7 times (remembered in the settings file).
	if RuntimePolicy.developer_tools or bool(Settings.get_value(Settings.PERF_UNLOCK_KEY, false)):
		tabs.add_child(_build_perf_tab())
	else:
		title.mouse_filter = Control.MOUSE_FILTER_STOP
		title.gui_input.connect(_on_title_input)
	_portrait_note = Label.new()
	_portrait_note.text = "Camera framing adapts to keep the ball visible. POV locks the ball at screen center."
	_portrait_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_portrait_note.add_theme_font_size_override("font_size", 16)
	_portrait_note.add_theme_color_override("font_color", UiTheme.MUTED)
	vbox.add_child(_portrait_note)
	var footnote: = Label.new()
	footnote.name = "SettingsFootnote"
	footnote.text = "Changes save automatically · Back returns to the previous screen"
	footnote.add_theme_font_size_override("font_size", 14)
	footnote.add_theme_color_override("font_color", UiTheme.MUTED)
	footnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(footnote)
	_fit_panel()



func _build_video_tab() -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Video"
	scroll.follow_focus = true
	var v: VBoxContainer = _inner_vbox()
	scroll.add_child(v)

	_option_row(v, "Camera perspective", "video.camera_mode", ["Center + serve", "Third person", "POV: ball lock", "First person"])
	var camera_note: = Label.new()
	camera_note.text = "Center + serve: behind Blue for your serve until contact, then back to center. Stays centered on Blue’s side when Red serves. Third person follows Blue throughout play. POV uses Blue’s eyes and keeps the ball centered; the local body is hidden for a clear view. Shake applies to the center view only."
	camera_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	camera_note.add_theme_font_size_override("font_size", 16)
	camera_note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(camera_note)
	_slider_row(v, "Center Field of View", "video.fov", 50.0, 90.0, 1.0)
	_slider_row(v, "Camera Shake", "video.shake", 0.0, 1.5, 0.05)
	_build_focus_visuals(v)
	_checkbox_row(v, "Hitstop on strong hits", "video.hitstop")
	_slider_row(v, "Motion blur strength (0 = off)", "video.motion_smear", 0.0, 2.0, 0.1)
	_checkbox_row(v, "Motion blur on the ball", "video.blur_ball")
	_checkbox_row(v, "Motion blur on the paddle", "video.blur_paddle")
	_checkbox_row(v, "Motion blur on the players", "video.blur_body")
	_checkbox_row(v, "Ball holes (spinning)", "video.ball_holes")
	_checkbox_row(v, "Sun shading on the players", "video.player_shading")
	_checkbox_row(v, "Colour grade (warm light, contrast)", "video.color_grade")
	_checkbox_row(v, "Vignette (darker corners)", "video.vignette")
	_option_row(v, "Hit effects", "video.fx_preset", ["Full", "Calm (fewer flashes)", "Off"])
	_checkbox_row(v, "Light from hits", "video.fx_hit_light")
	_checkbox_row(v, "Sparks on hard hits", "video.fx_sparks")
	_checkbox_row(v, "Hit flashes (stars, bursts)", "video.fx_sprites")
	_checkbox_row(v, "Smash shockwave on the court", "video.fx_shockwave")
	_checkbox_row(v, "Smashes stir the dust in the sun", "video.fx_dust_gust")
	_checkbox_row(v, "Shoe scuffs and skid marks", "video.fx_footwork")
	_checkbox_row(v, "Bounce, net and post effects", "video.fx_ball_events")
	_checkbox_row(v, "Photo button on the match screen", "video.photo_button")
	_checkbox_row(v, "Save every rally (REC)", "video.rally_record")
	_checkbox_row(v, "Ask to save the rally after each point", "video.rally_prompt")
	_option_row(v, "Particle Density", "video.particle_density", 
		["Off", "Low", "Medium", "High"])
	_option_row(v, "Shadow Quality", "video.shadow_quality", 
		["Off", "Low", "High"])
	_option_row(v, "Frame rate", "video.fps_mode", ["60 fps", "Adaptive: 60 when it can", "30 fps (cooler)"])
	_option_row(v, "Resolution of the 3D view", "video.resolution", preload("res://scripts/graphics/pixel_post.gd").RESOLUTION_NAMES)
	_option_row(v, S5_WORDS.team_label, "video.team_colours", S5_WORDS.team_options)
	return scroll

func _build_focus_visuals(parent: VBoxContainer) -> void:
	var group: = VBoxContainer.new()
	group.name = "SlowMotionVisuals"
	group.add_theme_constant_override("separation", 12)
	parent.add_child(group)
	var title: = Label.new()
	title.text = "Slow-motion visuals"
	UiTheme.use_pixel(title, 18)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	group.add_child(title)
	_slider_row(group, "Screen dimming", "video.focus_dim", 0.0, 0.35, 0.01)
	_slider_row(group, "Blur strength", "video.focus_blur", 0.0, 1.5, 0.05)
	_checkbox_row(group, "Show shot preview", "video.focus_preview")
	_option_row(group, "Arc style", "video.focus_arc_style", ["Steady dashed", "Solid"])
	var note: = Label.new()
	note.text = "Dimming and blur apply during solo aim slow motion. Set either to 0 to turn it off. The shot preview shows an estimated arc and landing area."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", UiTheme.MUTED)
	group.add_child(note)
	var reset: = Button.new()
	reset.name = "ResetFocusVisuals"
	reset.text = "Reset slow-motion visuals"
	reset.add_theme_font_size_override("font_size", 18)
	reset.custom_minimum_size.y = 44
	reset.tooltip_text = "Restore dimming, blur, shot preview and arc style only"
	reset.pressed.connect(Settings.reset_focus_visuals)
	group.add_child(reset)



func _build_gameplay_tab() -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Gameplay"
	scroll.follow_focus = true
	var v: VBoxContainer = _inner_vbox()
	scroll.add_child(v)

	var stamina_note := Label.new()
	stamina_note.text = ("Stamina · Standard gameplay\nEveryone starts at 100. Drives, smashes, speed-ups and sprinting drain it; dinks and resets are rest. Between points it refills only part of the way, so hard rallies add up. Below 50, you move slower (up to a quarter slower when empty), your drives come off weaker and less accurate, and your blocks pop up more; dinks and resets are unaffected, so they are how you rest. The penalty is light on Easy and full on Hard. Winning a rally of 15+ shots gives your team a small refill."
		if preload("res://scripts/gameplay_tuning.gd").STAMINA_ON else
		"Stamina · Standard gameplay\nBoth players: 100 stamina. Drives and fast travel cost more; soft resets create time to recover. Rest recovers 7/s after a short breathing delay (0.8 s hard shots, 0.2 s soft shots). Below 25, running gradually slows by up to 15%. Contact timing, aim accuracy and shot power stay unchanged. Prototype tuning.")
	stamina_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stamina_note.add_theme_font_size_override("font_size", 16)
	v.add_child(stamina_note)
	_option_row(v, "AI Difficulty", "gameplay.difficulty", 
		["Easy", "Medium", "Hard"])
	_option_row(v, S2_WORDS.format_label, "gameplay.match_format", S2_WORDS.format_options)
	_option_row(v, "Court", "gameplay.court", preload("res://scripts/environment/courts.gd").NAMES)
	_option_row(v, S3_WORDS.assist_label, "gameplay.assist_level", S3_WORDS.assist_options)
	var assist_note := Label.new()
	assist_note.name = "S3AssistNote"
	assist_note.text = S3_WORDS.assist_note
	assist_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	assist_note.add_theme_font_size_override("font_size", 16)
	assist_note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(assist_note)
	var style_options: Array = preload("res://scripts/ai_playing_styles.gd").NAMES
	_option_row(v, "Your shot trait", "gameplay.player_trait", preload("res://scripts/player_traits.gd").PLAYER_OPTIONS)
	_option_row(v, "Partner style (doubles)", "gameplay.ai_style_partner", style_options)
	_option_row(v, "Opponent 1 style", "gameplay.ai_style_opponent_one", style_options)
	_option_row(v, "Opponent 2 style (doubles)", "gameplay.ai_style_opponent_two", style_options)
	var style_note := Label.new()
	style_note.text = "Style changes shot preferences and court positioning. Difficulty separately controls skill and reaction. Styles choose only situationally suitable shots; committed shots finish with their original plan. Each player keeps an independent style."
	style_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	style_note.add_theme_font_size_override("font_size", 16)
	style_note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(style_note)
	_option_row(v, "Shot accuracy", "gameplay.execution_accuracy", ["Perfect training", "Realistic execution"])
	var accuracy_note := Label.new()
	accuracy_note.text = "Realistic execution adds a small one-time shot variation. Late, off-center, moving and stretched contacts are less precise. The same model applies to AI: Easy has more variation, Hard less. Perfect training removes random execution error; contact, reach, rules and physical edge effects still apply. The aiming area is an estimate, not a guaranteed landing."
	accuracy_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	accuracy_note.add_theme_font_size_override("font_size", 16)
	accuracy_note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(accuracy_note)
	_slider_row(v, "Extra AI reaction delay (s)", "gameplay.reaction_delay", 0.0, 0.5, 0.02)
	_checkbox_row(v, "Reaction Hit Button (Easy mode)", "gameplay.reaction_button")
	_checkbox_row(v, "Vibrate when release is ready", "gameplay.timing_vibration")
	_checkbox_row(v, "Vibrate on each hit", "gameplay.contact_vibration")
	_checkbox_row(v, S5_WORDS.left_label, "gameplay.left_handed")
	v.add_child(_muted_note("S5LeftHandedNote", S5_WORDS.left_note))
	_option_row(v, S2_WORDS.aim_label, "gameplay.aim_speed", S2_WORDS.aim_options)
	var s2_note := Label.new()
	s2_note.name = "S2Note"
	s2_note.text = S2_WORDS.note
	s2_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s2_note.add_theme_font_size_override("font_size", 16)
	s2_note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(s2_note)
	_slider_row(v, "Rally aim window (real seconds)", "gameplay.aim_focus_seconds", 1.0, 5.0, 0.5)
	_checkbox_row(v, "Incoming movement guide", "gameplay.movement_guide")
	_checkbox_row(v, "Tips", "gameplay.stamina_tips")
	_checkbox_row(v, "Stamina bars", "gameplay.stamina_bars")
	_option_row(v, "Between points (next finalized point)", "gameplay.point_transition", ["Physical pickup", "Quick reset"])
	var movement_note := Label.new()
	movement_note.text = "MOVE marks a legal target with time to move. TIGHT means little or uncertain time. NO TIME means the predicted legal flight cannot be reached in time. The guide never moves your player."
	movement_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	movement_note.add_theme_font_size_override("font_size", 16)
	movement_note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(movement_note)
	var note: = Label.new()
	note.text = "Solo aim slow motion starts when reachable aiming locks in. The real-time countdown keeps running if you leave reach, and a new incoming shot gets a fresh window. Hit ring closes as contact approaches. Green RELEASE and one short vibration mark a reachable release window, not a guaranteed hit. Amber MOVE CLOSER means the ball is still out of reach. Vibration requires a supported phone."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(note)
	_build_about(v)
	return scroll

func _muted_note(node_name: String, text: String) -> Label:
	var note := Label.new()
	note.name = node_name
	note.text = text
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", UiTheme.MUTED)
	return note

## About (end of the Gameplay tab): version, the opt-in play record (bound to Analytics, not a
## Settings key), and the support and privacy lines, each hidden while LaunchInfo leaves it "".
## Plain text only: no link, no browser, no network.
func _build_about(parent: VBoxContainer) -> void:
	var group := VBoxContainer.new()
	group.name = "About"
	group.add_theme_constant_override("separation", 12)
	parent.add_child(group)
	var title := Label.new()
	title.name = "AboutTitle"
	title.text = S5_WORDS.about
	UiTheme.use_pixel(title, 18)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	group.add_child(title)
	var version := _muted_note("AboutVersion", S5_WORDS.version % BuildInfo.label())
	version.add_theme_color_override("font_color", UiTheme.INK)
	group.add_child(version)
	var row := HBoxContainer.new()
	row.name = "AboutRecordRow"
	group.add_child(row)
	var lbl := Label.new()
	lbl.text = S5_WORDS.record_label
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_bold(lbl, 600)
	row.add_child(lbl)
	_record_toggle = CheckButton.new()
	_record_toggle.name = "AboutRecordToggle"
	_record_toggle.button_pressed = Analytics.enabled()
	_record_toggle.add_theme_font_size_override("font_size", 24)
	_record_toggle.toggled.connect(_on_record_toggled)
	row.add_child(_record_toggle)
	group.add_child(_muted_note("AboutRecordNote", S5_WORDS.record_note))
	_record_count = _muted_note("AboutRecordCount", "")
	group.add_child(_record_count)
	var buttons := HBoxContainer.new()
	buttons.name = "AboutRecordButtons"
	buttons.add_theme_constant_override("separation", 12)
	group.add_child(buttons)
	_record_see = Button.new()
	_record_see.name = "AboutRecordSee"
	_record_see.text = S5_WORDS.see
	_record_see.add_theme_font_size_override("font_size", 18)
	_record_see.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_record_see.pressed.connect(_on_record_see)
	buttons.add_child(_record_see)
	_record_delete = Button.new()
	_record_delete.name = "AboutRecordDelete"
	_record_delete.text = S5_WORDS.delete
	_record_delete.add_theme_font_size_override("font_size", 18)
	_record_delete.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.make_quiet(_record_delete)
	_record_delete.pressed.connect(_on_record_delete)
	buttons.add_child(_record_delete)
	for pair in [["AboutSupport", LaunchInfo.support_line()], ["AboutPrivacy", LaunchInfo.privacy_line()]]:
		var line := _muted_note(pair[0], pair[1])
		line.visible = pair[1] != ""
		group.add_child(line)
	_refresh_record()

func _refresh_record() -> void:
	var n: int = Analytics.line_count()
	var count_words: String = S5_WORDS.one_line if n == 1 else S5_WORDS.lines % n
	_record_count.text = S5_WORDS.confirm_note % count_words if _delete_armed else count_words
	_record_delete.text = S5_WORDS.confirm if _delete_armed else S5_WORDS.delete
	_record_delete.disabled = n == 0
	_record_toggle.set_pressed_no_signal(Analytics.enabled())

func _on_record_toggled(on: bool) -> void:
	Analytics.set_opt_in(on)
	_delete_armed = false
	_refresh_record()

func _on_record_see() -> void:
	if is_instance_valid(_record_view): return
	_delete_armed = false
	_refresh_record()
	_record_view = AnalyticsView.new()
	_record_view.set_meta("on_close", func() -> void: _record_view = null)
	add_child(_record_view)

## First tap arms it (the caption turns to CONFIRM); the second deletes the file.
func _on_record_delete() -> void:
	if not _delete_armed:
		_delete_armed = true
	else:
		_delete_armed = false
		Analytics.delete_all()
	_refresh_record()


func _build_audio_tab() -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "Audio"
	scroll.follow_focus = true
	var v: VBoxContainer = _inner_vbox()
	scroll.add_child(v)

	_slider_row(v, "Master Volume", "audio.master", 0.0, 1.0, 0.01)
	_slider_row(v, "Ball & Point Cues", "audio.sfx", 0.0, 1.0, 0.01)
	_slider_row(v, "Music", "audio.music", 0.0, 1.0, 0.01)
	_slider_row(v, "Court Ambience", "audio.ambience", 0.0, 1.0, 0.01)
	_slider_row(v, "Footsteps & Squeaks", "audio.footsteps", 0.0, 1.0, 0.01)
	var note: = Label.new()
	note.text = "Set a level to 0 to mute it. Court audio pauses with the game."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(note)
	return scroll


func _build_beta_debug_tab() -> ScrollContainer:
	var scroll: = ScrollContainer.new()
	scroll.name = "Beta debug"
	scroll.follow_focus = true
	var v: = _inner_vbox()
	scroll.add_child(v)
	_checkbox_row(v, "Show reach rings", "beta_debug.reach_rings")
	_checkbox_row(v, "Show preparation blocks", "beta_debug.preparation_blocks")
	_checkbox_row(v, S3_WORDS.split_label, "gameplay.ai_skill_per_player")
	_checkbox_row(v, S3_WORDS.touch_label, "gameplay.touch_stamp_fix")
	_checkbox_row(v, S3_WORDS.court_home_label, "interface.court_home")
	_checkbox_row(v, S4_WORDS.shot_locks_label, "gameplay.shot_locks")
	_checkbox_row(v, S3_WORDS.v2_home_label, "interface.v2_home")
	for pair in [["S3SwitchNote", S3_WORDS.switch_note], ["S4SwitchNote", S4_WORDS.switch_note]]:
		var switch_note := Label.new()
		switch_note.name = pair[0]
		switch_note.text = pair[1]
		switch_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		switch_note.add_theme_font_size_override("font_size", 16)
		switch_note.add_theme_color_override("font_color", UiTheme.MUTED)
		v.add_child(switch_note)
	var note: = Label.new()
	note.text = "BLUE PLAYER REACH\n\nInner cyan ring: normal reach guide.\nOuter ring: wider and extended reach guide.\n\nThe outer ring glows amber when a valid longer contact is planned. A bright arc points toward that contact.\n\nThese are ground guides. Ball height, angle, bounce rules and swing timing still determine the hit.\n\nPREPARATION BLOCKS\n\nEight colored outer blocks suggest low, mid, high or overhead preparation while Hit is held. Gray zones show the existing preparation areas.\n\nThe low display reaches the floor, but actual paddle/floor clearance is unchanged. These blocks never grant extra reach or hit permission."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(note)
	return scroll



var _tabs: TabContainer
var _unlock_taps: int = 0
var _unlock_last_usec: int = 0

func _on_title_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed): return
	var now: int = Time.get_ticks_usec()
	_unlock_taps = _unlock_taps + 1 if now - _unlock_last_usec < 600000 else 1
	_unlock_last_usec = now
	if _unlock_taps < 7 or _tabs == null or _tabs.has_node("Performance"): return
	Settings.set_value(Settings.PERF_UNLOCK_KEY, true)
	_tabs.add_child(_build_perf_tab())
	_tabs.current_tab = _tabs.get_tab_count() - 1

## One switch per PerfToggles.NAMES (docs/PERFORMANCE_PLAN.md steps). On = the new, cheaper way.
func _build_perf_tab() -> ScrollContainer:
	var scroll: = ScrollContainer.new()
	scroll.name = "Performance"
	scroll.follow_focus = true
	var v: = _inner_vbox()
	scroll.add_child(v)
	var note: = Label.new()
	note.text = "Developer: performance switches. On = the optimised way, off = the old way. Each change is written to perf.jsonl."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 16)
	note.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(note)
	for n in PerfToggles.NAMES:
		_checkbox_row(v, n.capitalize(), "perf." + n)   # unsaved keys read the live PerfToggles value
	return scroll

func _inner_vbox() -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 22)
	v.offset_left = 12
	v.offset_top = 16
	v.offset_right = -12
	v.offset_bottom = -12
	return v

func _slider_row(parent: Node, label_text: String, key: String, vmin: float, vmax: float, step: float, on_change: Callable = Callable()) -> void :
	var row: VBoxContainer = VBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)

	var header: HBoxContainer = HBoxContainer.new()
	row.add_child(header)

	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_bold(lbl, 600)
	header.add_child(lbl)

	var value_lbl: Label = Label.new()
	value_lbl.add_theme_font_size_override("font_size", 20)
	value_lbl.add_theme_color_override("font_color", UiTheme.ACCENT)
	_apply_bold(value_lbl, 700)
	header.add_child(value_lbl)

	var slider: HSlider = HSlider.new()
	# Wheel/trackpad scrolling should navigate the panel, never save a value.
	# Native pointer/touch dragging and focused keyboard arrows remain enabled.
	slider.scrollable = false
	slider.min_value = vmin
	slider.max_value = vmax
	slider.step = step
	slider.name = key.replace(".", "_")
	slider.value = Settings.get_value(key)
	slider.custom_minimum_size = Vector2(0, 52)
	row.add_child(slider)

	value_lbl.text = _format_slider_value(slider.value, step, key)
	if key in Settings.FOCUS_VISUAL_KEYS:
		_focus_controls[key] = slider
		_focus_value_labels[key] = value_lbl
	slider.value_changed.connect( func(v: float) -> void :
		Settings.set_value(key, v)
		value_lbl.text = _format_slider_value(v, step, key)
		if on_change.is_valid():
			on_change.call(key, v)
	)
	_rows[key] = {"row": row, "control": slider, "value_label": value_lbl, "step": step}
	if Settings.has_session_override(key): _show_override(key, Settings.get_value(key))

func _format_slider_value(v: float, step: float, key: String = "") -> String:
	if key == "video.focus_dim":
		return "%d%%" % roundi(v * 100.0)
	if step >= 1.0:
		return str(int(round(v)))
	if step >= 0.1:
		return "%.1f" % v
	return "%.2f" % v

func _checkbox_row(parent: Node, label_text: String, key: String) -> void :
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)

	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_bold(lbl, 600)
	row.add_child(lbl)

	var cb: CheckButton = CheckButton.new()
	cb.name = key.replace(".", "_")
	cb.button_pressed = bool(Settings.get_value(key))
	if key in Settings.FOCUS_VISUAL_KEYS or key == "gameplay.movement_guide":
		_focus_controls[key] = cb
	cb.add_theme_font_size_override("font_size", 24)
	cb.toggled.connect( func(on: bool) -> void :
		Settings.set_value(key, on)
	)
	row.add_child(cb)
	_rows[key] = {"row": row, "control": cb}
	if Settings.has_session_override(key): _show_override(key, Settings.get_value(key))

func _option_row(parent: Node, label_text: String, key: String, options: Array) -> void :
	var row: HBoxContainer = HBoxContainer.new()
	parent.add_child(row)

	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0, 1.0))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_bold(lbl, 600)
	row.add_child(lbl)

	var opt: OptionButton = OptionButton.new()
	opt.add_theme_font_size_override("font_size", 20)
	opt.custom_minimum_size = Vector2(190, 44)
	for i in range(options.size()):
		opt.add_item(str(options[i]), i)
	opt.name = key.replace(".", "_")
	opt.select(clampi(int(Settings.get_value(key)), 0, options.size() - 1))
	opt.item_selected.connect( func(i: int) -> void :
		Settings.set_value(key, i)
	)
	row.add_child(opt)
	_style_option_popup(opt.get_popup())
	if key == "video.focus_arc_style": _focus_controls[key] = opt
	_rows[key] = {"row": row, "control": opt}
	if Settings.has_session_override(key): _show_override(key, Settings.get_value(key))

## A row whose key has a session override shows the value in effect, is disabled and carries
## S3_WORDS.override_note under it; once the override is cleared it is editable again.
func _show_override(key: String, value: Variant) -> void:
	var entry: Dictionary = _rows[key]
	var on: bool = Settings.has_session_override(key)
	var control: Control = entry.control
	if control is HSlider:
		control.set_value_no_signal(float(value))
		control.editable = not on
		entry.value_label.text = _format_slider_value(control.value, entry.step, key)
	elif control is CheckButton:
		control.set_pressed_no_signal(bool(value))
		control.disabled = on
	elif control is OptionButton:
		control.select(clampi(int(value), 0, control.item_count - 1))
		control.disabled = on
	var note: Label = _override_notes.get(key, null)
	if on and note == null:
		note = Label.new()
		note.name = "OverrideNote_" + key.replace(".", "_")
		note.text = S3_WORDS.override_note
		note.add_theme_font_size_override("font_size", 16)
		note.add_theme_color_override("font_color", UiTheme.GOLD)
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		entry.row.add_sibling(note)
		_override_notes[key] = note
		if is_inside_tree(): call_deferred("_fit_panel")   # the 14 pt floor and scale for the new note
	if note != null: note.visible = on



func _style_option_popup(popup: PopupMenu) -> void:
	# Local PopupMenu colors; preserve its padding, row sizing and input behavior.
	var popup_panel: StyleBoxFlat = popup.get_theme_stylebox("panel").duplicate()
	popup_panel.bg_color = UiTheme.PANEL
	popup_panel.border_color = UiTheme.BORDER
	popup.add_theme_stylebox_override("panel", popup_panel)
	var highlight: StyleBoxFlat = popup.get_theme_stylebox("hover").duplicate()
	highlight.bg_color = UiTheme.SURFACE
	highlight.border_color = UiTheme.ACCENT
	popup.add_theme_stylebox_override("hover", highlight)
	popup.add_theme_color_override("font_color", UiTheme.INK)
	popup.add_theme_color_override("font_hover_color", UiTheme.ACCENT)
	popup.add_theme_color_override("font_disabled_color", UiTheme.MUTED)

func _panel_stylebox() -> StyleBoxFlat:
	return UiTheme.panel_style()

func _apply_bold(ctrl: Control, weight: int = 700) -> void :
	var font: SystemFont = SystemFont.new()
	font.font_names = PackedStringArray([
		"SF Pro Display", "Helvetica Neue", "Inter", "Roboto", "Segoe UI", "Arial", "sans-serif", 
	])
	font.font_weight = weight
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	ctrl.add_theme_font_override("font", font)

func _on_dim_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.pressed:

		_on_close()

func _unhandled_input(event: InputEvent) -> void :
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_close()
		get_viewport().set_input_as_handled()

func _on_close() -> void :
	if _closing: return
	_closing = true
	if has_meta("on_close"):
		var cb: Callable = get_meta("on_close")
		if cb.is_valid():
			cb.call()
	queue_free()

func _fit_panel() -> void :
	if _panel == null:
		return
	var viewport_size: = get_viewport().get_visible_rect().size
	var portrait: = Layout.is_portrait(viewport_size)
	# Convert the physical 44-pixel target into the stretched canvas coordinates.
	var window_size := Vector2(get_window().size).max(Vector2.ONE)
	var minimum_touch := (Vector2(44, 44) * viewport_size / window_size).ceil()
	# Landscape uses physical-pixel sizing; the authored portrait canvas may be
	# scaled down substantially in a wide window. Preserve portrait typography.
	var s: = Layout.scale_for(viewport_size) if portrait else viewport_size.y / window_size.y
	var safe: = Layout.safe_rect(get_viewport())
	var half_size: = Vector2(minf(760 * s, safe.size.x - 48 * s), minf((1120 if portrait else 700) * s, safe.size.y - 48 * s)) * 0.5
	var center: = safe.get_center() - viewport_size * 0.5
	_panel.offset_left = center.x - half_size.x
	_panel.offset_right = center.x + half_size.x
	_panel.offset_top = center.y - half_size.y
	_panel.offset_bottom = center.y + half_size.y
	if _vbox == null: return
	_vbox.offset_left = 28 * s
	_vbox.offset_right = -28 * s
	_vbox.offset_top = 28 * s
	_vbox.offset_bottom = -28 * s
	if _portrait_note: _portrait_note.visible = portrait
	# Body text at least 14 pt (docs/GAME_INTERFACE_UPDATE.md, rules for every screen): on a
	# 375 pt phone the 720-unit canvas is 1.92 units a point, so 14 pt is 27 units.
	var points_wide: float = float(get_window().size.x) / maxf(DisplayServer.screen_get_scale(), 1.0)
	var min_font: int = maxi(12, ceili(14.0 * viewport_size.x / maxf(points_wide, 1.0))) if portrait else 12
	for control in _panel.find_children("*", "Control", true, false):
		if not control.has_meta("base_font_size"):
			control.set_meta("base_font_size", control.get_theme_font_size("font_size"))
		var base: int = control.get_meta("base_font_size", 20)
		control.add_theme_font_size_override("font_size", maxi(min_font, roundi(base * (1.25 if portrait else 1.0) * s)))
		if control is HSlider:
			control.custom_minimum_size.y = maxf((96 if portrait else 52) * s, minimum_touch.y)
			if control.name == "video_fov":
				control.editable = not portrait and int(Settings.get_value("video.camera_mode", 0)) == 0
				control.modulate.a = 1.0 if control.editable else 0.4
				control.tooltip_text = "Centered landscape field of view; close and portrait views frame automatically"
		elif control is Button:
			control.custom_minimum_size.y = maxf((96 if portrait else 44) * s, minimum_touch.y)
			if control is CheckButton:
				control.custom_minimum_size.x = minimum_touch.x
			else:
				if not control.has_meta("base_minimum_width"):
					control.set_meta("base_minimum_width", control.custom_minimum_size.x)
				control.custom_minimum_size.x = maxf(float(control.get_meta("base_minimum_width")), minimum_touch.x)
			if control is OptionButton:
				control.custom_minimum_size.x = 190 * s
				var popup: PopupMenu = control.get_popup()
				# Popups are separate windows: match readable text and touch rows
				# without changing the closed control or portrait panel geometry.
				var popup_font_size: int = maxi(control.get_theme_font_size("font_size"), ceili(16 * viewport_size.y / window_size.y))
				popup.add_theme_font_size_override("font_size", popup_font_size)
				var line_height: float = popup.get_theme_font("font").get_height(popup_font_size)
				popup.add_theme_constant_override("v_separation", maxi(4, ceili(minimum_touch.y - line_height)))
		elif control is TabContainer:
			for key in ["tab_selected", "tab_unselected", "tab_hovered"]:
				var style: = UiTheme.button_style(UiTheme.SURFACE if key == "tab_selected" else UiTheme.PANEL)
				style.content_margin_top = (32 if portrait else 10) * s
				style.content_margin_bottom = (32 if portrait else 10) * s
				control.add_theme_stylebox_override(key, style)
