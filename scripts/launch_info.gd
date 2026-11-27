extends RefCounted
## Launch facts the game shows (Stage 5, docs/GAME_INTERFACE_UPDATE.md): the support contact and
## the privacy policy's address. Shown as plain text in Settings > About, never as a link: the game
## opens no browser and makes no network call. Each line is hidden while its constant is "".
## Callers: const LaunchInfo = preload("res://scripts/launch_info.gd")

## A person fills this in before launch (hand-off): an email address or web page for help.
const SUPPORT_CONTACT := ""
## A person fills this in before launch (hand-off): where docs/PRIVACY_POLICY_DRAFT.md is hosted.
const PRIVACY_POLICY_URL := ""

## Every word of the About lines.
const WORDS := {
	"support": "Help and feedback: %s",
	"privacy": "Privacy policy: %s",
}

## "" while SUPPORT_CONTACT is unset.
static func support_line() -> String:
	return line_for(WORDS.support, SUPPORT_CONTACT)

## "" while PRIVACY_POLICY_URL is unset.
static func privacy_line() -> String:
	return line_for(WORDS.privacy, PRIVACY_POLICY_URL)

## The template filled with value, or "" when value is blank (tests use it for the set case).
static func line_for(template: String, value: String) -> String:
	var v := value.strip_edges()
	return "" if v == "" else template % v
