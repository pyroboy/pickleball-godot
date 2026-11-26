extends RefCounted
## Player shot traits (docs/SHOT_STYLES_PLAN.md): what kind of hitter a player is. A trait is tied
## to shot types through the style poses: a style names the trait that favours it
## (PostureDefinition.style_favoured_by), and a player with that trait prefers it (+10 priority)
## whenever its conditions fit. Some shots (style_only_favoured) are only ever tried by players
## with the trait.
## A player holds a SET of traits (a bit mask). Traits never change reach, speed or accuracy.

## Index = the value of style_favoured_by (0 = nobody).
const NAMES := ["Nobody", "Roller", "Slicer", "Plain", "Banger", "Trickster", "Poacher", "Lobber"]
## What each trait leans to, for the settings screen and the docs.
const NOTES := {
	1: "topspin: roll dink, roll volley, flick, topspin lob, drip",
	2: "slice: slice dink, chip return, drop volley, slice overhead",
	3: "flat and simple: push dink, block, counter, punch volley",
	4: "pace: deep return, passing shot, speed-up, swinging volley",
	5: "trick shots: scorpion, tweener, behind-the-back, around the post",
	6: "the net: poach finish, Erne, Bert",
	7: "lobs: topspin lob, defensive lob",
}
const ROLLER := 1
const SLICER := 2
const PLAIN := 3
const BANGER := 4
const TRICKSTER := 5
const POACHER := 6
const LOBBER := 7

static func bit(trait_id: int) -> int:
	return 1 << (trait_id - 1) if trait_id >= 1 and trait_id < NAMES.size() else 0

static func has(mask: int, trait_id: int) -> bool:
	return trait_id >= 1 and (mask & bit(trait_id)) != 0

static func mask_of(traits: Array) -> int:
	var mask: int = 0
	for t in traits: mask |= bit(int(t))
	return mask

## AI playing style (ai_playing_styles.gd NAMES order) -> traits. The style already decides
## WHICH shot the AI wants (drive, dink, lob ...); the traits decide which VARIANT of it.
const AI_STYLE_TRAITS := [
	[],                    # All-Rounder: by situation only
	[BANGER, ROLLER],      # Power Attacker
	[SLICER],              # Patient Dinker
	[PLAIN],               # Counterpuncher
	[LOBBER, SLICER],      # Lob Tactician
]
## Seat signature on top of the style, so the four players differ even with the same style:
## the first opponent tries trick shots, your partner hunts the net.
const SEAT_TRAITS := [[], [TRICKSTER], [POACHER], []]

static func for_ai(style_id: int, actor_id: int) -> int:
	var traits: Array = AI_STYLE_TRAITS[style_id] if style_id >= 0 and style_id < AI_STYLE_TRAITS.size() else []
	return mask_of(traits) | mask_of(SEAT_TRAITS[posmod(actor_id, 4)])

## Your own player: Settings > Gameplay > "Your shot trait" (gameplay.player_trait).
const PLAYER_OPTIONS := ["All-round (by situation)", "Roller (topspin)", "Slicer", "Plain (flat)", "Banger (pace)", "Trickster (trick shots)", "Poacher (net)", "Lobber"]
static func for_player(setting: int) -> int:
	return bit(setting) if setting >= 1 and setting < NAMES.size() else 0

static func describe(mask: int) -> String:
	var parts: PackedStringArray = []
	for t in range(1, NAMES.size()):
		if has(mask, t): parts.append(NAMES[t])
	return ", ".join(parts) if parts.size() > 0 else "All-round"
