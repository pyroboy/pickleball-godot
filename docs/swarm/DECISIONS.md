# Swarm decisions

One line per choice made where the plan was silent, with its reason.

- Setup: package worktrees live in `../pickleball-godot-swarm-wt/<name>` on branches `swarm/<name>`; the integration worktree is `../pickleball-godot-swarm`. Reason: keeps every write out of the main checkout.
- Setup: `docs/BENCH_LOG.md` uses git's union merge (`.gitattributes`). Reason: every package appends to it, and appends should never conflict.
- Setup: inside a stage, an integrator agent merges the packages one at a time and reruns the checks after each merge; the lead verifies the stage and tags it. Reason: the lead stays free to check results instead of resolving merges by hand.
- Setup: each package writes its report, decisions and hand-off lines to `docs/swarm/packages/<stage>-<name>.md`; the stage verifier folds them into the three summary files. Reason: one writer per file.

## Stage 1

- s1-foundation: the `--beta` user arg also turns on `beta_build`. Reason: custom features exist only in an export; Mac and headless runs need a way in.
- s1-foundation: `PlayerProfile.start_session()` is idempotent and also called when a match loads. Reason: the founder record exists even if the menu never called it.
- s1-foundation: no writes to the real `user://` from a tool script or under `--autoplay`; tests set `PlayerProfile.root`. Reason: tests and benches must not write the developer's own play log.
- s1-foundation: `match_finished` fires once per false->true change of `match_over` (seen flag reset per accepted point). Reason: practice snapshots restore state and must not double-fire.
- s1-foundation: `minutes` is wall time from the match's first serve, pauses included. Reason: it answers "how long did the match take".
- s1-foundation: the entry's mode is read at its first serve; a drill opened mid-match does not change it. Reason: one entry per match.
- s1-foundation: the serve emit of `human_shot_chosen` fires only on a released charged human serve. Reason: it is the only moment a person served.
- s1-foundation: quit and backgrounded entries carry result `none` and the score at that moment. Reason: no winner exists yet.
- s1-foundation: an unknown first-launch answer is stored as `other`. Reason: the file only ever holds listed answers.
- s1-foundation: `read_play_log` parses with a `JSON` instance. Reason: a bad line is skipped without an engine error line.
- s1-foundation: a practice entry closes on `practice_stopped` as `finished`, score `[0, 0]`, and sets `last_match_end_msec`. Reason: leaving a drill normally is not a quit, drills keep no score, and the next match's gap counts from the drill's end.
- s1-foundation: `match_reset` is emitted at the start of `_reset_match` with the score being thrown away. Reason: emitting after the reset gave 0-0.
- s1-guide-text: ship-list = the code as it is (tap / hold / swipe, drag to aim, automatic spin, serve wheel, CANCEL, timing ring; no spin buttons). Reason: `HumanShotChoice.ENABLED` is true and the spin buttons are neither drawn nor hit-tested.
- s1-guide-text: Q / E kept as one line "spin and drop in practice drills". Reason: tap / hold overrides them in matches; they still work in drills.
- s1-guide-text: the old texts are kept as `*_classic`, used when `ENABLED` is false. Reason: the switch-off path shows what that scheme really does.
- s1-guide-text: the desktop "SPIN · FLAT [Q]" pill and the font size are unchanged. Reason: drills still use Q / E state; 28 units is already 14.6 pt.
- s1-kitchen-line-serve: the line's far edge itself counts as short. Reason: matches the out-of-bounds epsilon where the edge counts as line.
- s1-kitchen-line-serve: the switch-off gap check is pinned off with an override, and `serve_line_short()` is false outside the tree. Reason: a user's setting must not change a test; today's rule is the safe default.
- s1-kitchen-line-serve: the switch-on bench stopped at one seed. Reason: serves land about 2.3 m past the line; more seeds cannot show a line serve.
- s1-photo-clean-view: the test serves for the human seat and saves its rally to its own test folder, never `user://rallies`. Reason: with no input no rally is recorded, and the real rally folder must stay untouched.
- s1-photo-clean-view: photo panel buttons under 44 pt are reported, not failed; the panel layout was fixed (safe rect from `mobile_layout.gd`, re-place on minimum-size change). Reason: not a new screen, but the entry bug hid the HIDE button itself.
- s1-title-beta1: boxed, centred buttons with the theme's focus ring replace the ">" marker; three button font sizes (45 / 36 / 27). Reason: `make_primary` / `make_quiet` are boxed, and "Controls lesson" does not fit a half row at 36.
- s1-title-beta1: BETA pill under the art, gold; Send report quiet gold; Pose Studio quiet muted. Reason: the art spans the column; gold ties the report to the beta.
- s1-title-beta1: loading and failure messages also sit in `WORDS`. Reason: all title words in one block.
- s1-title-beta1: the first-launch overlay does not open when the profile cannot be saved. Reason: the answer would be lost, and the overlay would block `start_match` in tests.
- s1-title-beta1: Skip and Back on the question record "skipped"; Back on the lesson offer counts as "I know the controls"; Start the lesson also sets `lesson_offer_seen`. Reason: the offer shows once whatever is chosen.
- s1-title-beta1: the lesson mode loads a singles court (`local_doubles` false). Reason: one human, one AI is the clearest first match.
- s1-controls-lesson: MOVE counts only frames with the move input held; a jump over 0.75 m does not count. Reason: point resets and assists move the player too.
- s1-controls-lesson: one aimed contact can finish AIM and TAP or HOLD together. Reason: repeating it teaches nothing.
- s1-controls-lesson: the 1.5 s contact window runs on lesson game time. Reason: it is about the ball's flight; pause and slow motion stop or slow it.
- s1-controls-lesson: SERVE is prompted first whenever the human may serve. Reason: it is the only moment it can be done.
- s1-controls-lesson: a match that ends before five steps logs nothing and leaves `lesson_done` false. Reason: the lesson was neither done nor skipped, so it can be offered again.
- s1-controls-lesson: coach card in the left column under the score pill, layer 55, Skip quiet. Reason: the controls are at the bottom; above the HUD, below banners and pause; Skip must not pull the eye.
- s1-controls-lesson and s1-beta-report: PerfMonitor is found at `/root/PerfMonitor`, not by its autoload name. Reason: tool scripts compile the screens before autoload names exist.
- s1-beta-report: rallies go under `rallies/` in the zip; `errors.txt` and `device.txt` are always present; rotated perf copies are all included; each error keeps its first `at:` line. Reason: a readable zip, useful even from an empty phone, and the hot match is often in an earlier launch.
- s1-beta-report: preset "iPhone Beta" is `runnable=false`. Reason: Godot allows one runnable preset per platform; one-click deploy stays the developer's build.
- s1-beta-report: sizes from the narrowest iPhone (375 pt): 15 pt buttons, 16 pt body, 52 pt targets. Reason: every phone then passes 14 pt and 44 pt.
- Stage 1 verifier: the stage's new `.uid` files (five scripts, five tests) are committed. Reason: the repository tracks Godot uid files and other checkouts would regenerate different ids.
- Stage 1 verifier: the dead `_hint` / `_toggle_controls` branch in `pause_controller.gd` is left in place. Reason: harmless (`get` returns null) and the file has no Stage 1 owner; a refactor not needed.

## Stage 2

- s2-real-speed: Short window serve holds exactly `START_FOCUS_SCALE` for its 0.3 s. Reason: the 4 s easing curve would only reach 0.597 in 0.3 s anyway.
- s2-real-speed: Real speed lets the 0 s rally window expire on the next frame (exhausted, HUD "REAL TIME"). Reason: same bookkeeping as an exhausted Casual window, and the existing label is the honest text.
- s2-real-speed: `rally_window_seconds()` reads the mode live once per flight; `tick()` uses the cached mode. Reason: matches the setting a caller sees, and no settings read per frame.
- s2-real-speed and s2-settings-probe: any unknown aim speed or format value (fraction, string, out of range) reads 0. Reason: today's behaviour is the safe default.
- s2-settings-probe: `--pin-settings` pins the gameplay section and perf switches only; video and audio still read the saved file. Reason: they do not change play.
- s2-settings-probe: saving is a no-op under `--autoplay` and `--pin-settings`. Reason: a bench or tool run must never write `settings.cfg`.
- s2-settings-probe: human miss = a point lost by double bounce on a ball the coordinator gave the human seat; own net / out counted apart as errors; unreachable balls are winners. Reason: the coordinator owner is the game's own answer to "whose ball".
- s2-settings-probe: slow-motion seconds = rendered frames while active / 60. Reason: what a 60 fps phone shows; Mac wall time printed beside it.
- s2-settings-probe: the 14 pt floor applies to the whole settings panel. Reason: the rule is per screen; mixed 13 / 14 pt rows would look broken.
- s2-match-core: rally scoring tracks each team's court arrangement (`starter_right`), flipped only on the serving team's point. Reason: the receiving pair does not swap when it wins, so courts cannot come from score parity alone.
- s2-match-core: in doubles the end check is the ledger's own `match_over`. Reason: a second check at 11 would never end a game to 7.
- s2-match-core: a rally-scoring receiving win shows "YOUR POINT! / THEIR POINT" with who serves now, and plays the point cue. Reason: it is a point; SIDE OUT would say the score did not move.
- s2-match-core: the tree meta `open_play_lineup` is removed once read, and lineups are validated strictly (a bad one leaves the game as it was). Reason: a private game started later must not turn into open play.
- s2-match-core: cards and paddle are rebuilt only when a seat's look changes. Reason: building twice at load would waste the load.
- s2-match-core: `actor_label()` returns the regular's name in open play. Reason: the serve call then matches the name tags.
- s2-match-core: `start_next_game` refuses mid-game and in practice. Reason: only when the game is over or before its first serve.
- s2-open-play-model: formats 0 = full game to 11, 1 = side-out to 7, 2 = rally to 7; open play plays side-out for 0. Reason: side-out is closest to today until the short format is chosen.
- s2-open-play-model: the two-games-in-a-row cap applies to you too; a run ends only when a player sits out. Reason: the rule says "a player", and with six players a loser goes straight back on.
- s2-open-play-model: the court starts with a random rack and first game, own seeded RNG, last 5 results kept. Reason: partners are drawn at random; the global RNG (and so the bench) is untouched.
- s2-open-play-model: `record_result` trusts the score the match passes. Reason: the match is the authority.
- s2-open-play-screens: a visible quiet Back beside the main action on the board and matchup; the matchup's Back is disabled while the court loads. Reason: an iPhone has no system back, and a visible Back must never quit the app.
- s2-open-play-screens: Back on a ready, untapped matchup drops the loaded scene and returns to the board. Reason: nothing is lost; reloading is fast once cached.
- s2-open-play-screens: board order is your result, who is here, rack, on court, last results. Reason: the plan's "Shows" order, with your result first because it is the news.
- s2-open-play-screens: the board covers the court 1.2 s after the last point on a pausable timer. Reason: the winning point and banner stay readable, and nothing runs while paused.
- s2-open-play-screens: portraits are the look's own front head cell (blue atlas on the board and your team, red for opponents); you show as a lime YOU chip. Reason: the look's own pixels in team colour; you have no look until Stage 5.
- s2-open-play-screens: results read "A & B beat C & D 7-4". Reason: the words carry who won, not colour or order alone.
- s2-checks: shares count rally contacts only; a ball "meant for" an actor is the coordinator's last owner. Reason: serves follow the rotation; the coordinator is the game's own answer.
- s2-checks: with the `--bench-human` stand-in, "both went" counts partner-side evidence only and "neither went" shows n/a. Reason: the stand-in charges on 93-100 % of balls, so the full counts would measure the stand-in.
- s2-checks: no second seed for any partner or Real speed run. Reason: one more seed could not flip 8 against 5 below two thirds, and share needs people anyway.
- s2-round-robin: rallies won (every `point_ending` winner) count as points. Reason: side-out scores only on serve; rallies double the data and measure the same play.
- s2-round-robin: a weak ridge (0.1) on maximum likelihood, and separation needs both an interval excluding 3.0 and a null test p < 0.05. Reason: two shut-out games have no finite optimum, and the interval rule alone fires on 18 % of coin-flip round robins.
- s2-round-robin: stopped after two batches; all six written as 3.0, marked placeholder. Reason: about a thousand rallies per regular would be needed for +-0.5.
- Stage 2 verifier: plan corrections from s2-checks and s2-round-robin, and the Real speed and swap results, are written into Stage 2 of `docs/GAME_INTERFACE_UPDATE.md`; the code-level corrections of s2-match-core and s2-open-play-screens stay in their notes. Reason: only those two proved the plan's own text wrong; the others corrected package briefs.
- Stage 2 verifier: the misattributed point stamp found by s2-checks is reported, not fixed. Reason: it changes what a player sees in play, so it needs its own gameplay package with a bench.
- Lead, before Stage 3: the court board becomes the home screen only behind a switch that is off by default; the Beta 1 menu stays the entry. Reason: Stage 2's line-up check passed, but partner quality could not be judged by either harness, and the plan makes home conditional on both.
