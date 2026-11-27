extends SceneTree
## Colour-blind-safe team colours (docs/GAME_INTERFACE_UPDATE.md Stage 5; docs/CONTROLS_PLAN.md
## rule 4 "Colour never carries a meaning alone", rule 10 the team colour always shows). Pure:
## - simulates full-severity protanopia, deuteranopia and tritanopia (Machado, Oliveira and
##   Fernandes 2009, severity 1.0, applied in linear RGB) and measures OKLab distance;
## - the safe set (video.team_colours = 1): team fills, team words and card accents are each at
##   least MIN_APART apart under all three, and the fills and accents are apart from the ball's
##   neon (d2ee2c) and UiTheme.ACCENT (lime);
## - today's pairs and the mean colour of cards_blue.png vs cards_red.png are printed as NOTE;
## - setting 0 (and no Settings autoload, as here) returns today's exact colours and accents;
## - every caller uses the functions (source scan).
## Run: godot --headless --path . -s tools/team_colours_test.gd

const UiTheme = preload("res://scripts/ui/game_ui_theme.gd")
const MIN_APART := 0.12
const BALL := Color("d2ee2c")
const SIMS := {
	"protan": [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)],
	"deutan": [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)],
	"tritan": [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)],
}
## Callers that must draw team colours through the functions: file -> text that must be there.
const CALLERS := {
	"res://scripts/scoreboard_ui.gd": ["UiTheme.team_colour("],
	"res://scripts/ui/matchup_card.gd": ["UiTheme.team_colour(0)", "UiTheme.team_colour(1)", "UiTheme.team_text_colour("],
	"res://scripts/ui/hud.gd": ["headline_color: Color = UiTheme.team_colour(0)", "_serve_label.add_theme_color_override(\"font_color\", UiTheme.team_text_colour(", "UiTheme.team_text_colour(0)", "UiTheme.team_text_colour(1)"],
	"res://scripts/graphics/pixel_card_rig.gd": ["apply_accent(UiTheme.team_accent("],
	"res://scripts/ui/doubles_identity_cues.gd": ["UiTheme.team_colour(0) if human"],
	# Review fixes: the LED board (the score surface in both layouts) and the team lines of the
	# result screens and the cup screen.
	"res://scripts/ui/digital_scoreboard.gd": ["UiTheme.team_board_colour(0)", "UiTheme.team_board_colour(1)", "settings_changed"],
	"res://scripts/ui/result_screen.gd": ["WORDS.with % partner, UiTheme.team_text_colour(0)", "WORDS.against % against, UiTheme.team_text_colour(1)"],
	"res://scripts/ui/result_card.gd": ["ours, UiTheme.team_text_colour(0)", "theirs, UiTheme.team_text_colour(1)"],
	"res://scripts/ui/tournament_screen.gd": ["_card(\"NextOpponents\", UiTheme.team_text_colour(1))", "_pair_text(nm.get(\"team_a\", [])), UiTheme.team_text_colour(0))"],
}
## Today's direct uses that must be gone from those files.
const OLD := {
	"res://scripts/scoreboard_ui.gd": ["UiTheme.TEAM_BLUE if winner == 0 else UiTheme.TEAM_RED"],
	"res://scripts/ui/matchup_card.gd": ["\"blue\", UiTheme.TEAM_BLUE", "\"red\", UiTheme.TEAM_RED", "UiTheme.BLUE if yours else UiTheme.RED"],
	"res://scripts/ui/hud.gd": ["headline_color: Color = UiTheme.TEAM_BLUE", "UiTheme.BLUE if server == 0 else UiTheme.RED", "_label(\"YOU · BLUE\", 14, UiTheme.BLUE"],
	"res://scripts/graphics/pixel_card_rig.gd": ["apply_accent(ACCENT_DISPLAY[team])"],
	"res://scripts/ui/doubles_identity_cues.gd": ["albedo_color=YOUR_RING if human"],
	"res://scripts/ui/digital_scoreboard.gd": ["var color := BLUE if team == 0 else RED"],
	"res://scripts/ui/result_screen.gd": ["WORDS.with % partner, UiTheme.BLUE", "WORDS.against % against, UiTheme.RED"],
	"res://scripts/ui/result_card.gd": ["ours, UiTheme.BLUE", "theirs, UiTheme.RED"],
	"res://scripts/ui/tournament_screen.gd": ["_card(\"NextOpponents\", UiTheme.RED)", "_pair_text(nm.get(\"team_a\", [])), UiTheme.BLUE)"],
}

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

static func _lin(c: float) -> float:
	return c / 12.92 if c <= 0.04045 else pow((c + 0.055) / 1.055, 2.4)

## OKLab of a colour as seen under `sim` ("" = normal vision).
static func oklab(c: Color, sim: String = "") -> Vector3:
	var rgb := Vector3(_lin(c.r), _lin(c.g), _lin(c.b))
	if sim != "":
		var m: Array = SIMS[sim]
		rgb = Vector3(clampf(m[0].dot(rgb), 0.0, 1.0), clampf(m[1].dot(rgb), 0.0, 1.0), clampf(m[2].dot(rgb), 0.0, 1.0))
	var l := 0.4122214708 * rgb.x + 0.5363325363 * rgb.y + 0.0514459929 * rgb.z
	var mm := 0.2119034982 * rgb.x + 0.6806995451 * rgb.y + 0.1073969566 * rgb.z
	var s := 0.0883024619 * rgb.x + 0.2817188376 * rgb.y + 0.6299787005 * rgb.z
	l = pow(maxf(l, 0.0), 1.0 / 3.0); mm = pow(maxf(mm, 0.0), 1.0 / 3.0); s = pow(maxf(s, 0.0), 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.7936177850 * mm - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * mm + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * mm - 0.8086757660 * s)

static func dist(a: Color, b: Color, sim: String) -> float:
	return oklab(a, sim).distance_to(oklab(b, sim))

func _pair_line(a: Color, b: Color) -> String:
	var parts: Array = []
	for sim in ["", "protan", "deutan", "tritan"]: parts.append("%s %.3f" % ["normal" if sim == "" else sim, dist(a, b, sim)])
	return ", ".join(parts)

func _apart(label: String, a: Color, b: Color) -> void:
	for sim in SIMS:
		var d := dist(a, b, sim)
		_check(d >= MIN_APART, "%s %s vs %s apart under %s: %.3f" % [label, a.to_html(false), b.to_html(false), sim, d])

## Mean colour of the opaque pixels of an atlas (the baked outfits).
func _mean_colour(path: String) -> Color:
	var tex: Texture2D = load(path)
	if tex == null: return Color(0, 0, 0, 0)
	var img: Image = tex.get_image()
	if img.is_compressed(): img.decompress()
	var sum := Vector3.ZERO
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.a < 0.5: continue
			sum += Vector3(c.r, c.g, c.b); n += 1
	return Color(sum.x / n, sum.y / n, sum.z / n) if n > 0 else Color(0, 0, 0, 0)

func _initialize() -> void:
	# Setting 0 and no Settings autoload: today's colours exactly.
	var has_settings: bool = root.get_node_or_null("Settings") != null
	var ready: bool = has_settings and root.get_node("Settings").is_node_ready()
	print("NOTE  Settings autoload present: %s, ready: %s" % [has_settings, ready])
	if not ready: _check(UiTheme.team_colours_mode() == 0, "no Settings autoload -> mode 0 (today)")
	for mode in [-1, 0]:
		var tag := "setting %s" % ("absent" if mode < 0 else "0")
		_check(UiTheme.team_colour(0, mode) == UiTheme.TEAM_BLUE and UiTheme.team_colour(1, mode) == UiTheme.TEAM_RED, "%s: fills are TEAM_BLUE / TEAM_RED" % tag)
		_check(UiTheme.team_text_colour(0, mode) == UiTheme.BLUE and UiTheme.team_text_colour(1, mode) == UiTheme.RED, "%s: words are BLUE / RED" % tag)
		# The rig needs the Settings autoload to compile, so its ACCENT_DISPLAY is matched by text.
		_check(UiTheme.team_board_colour(0, mode) == Color("4eb8ff") and UiTheme.team_board_colour(1, mode) == Color("ff6278"), "%s: LED board boxes are today's 4eb8ff / ff6278 exactly" % tag)
		_check(UiTheme.team_accent(0, mode) == Color(0.13, 0.78, 0.72) and UiTheme.team_accent(1, mode) == Color(0.97, 0.5, 0.06), "%s: accents are today's teal / orange exactly" % tag)
	_check(FileAccess.get_file_as_string("res://scripts/graphics/pixel_card_rig.gd").contains("const ACCENT_DISPLAY: = [Color(0.13, 0.78, 0.72), Color(0.97, 0.5, 0.06)]"), "pixel_card_rig ACCENT_DISPLAY is still today's teal / orange")
	# Safe set.
	var safe := UiTheme.TEAM_COLOURS_SAFE
	_check(UiTheme.team_colour(0, safe) != UiTheme.TEAM_BLUE and UiTheme.team_colour(1, safe) != UiTheme.TEAM_RED, "setting 1 changes the fills")
	_apart("safe fills", UiTheme.team_colour(0, safe), UiTheme.team_colour(1, safe))
	_apart("safe words", UiTheme.team_text_colour(0, safe), UiTheme.team_text_colour(1, safe))
	_apart("safe LED board", UiTheme.team_board_colour(0, safe), UiTheme.team_board_colour(1, safe))
	_apart("safe accents", UiTheme.team_accent(0, safe), UiTheme.team_accent(1, safe))
	for team in [0, 1]:
		for c in [UiTheme.team_colour(team, safe), UiTheme.team_accent(team, safe)]:
			_apart("team %d vs ball" % team, c, BALL)
			_apart("team %d vs lime ACCENT" % team, c, UiTheme.ACCENT)
		# Words on the dark panel stay readable (lightness well above the panel's).
		_check(oklab(UiTheme.team_text_colour(team, safe)).x - oklab(UiTheme.PANEL).x >= 0.45, "safe words team %d light on the dark panel" % team)
	print("NOTE  today LED board %s / %s: %s" % [UiTheme.team_board_colour(0, 0).to_html(false), UiTheme.team_board_colour(1, 0).to_html(false), _pair_line(UiTheme.team_board_colour(0, 0), UiTheme.team_board_colour(1, 0))])
	# Today's pairs, for the record.
	print("NOTE  today fills %s / %s: %s" % [UiTheme.TEAM_BLUE.to_html(false), UiTheme.TEAM_RED.to_html(false), _pair_line(UiTheme.TEAM_BLUE, UiTheme.TEAM_RED)])
	print("NOTE  today words %s / %s: %s" % [UiTheme.BLUE.to_html(false), UiTheme.RED.to_html(false), _pair_line(UiTheme.BLUE, UiTheme.RED)])
	print("NOTE  today accents %s / %s: %s" % [UiTheme.team_accent(0, 0).to_html(false), UiTheme.team_accent(1, 0).to_html(false), _pair_line(UiTheme.team_accent(0, 0), UiTheme.team_accent(1, 0))])
	print("NOTE  safe fills %s / %s: %s" % [UiTheme.team_colour(0, safe).to_html(false), UiTheme.team_colour(1, safe).to_html(false), _pair_line(UiTheme.team_colour(0, safe), UiTheme.team_colour(1, safe))])
	print("NOTE  safe words %s / %s: %s" % [UiTheme.team_text_colour(0, safe).to_html(false), UiTheme.team_text_colour(1, safe).to_html(false), _pair_line(UiTheme.team_text_colour(0, safe), UiTheme.team_text_colour(1, safe))])
	print("NOTE  safe accents %s / %s: %s" % [UiTheme.team_accent(0, safe).to_html(false), UiTheme.team_accent(1, safe).to_html(false), _pair_line(UiTheme.team_accent(0, safe), UiTheme.team_accent(1, safe))])
	var blue := _mean_colour("res://assets/pixel_cards/cards_blue.png")
	var red := _mean_colour("res://assets/pixel_cards/cards_red.png")
	_check(blue.a > 0.0 and red.a > 0.0, "baked outfits load")
	print("NOTE  baked outfits (mean of opaque pixels) cards_blue %s / cards_red %s: %s (the art stays; recolouring needs new art)" % [blue.to_html(false), red.to_html(false), _pair_line(blue, red)])
	# Every caller goes through the functions.
	for path in CALLERS:
		var text := FileAccess.get_file_as_string(path)
		_check(not text.is_empty(), "%s readable" % path)
		for want in CALLERS[path]: _check(text.contains(want), "%s uses %s" % [path.get_file(), want])
		for old in OLD.get(path, []): _check(not text.contains(old), "%s no longer has %s" % [path.get_file(), old])
	print("team_colours_test: %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)
