extends SceneTree
## The player's name store (scripts/progress/player_name.gd): sanitize cases (emoji, control
## characters, 30 characters, spaces, accents, punctuation), save / saved / shown / has_name, and a
## round trip through profile.json. Works only in user://swarm_test/player_name/ (deleted).
## Run: godot --headless --path . -s tools/player_name_tests.gd

const PlayerProfile = preload("res://scripts/player_profile.gd")
const PlayerName = preload("res://scripts/progress/player_name.gd")
const SaveStore = preload("res://scripts/save/save_store.gd")
const RuntimePolicy = preload("res://scripts/runtime_policy.gd")
const TEST_ROOT := "user://swarm_test/player_name/"

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond: _fails += 1
	print("PASS  " if cond else "FAIL  ", label)

func _initialize() -> void:
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	PlayerProfile.root = TEST_ROOT
	PlayerProfile.drop_cache()
	_sanitize_tests()
	_store_tests()
	_remove_dir(TEST_ROOT.trim_suffix("/"))
	PlayerProfile.root = "user://"
	PlayerProfile.drop_cache()
	_check(not DirAccess.dir_exists_absolute(TEST_ROOT), "test folder deleted")
	print("player_name_tests: %d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _remove_dir(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null: return
	for f in d.get_files(): d.remove(f)
	for sub in d.get_directories(): _remove_dir(path.path_join(sub))
	DirAccess.remove_absolute(path)

func _is(input: String, want: String, label: String) -> void:
	var got := PlayerName.sanitize(input)
	_check(got == want, "%s: %s -> '%s' (got '%s')" % [label, var_to_str(input), want, got])

func _sanitize_tests() -> void:
	_check(PlayerName.KEY == "player_name" and PlayerName.MAX_LENGTH == 12, "KEY and MAX_LENGTH")
	_is("Arjo", "Arjo", "plain")
	_is("  Arjo  ", "Arjo", "ends stripped")
	_is("Ana   Lu", "Ana Lu", "inner spaces collapsed")
	_is("Ana\tLu", "AnaLu", "tab (control) dropped")
	_is("Jo\nse\u0007", "Jose", "newline and bell dropped")
	_is("Zoë Núñez", "Zoë Núñez", "Latin accents kept")
	_is("Łukasz", "Łukasz", "Latin Extended-A kept")
	_is("O'Neil-Jr._1", "O'Neil-Jr._1", "punctuation - ' . _ and digits kept")
	_is("Ace🏓Pro😀", "AcePro", "emoji dropped")
	_is("a<b>c/d@e!f", "abcdef", "other symbols dropped")
	_is("Иван", "", "letters outside Latin dropped")
	_is("abcdefghijklmnopqrstuvwxyz1234", "abcdefghijkl", "30 characters cut to 12")
	_is("Hello World Again", "Hello World", "cut at 12 strips the trailing space")
	_is("Ab × ÷ Cd", "Ab Cd", "multiplication and division signs dropped, spaces collapsed")
	_is("     ", "", "spaces only")
	_is("", "", "empty")
	_is("🏓🏓", "", "emoji only")
	_check(PlayerName.sanitize("Zoë Núñez Ramírez").length() <= PlayerName.MAX_LENGTH, "accented names cut by characters, not bytes")

func _store_tests() -> void:
	_check(PlayerName.saved() == "" and not PlayerName.has_name() and PlayerName.shown() == "You" and PlayerName.shown("Blue") == "Blue", "no name: saved '', has_name false, shown fallback")
	_check(PlayerName.save("   ") == "" and not PlayerName.has_name(), "save refuses a blank name")
	_check(PlayerName.save("🏓") == "" and not FileAccess.file_exists(PlayerProfile.profile_json_path()), "save refuses an emoji-only name and writes nothing")
	_check(PlayerName.save("  Zoë   the  Great!! ") == "Zoë the Grea", "save stores the sanitised name and returns it")
	_check(PlayerName.saved() == "Zoë the Grea" and PlayerName.has_name() and PlayerName.shown() == "Zoë the Grea", "saved / has_name / shown")
	PlayerProfile.drop_cache()
	var r: Dictionary = SaveStore.read(PlayerProfile.profile_json_path(), PlayerProfile.FORMAT_VERSION)
	_check(r.ok and str(r.data.profile.get("player_name", "")) == "Zoë the Grea", "round trip: profile.json holds profile.player_name")
	_check(PlayerName.saved() == "Zoë the Grea", "round trip: read back after a reload")
	# A hand-edited file is sanitised on read.
	var data: Dictionary = r.data
	data.profile.player_name = "Bad\nName 🏓 that is long"
	SaveStore.write(PlayerProfile.profile_json_path(), data, PlayerProfile.FORMAT_VERSION)
	PlayerProfile.drop_cache()
	_check(PlayerName.saved() == "BadName that", "a hand-edited name is sanitised on read (got '%s')" % PlayerName.saved())
	data.profile.player_name = 42
	SaveStore.write(PlayerProfile.profile_json_path(), data, PlayerProfile.FORMAT_VERSION)
	PlayerProfile.drop_cache()
	_check(PlayerName.saved() == "" and PlayerName.shown() == "You", "a non-string saved value reads as no name")
	# The bench saves nothing.
	var was: bool = RuntimePolicy.autoplay
	RuntimePolicy.autoplay = true
	_check(PlayerName.save("Bench") == "", "autoplay: save returns '' (nothing saved)")
	RuntimePolicy.autoplay = was
	_check(PlayerName.saved() == "", "autoplay left the saved name alone")
