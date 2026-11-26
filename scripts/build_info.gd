extends RefCounted
## The build the code reads (the runtime cannot read export_presets.cfg). Keep these equal to
## export_presets.cfg application/short_version and application/version: tools/player_profile_tests.gd
## checks every preset.

const VERSION := "0.3.28"
const BUILD := 31

static func label() -> String:
	return "%s (%d)" % [VERSION, BUILD]
