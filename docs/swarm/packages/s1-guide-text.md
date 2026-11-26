# s1-guide-text: Beta 1 controls and the in-game guide

Stage 1 item 5, first half. Branch `swarm/s1-guide-text`.

## Built

- Every guide word in `scripts/ui/hud.gd` now sits in one `const GUIDE` block at the top: title, Back,
  singles scoring (phone and desktop wording), doubles scoring, live controls for phone and desktop,
  the classic spin-button texts (shown only if `human_shot_choice.gd` `ENABLED` is turned off), and
  the desktop controls hints that mentioned Q / E.
- `_guide_text(phone)` builds the guide: scoring section, a blank line, then controls. `_toggle_guide`
  uses it; the doubles swap (split on the first "\n\n") is unchanged.
- Phone guide rewritten for the live controls: MOVE, TAP FOR TOUCH, HOLD FOR POWER, AIM, SWIPE,
  THE PAD WORDS, SERVE (wheel), CANCEL, TIMING. The SPIN & DROP section and the Topspin / Slice /
  Drop button wording are gone.
- Desktop guide rewritten the same way (tap / hold Space, plant then aim, serve keys, contact colours,
  timing ring, key list). The stale "E / Q  Edit poses" line now reads "F2  Edit poses".
- `set_spin_selection` no longer inserts "Q Cycle spin" / "DROP SHOTS" into the guide while tap / hold
  is live (it still does with the classic controls). Desktop controls hints no longer advertise
  "Q Spin  E Drop" while tap / hold is live. No key behaviour changed.
- Font: portrait guide text is already 28 units = 14.6 pt on a 375 pt phone, Back is 96 units = 50 pt;
  no size change needed. The guide scrolls (content 1949 units in a 996-unit view).
- New test `tools/hud_guide_test.gd`.

## Confirmed Beta 1 control list (what the code does now; copy for the controls lesson)

Phone (portrait, `scripts/ui/mobile_controls.gd`, `scripts/human_shot_choice.gd` ENABLED = true):
1. MOVE: left stick.
2. TAP HIT (release before 0.30 s): touch shot placed short. Kitchen = DINK, midcourt (transition) =
   RESET, baseline = DROP; contact at or above 1.0 m = BLOCK.
3. HOLD HIT (0.30 s or longer): power shot placed deep: DRIVE; SPEED_UP on a high ball away from the
   baseline or from a compact pose; SMASH on a smash contact. Power grows with the hold up to 1 s
   (`RALLY_FULL_HOLD`), capped by tiredness.
4. DRAG while holding HIT: moves the landing target (side kept; depth comes from the shot).
5. SWIPE (quick flick, whole press <= 0.45 s, past 0.25 hit-circle radii): touch shot aimed to that
   side; a long fast flick on a dink / reset = FAST DINK (deeper, flatter).
6. Spin is automatic per shot. No TOPSPIN / SLICE / DROP buttons: `_draw_hit_guide` returns early and
   `_shot_button_at` returns -1 when ENABLED.
7. PAD WORDS: top line "TAP <shot>" (e.g. TAP DINK), second line "HOLD <shot>" (e.g. HOLD DRIVE), footer
   HIT; with nothing coming "FLAT" / "HOLD + AIM"; smash spot reachable = "HOLD: STEP IN"; smash from
   here = footer SMASH. While held: percent, then RELEASE / RELEASE TO HIT. After release the shot
   name pops above the ring (green touch, orange power) and, with MISHIT_ON, a timing word
   (PERFECT / GOOD / EARLY / LATE).
8. SERVE: the serve wheel is drawn and live (8 serve styles, so `_show_serve_selector` is true while
   you serve and the game waits); caption "ROTATE SERVE WHEEL · HOLD HIT". Hold HIT, drag to aim in
   the diagonal service box, release; the ring counts down to contact.
9. CANCEL: the CANCEL circle appears while HIT is held; drag into it and release to cancel, drag out
   to keep aiming. Pause and backgrounding cancel held touches.
10. TIMING ring around HIT: counts down, turns accent green with RELEASE (and a tick / buzz) when ready;
    yellow / red = hold risk (too much power on a low ball); pill warnings MOVE CLOSER, TOO LOW,
    NO CONTACT.

Desktop (`scripts/input_handler.gd`):
- WASD / arrows move. Space tap = touch shot, Space hold = power shot (same tap / hold rule; no flick
  on a keyboard). While holding in reach, release directions to plant; WASD then moves the landing
  marker. Serve: hold Space, WASD / [ / ] aim, R / F arc, release.
- Q cycles spin, E selects drop (`game.cycle_spin_mode` / `select_drop_shot`). In a match the tap / hold
  choice overrides both for the swing (`game._perform_player_swing`, restored after), so they do not
  change a match shot. In practice drills (not the Pose Studio test) the tap / hold branch is skipped,
  so Q / E still change the shot there.
- P camera, X difficulty and N indicators (developer builds), F2 pose editor, M sound tuning (debug
  mode), Escape closes a panel then pauses.

## Files

- `scripts/ui/hud.gd` (guide const block, `_guide_text`, `_toggle_guide`, `set_spin_selection`, hint texts)
- `tools/hud_guide_test.gd` (new)
- `docs/swarm/packages/s1-guide-text.md` (this note)
- `docs/BENCH_LOG.md` (bench entry and verdict, written by tools/bench.sh)

## Checks (command and result)

- Smoke `--headless --quit-after 600 | grep errors`: only "ERROR: 2 resources still in use at exit" (baseline).
- `-s tools/hud_guide_test.gd -- --mobile-runtime`: 81 checks, 0 failed, exit 0.
- `-s tools/hud_guide_test.gd` (desktop runtime): 81 checks, 0 failed, exit 0.
- `-s tools/rule_tests.gd`, `fault_tests.gd`, `flight_tests.gd`: exit 0, no failures, no script errors.
- `-s tools/human_shot_choice_tests.gd`: exit 1 with the one baseline failure ("tap/hold boundary at 0.18 s
  of a 0.45 s charge"), nothing new.
- `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime`: 149 checks, 0 failed.
- Bench `tools/bench.sh s1_guide_text_off 60` (with lock, OBJ/WHY set): 0 script errors; pose_diff against
  `bench_swarm_base` IDENTICAL (1800 of 1800 ticks); points 3, serves 4, same rally numbers. Verdict filled in.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`): no errors; one benign physics
  interpolation warning on the title menu ball camera.
- Test measures: panel 688x1032 at (16, 232) inside the 720x1280 view and safe area at both 720x1280 and
  375x667; Back 96 units = 50 pt; text 28 units = 14.6 pt; guide scrolls; toggle and Back both hide it;
  doubles guide starts with DOUBLES SCORING and keeps the identical controls text; landscape shows the
  keyboard guide inside the viewport.

## Not checked

- The guide was not opened by hand in the Mac window: the windowed run stops at the title screen and no
  input was driven. The headless test opened it in a loaded match at both phone sizes and landscape.
- On a real phone with a notch: headless `safe_rect` is the full view (no `mobile` feature); the panel is
  placed from `safe_rect`, so the phone layout should hold, but it was not seen on a device.
- No perf cost: the guide is a static Label, it records no proc.* note.

## Decisions

- Ship-list = code as it is: tap / hold / swipe, drag to aim, automatic spin, serve wheel, CANCEL, timing
  ring; no spin buttons. Reason: ENABLED is true and the spin buttons are neither drawn nor hit-tested.
- Q / E dropped from the match guide and hints, kept as one line "Q / E  Spin and drop in practice drills".
  Reason: in matches the tap / hold choice overrides them; in drills they still work, and no key changed.
- Kept the old texts as `*_classic` and still use them when ENABLED is false. Reason: the switch-off path
  shows what that control scheme really does.
- Left the desktop "SPIN · FLAT [Q]" pill as it is. Reason: it reports Q / E state that drills still use,
  and it changes layout (`_spin_enabled`) that is out of scope.
- No font change. Reason: 28 units is already 14.6 pt at 375 pt width; Back is 50 pt.
- Test flips `doubles_mode` only for the one frame it reads the doubles text. Reason: a singles match held
  in doubles mode has no `doubles_state` and other HUD code errors on it.

## Plan corrections

- The plan says "the in-game guide text still describes the older spin buttons": true, and also the
  desktop guide listed "E / Q  Edit poses" (pose editor is F2) and the desktop hints advertised
  "Q Spin  E Drop", which do not change a match shot with tap / hold live. Both fixed here.

## Hand-off

- Try the guide on the iPhone once (Guide button in a match): check it scrolls under the thumb and the
  wording reads plainly to a new player. Nothing else needs a person.

## Outside my files

- `docs/BENCH_LOG.md`: the bench appends its entry by rule; I filled in the Verdict line only.
