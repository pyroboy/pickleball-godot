extends RefCounted
## The rating's name and words, in ONE place (docs/NORTH_STAR.md "Decisions kept": the name is
## kept in one place in the code and off the app's title and icon, so a fallback is a one-line
## change). Every other script reads NAME from here; tools/rating_brand_test.gd fails on the
## literal name in any other code string under scripts/ or data/. No class_name: preload by path.

## The name. A fallback (for example "PIX") is this one line.
const NAME := "PUPR"
const TAGLINE := "The Pixel Pickleball rating system"
const UNRATED := "Unrated"
## "Placement game 3 of 5".
const PLACEMENT := "Placement game %d of %d"
const PROVISIONAL := "PROVISIONAL"
const RATED_TAG := "RATED"
const REC_TAG := "REC"
## The Rec court's line: assists on, the rating does not move (Level and records still do).
const NOTHING_COUNTS := "Rec game: your " + NAME + " does not move"

## Two decimals: a game moves the rating by a few hundredths, which one decimal would hide.
const DECIMALS := 2


## "3.47". The value only: callers add NAME where it is shown.
static func value_text(rating: float) -> String:
	return String.num(rating, DECIMALS).pad_decimals(DECIMALS)
