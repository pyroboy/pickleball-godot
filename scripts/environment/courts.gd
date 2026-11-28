extends RefCounted
## The venues a match can be played in (visual only: lines, net, colliders, player bounds and
## the ball are shared; docs/COURTS_AND_MATCH_SETUP_PLAN.md "venue definition"). The saved choice
## is `gameplay.court` (an index here). Players start on the Club Court; benches and pinned tool
## runs play the barangay court (Settings.PINNED_DEFAULTS) unless they pin `SETS=gameplay.court=1`.
##
## - barangay: the outdoor cement court with its crowd (scripts/environment/barangay_world.gd).
## - club: the covered club hall, indoors, no audience (scripts/environment/club_court_world.gd).

const IDS := ["barangay", "club"]
const NAMES := ["Barangay Court", "Club Court"]
const BLURBS := ["Outdoor cement, bunting and the neighbourhood watching.",
	"Indoor hall: maple floor, fresh acrylic court, no crowd."]
const SETTING := "gameplay.court"


static func current() -> int:
	return clampi(int(Settings.get_value(SETTING, 1)), 0, IDS.size() - 1)


static func current_id() -> String:
	return IDS[current()]


static func current_name() -> String:
	return NAMES[current()]


## The next venue (the Home court label cycles through them).
static func cycle() -> void:
	Settings.set_value(SETTING, (current() + 1) % IDS.size())
