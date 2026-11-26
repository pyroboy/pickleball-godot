# s2-real-speed: aim with no slow motion, and a short window

Stage 2 item "Real speed". Branch `swarm/s2-real-speed`.

## Built

- `scripts/solo_aim_focus.gd` reads `gameplay.aim_speed` (fallback 0, so it works before
  s2-settings-probe adds the default): 0 Casual (today), 1 Real speed, 2 Short window. Any other
  value (unknown number, fraction, wrong type) is Casual (`valid_mode`).
- New: `AIM_CASUAL / AIM_REAL / AIM_SHORT`, `SHORT_WINDOW_SECONDS := 0.3`,
  `static var aim_speed_override := -1` (tests; -1 reads the setting), `func aim_speed() -> int`,
  `static func window_seconds(mode, slider)` (0: today's clamp 1..5 with the 3.0 fallback; 2: 0.3; 1: 0.0).
  `rally_window_seconds()` now returns `window_seconds(aim_speed(), slider)`.
- The mode is cached in `_mode` on `begin_hold` and on each new incoming flight; `tick()` reads only the int.
- Mode 0: same path as before. The only extra work is one `Settings.get_value` per hold start and per new flight.
- Mode 1 (Real speed): `begin_hold` keeps all bookkeeping (holding, started_usec, _rally_hold, deadline,
  reach gate; `input_handler.gd` reads holding/started_usec for charge timing) but never calls `_start()`
  or `TimeScale.request_slowmo`: no slow motion, no dim, no lens, no arc. Serve: the 4 s deadline is kept but nothing
  starts. Rally: the reach gate runs, the window is 0, so the deadline passes on the next frame and
  `exhausted` goes true (the HUD shows its existing "REAL TIME" label).
- Mode 2 (Short window): serve deadline 0.3 s held at `START_FOCUS_SCALE`; rally window 0.3 s
  (below the slider's 1 s floor), `adaptive_rally_scale` unchanged; the arc shows while active.
- `tools/real_speed_tests.gd` (52 checks): pure window/mode checks, then the match as singles at the human's serve,
  driving `tick()` on a test clock (50 ms per frame) for each mode, then `rally_window_seconds()` per mode.

## Files

- `scripts/solo_aim_focus.gd` (changed)
- `tools/real_speed_tests.gd`, `tools/real_speed_tests.gd.uid` (new)
- `docs/swarm/packages/s2-real-speed.md` (this note)
- `docs/BENCH_LOG.md` (two entries written by tools/bench.sh, verdicts filled in)

## Checks (command and result)

- Smoke `--headless --quit-after 600`: only `ERROR: 2 resources still in use at exit` (baseline).
- `tools/real_speed_tests.gd --fixed-fps 60 -- --mobile-runtime`: 52/52, exit 0. Casual: request live,
  time_scale < 1, released at exactly 4.00 s, exhausted, presentation shown. Real: holding after 2 s, no request,
  time_scale 1.0 throughout, nothing drawn. Short: request live, released at 0.30 s, presentation shown.
  Rally window: casual 3.00 (slider clamp), real 0.0, short 0.3, unknown 7 = casual. Override reset to -1.
- All 21 `tools/*_tests.gd` / `*_test.gd`: exit 0 except the known baseline `human_shot_choice_tests` 1 FAIL
  (0.18 s boundary). `autopose_handles_tests` prints its known script error and passes. `body_hit_fx_tests` and
  `player_profile_tests` fail under `--fixed-fps 60 -- --mobile-runtime` and pass (exit 0, 0 FAIL) with their own run lines
  (same as Stage 1 noted). rule_tests, fault_tests, flight_tests, pause_menu_test: exit 0, 0 FAIL.
- Bench `s2rs_off` (60 s, seed 1, Easy, serial, lock): pose_diff vs swarm_base IDENTICAL within 1.00 mm; points 3, serves 4,
  rally 7.0 s; 0 script errors. Scoped tick 2.67 ms (budget 3, OK; base 2.66), worst tick mean 7.8 / p90 8.4 ms
  (over 6 ms, as on the base).
- Bench `s2rs_on` (`SETS=gameplay.aim_speed=1`): IDENTICAL to swarm_base as expected (aim focus only runs for a solo
  human seat); scoped tick 2.69 ms, worst tick mean 7.7 / p90 8.5 ms. The two bench runs load the match (compile check).
- Windowed check (`tools/run_mac.sh`, 25 s, then `tools/game_errors.sh`): one known benign physics-interpolation warning
  from the title menu ball camera, no errors.
- proc cost: no new screen; `proc.solo_aim_focus` already exists and is not changed.

## Not checked

- Real speed and the Short window with a human (or the scripted human seat) in a rally: the all-AI bench cannot see them.
  That is the scripted human-seat run in wave 2 (s2-checks, needs `--hp-aim` from s2-settings-probe).
- The rally path of modes 1 and 2 in the test: the scene test covers the serve hold; the rally window is covered
  through `rally_window_seconds()` and the pure function only.
- Phone feel and frame rate.

## Decisions

- Short window serve holds exactly `START_FOCUS_SCALE` (0.6) for its 0.3 s instead of the 4 s easing curve: the brief says
  "at START_FOCUS_SCALE", and the curve would only move it to 0.597 in 0.3 s anyway.
- Real speed rally lets the 0 s window "expire" on the next frame (exhausted = true) instead of a special case: same
  bookkeeping as an exhausted Casual window, and the HUD's existing "REAL TIME" label is the honest text.
- `rally_window_seconds()` reads the mode live (once per flight, when the window opens), so it matches the setting a
  caller sees; `tick()` uses the cached `_mode`.
- Unknown values (fraction, string, out of range) read as Casual: today's behaviour is the safe default.
- The test loads `solo_aim_focus.gd` with `load()` at run time, not `preload`: SceneTree tools compile before autoloads exist.

## Plan corrections

- None to the plan text. Note for the verifier: the all-AI bench is blind to this switch by design (aim focus is gated on
  `is_solo()`), so "switch-on bench" for this item must be the scripted human-seat run.

## Hand-off

- Testers must play Real speed and the Short window on a phone (serve and rally, several games each) and say whether
  they can aim without the slow motion; the scripted run cannot judge a person's timing.
- The setting needs a control on the Settings screen (s2-settings-probe owns `settings.gd`), not this package.

## Outside my files

- `docs/BENCH_LOG.md`: two entries appended by tools/bench.sh, verdicts filled in (required by the bench rules).
