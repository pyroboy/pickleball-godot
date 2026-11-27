# s5-replay-view

Stage 5 replay view (docs/GAME_INTERFACE_UPDATE.md Stage 5, Screens row 6): a clean take of a
saved rally for the phone's own screen recording, an upright 9:16 frame, sharing a saved rally,
the result screen's best rally WATCH / SAVE, and the rating prompt call. A first builder was cut
off by a network error; its uncommitted work was committed as a checkpoint (384bf46), reviewed,
merged with swarm/integration (b5f9fac) and finished here.

## Built

- `scripts/ui/photo_mode.gd`
  - CLEAN PLAY (shown only with a saved rally loaded): jumps to the rally's first tick, hides the
    panel and hint in the same call (before any frame is drawn), plays, and holds on the last tick
    still hidden; a tap brings the panel back as before. What stays drawn: PixelPost, the focus
    blur and the logo (s1-photo-clean-view's HIDE rules, unchanged).
  - 9:16 switch (default OFF): four black ColorRects in photo mode's own layer, under the panel,
    so the visible picture is the largest 9:16 rect centred in the safe area (`frame_rect(safe)`,
    snapped to whole units inside it). The logo moves inside the picture. The bars are children of
    photo mode, so they go with it on DONE.
  - SHARE (rally panel, shown only when a rally is loaded and `ShareSheet.available()`):
    `ShareSheet.share_file(ProjectSettings.globalize_path(path), "application/octet-stream",
    WORDS.share_rally)`, then reads SHARED / NOT SHARED.
  - `open_rally(path, clean := true) -> bool` (the result's WATCH) and `signal closed` (DONE).
  - New words in one `WORDS` const; new buttons 88 units tall (46 pt on a 375 pt phone).
- `scripts/fx/photo_history.gd`
  - `static var rally_dir := RALLY_DIR` used everywhere (tests never touch user://rallies).
  - Best rally of the match: when a rally of >= RALLY_MIN_TICKS ends with more ticks than the best
    so far, it is written on a worker to `best_dir + "match_best.rally"` (`static var best_dir :=
    "user://rallies_best/"`), for both the C++ recorder (`save_finished` on the best path) and the
    script recorder (`_write_records` on a worker; the records array is never changed after the
    rally ends). Outside rally_dir, so RALLY_KEEP, the saved list and the beta report are unchanged.
  - Native recorder hands its finished block over once: when the best write took it,
    `has_unsaved_rally()` stays true and `save_last_rally()` copies the best file (on a worker,
    after the best write finished), so the HUD's "save this rally?" still works.
  - Reset on `game.match_reset` (connected in setup, no game.gd edit): best cleared, file removed.
  - API: `best_rally_path()` ("" none), `best_rally_seconds()`, `save_best_rally()` (copy into
    rally_dir as a normal saved rally, pruned to RALLY_KEEP).
  - No writes under `RuntimePolicy.autoplay`, nor headless / from a tool script on the real folders
    (`_writes_allowed`, same rule as PlayerProfile).
- `scripts/ui/result_screen.gd`: with `info.best_rally_path` the longest-rally line gets quiet
  WATCH (blue, `signal watch_rally(path)`) and SAVE (gold, calls `rally_saver`, then "Saved" and
  disabled, or "Not saved"); both ignore input until their line is revealed. Without the path the
  line is today's line. Rating prompt: kept integration's `_consider_rating()` (with
  `rating_reason`), now called after the rewards are queued, using `info.mode` when given.
- `scripts/open_play/open_play_match.gd`: `result_info()` fills `mode` ("tournament" for a cup game,
  else "open_play"), `best_rally_path`, `best_rally_seconds` from `game.photo_history`; SAVE wired to
  `save_best_rally`. `watch_rally(path)`: `PauseController.hold_overlay(self)`, the pause low-power
  loop on, photo mode over the result layer (hidden by photo mode, restored on DONE) with the rally
  in a clean take. DONE or Back: photo mode closes, `release_overlay`, low-power loop off when the
  tree is unpaused, the result shows again.

## Files

- scripts/ui/photo_mode.gd
- scripts/fx/photo_history.gd
- scripts/ui/result_screen.gd
- scripts/open_play/open_play_match.gd
- tools/replay_view_test.gd (+ .uid)
- tools/result_screen_test.gd
- docs/swarm/packages/s5-replay-view.md
- docs/BENCH_LOG.md (bench entry s5replay_off, verdict filled)

## Checks

- Smoke (`--headless --quit-after 600`): only `ERROR: 2 resources still in use at exit` (baseline).
- `tools/replay_view_test.gd -- --mobile-runtime`: 137 checks, 0 failed (C++ recorder). With
  `--script-recorder` (PerfToggles.native_math off): 137 checks, 0 failed. Covers: two real rallies
  (142 / 101 ticks), the best file is the longer; the first rally saved through save_last_rally
  after it became the best; save_best_rally adds one file to the test rally_dir; CLEAN PLAY first
  frame only PixelPost + logo, advances, ends on the last tick hidden, holds 0.5 s, tap shows the
  panel; 9:16 at 720x1280, 375x667, 390x844 and a notched 393x852 pt safe area (crops to 1080x1920);
  bars gone on DONE; SHARE hidden with the none backend, shown with the stand-in and handed the
  globalized path; open play WATCH: paused, clean take, result layer hidden, Back / DONE unpause and
  show the result; a new match clears the best; nothing written to user://rallies or
  user://rallies_best.
- `tools/result_screen_test.gd`: 163 checks, 0 failed (new: WATCH / SAVE only with a best path, on
  the rally line, inside viewport and safe area at 720x1280 and 375x667, 88 / 45.8 pt, captions
  27 / 14.1 pt, live only after reveal, WATCH emits the path, SAVE once -> Saved, no saver -> Not
  saved; the rating prompt asks once on a win with a stand-in and a past first session in its own
  test root, never on a loss).
- `photo_clean_view_test` 51/0, `pause_menu_test` 153/0, `open_play_screens_test` 434/0,
  `beta_report_test` 76/0, `rule_tests` 22/0, `fault_tests` 62/0 (1 known gap),
  `flight_tests` 22/0, `human_shot_choice_tests` 9 checks 1 FAIL (the baseline tap/hold boundary).
- Bench `s5replay_off` (seed 1, 60 s, serial under the lock): pose_diff vs the swarm reference
  IDENTICAL (max 0.000 mm), 0 script errors; photo.history 0.00 ms/frame (worst 0.17 ms);
  scoped tick 2.90 ms (budget 3, OK); worst tick mean 8.3 / p90 8.9 ms (over 6 as on the base).
- Windowed check (`tools/run_mac.sh`, 25 s, PIXEL_PROFILE_ROOT=user://swarm_test/windowed/):
  `game_errors.sh` shows only the title screen's physics-interpolation camera warning, no errors.

## Not checked

- Anything on the phone: a real screen recording, the share sheet (no plugin), Apple's prompt.
- The windowed run reached the title screen only; photo mode, WATCH and SAVE were not driven in
  a window.
- open_play_screens_test printed "3 resources still in use at exit"; not compared with the
  integration tree's own run.
- A full open-play game through to a real result with the best rally (the test drives
  open_play_match.watch_rally on a hand-built result inside a live match). That open play's next
  game reaches `game._reset_match()` (and so clears the best) was read in code, not run.

## Decisions

- Native race (pickle_replay.cpp read, not edited): `save_finished` takes the finished block under
  `done_lock` and writes it without the lock; `begin()` only touches `rec`, so a worker write
  cannot race the next serve's begin(). The only overlap is the next rally's `finish()` swapping a
  new block in before a still-pending worker took the old one, which needs a worker to wait over a
  whole rally plus the point break (>= 1.5 s); today's save_last_rally has the same window. Accepted,
  and the best write waits for the previous best write first (`_settle_best_task`).
- The best rally is a separate file outside user://rallies, overwritten each time: the saved list,
  RALLY_KEEP and Send report stay as they are.
- The script recorder writes the best file on a worker too, so neither recorder makes the match
  wait for compression.
- Rating prompt: integration already had a caller with `rating_reason`; kept it rather than mine,
  moved it after the rewards (brief), and let `info.mode` win when the owner fills it.
- The older photo panel rows keep their size (54-60 units, under 44 pt on a 375 pt phone: MATCH,
  BROADCAST, camera presets, RALLIES, PLAY, HIDE, LOGO, DONE); only the new row is >= 44 pt. The
  test prints them as a NOTE.
- The replay view test loads its scripts at run time (photo_mode / open_play_match name autoloads
  a `-s` script cannot see at compile time).

## Plan corrections

- The brief's "asked once on a win through RatingPrompt.use_standin" needs a profile whose first
  session is past; the test sets one in its own root (user://swarm_test/s5-replay-view/rating/),
  removed afterwards.

## Not built

- Nothing from the brief is left out.

## Hand-off

- On the phone: screen-record a clean take (pause > Photo mode > RALLIES > a rally > CLEAN PLAY),
  with 9:16 on and off; check the status bar, the recording indicator, the sound and that the
  recording crops to 1080x1920 cleanly.
- SHARE and the rating prompt need the iOS plugins (s5-platform hand-off).
- Play a full open-play game and a cup game to the result: WATCH plays the longest rally, DONE
  returns to the result, SAVE puts it in RALLIES.

## Outside my files

- None edited. docs/BENCH_LOG.md gained the bench's own entry.
