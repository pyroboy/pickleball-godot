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
