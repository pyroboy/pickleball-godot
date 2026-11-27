extends Control
## Main menu (Beta 1 rows, docs/GAME_INTERFACE_UPDATE.md Stage 1 item 2): title art (+ BETA tag),
## founder note (beta), PLAY DOUBLES, Singles | Practice, Controls lesson | Settings,
## Send report (beta), Pose Studio (phone, not beta), status, progress bar, version line.
## Open play (Stage 2): one button under PLAY DOUBLES opens the court board; PLAY on the board
## shows the matchup while the court loads; "Tap when ready" enters the match.
## Overlays (settings, Send report, first launch, court board, matchup, You) all go in `_overlay`
## and close with `_on_close()`.
## Stage 3 (s3-home): the top bar's player card as one compact row above the title art (You in
## `_overlay`; Settings stays the menu's own row). With the setting `interface.court_home` on,
## the court board is the home: it opens once the first-launch overlay (if any) has closed, and
## every time the title opens (so Leave court returns to it); its Back reads "Menu" and shows
## this menu. Off (default): exactly the Beta 1 menu.
## Stage 4 (s4-home-wiring): the tab bar Play · You · Locker lives on the home board, so it shows
## only with court home on; You and the Locker open over the board (`_overlay`, the board kept in
## `_home_board`) and Back returns to it. Off: no tab bar; You opens from the player card and the
## Shot book and the Locker open from You. The Shot book's Watch / Trial / Practise load the match
## through the existing flow (mode "trial", tree meta "shot_trial"); leaving a trial sets
## "return_to_shot" and this title reopens that shot's detail. The board's Tournament entry opens
## the Court 1 Cup over the board; its PLAY shows the cup matchup and loads like open play.
## V2 Home (docs/GAME_INTERFACE_PLAN_V2.md milestone 1, setting `interface.v2_home`): the hero
## lobby (hero_home.gd) replaces the menu column. Its taps reach the same routes below; `_play`,
## `_settings` and `_open_play` then point at its PLAY, Settings and Court Board buttons for focus.

## Every word the title shows, in one place.
const WORDS := {
 "beta_tag": "BETA",
 "founder_note": "Thank you for playing the first builds.\nSomething odd? Tap Send report below.",
 "play_doubles": "PLAY DOUBLES",
 "play_doubles_note": "You + AI partner vs 2 AI\nCasual · slow-motion aiming",
 "open_play": "Open play",
 "open_play_note": "Six AI regulars · partner drawn · games to 7",
 "singles": "Singles",
 "practice": "Practice",
 "lesson": "Controls lesson",
 "settings": "Settings",
 "send_report": "Send report",
 "pose_studio": "Pose Studio",
 "home_back": "Menu",
 "beta_suffix": " beta",
 "loading": "Loading court resources…",
 "preparing_court": "Preparing the court…",
 "preparing_visuals": "Preparing shot visuals…",
 "paused_loading": "Paused. Return to continue loading.",
 "release_hit": "Release HIT / Space to enter the court.",
 "closing": "Closing…",
 "fail_load": "The court could not load. Please try again.",
 "fail_start": "Loading could not start. Please try again.",
 "fail_scene": "The court scene is unavailable.",
 "fail_visuals": "Shot visuals could not prepare. Please try again.",
 "fail_entry": "The court entry is already active. Please try again.",
 "fail_open": "The court could not open. Please try again.",
}

const AimPrewarm = preload("res://scripts/ui/aim_presentation_prewarm.gd")
const MatchEntryGate = preload("res://scripts/ui/match_entry_gate.gd")
var _aim_prewarm_report: Dictionary = {}
var _aim_prewarm_active := false
var _loading_quit_requested := false
var _loading_close_active := false
var _game_load_pending := false
var _loading_close_report: Dictionary = {}

const GAME_PATH: = "res://scenes/game.tscn"
const BETA_REPORT_PATH: = "res://scripts/ui/beta_report.gd"
const SettingsPanel = preload("res://scripts/ui/settings_panel.gd")
const FirstLaunch = preload("res://scripts/ui/first_launch.gd")
const Layout = preload("res://scripts/ui/mobile_layout.gd")
const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const MenuBallScene = preload("res://scripts/ui/menu_ball_scene.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const BuildInfo = preload("res://scripts/build_info.gd")
const PlayerProfile = preload("res://scripts/player_profile.gd")
const OpenPlayCourt = preload("res://scripts/open_play/open_play_court.gd")
const CourtBoard = preload("res://scripts/ui/court_board.gd")
const MatchupCard = preload("res://scripts/ui/matchup_card.gd")
const TopBar = preload("res://scripts/ui/top_bar.gd")
const YouScreen = preload("res://scripts/ui/you_screen.gd")
const LockerScreen = preload("res://scripts/ui/locker_screen.gd")
const TournamentScreen = preload("res://scripts/ui/tournament_screen.gd")
const Tournament = preload("res://scripts/open_play/tournament.gd")
const Locker = preload("res://scripts/progress/locker.gd")
const HeroHome = preload("res://scripts/ui/hero_home.gd")
const PlayChooser = preload("res://scripts/ui/play_chooser.gd")
const LAST_MODE_KEY := "play_last_mode"   # profile: "casual" / "rated", the chooser's last pick
var _chooser_entry := false          # the matchup on screen came from the Play chooser (Back -> chooser)
var _board_from_chooser := false     # the board was opened from the chooser (Back -> chooser)
const V2_HOME_KEY := "interface.v2_home"
var _hero: Control                   # V2 Home (setting interface.v2_home), else null
var _ball_scene: Node
## The profile key where the cup lives between screens (open_play_match.gd CUP_KEY).
const CUP_KEY := "cup_active"
const COURT_HOME_KEY := "interface.court_home"
const OPEN_PLAY_LEVELS := ["Easy", "Medium", "Hard"]
const NEON := Color("d2ee2c")          # Pixel Pickleball neon yellow-green (the ball)
const CREAM := Color("f3ead2")
## Portrait sizes in canvas units (720 wide; on a 375 pt phone 1 pt = 1.92 units):
## touch targets >= 85 (44 pt), body text >= 27 (14 pt). Button captions use the pixel font.
const BUTTON_HEIGHT := 88.0
const PRIMARY_HEIGHT := 104.0
const BODY_PX := 28.0
const PRIMARY_FONT_PX := 45.0
const MAIN_FONT_PX := 36.0
const QUIET_FONT_PX := 27.0
const TAG_FONT_PX := 27.0
var _word2: Label
var _top_bar: Control
var _shade: TextureRect
var _panel: PanelContainer
var _margin: MarginContainer
var _scroll: ScrollContainer
var _word: Label
var _logo_panel: PanelContainer
var _content: VBoxContainer
var _logo: TextureRect
var _beta_row: HBoxContainer
var _beta_tag: PanelContainer
var _beta_label: Label
var _founder: Label
var _play: Button
var _play_note: Label
var _open_play: Button
var _open_play_note: Label
var _open_play_loading := false      # the matchup waits for the court to load (no auto-enter)
var _open_play_entering := false     # "Tap when ready" was tapped: the existing entry runs
var _mode_row: HBoxContainer
var _tool_row: HBoxContainer
var _lesson: Button
var _settings: Button
var _report: Button
var _studio: Button
var _status: Label
var _progress: ProgressBar
var _version: Label
var _loading: = false
var _finishing: = false
var _progress_value: = 0.0
var _overlay: Node
var _motion: = 0.0
var _redraw_clock: = 0.0
var _buttons: Array[Button] = []
var _portrait_fit_pending: = false
var _home_board: Control             # the court board while You, the Locker or the cup sits over it
var _cup_entry := false              # the matchup on screen is a cup match (Back -> the cup)

func _ready() -> void :
 get_tree().paused = false
 Engine.time_scale = 1.0
 # Menus don't need 60 fps: cap the title at 30 on the phone to save battery and heat
 # (the match sets 60 again in mobile_controls.gd setup; pause drops to 5).
 if OS.has_feature("mobile"): Engine.max_fps = 30
 PlayerProfile.start_session()
 Locker.apply_to_settings()          # the equipped looks into Settings (writes nothing when none)
 theme = UiTheme.create()
 UiTheme.crisp(self)
 # 3D backdrop: the neon ball in the lower-right corner, tilt-shifted (menu_ball_scene)
 if not _v2_home():                  # V2 Home builds its own court with the hero on it
  _ball_scene = MenuBallScene.new()
  add_child(_ball_scene)
 # darken the left side so the borderless menu reads over the scene
 _shade = TextureRect.new()
 var grad := Gradient.new()
 grad.set_color(0, Color(0.03, 0.05, 0.07, 0.72))
 grad.set_color(1, Color(0.03, 0.05, 0.07, 0.0))
 grad.set_offset(1, 1.0)
 var gt := GradientTexture2D.new()
 gt.gradient = grad
 gt.fill_from = Vector2(0.0, 0.5)
 gt.fill_to = Vector2(0.78, 0.5)
 gt.width = 64
 gt.height = 8
 _shade.texture = gt
 _shade.stretch_mode = TextureRect.STRETCH_SCALE
 _shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 _shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(_shade)
 _panel = PanelContainer.new()
 _panel.add_theme_stylebox_override("panel", StyleBoxFlat.new())
 (_panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(0, 0, 0, 0)
 add_child(_panel)
 var margin: = MarginContainer.new()
 _margin = margin
 for side in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 26)
 _panel.add_child(margin)
 _scroll = ScrollContainer.new()
 _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 _scroll.mouse_filter = Control.MOUSE_FILTER_STOP
 _scroll.follow_focus = true
 _scroll.hide()
 margin.add_child(_scroll)
 _content = VBoxContainer.new()
 _content.add_theme_constant_override("separation", 16)
 margin.add_child(_content)
 var word: = Label.new()
 _word = word
 word.text = "PIXEL"
 word.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 word.add_theme_color_override("font_color", CREAM)
 UiTheme.use_pixel(word, 18)
 _content.add_child(word)
 word.visible = false          # the title art below carries the name
 _word2 = Label.new()
 _word2.text = "PICKLEBALL"
 _word2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 _word2.add_theme_color_override("font_color", NEON)
 _word2.add_theme_color_override("font_shadow_color", Color(0.02, 0.2, 0.08, 0.9))
 _word2.add_theme_constant_override("shadow_offset_x", 3)
 _word2.add_theme_constant_override("shadow_offset_y", 3)
 UiTheme.use_pixel(_word2, 36)
 _content.add_child(_word2)
 _word2.visible = false
 # Top bar (Stage 3): the player card only; Settings is already a menu row.
 _top_bar = TopBar.new()
 _top_bar.name = "TopBar"
 _top_bar.setup(TopBar.view_now(), {"show_settings": false, "looks_dot": not _court_home()})
 _top_bar.you_pressed.connect(_open_you)
 _top_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
 _content.add_child(_top_bar)
 var logo_panel: = PanelContainer.new()
 _logo_panel = logo_panel
 var paper: = StyleBoxFlat.new()
 paper.bg_color = Color(0, 0, 0, 0)
 paper.anti_aliasing = false
 paper.set_corner_radius_all(4)
 paper.border_width_bottom = 0
 paper.content_margin_left = 14
 paper.content_margin_right = 14
 paper.content_margin_top = 16
 paper.content_margin_bottom = 16
 logo_panel.add_theme_stylebox_override("panel", paper)
 _content.add_child(logo_panel)

 _logo = TextureRect.new()
 _logo.texture = load("res://assets/branding/title-logo.png")   # tools/bake_branding.py
 _logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 _logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
 UiTheme.crisp(_logo)
 _logo.custom_minimum_size.y = 140
 logo_panel.add_child(_logo)
 var beta: bool = RuntimePolicy.beta_build
 if beta: _build_beta_rows()
 _play = _button(WORDS.play_doubles, _start_doubles, _content, PRIMARY_FONT_PX)
 _play.set_meta("height", PRIMARY_HEIGHT)
 UiTheme.make_primary(_play)
 _play_note = _body_label(WORDS.play_doubles_note, UiTheme.MUTED)
 _content.add_child(_play_note)
 _open_play = _button(WORDS.open_play, _open_court_board, _content, MAIN_FONT_PX)
 _open_play_note = _body_label(WORDS.open_play_note, UiTheme.MUTED)
 _content.add_child(_open_play_note)
 _mode_row = _row()
 _button(WORDS.singles, start_match, _mode_row, MAIN_FONT_PX)
 _button(WORDS.practice, _start_practice, _mode_row, MAIN_FONT_PX)
 _tool_row = _row()
 _lesson = _button(WORDS.lesson, _start_lesson, _tool_row, QUIET_FONT_PX)
 UiTheme.make_quiet(_lesson, UiTheme.BLUE)
 _settings = _button(WORDS.settings, _open_settings, _tool_row, QUIET_FONT_PX)
 UiTheme.make_quiet(_settings, UiTheme.BLUE)
 if beta:
  _report = _button(WORDS.send_report, _open_report, _content, QUIET_FONT_PX)
  UiTheme.make_quiet(_report, UiTheme.GOLD)
 if RuntimePolicy.mobile_runtime and not beta:
  _studio = _button(WORDS.pose_studio, _start_pose_studio, _content, QUIET_FONT_PX)
  UiTheme.make_quiet(_studio, UiTheme.MUTED)
 _status = _body_label("", UiTheme.MUTED)
 _content.add_child(_status)
 _progress = ProgressBar.new()
 _progress.show_percentage = true
 _progress.custom_minimum_size.y = 20
 _progress.visible = false
 _content.add_child(_progress)
 _version = _body_label(BuildInfo.label() + (WORDS.beta_suffix if beta else ""), UiTheme.MUTED)
 _content.add_child(_version)
 get_viewport().size_changed.connect(_fit)
 resized.connect(_fit)
 _panel.resized.connect(_center_panel)
 _content.minimum_size_changed.connect(_queue_portrait_fit)
 _fit()
 call_deferred("_fit")
 if _v2_home(): _build_hero()
 _play.grab_focus()
 call_deferred("_open_first_launch")

## BETA pill under the title art (gold plate; the word itself says it) and the founder note.
func _build_beta_rows() -> void:
 _beta_row = HBoxContainer.new()
 _content.add_child(_beta_row)
 _beta_tag = PanelContainer.new()
 _beta_tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
 var pill: = UiTheme.pill_style()
 pill.bg_color = UiTheme.GOLD
 pill.border_color = UiTheme.GOLD.lightened(0.3)
 pill.shadow_color = UiTheme.GOLD.darkened(0.45)
 _beta_tag.add_theme_stylebox_override("panel", pill)
 _beta_row.add_child(_beta_tag)
 _beta_label = Label.new()
 _beta_label.text = WORDS.beta_tag
 _beta_label.add_theme_color_override("font_color", UiTheme.PANEL)
 UiTheme.use_pixel(_beta_label, TAG_FONT_PX)
 _beta_tag.add_child(_beta_label)
 _founder = _body_label(WORDS.founder_note, CREAM)
 _content.add_child(_founder)

func _body_label(text: String, color: Color) -> Label:
 var label: = Label.new()
 label.text = text
 label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.add_theme_color_override("font_color", color)
 return label

## A row of equal-width buttons.
func _row() -> HBoxContainer:
 var row: = HBoxContainer.new()
 row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 _content.add_child(row)
 return row

## Every menu button: pixel font, centred caption, in `_buttons` so loading disables it.
## The theme's plain plate unless the caller applies make_primary / make_quiet.
func _button(caption: String, action: Callable, parent: Node, font_px: float) -> Button:
 var button: = Button.new()
 button.text = caption
 button.alignment = HORIZONTAL_ALIGNMENT_CENTER
 button.add_theme_font_override("font", UiTheme.pixel_font())
 button.set_meta("caption", caption)
 button.set_meta("font_px", font_px)
 button.set_meta("height", BUTTON_HEIGHT)
 button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 button.custom_minimum_size.y = BUTTON_HEIGHT
 button.pressed.connect(action)
 parent.add_child(button)
 _buttons.append(button)
 return button

## Title art height for the menu column's width (keeps its pixel aspect).
func _logo_height(width: float) -> float:
 var tex: Texture2D = _logo.texture
 if tex == null: return 0.0
 # the art spans the full menu column width
 return floorf(width * float(tex.get_height()) / float(tex.get_width()))

func _fit() -> void :
 if not is_instance_valid(_panel): return
 var safe: = Layout.safe_rect(get_viewport())
 var viewport_size: = get_viewport().get_visible_rect().size
 var portrait: = Layout.is_portrait(viewport_size)
 # Wide windows still use the tall authored canvas. Convert physical pixels
 # back to canvas units so labels and touch targets do not shrink with it.
 var s: = Layout.scale_for(viewport_size) if portrait else viewport_size.y / maxf(1.0, get_window().size.y)
 _fit_content(portrait, s, safe)
 var width: = minf(safe.size.x - 36.0 * s if portrait else safe.size.x * 0.5, 680.0 * s)
 var height: = minf(safe.size.y - 40.0 * s, 600.0 * s)
 _panel.size = Vector2(width, height)
 _panel.position = _panel_origin(safe, _panel.size)
 if portrait:
  _logo.custom_minimum_size.y = _logo_height(width - 12.0 * s)
  _queue_portrait_fit()
 call_deferred("_center_panel")
 queue_redraw()

func _fit_content(portrait: bool, s: float, safe: Rect2) -> void:
 # Both layouts use the existing bounded scroller; portrait uses design units
 # so high-density framebuffers retain the same touch/text proportions.
 var parent: Node = _scroll
 var focus: Control = get_viewport().gui_get_focus_owner()
 var restore_focus: = is_instance_valid(focus) and _content.is_ancestor_of(focus)
 if _content.get_parent() != parent:
  _content.reparent(parent, false)
 _scroll.visible = true
 if restore_focus and not focus.has_focus(): focus.grab_focus()
 _content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 # Landscape (Mac windows only; the phone is portrait) uses about half the portrait sizes.
 var k: = 1.0 if portrait else 0.5
 var body: = roundi(BODY_PX * s) if portrait else ceili(16 * s)
 theme.default_font_size = body
 var panel_style: StyleBoxFlat = _panel.get_theme_stylebox("panel")
 panel_style.content_margin_left = 0.0
 panel_style.content_margin_right = 0.0
 panel_style.content_margin_top = 18.0 * s if portrait else 0.0
 panel_style.content_margin_bottom = 18.0 * s if portrait else 0.0
 for side in ["left", "right", "top", "bottom"]:
  var narrow: bool = side in ["left", "right"]
  _margin.add_theme_constant_override("margin_" + side, roundi((6 if narrow else 26) * s) if portrait else roundi(20 * s))
 _content.add_theme_constant_override("separation", roundi(16 * s) if portrait else roundi(6 * s))
 for row in [_mode_row, _tool_row]:
  row.add_theme_constant_override("separation", roundi(14 * s * k))
 _word.add_theme_font_size_override("font_size", UiTheme.pixel_size(36 * s) if portrait else UiTheme.pixel_size(18 * s))
 _word2.add_theme_font_size_override("font_size", UiTheme.pixel_size(72 * s) if portrait else UiTheme.pixel_size(36 * s))
 for label in [_status, _version, _play_note, _open_play_note, _founder]:
  if label != null: label.add_theme_font_size_override("font_size", body)
 if _beta_label != null:
  _beta_label.add_theme_font_size_override("font_size", UiTheme.pixel_size(TAG_FONT_PX * s * k))
  var pill: StyleBoxFlat = _beta_tag.get_theme_stylebox("panel")
  pill.content_margin_left = 14.0 * s * k
  pill.content_margin_right = 14.0 * s * k
  pill.content_margin_top = 6.0 * s * k
  pill.content_margin_bottom = 6.0 * s * k
 theme.set_font_size("font_size", "ProgressBar", UiTheme.pixel_size(18 * s))
 if portrait:
  _progress.remove_theme_font_size_override("font_size")
 else:
  _progress.add_theme_font_size_override("font_size", ceili(16 * s))
  _logo.custom_minimum_size.y = _logo_height(minf(safe.size.x * 0.5, 610.0 * s))
 _progress.custom_minimum_size.y = 20 * s
 var paper: StyleBoxFlat = _logo_panel.get_theme_stylebox("panel")
 paper.content_margin_left = 0.0
 paper.content_margin_right = 0.0
 paper.content_margin_top = 0.0
 paper.content_margin_bottom = 8.0 * s
 for button in _buttons:
  var tall: float = float(button.get_meta("height", BUTTON_HEIGHT))
  button.custom_minimum_size.y = ceili(tall * s) if portrait else ceili(40 * s)
  button.add_theme_font_size_override("font_size", UiTheme.pixel_size(float(button.get_meta("font_px", MAIN_FONT_PX)) * s * k))
  # Let the scroll viewport cancel a pressed button when a finger starts a drag.
  button.mouse_filter = Control.MOUSE_FILTER_PASS

# Content wrapping and the loading row can change after containers lay out.
# Resize only the portrait panel here, keeping it bounded by the safe viewport.
func _queue_portrait_fit() -> void:
 if _portrait_fit_pending or not is_inside_tree(): return
 if not Layout.is_portrait(get_viewport().get_visible_rect().size): return
 _portrait_fit_pending = true
 call_deferred("_fit_portrait_height")

func _fit_portrait_height() -> void:
 _portrait_fit_pending = false
 if not is_instance_valid(_panel) or not is_inside_tree(): return
 var viewport_size: = get_viewport().get_visible_rect().size
 if not Layout.is_portrait(viewport_size): return
 var s: = Layout.scale_for(viewport_size)
 var safe: = Layout.safe_rect(get_viewport())
 var panel_style: StyleBox = _panel.get_theme_stylebox("panel")
 var frame_height: float = panel_style.get_minimum_size().y + _margin.get_theme_constant("margin_top") + _margin.get_theme_constant("margin_bottom")
 var desired_height: float = _content.get_combined_minimum_size().y + frame_height
 _panel.size.y = minf(ceilf(desired_height) + 1.0, safe.size.y - 40 * s)
 _center_panel()
 if not _content.sort_children.is_connected(_reveal_portrait_focus):
  _content.sort_children.connect(_reveal_portrait_focus, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
 _content.queue_sort()

# Focus following normally runs only when focus changes. Wrapping/rotation may
# move the already-focused action, so reveal it after container layout settles.
func _reveal_portrait_focus() -> void:
 if not is_inside_tree(): return
 if not Layout.is_portrait(get_viewport().get_visible_rect().size): return
 var focus: Control = get_viewport().gui_get_focus_owner()
 if is_instance_valid(focus) and _content.is_ancestor_of(focus):
  _scroll.ensure_control_visible(focus)

func _center_panel() -> void :
 if not is_instance_valid(_panel) or not is_inside_tree(): return
 var safe: = Layout.safe_rect(get_viewport())
 _panel.position = _panel_origin(safe, _panel.size)

## The menu hugs the left edge, a little above centre (the ball owns the lower right).
func _panel_origin(safe: Rect2, panel_size: Vector2) -> Vector2:
 var s: = Layout.scale_for(get_viewport().get_visible_rect().size)
 return Vector2(safe.position.x + 18.0 * s, safe.position.y + maxf(20.0 * s, (safe.size.y - panel_size.y) * 0.38))

## Pixel-art court backdrop: night court with kitchen zones, a dithered sky band and a
## ball bouncing across. Everything is drawn on a coarse pixel grid (PX) so it reads as
## pixel art at any resolution; no textures, no per-frame allocations beyond the redraw.
const PX: = 6.0
const COURT_DARK: = Color("11303a")
const COURT: = Color("1a4a50")
const KITCHEN: = Color("1f5a5c")
const LINE: = Color(0.86, 0.94, 0.86, 0.32)
const BALL: = Color("e9f56a")

func _snap(v: float) -> float:
 return floorf(v / PX) * PX

func _px_rect(x: float, y: float, w: float, h: float, color: Color) -> void:
 draw_rect(Rect2(_snap(x), _snap(y), maxf(PX, _snap(w)), maxf(PX, _snap(h))), color)

func _draw() -> void :
 draw_rect(Rect2(Vector2.ZERO, size), UiTheme.BACKDROP)
 if _loading:
  var x: = size.x * 0.5 + sin(_motion * 4.0) * 30.0
  _px_rect(x, minf(size.y - 24.0, _panel.position.y + _panel.size.y + 18.0), PX * 2, PX * 2, UiTheme.ACCENT)

func _process(delta: float) -> void:
 var _pt := Time.get_ticks_usec()
 _perf_process(delta)
 PerfMonitor.record("proc.title_screen", Time.get_ticks_usec() - _pt)

func _perf_process(delta: float) -> void:
 if _hero != null:
  _hero.set_status(_status.text)
  _hero.set_live(not _loading and not is_instance_valid(_overlay))   # nothing runs under another screen
 # Ambient backdrop motion at ~15 fps (the pixel ball steps anyway; saves redraws).
 _motion += delta
 _redraw_clock += delta
 if _redraw_clock >= 1.0 / 15.0 or _loading:
  _redraw_clock = 0.0
  queue_redraw()
 if not _loading or _finishing or _loading_quit_requested: return
 var progress: Array = []
 var state: = ResourceLoader.load_threaded_get_status(GAME_PATH, progress)
 if not progress.is_empty():
  _progress_value = maxf(_progress_value, clampf(float(progress[0]), 0.0, 1.0))
  _progress.value = _progress_value * 100.0
  if _open_play_loading and is_instance_valid(_overlay) and _overlay.has_method("set_progress"): _overlay.set_progress(_progress_value)
 if state == ResourceLoader.THREAD_LOAD_LOADED:
  _finishing = true
  _progress.value = 100.0
  _status.text = WORDS.preparing_court
  # Open play: the matchup's "Tap when ready" enters; the loaded scene waits in the loader.
  if _open_play_loading:
   if is_instance_valid(_overlay) and _overlay.has_method("set_ready"): _overlay.set_ready()
  else:
   call_deferred("_enter_match")
 elif state == ResourceLoader.THREAD_LOAD_FAILED or state == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
  _fail(WORDS.fail_load)

func _start_practice() -> void :
 if _loading or is_instance_valid(_overlay): return
 start_match("practice")

## Pose Studio from the main menu: the court loads (the studio poses its players) and the
## studio opens over it at once; leaving the studio comes back here.
func _start_pose_studio() -> void:
 if _loading or is_instance_valid(_overlay): return
 get_tree().set_meta("open_pose_studio", true)
 start_match("singles")

func _start_doubles() -> void:
 start_match("doubles")

func _start_lesson() -> void:
 start_match("lesson")

## mode: singles, doubles, practice, or lesson (a singles court with the controls lesson:
## game.gd adds ControlsLesson when the tree meta "controls_lesson" is true).
func start_match(mode: String = "singles") -> void :
 if _loading or is_instance_valid(_overlay): return
 if get_tree().has_meta("open_play_lineup"): get_tree().remove_meta("open_play_lineup")
 _begin_load(mode)

## The load start, split from start_match's overlay guard: open play starts it under the matchup.
func _begin_load(mode: String) -> void:
 if _loading: return
 if mode == "practice": get_tree().set_meta("open_practice", true)
 elif get_tree().has_meta("open_practice"): get_tree().remove_meta("open_practice")
 if mode == "lesson": get_tree().set_meta("controls_lesson", true)
 elif get_tree().has_meta("controls_lesson"): get_tree().remove_meta("controls_lesson")
 # "trial": the caller set "shot_trial"; every other mode drops a stale one.
 if mode != "trial" and get_tree().has_meta("shot_trial"): get_tree().remove_meta("shot_trial")
 get_tree().set_meta("local_doubles", mode == "doubles")
 _loading = true
 _finishing = false
 _progress_value = 0.0
 _status.text = WORDS.loading
 _progress.visible = true
 for button in _buttons: button.disabled = true
 _hero_disabled(true)
 var error: = ResourceLoader.load_threaded_request(GAME_PATH, "PackedScene", false)
 _game_load_pending = error == OK
 if error != OK: _fail(WORDS.fail_start)

func request_loading_back() -> bool:
 if not _loading:return false
 if _loading_quit_requested:return true
 _loading_quit_requested=true
 _status.text=WORDS.closing
 if _aim_prewarm_active:AimPrewarm.cancel_for(get_tree().root)
 else:call_deferred("_complete_loading_quit")
 return true

func _complete_loading_quit() -> void:
 if _aim_prewarm_active or _loading_close_active or not _loading_quit_requested:return
 _loading_close_active=true
 var tree := get_tree()
 var start := Time.get_ticks_usec()
 _loading_close_report={"phase":"drain_threaded_load","started_usec":start,"pending_at_start":_game_load_pending,"poll_frames":0,"get_calls":0}
 # ResourceLoader has no cancel API. Keep its worker alive until terminal,
 # then consume the request once; never call get while it would block.
 while _game_load_pending:
  var state := ResourceLoader.load_threaded_get_status(GAME_PATH)
  _loading_close_report["last_load_status"]=state
  if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   _loading_close_report["poll_frames"]+=1
   await tree.process_frame
   if not is_inside_tree():return
   continue
  _game_load_pending=false
  if state==ResourceLoader.THREAD_LOAD_LOADED or state==ResourceLoader.THREAD_LOAD_FAILED:
   var unused_resource: Resource=ResourceLoader.load_threaded_get(GAME_PATH)
   _loading_close_report["get_calls"]+=1
   unused_resource=null
  break
 _loading_close_report["drain_usec"]=Time.get_ticks_usec()-start
 _loading_close_report["phase"]="release_completed_coroutines"
 # Allow the prewarm / held-action coroutine to return and drop PackedScene
 # and private resource references before renderer and loader shutdown.
 for index in 2:await tree.process_frame
 if not is_inside_tree():return
 _loading_close_report["phase"]="quit"
 _loading_close_report["elapsed_usec"]=Time.get_ticks_usec()-start
 tree.quit()

func _enter_match() -> void :
 if not is_inside_tree() or _loading_quit_requested:return
 var packed: = ResourceLoader.load_threaded_get(GAME_PATH) as PackedScene
 _game_load_pending=false
 if packed == null:
  _fail(WORDS.fail_scene)
  return
 # Keep the existing title loading UI/latch until presentation is ready.
 # A resize during warming invalidates the extent key and warms the latest
 # viewport before the Game is created; no live match is paused or reset.
 var viewport := get_viewport()
 var settings := get_node("/root/Settings")
 while is_inside_tree():
  _status.text = WORDS.preparing_visuals
  var extent := Vector2i(viewport.get_visible_rect().size)
  var options := {"external_loading":true,"blur":float(settings.get_value("video.focus_blur",.65)),"dim":float(settings.get_value("video.focus_dim",.14)),"arc_style":int(settings.get_value("video.focus_arc_style",0)),"shadow_quality":int(settings.get_value("video.shadow_quality",1))}
  _aim_prewarm_active=true
  _aim_prewarm_report = await AimPrewarm.prepare(get_tree().root,extent,options)
  _aim_prewarm_active=false
  if not is_inside_tree(): return
  if _loading_quit_requested:
   call_deferred("_complete_loading_quit")
   return
  if str(_aim_prewarm_report.status) not in ["completed","already_warm","headless_skipped"]:
   _fail(WORDS.fail_visuals)
   return
  # Await the existing pause policy as well as an inherited charge action.
  # Do not construct an interactive Game behind a paused title transition.
  while get_tree().paused or Input.is_action_pressed("ui_accept"):
   if _loading_quit_requested:return
   _status.text = WORDS.paused_loading if get_tree().paused else WORDS.release_hit
   await get_tree().process_frame
   if not is_inside_tree(): return
  # A rotation while paused or waiting for release must also revalidate.
  if extent == Vector2i(viewport.get_visible_rect().size): break
 var entry = MatchEntryGate.new()
 get_tree().root.add_child(entry)
 if not entry.arm():
  entry.queue_free()
  _fail(WORDS.fail_entry)
  return
 if not await entry.show_loading(): return
 var error: int = entry.change_scene(packed)
 if error != OK:
  entry.abort_before_scene()
  _fail(WORDS.fail_open)

func _fail(message: String) -> void :
 if get_tree().has_meta("local_doubles"): get_tree().remove_meta("local_doubles")
 if get_tree().has_meta("open_practice"): get_tree().remove_meta("open_practice")
 if get_tree().has_meta("open_pose_studio"): get_tree().remove_meta("open_pose_studio")
 if get_tree().has_meta("controls_lesson"): get_tree().remove_meta("controls_lesson")
 if get_tree().has_meta("open_play_lineup"): get_tree().remove_meta("open_play_lineup")
 if get_tree().has_meta("shot_trial"): get_tree().remove_meta("shot_trial")
 _cup_entry = false
 _chooser_entry = false
 if _open_play_loading:
  _open_play_loading = false
  _open_play_entering = false
  _close_overlay()
 _loading = false
 _finishing = false
 _progress.visible = false
 _status.text = message
 for button in _buttons: button.disabled = false
 _hero_disabled(false)
 _play.grab_focus()

func _open_settings() -> void :
 if _loading or is_instance_valid(_overlay): return
 _overlay = SettingsPanel.new()
 _overlay.process_mode = Node.PROCESS_MODE_ALWAYS
 _overlay.set_meta("on_close", _settings_closed)
 add_child(_overlay)

func _settings_closed() -> void :
 _overlay = null
 if is_instance_valid(_settings): _settings.grab_focus()

## Send report (beta builds): loaded at press time, same close contract as Settings.
func _open_report() -> void:
 if _loading or is_instance_valid(_overlay): return
 _overlay = load(BETA_REPORT_PATH).new()
 _overlay.process_mode = Node.PROCESS_MODE_ALWAYS
 _overlay.set_meta("on_close", _report_closed)
 add_child(_overlay)

func _report_closed() -> void:
 _overlay = null
 if is_instance_valid(_report): _report.grab_focus()

## First launch: the "where did you hear" question, then the lesson offer (first_launch.gd).
func _open_first_launch() -> void:
 if not is_inside_tree() or _loading or is_instance_valid(_overlay): return
 if not FirstLaunch.should_show():
  _open_home()
  return
 _overlay = FirstLaunch.new()
 _overlay.set_meta("on_close", _first_launch_closed)
 _overlay.set_meta("on_lesson", _start_lesson)
 add_child(_overlay)

func _first_launch_closed() -> void:
 _overlay = null
 if is_instance_valid(_play): _play.grab_focus()
 # Deferred: "Start the lesson" starts its load right after this callback (no board then).
 call_deferred("_open_home")

# ------------------------------------------------------------------ home and You (Stage 3)

func _court_home() -> bool:
 return bool(get_node("/root/Settings").get_value(COURT_HOME_KEY, false))

## Court home on: the board over the menu (nothing else open, nothing loading).
func _open_home() -> void:
 if not is_inside_tree() or _loading or is_instance_valid(_overlay): return
 if _court_home(): _show_court_board()
 _reopen_shot()

## The player card: You in `_overlay` (Back returns to the menu).
func _open_you() -> void:
 if _loading or is_instance_valid(_overlay): return
 var you: Control = YouScreen.new()
 you.name = "You"
 you.setup(TopBar.view_now())
 you.shot_action.connect(_start_shot)
 you.set_meta("on_close", _you_closed)
 _overlay = you
 add_child(you)

func _you_closed() -> void:
 _overlay = null
 if _hero != null: _hero.refresh()
 if is_instance_valid(_play): _play.grab_focus()

# ------------------------------------------------------------------ Stage 4 (s4-home-wiring)

## The board's tab bar: You or the Locker over the board (Back returns to the board).
func _on_tab(id: String) -> void:
 if _loading or not _board_on_top(): return
 if id == "you":
  _open_over_board(_board_you())
 elif id == "locker":
  var locker: Control = LockerScreen.new()
  locker.name = "Locker"
  locker.setup()
  _open_over_board(locker)

func _board_on_top() -> bool:
 return is_instance_valid(_overlay) and _overlay.name == "CourtBoard" and not _overlay.has_open_screen()

## You for the home board: no Locker entry while the board has the Locker tab.
func _board_you() -> Control:
 var you: Control = YouScreen.new()
 you.name = "You"
 var tabs: bool = bool((_overlay.get("options") as Dictionary).get("tab_bar", false))
 you.setup(TopBar.view_now(), {"locker_entry": not tabs})
 you.shot_action.connect(_start_shot)
 return you

## A screen over the open board: it becomes `_overlay` (Back / PauseController reach it), the board waits.
func _open_over_board(screen: Control) -> void:
 _home_board = _overlay as Control
 _overlay = screen
 if not screen.has_signal("back_requested"): screen.set_meta("on_close", _over_board_closed)
 add_child(screen)

## Back from You, the Locker or the cup: the board again, its dots and lines refreshed.
func _over_board_closed() -> void:
 var board: Control = _home_board
 _home_board = null
 _overlay = board if is_instance_valid(board) else null
 if is_instance_valid(board):
  # the board's own "sub screen closed" step: refresh (lines, tab dots) and focus on PLAY
  if board.has_method("_sub_closed"): board._sub_closed()
  else: board.refresh()
 elif is_instance_valid(_play): _play.grab_focus()

## Shot book Watch / Trial / Practise: tree meta "shot_trial" and the match loads (mode "trial").
func _start_shot(kind: String, key: String, speed: float) -> void:
 if _loading or key.is_empty(): return
 _close_overlay()
 if get_tree().has_meta("open_play_lineup"): get_tree().remove_meta("open_play_lineup")
 get_tree().set_meta("shot_trial", {"key": key, "mode": kind, "speed": speed})
 _begin_load("trial")

## Back from a trial (tree meta "return_to_shot"): You -> Shot book -> that shot's detail
## (over the board when court home is on).
func _reopen_shot() -> void:
 if not get_tree().has_meta("return_to_shot"): return
 var key := str(get_tree().get_meta("return_to_shot"))
 get_tree().remove_meta("return_to_shot")
 if key.is_empty() or _loading: return
 var you: Control
 if _board_on_top():
  you = _board_you()
  _open_over_board(you)
 elif not is_instance_valid(_overlay):
  _open_you()
  you = _overlay as Control
 if not is_instance_valid(you) or you.name != "You": return
 you.open_shot_book()
 var book: Control = you.get("sub")
 if is_instance_valid(book) and book.has_method("open_detail"): book.open_detail(key)

## The board's Tournament entry: the saved cup (or none: START CUP) over the board.
func _open_tournament() -> void:
 if _loading or not _board_on_top(): return
 var screen: Control = TournamentScreen.new()
 screen.name = "Tournament"
 screen.setup(Tournament.from_dict(PlayerProfile.get_value(CUP_KEY, {})), _cup_options(_overlay))
 screen.play_pressed.connect(_on_cup_play)
 screen.new_cup_pressed.connect(_on_new_cup)
 screen.back_requested.connect(_close_tournament)
 _open_over_board(screen)

## Format and the board's Rec / Rated choice, for the cup screen and a new cup.
func _cup_options(board: Node) -> Dictionary:
 var rated: bool = is_instance_valid(board) and board.has_method("is_rated") and bool(board.is_rated())
 return {"format": _open_play_format(), "rated": rated}

func _close_tournament() -> void:
 if not is_instance_valid(_overlay) or _overlay.name != "Tournament": return
 var screen: Node = _overlay
 remove_child(screen)
 screen.queue_free()
 _over_board_closed()

## NEW CUP / START CUP: a fresh cup with the board's Rec / Rated choice, saved at once.
func _on_new_cup() -> void:
 if _loading or not is_instance_valid(_overlay) or _overlay.name != "Tournament": return
 var opts := _cup_options(_home_board)
 var cup: RefCounted = Tournament.new(-1, bool(opts.rated), int(opts.format))
 if not cup.start():
  push_warning("title: the cup could not start")
  return
 PlayerProfile.set_value(CUP_KEY, cup.to_dict())
 _overlay.setup(cup, opts)

## PLAY SEMIFINAL / PLAY FINAL: the cup matchup while the court loads (the open play entry).
func _on_cup_play() -> void:
 if _loading: return
 var cup: RefCounted = Tournament.from_dict(PlayerProfile.get_value(CUP_KEY, {}))
 if cup == null or cup.next_match().is_empty(): return
 cup.play_unseen()
 var lineup: Dictionary = cup.lineup_for()
 if lineup.is_empty(): return
 PlayerProfile.set_value(CUP_KEY, cup.to_dict())
 _close_overlay()
 var matchup: Control = MatchupCard.new()
 matchup.name = "Matchup"
 matchup.setup(MatchupCard.info_for_cup(cup, cup.next_match(), int(cup.current_format()), false))
 matchup.ready_pressed.connect(_open_play_enter)
 matchup.back_requested.connect(_matchup_back)
 _overlay = matchup
 add_child(matchup)
 get_tree().set_meta("open_play_lineup", lineup)
 _open_play_loading = true
 _cup_entry = true
 _begin_load("doubles")

# ------------------------------------------------------------------ open play (Stage 2)

func _open_play_format() -> int:
 return OpenPlayCourt.open_play_format(int(get_node("/root/Settings").get_value("gameplay.match_format", 0)))

func _open_play_level() -> String:
 return str(OPEN_PLAY_LEVELS[clampi(int(get_node("/root/Settings").get_value("gameplay.difficulty", 0)), 0, OPEN_PLAY_LEVELS.size() - 1)])

## Open play -> the court board in `_overlay`.
func _open_court_board() -> void:
 if _loading or is_instance_valid(_overlay): return
 _show_court_board()

func _show_court_board() -> void:
 var court: RefCounted = OpenPlayCourt.current()
 court.set_format(int(get_node("/root/Settings").get_value("gameplay.match_format", 0)))
 var board: Control = CourtBoard.new()
 board.name = "CourtBoard"
 var opts := {"level": _open_play_level(), "format": _open_play_format()}
 if _court_home(): opts["leave_caption"] = WORDS.home_back
 opts["tab_bar"] = _court_home()     # the tabs are home navigation: only on the home board
 board.setup(court, opts)
 board.play_pressed.connect(_open_play_go)
 board.back_requested.connect(_close_open_play)
 board.tab_pressed.connect(_on_tab)
 board.shot_action.connect(_start_shot)
 board.tournament_pressed.connect(_open_tournament)
 _overlay = board
 add_child(board)

## PLAY on the board: paddle in, the games you sit out are drawn, the next four are paired, and
## the matchup shows while the court loads (the load starts at once).
func _open_play_go() -> void:
 if _loading: return
 var court: RefCounted = OpenPlayCourt.current()
 court.paddle_in()
 court.play_unseen_games()
 var four: Dictionary = court.draw_next()
 if not court.next_game_has_you():
  push_warning("open play: you are not on court after the unseen games")
  return
 var fmt := _open_play_format()
 _close_overlay()
 var matchup: Control = MatchupCard.new()
 matchup.name = "Matchup"
 matchup.setup(MatchupCard.info_for(court, four, fmt, false))
 matchup.ready_pressed.connect(_open_play_enter)
 matchup.back_requested.connect(_matchup_back)
 _overlay = matchup
 add_child(matchup)
 get_tree().set_meta("open_play_lineup", court.lineup_for(four, fmt))
 _cup_entry = false
 _open_play_loading = true
 _begin_load("doubles")

## "Tap when ready": the existing entry (prewarm, MatchEntryGate, scene change).
func _open_play_enter() -> void:
 if not _open_play_loading or not _finishing or _open_play_entering: return
 _open_play_entering = true
 _enter_match()

## Back on the matchup: while loading (and once the entry runs), the existing loading back
## (drains the load, then quits); once loaded and not yet tapped, back to the board (the loaded scene is taken from the loader and dropped).
func _matchup_back() -> void:
 if not _open_play_loading: return
 if not _finishing or _open_play_entering:
  request_loading_back()
  return
 if _game_load_pending:
  var unused: Resource = ResourceLoader.load_threaded_get(GAME_PATH)
  unused = null
  _game_load_pending = false
 var cup_back := _cup_entry
 var chooser_back := _chooser_entry
 _fail("")
 if chooser_back:
  _open_play_chooser()
  return
 _show_court_board()
 if cup_back: _open_tournament()

func _close_open_play() -> void:
 if get_tree().has_meta("open_play_lineup"): get_tree().remove_meta("open_play_lineup")
 _close_overlay()
 if _board_from_chooser:
  _board_from_chooser = false
  _open_play_chooser()
  return
 if is_instance_valid(_open_play): _open_play.grab_focus()

func _close_overlay() -> void:
 for node in [_overlay, _home_board]:
  if is_instance_valid(node):
   if node.get_parent() == self: remove_child(node)
   node.queue_free()
 _overlay = null
 _home_board = null

# ------------------------------------------------------------------ V2 Home (milestone 1)

func _v2_home() -> bool:
 # No fallback argument: Settings uses DEFAULTS only when the caller passes none.
 return bool(get_node("/root/Settings").get_value(V2_HOME_KEY))

## The hero lobby over the (hidden) menu column; overlays still open above it.
func _build_hero() -> void:
 _panel.visible = false
 _shade.visible = false
 if is_instance_valid(_ball_scene):
  _ball_scene.visible = false
  _ball_scene.process_mode = Node.PROCESS_MODE_DISABLED
 _hero = HeroHome.new()
 _hero.name = "HeroHome"
 add_child(_hero)
 _hero.play_pressed.connect(_on_home_play)
 _hero.profile_pressed.connect(_open_you)
 _hero.settings_pressed.connect(_open_settings)
 _hero.locker_pressed.connect(_open_locker)
 _hero.board_pressed.connect(_open_court_board)
 _hero.practice_choice.connect(_on_practice_choice)
 _play = _hero.play_button()
 _settings = _hero.settings_button()
 _open_play = _hero.board_button()

func _hero_disabled(on: bool) -> void:
 if _hero == null: return
 for b in _hero.buttons(): b.disabled = on

## Home -> Locker (one tap); Back returns to Home with the hero redrawn in the new look.
func _open_locker() -> void:
 if _loading or is_instance_valid(_overlay): return
 var locker: Control = LockerScreen.new()
 locker.name = "Locker"
 locker.setup()
 locker.set_meta("on_close", _locker_closed)
 _overlay = locker
 add_child(locker)

func _locker_closed() -> void:
 _overlay = null
 if _hero != null: _hero.refresh()
 if is_instance_valid(_play): _play.grab_focus()

## Practice sheet: a practice rally, the controls lesson, or the Shot book (through You).
func _on_practice_choice(kind: String) -> void:
 if _loading or is_instance_valid(_overlay): return
 match kind:
  "rally": _start_practice()
  "lesson": _start_lesson()
  "shots":
   _open_you()
   var you: Control = _overlay as Control
   if is_instance_valid(you) and you.has_method("open_shot_book"): you.open_shot_book()

# ------------------------------------------------------------------ V2 Play chooser (milestone 1)

## Where Home's PLAY goes: a fresh profile (no finished game) starts its first Casual game at once
## (docs/GAME_INTERFACE_PLAN_V2.md: "Play your first game"); everyone else gets the chooser.
func _home_play_target() -> String:
 return "first_game" if int(TopBar.view_now().get("games", 0)) <= 0 else "chooser"

func _on_home_play() -> void:
 if _home_play_target() == "first_game": _start_doubles()
 else: _open_play_chooser()

func _open_play_chooser() -> void:
 if _loading or is_instance_valid(_overlay): return
 var chooser: Control = PlayChooser.new()
 chooser.setup(TopBar.view_now(), str(PlayerProfile.get_value(LAST_MODE_KEY, "casual")))
 chooser.casual_pressed.connect(_chooser_casual)
 chooser.rated_pressed.connect(_chooser_rated)
 chooser.board_pressed.connect(_chooser_board)
 chooser.cup_pressed.connect(_chooser_cup)
 chooser.back_requested.connect(_chooser_closed)
 _overlay = chooser
 add_child(chooser)

func _chooser_closed() -> void:
 _close_overlay()
 if is_instance_valid(_play): _play.grab_focus()

## Casual: today's private Casual doubles vs AI (its drawn matchup is milestone 2).
func _chooser_casual() -> void:
 PlayerProfile.set_value(LAST_MODE_KEY, "casual")
 _close_overlay()
 _start_doubles()

## AI Rated: the open play court in Rated mode draws the next four and shows the matchup while the
## court loads (the existing open play entry); Back on the matchup returns to the chooser.
func _chooser_rated() -> void:
 if _loading: return
 PlayerProfile.set_value(LAST_MODE_KEY, "rated")
 var court: RefCounted = OpenPlayCourt.current()
 court.set_format(int(get_node("/root/Settings").get_value("gameplay.match_format", 0)))
 court.set_rated(true)
 _close_overlay()
 _open_play_go()
 _chooser_entry = _open_play_loading

func _chooser_board() -> void:
 _close_overlay()
 _show_court_board()
 _board_from_chooser = true

func _chooser_cup() -> void:
 _close_overlay()
 _show_court_board()
 _board_from_chooser = true
 _open_tournament()
