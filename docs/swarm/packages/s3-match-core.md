# s3-match-core (Stage 3)

Branch `swarm/s3-match-core`. AI skill per player split from your own timing help (behind
`gameplay.ai_skill_per_player`), the Rec / Rated court rules, the RATED tag, the shared settings
keys and the session-override API, the touch stamp fix (behind `gameplay.touch_stamp_fix`), the
two match signals and the MatchStats hook for s3-result.

## Built

- **Settings keys** (`scripts/ui/settings.gd` DEFAULTS, each commented): `gameplay.ai_skill_per_player`
  false, `gameplay.assist_level` 0 (INT_CHOICES 4: 0 follow AI difficulty, 1 Wide, 2 Normal, 3 Tight),
  `gameplay.touch_stamp_fix` false, `interface.court_home` false. `gameplay.ai_level_0..3` are not in
  DEFAULTS; game.gd reads them only through `RuntimePolicy.setting_override` with the split on and
  outside open play.
- **Session overrides** (settings.gd): `set_session_override(key, value)`, `clear_session_override(key)`,
  `clear_session_overrides()`, `session_override(key)` (null if none), `has_session_override(key)`.
  `get_value` returns an override first, also under `_pinned()`, sanitised like a saved value
  (INT_CHOICES included). Setting / clearing emits `settings_changed(key, value in effect)`; setting
  the same value again or clearing a key with no override emits nothing. Overrides live in memory
  only, never in the ConfigFile. `set_value` on an overridden key still stores the value but emits
  the value in effect.
- **Court rules** `scripts/open_play/court_mode.gd` (no class_name): `RATED_PINS` (one const),
  `apply(rated)`, `clear()` (only the court's keys), `rated_active()`. Rec applies nothing.
- **The split** (game.gd), cached at load (`_wire_settings`) and on `settings_changed` for
  `gameplay.ai_skill_per_player` / `gameplay.assist_level`: `ai_skill_split()`, `ai_level_for(actor)`,
  `assist_level()`, `_apply_ai_levels()` (brains and every stamina `penalty_scale`), `_seat_level()`.
  Routed: AI_TIMING_SIGMA, DINK_MARGIN_AI, AI_LOOSE_SPREAD, `commit_execution_settings`
  (switch off keeps its Settings read), `compute_shot_velocity` -> `ai_level_for`; TIMING_GOOD_LATE
  (both human reads), the Reaction button idle, input_handler's PERFECT flash -> `assist_level()`;
  stamina: AI -> its level, human -> `assist_level()`. Switch off: every expression is today's.
- **Lineups**: `_valid_lineup` accepts per-actor `level` (int 0..2) and top-level `rated` (bool);
  `apply_lineup` calls `CourtMode.apply(rated)` first, sets `rated_match`, applies levels (split on:
  the entry's level, missing = ai_difficulty; off: every brain back to ai_difficulty) and the tag.
  A difficulty change in open play with the split on keeps the regulars' explicit levels.
  `_ready`: before `_wire_settings`, a rated lineup applies the court, anything else clears it;
  `_exit_tree` clears it.
- **Signals**: `point_finished(ending)` right after `last_point_ending = ending` (not in practice);
  `human_timing_read(word)` at the human rally contact's timing read, also without mobile controls
  (the read is pure; computing it changes nothing).
- **MatchStats hook**: next to PlayLog (not under autoplay, not when Pose Studio opened from the
  title): loads `res://scripts/progress/match_stats.gd` if it exists, node "MatchStats", `setup(self)`.
- **HUD**: `hud.set_rated_tag(on)`: gold "RATED" pill (word `GUIDE.rated_tag`), portrait under the
  serve line in the left column, landscape right of the score panel; 27 canvas units = 14 pt on a
  375 pt phone; hidden with the rest of the HUD.
- **Touch stamp fix** (`match_contact_authority.gd`): `_touch_stamp_fix` read once in `setup`;
  `record_touch(player)` calls `point_ending.record_contact(actor, team, 0.0, "TOUCH", speed, false)`
  after the `hit_by_actor` of the physical-response path. Switch off: no call.
- **Settings panel**: Gameplay row "Your timing help" (right after Game format) with a note;
  Beta debug checkboxes "AI skill per player (test)", "Point stamp after a touch (test)", "Court
  board as home (test)" with a note; an overridden row shows the value in effect, is disabled and
  carries "Set by the Rated court" (gold, 14 pt floor via `_fit_panel`), live while the panel is
  open. Words in `S3_WORDS`.
- **Tests**: `tools/ai_skill_tests.gd` (new; parent = switch off, child process = switch pinned on),
  `tools/rated_tag_test.gd` (new), `tools/settings_keys_test.gd` (extended).

## Files

scripts/game.gd, scripts/input_handler.gd, scripts/match_contact_authority.gd, scripts/ui/hud.gd,
scripts/ui/settings.gd, scripts/ui/settings_panel.gd, scripts/open_play/court_mode.gd (+ .uid),
tools/ai_skill_tests.gd (+ .uid), tools/rated_tag_test.gd (+ .uid), tools/settings_keys_test.gd,
docs/BENCH_LOG.md, docs/swarm/packages/s3-match-core.md. Not changed (no need): shot_physics.gd
(game.gd passes the level in), game_debug_ui.gd, practice_launcher.gd, runtime_policy.gd,
perf_toggles.gd (the switches are settings, not perf toggles), tools/human_seat_bench.sh (already
had SETS).

## Checks

G = the toolchain Godot. All in the worktree.

| Command | Result |
|---|---|
| Smoke `--headless --quit-after 600` | baseline only: `ERROR: 2 resources still in use at exit` |
| `--fixed-fps 60 -s tools/ai_skill_tests.gd -- --mobile-runtime --pin-settings` | 62 checks, 0 failed (child: 23, 0 failed), exit 0, settings.cfg mtime + md5 unchanged |
| `--fixed-fps 60 -s tools/rated_tag_test.gd -- --mobile-runtime` | 19 checks, 0 failed; tag at (16, 155) 110x46 units, 27 pt at 720x1280, 14.1 pt at 375x667 |
| `-s tools/settings_keys_test.gd -- --mobile-runtime` | 159 checks, 0 failed |
| Every `tools/*_tests.gd` / `*_test.gd` (`--fixed-fps 60 ... -- --mobile-runtime`) | all exit 0 except the known `human_shot_choice_tests` 1 fail ("tap/hold boundary at 0.18 s of a 0.45 s charge"); `autopose_handles_tests` its known studio_viewport.gd:646 script error, passes; `beta_report_test`'s "SCRIPT ERROR" hit is its own PASS label. `body_hit_fx_tests` (1 fail) and `player_profile_tests` (2 fails) failed only under `--fixed-fps 60`; with their documented command (`-s` alone) 16/16 and 39/39 pass |
| rule_tests, fault_tests, flight_tests, shot_style_tests, match_format_tests, real_speed_tests, lineup_swap_test (69/69), open_play_tests, open_play_screens_test, pause_menu_test | all pass, 0 script errors |
| Bench (a) `s3core_off` 60 s, defaults | pose_diff vs swarm_base **IDENTICAL** within 1.00 mm; points 3, serves 4, rally 7.0 s; 0 script errors; scoped tick 2.67 ms (budget 3, OK), worst tick 7.8 / p90 8.3 ms (over 6, as base) |
| Bench (b) `s3core_split_same` SETS split=true | ai_levels [0,0,0,0]; **IDENTICAL**; scoped 2.67 ms, worst 7.8 / 8.3 ms |
| Bench (c) `s3core_split_mixed` split=true, ai_level_1=2, ai_level_3=2 | ai_levels [0,2,0,2]; points 2 (both team B) vs base 3 (A 2, B 1); rally 15.6 s vs 7.0; hits A 17 / B 19 vs 12 / 14; team B PERFECT 10/17 vs 4/12, mishit > 0.3 1/17 vs 7/12, mean timing error 0.050 vs 0.114 s; faults 0; contact_inaccuracy 0 vs 2; 0 script errors |
| (d) `tools/human_seat_bench.sh s3core_touch_false / _true 180` | off: 2 of 10 stamps blame the team that won (UNFORCED_ERROR net, actor 3); on: 0 of 9, every UNFORCED_ERROR names the losing team; by index 5 of 9 stamps name another actor, but the runs diverge from rally 3 (see Decisions); seat 17.3 / 19.6 ms/s; 0 script errors |

All five verdicts are in `docs/BENCH_LOG.md`. The tag records no `proc.*` timer (a label shown or
hidden, no per-frame work); no new screen.

## Not checked

- **No windowed run** (by the brief): the profile-root override arrives with s3-saving in this
  wave; a windowed run now would write this Mac's real profile.
- On a phone: the RATED tag's look and size, the timing help options' feel, a rated court.
- A person playing with the split on (the benches are all-AI or the scripted seat).
- With the real `scripts/progress/match_stats.gd` (s3-result, wave 2): only "file absent -> no node".
- The court home switch: the key and its checkbox exist; s3-home reads it.
- The Beta debug checkbox touch size is the panel's own `_fit_panel` sizing (as the other rows);
  measured only for the timing help option button (>= 44 pt).

## Decisions

- Pin `gameplay.ai_skill_per_player` true: Rated needs a level per regular. Reason: the plan's per-player rating.
- Pin `gameplay.aim_speed` 1 (Real speed): the north star's "no slow motion" in Rated.
- Pin `gameplay.assist_level` 2 (Normal): one fixed help for every rated player. Reason: fairness; Normal is the middle.
- Pin `gameplay.reaction_button` false: it is a Casual help. Note: the key is not read by any code today; the button idles only at assist level 0, which the court's Normal already rules out.
- Pin `gameplay.movement_guide` false, `gameplay.execution_accuracy` 1, `gameplay.stamina_tips` false: Rec-only helps in the north star's table.
- Pin `video.focus_preview` false: it draws the estimated shot arc and landing preview (solo_aim_focus.gd); the only arc/landing key found.
- Pin `gameplay.reaction_delay` 0.0 (not in the brief): a slowed AI is a hidden help to the rated player. Reason: fairness.
- Drop `gameplay.timing_vibration`: it is the haptic of the timing ring, and the ring stays in Rated.
- Drop `gameplay.stamina_bars`, `video.focus_arc_style`, `video.focus_dim` / `focus_blur`: display only, no help; and with Real speed the aim focus never engages.
- Drop `gameplay.difficulty`: with the split on it is only the fallback level for seats without one.
- `ai_level_for(non-AI actor)` returns ai_difficulty. Reason: AI paths only call it for AI actors; the human's help is `assist_level()`.
- A lineup entry without `level` follows ai_difficulty live (re-read on each difficulty change). Reason: "missing = ai_difficulty" stays true after a change.
- With the split on, the practice launcher's own changes to `player_right.ai_brain.ai_difficulty` (Hard in some drills) now reach game.gd's AI reads. Reason: that is the brain's own level; with the split off nothing changes.
- `human_timing_read` fires only when `MISHIT_ON` (the same condition that shows the word). Reason: with mishits off there is no read.
- The touch fix records only when `hit_by_actor` returned true and the boundary check passed. Reason: a touch the ball did not register is no contact.
- The touch fix's `record_contact` also counts the touch as a shot and in the power streaks, so AI tactics that read them see it (the human-seat runs diverge from rally 3). Kept: the point stamp must agree with the shot count; behind its switch, default off.
- The scoreboard difficulty label is unchanged when levels differ (shows ai_difficulty). Reason: keep it simple, as the brief allows.
- RATED tag size 27 canvas units at every scale >= 1. Reason: the portrait canvas stays 720 wide, so 27 units is 14 pt on a 375 pt phone.
- `CourtMode.clear()` removes only RATED_PINS keys. Reason: other packages' overrides are not the court's.
- `set_value` on an overridden key emits the value in effect. Reason: listeners must never apply a value that is not in effect.
- The MatchStats hook is skipped when Pose Studio opened from the title. Reason: "not pose studio"; that match is not played.

## Plan corrections

- `gameplay.reaction_button` is a dead key today (no code reads it); the Reaction Hit Button idles from `ai_difficulty == 0` (now `assist_level() == 0`). Pinning it does nothing by itself.
- A Rec lineup (and any match without a rated lineup) clears the court's pins, `gameplay.ai_skill_per_player` among them, so the split in a Rec match comes only from the player's own setting, never from a session override. Later packages that want the split on in Rec must set the saved setting.
- The touch fix is not "stamp only": `point_ending.record_contact` also feeds the shot count and power streaks the AI reads, so turning it on changes AI play (human-seat run: mean 7.2 vs 4.7 shots per rally). Treat it as a gameplay switch with its own bench before it defaults on.

## Hand-off

- Decide the Rated court's fixed timing help (Normal now) from testers playing: `RATED_PINS["gameplay.assist_level"]` in `scripts/open_play/court_mode.gd`.
- On the phone: look at the RATED tag in a rated open play game (gold pill under the serve line) and at Settings > Gameplay with a rated court open (rows disabled, "Set by the Rated court").
- Decide whether the touch stamp fix may change AI play (see Plan corrections) before turning it on by default.

## Outside my files

- `docs/BENCH_LOG.md`: the five bench entries and their verdicts (s3core_off, s3core_split_same, s3core_split_mixed, s3core_touch_false, s3core_touch_true), written by the bench tools as the rules require.
- `scripts/open_play/court_mode.gd` is named in the brief's list (created).
