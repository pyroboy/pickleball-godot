# s2-match-core (Stage 2)

Branch `swarm/s2-match-core`. The short game (side-out to 7 and rally scoring to 7, behind
`gameplay.match_format`), the play log's format and open play mode, and the match-side open
play hooks with CHECK 2 (changing all four players between games without the loading step).

## Built

- `scripts/match_format.gd` (no class_name, preload by path): `CLASSIC` 0 / `SIDEOUT_7` 1 /
  `RALLY_7` 2, `static var override := -1`, `current()` (Settings at `/root/Settings`, fallback 0,
  invalid -> 0), `valid`, `target` (11/7/7), `rally_scoring`, `end_change_at` (6/4/4),
  `is_over`, `display_name` and `log_key` from one `WORDS` const ("To 11" / "Side-out to 7" /
  "Rally scoring to 7"; "eleven" / "sideout7" / "rally7"), and the pure singles helper
  `apply_singles_point(state, winning_team, id)`.
- Doubles ledger (`scripts/doubles_match_state.gd`): `configure(..., rally := false)` accepts
  target 7; rally scoring in `_apply_rally_winner` (every rally scores; serving side keeps the serve
  and its pair swaps courts; receiving side scores without swapping and takes the serve, its server
  in the court of its new score's parity; `server_number` 0, call `"a–b"`); end change from
  `MatchFormat.end_change_for_target` (6 for 11 as today, 4 for 7; `RuntimePolicy.end_change_at`
  still wins). Side-out scoring code path is unchanged.
- `scripts/match_doubles_controller.gd`: `setup(owner, starters, target := -1, format := -1)` and
  `restart(format := -1)` (re-reads the setting) take the format, so it applies from the next
  game, never mid-game; `format_id` kept.
- `scripts/game.gd`: `match_format_id`, read at load and in `_reset_match`; singles scoring goes
  through `apply_singles_point`; the end check is the ledger's `match_over` in doubles (it used to
  be a second hard-coded `>= 11` check that would have missed a game to 7) and `MatchFormat.is_over`
  in singles; `match_summary` note gains `"format"`; a rally-scoring point plays the point cue, not
  the side-out cue.
- Score calls: two numbers in rally scoring everywhere the call is shown: ledger `score_call()`
  (serve call, court callouts, HUD serve label), HUD corner pill (`hud.gd`), the digital
  scoreboard's server LED hides (server number 0); the result banner reads "YOUR POINT! / Opponents
  serve now" instead of SIDE OUT (`scoreboard_ui.gd`); rally-scoring and short-format guide texts
  in `hud.gd` GUIDE.
- `scripts/ui/practice_panel.gd`: result line "Doubles · Side-out to 7, win by 2" from the format's
  name; no MATCH COMPLETE panel while `open_play_active`.
- `scripts/play_log_recorder.gd`: entries gain `"format"` (log key, read at the first serve like the
  mode) and mode `"open_play"` while `game.open_play_active`.
- Open play hooks in `game.gd` (names exactly as the brief): `open_play_active`, `open_play_node`,
  `lineup`, `identity_cues`; the tree meta `open_play_lineup` read in `_setup_game` (doubles only;
  format from the lineup before the ledger is set up, the lineup applied after the identity cues
  exist, before the first serve); `OpenPlay` node from `res://scripts/open_play/open_play_match.gd`
  when that file exists (`setup(self)` if present); `apply_lineup(l) -> bool` (validated: styles,
  looks via meta `look_id` + card rig and paddle rebuilt only when the look changes, names via
  `DoublesIdentityCues.set_names`, format kept for the next reset); `start_next_game(l) -> bool`
  (only when match_over or before the first serve; timed `open_play.lineup_swap` record and
  `lineup_swap` note); saved style settings never override actors 1-3 in open play;
  `_tool_state_active()` / `close_active_tool()` use the OpenPlay node's `is_open()` /
  `handle_back()` (has_method checked once, cached ref); `actor_label()` returns the regular's
  name in open play.
- `scripts/graphics/pixel_card_rig.gd`: a valid player meta `look_id` wins in `_pick_profile`
  (visual only; nothing sets it outside open play); `attach()` removes the old rig from the tree
  before freeing it so the rebuilt rig keeps the exact name `PixelCards_<id>`.
- `scripts/graphics/paddle_skin.gd`: `refresh(player)`; `attach()` removes the old skin first.
- `scripts/ui/doubles_identity_cues.gd`: `set_names(names)` rebuilds the two tag strings and half
  widths once per actor; regulars' names in capitals; unnamed seats keep YOU / PARTNER / OPP 1 / OPP 2.
- Tests: `tools/match_format_tests.gd` (new), `tools/lineup_swap_test.gd` (new, CHECK 2),
  `tools/player_profile_tests.gd` (format and open_play entries).

## Files

scripts/match_format.gd, scripts/match_format.gd.uid, scripts/doubles_match_state.gd,
scripts/match_doubles_controller.gd, scripts/game.gd, scripts/scoreboard_ui.gd, scripts/ui/hud.gd,
scripts/ui/practice_panel.gd, scripts/play_log_recorder.gd, scripts/graphics/pixel_card_rig.gd,
scripts/graphics/paddle_skin.gd, scripts/ui/doubles_identity_cues.gd, tools/match_format_tests.gd,
tools/match_format_tests.gd.uid, tools/lineup_swap_test.gd, tools/lineup_swap_test.gd.uid,
tools/player_profile_tests.gd, docs/BENCH_LOG.md, docs/swarm/packages/s2-match-core.md.
Not changed (no change needed): scripts/game_serve.gd (only records score-call facts),
scripts/court_callouts.gd and scripts/ui/digital_scoreboard.gd (they read `score_call()` /
`server_number`, which carry the format).

## Checks

| Command | Result |
|---|---|
| Smoke `--headless --quit-after 600` | exactly the baseline line `ERROR: 2 resources still in use at exit` |
| `-s tools/match_format_tests.gd` (with `--fixed-fps 60 ... -- --mobile-runtime`) | 83/83 pass, exit 0, 0 script errors. Real matches through `rally_scorer._emit` -> `_on_rally_ended`: singles fmt 1 7-0 (17 rallies), singles fmt 2 7-3 (10), doubles fmt 1 7-0 (19), doubles fmt 2 7-3 (10), doubles fmt -1 11-0 (11, 7-0 did not end it); `match_finished` once each, score = the rules replayed on the real winners |
| `--fixed-fps 60 -s tools/lineup_swap_test.gd -- --mobile-runtime` | 69/69 pass, exit 0, 0 script errors (numbers under Check 2) |
| `-s tools/player_profile_tests.gd` | 39/39 pass (36 before, plus 3 new: format eleven, format read at the first serve, open_play entry) |
| `-s tools/rule_tests.gd` | 22 checks, 0 failed |
| `-s tools/fault_tests.gd` | 62 checks, 0 failed, 1 known gap (as before) |
| `-s tools/flight_tests.gd` | pass, 0 fails |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | pass, 0 fails |
| All 22 `tools/*_tests.gd` / `*_test.gd` | all exit 0 except the known `human_shot_choice_tests` (1 fail: "tap/hold boundary at 0.18 s of a 0.45 s charge"); `autopose_handles_tests` prints its known script error (`studio_viewport.gd:646`, logged on two lines) and passes; `beta_report_test`'s "SCRIPT ERROR" hit is its own PASS label |
| Bench `s2core_off` 60 s (switch off) | pose_diff vs swarm_base **IDENTICAL** within 1.00 mm; points 3, serves 4, rally 7.0 s as base; 0 script errors; scoped tick 2.68 ms (budget 3, OK), worst tick mean 7.8 / p90 8.4 ms (over 6, as base) |
| Bench `s2core_so7` 600 s, `SETS=gameplay.match_format=1` | 7-2 at 8.8 game min, 17 rallies, 4 side-outs; faults net 11, out 2, double bounce 2, body 1, kitchen 1; mean 19.8 shots; scoped 2.70 ms OK, worst tick 7.7 / 8.7 ms |
| Bench `s2core_r7` 600 s, `match_format=2` | 9-9 in deuce at 600 s (stopped, recalibrated) |
| Bench `s2core_r7_long` 1200 s, `match_format=2` | 12-10 at 11.2 game min, 22 rallies, 16 serve changes; faults net 9, body 5, double bounce 4, out 4; mean 19.4 shots; scoped 2.69 ms OK, worst tick 7.4 / 8.6 ms |
| Bench `s2core_c11_long` 1200 s (base To 11) | 8-6 after 20 game min (no match_over), 29 rallies, 8 side-outs; faults net 18, double bounce 6, out 2, momentum 2, body 1; rally 31.0 s, mean 28.9 shots; scoped 2.69 ms OK, worst tick 7.3 / 8.4 ms |
| Windowed check (lock) | title screen ran 25 s; `game_errors.sh`: one known camera physics-interpolation warning on the title ball scene, no errors |

No new screen, so no `proc.*` timer; the swap records `open_play.lineup_swap` (PerfMonitor).
Budget: no change raises the tick cost (scoped 2.68-2.71 ms on every run vs base 2.66; worst tick
over 6 ms on all runs, as on the base).

### Check 2

Headless Mac, `lineup_swap_test.gd`, five swaps alternating lineup B (format 2) and A (format 1),
every seat's look, style and name changed each time, partner included:

- `start_next_game` time: mean **8.4 ms**, max **24.6 ms** (the first swap, which builds the new
  looks' atlases; they are cached after).
- Worst frame in the 60 frames after each swap: 7.3, 7.7, 7.6, 6.9, 8.9 ms.
- Cold load, instantiate to first serve: **2124 ms** (includes the serve wait).
- Node count after each swap: 593, 593, 593, 593, 593 (no leak); four `PixelCards_*` rigs every
  time; a serve and a rally with paddle hits after every swap; same game instance, no scene change.
- These are Mac numbers; the phone is the judge (hand-off).

## Not checked

- On a phone: swap time, frame after a swap, and play feel of both formats.
- The human seat in a short format (the benches and tests are all-AI; the score call and banner
  were checked through the HUD pill and the ledger, not by a person serving).
- With the real `scripts/open_play/open_play_match.gd` (written by s2-open-play-model /
  s2-open-play-screens in wave 2): only the "file absent -> no node" path ran.
- The Settings row for `gameplay.match_format` (s2-settings-probe's DEFAULTS entry and UI); this
  package reads the key with fallback 0, and the bench pins it with `--set`.
- Singles end changes: singles has none today, and none were added.

## Decisions

- Rally scoring in the ledger tracks, per team, whether its starting server stands right (`starter_right`), flipped only on the serving team's point. Reason: the receiving pair does not swap when it wins, so courts cannot come from score parity alone (see Plan corrections).
- `setup()` default target is the format's target (-1). Reason: one source for the target; today's call `setup(self)` still gives 11 with the setting at 0.
- In doubles the end check uses the ledger's `match_over`. Reason: the ledger already decides win-by-2 at its own target; a second check at 11 would never end a game to 7.
- A rally-scoring receiving win shows "YOUR POINT! / THEIR POINT" with "X serves now" and plays the point cue. Reason: it is a point; SIDE OUT would say the score did not move.
- Singles rally-scoring state text "Point! a - b · X serves" sits in `MatchFormat.WORDS`. Reason: words in one place.
- The tree meta `open_play_lineup` is removed once read. Reason: like `open_practice` and `controls_lesson`; a private game started later must not turn into open play. The OpenPlay node reads `game.lineup`.
- Lineups are validated strictly: seats 1-3 all present, a look in cards_meta.json, a valid style id, a non-empty name, format optional (0-2); digit-string keys are accepted. Reason: a bad lineup must leave the game as it was, and JSON-sourced dictionaries have string keys.
- `apply_lineup` turns `open_play_active` on. Reason: once regulars are on court, saved styles must not override them.
- Cards and paddle are rebuilt only when a seat's look changes; before the first build the `look_id` meta alone is used. Reason: the first build is deferred from player.gd; building twice at load would waste the load.
- `actor_label()` returns the regular's name in open play. Reason: the serve call says "Dex serves", matching the tags.
- `start_next_game` also refuses mid-game (served and not over) and in practice. Reason: the brief's "only when match_over or before the first serve".
- Tests run with `RuntimePolicy.autoplay` on (all four seats AI). Reason: serves and rallies happen without input, gameplay settings come from defaults, and the play log is never written.

## Plan corrections

- Rally scoring "the new server is the player whose logical court matches the team's score parity": with the ledger's courts derived from score parity, that rule picks the starting server every time. Real rally scoring keeps the receiving pair where it stands when it wins, so the ledger now tracks each team's court arrangement in rally scoring and picks the player standing in the parity court (even = right). Side-out scoring is unchanged (there both readings agree).
- `game.gd` "the end check ... today also ends DOUBLES matches only at 11": in doubles the ledger's own `match_over` (already win-by-2 at its target) is now the end check.
- `PixelCardRig.attach` "frees the old rig": it queued the free, so the new rig was auto-renamed (`@PixelCards_...`) and every lookup by name (paddle skin, camera, shadows, photo history, card motion) kept finding the old rig. It now removes the old rig from the tree first; `paddle_skin.attach` the same.
- `Object.get_meta(key, null)` prints an engine error when the key is missing (null means "no default"); the lineup read uses `has_meta` first. Worth knowing for the open play packages.

## Hand-off

- Choose between Side-out to 7 and Rally scoring to 7 from testers playing (the plan's Stage 2 test). One all-AI seed: side-out to 7 took 8.8 game min (7-2), rally scoring to 7 took 11.2 (12-10 after a deuce), To 11 was 8-6 after 20 min; one game each, so this does not decide it.
- On the phone: open play swap (`open_play.lineup_swap` in `Documents/perf.jsonl`) and the frame after it; Mac numbers were 8.4 ms mean / 24.6 ms max.

## Outside my files

- `docs/BENCH_LOG.md`: the five bench entries and their verdicts (s2core_off, s2core_so7, s2core_r7, s2core_r7_long, s2core_c11_long), written by `tools/bench.sh` and required by the bench rules.
