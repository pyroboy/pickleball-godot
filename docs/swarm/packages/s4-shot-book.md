# s4-shot-book

Stage 4, Screens rows 8 (Shot book) and 9 (Shot detail): the model, the trials table, and both screens.
Branch `swarm/s4-shot-book`. Not wired into the game yet: You -> Shot book is s4-you-hub, starting
trials is s4-trials-locks and s4-home-wiring.

## Built

- `scripts/progress/shot_book.gd` (no class_name, pure). `ENTRIES`: 41 book entries in book order,
  each `[group, trial drill mode, hint]`; `entry(key)` derives name (`ShotNames.display`), `demo`
  (drill in DINK / HANDS) and `style` (`ShotStyle.STYLES[key][0] >= 0`). Basics (8): SERVE, RETURN, DINK,
  DRIVE, DROP, VOLLEY, LOB, SMASH. Hidden (6): ERNE, BERT, ATP, TWEENER, BEHIND_THE_BACK, SCORPION, each with a
  plain hint. 27 open-able shots. `ALIASES` (ROLL, DROP_SHOT, OVERHEAD_SMASH, THIRD_DROP, THIRD_DRIVE),
  `IGNORED` (MISHIT, JAMMED, GROUNDSTROKE, STRETCH, DIVE). Numbers in one place: `TIER_LANDED [10, 50, 150]`,
  `UNLOCK_LANDED 10`, `TRIAL_LANDED 5`, `HIDDEN_LANDED 1`.
  - `apply(progress, ctx) -> {progress, rewards}`: adds `ctx.summary.shots` counts (aliases folded, ignored
    dropped), unlocks by matches (10 landed; hidden 1) or by `ctx.event {"kind": "trial_passed"}`, raises tiers,
    appends new unlocks to `progress.seen.shots` (no duplicates). Rewards: `{"kind": "shot", "id", "big": true,
    "title", "line", "tier"}` for a new shot; `{"kind": "shot_tier", "id", "tier", "big": tier == 3, "title", "line"}`.
    The input is not changed; other sections and other `seen` keys are kept.
  - `view(progress)` -> `{basics, open, locked, hidden}`, rows `{key, name, group, hint, tier, tier_word, used,
    perfect, landed, progress_text, trial, demo, style, unlocked, by, new}`. Locked hidden rows are `???` with the hint.
  - `withheld_styles(progress)`, `withheld_now()` (fresh book under `--autoplay` / `--pin-settings`), `entry_key(raw)`,
    `tier_for`, `tier_word`, `progress_text`, `catalogue()`.
- `scripts/ui/shot_book_screen.gd`: built like `you_screen.gd` (backdrop, pixel title, scroller, docked quiet Back
  full width). Sections BASICS, YOUR SHOTS, LOCKED, ??? with a designed empty state for each section that can be
  empty. Each row is a card with a full-card flat button (88 units = 46 pt): name, NEW (gold word) for keys in
  `progress.seen.shots`, a tier chip with the tier word (open rows), the progress line. A row tap opens the detail as
  the screen's own child, clears the row's NEW mark and emits `detail_opened(key)`. The detail's
  `watch_requested` / `trial_requested` / `practise_requested` are forwarded by the book. `_on_close()` with the detail
  open closes the detail only.
- `scripts/ui/shot_detail_screen.gd`: name in the pixel font, group line, counts (Used / PERFECT / Landed), how it
  opens, Watch 1x / Watch 1/4x (only when `demo`), the three tiers with their landed targets ("earned" in words) and
  the looks-only line, docked main action (TRIAL / PRACTISE / none with a line), Back. `{"in_match": true}` hides
  Watch / Trial / Practise and shows "Trials start from the menu."
- Words: one `WORDS` const per file. Colours and buttons from `game_ui_theme.gd`. No `_process`, no print, no network,
  no rating name.

## Files

- `scripts/progress/shot_book.gd`, `.uid`
- `scripts/ui/shot_book_screen.gd`, `.uid`
- `scripts/ui/shot_detail_screen.gd`, `.uid`
- `tools/shot_book_tests.gd`, `.uid`
- `tools/shot_book_screen_test.gd`, `.uid`
- `docs/swarm/packages/s4-shot-book.md`

## Checks (command and result)

All from `/Users/arjomagno/Documents/github-repos/pickleball-godot-swarm-wt/s4-shot-book`, `G` = the toolchain Godot.

- Smoke `"$G" --headless --path . --quit-after 600 | grep -iE "script error|parse error|error:"`: exactly the baseline line
  `ERROR: 2 resources still in use at exit`.
- `"$G" --headless --path . -s tools/shot_book_tests.gd -- --pin-settings`: 125 checks, 0 failed.
- `"$G" --headless --path . --fixed-fps 60 -s tools/shot_book_screen_test.gd -- --mobile-runtime`: 1083 checks, 0 failed
  (fresh / mid / all unlocked; 720x1280, 375x667, 390x844; book plus 9 detail cases). The exit warning "ObjectDB
  instances leaked" (an audio stream) is the same as `tools/you_screen_test.gd` prints on this tree.
- `tools/rating_brand_test.gd`: 16 checks, 0 failed. `tools/rule_tests.gd`: 22, 0 failed. `tools/fault_tests.gd`: 62, 0 failed
  (1 known gap, baseline). `tools/flight_tests.gd`: 22, 0 failed. `tools/pause_menu_test.gd -- --mobile-runtime`: 153 pass, 0 fail.
- Windowed check (`with_lock.sh` ... `tools/run_mac.sh; sleep 25; ...; tools/game_errors.sh`): one line, the title's
  existing "Interpolated Camera3D triggered from outside physics process" warning; nothing from this package.
- Match load / bench: not run. No file the match loads was changed (the three scripts are new and nothing preloads them
  yet), so the compile check and the switch-off IDENTICAL bench do not apply.
- Perf: the screens record no `proc.*` label (event-driven, no `_process`), so there is no cost to report.

## Not checked

- The screens reached from the game (s4-you-hub owns You -> Shot book) and from a pause menu (`in_match`).
- On a phone: the real safe-area insets (headless runs use the full rect) and touch scrolling of a 41-row list.
- Whether each trial drill can actually produce its shot (e.g. ROLL_VOLLEY in HANDS): that is s4-trials-locks' runtime.
- `withheld_now()` with a real saved profile (only the pinned path is tested; the profile path reads `get_progress()`).

## Decisions

- Trial drills: dink family, FLICK and DINK_VOLLEY -> DINK; volleys at the line (PUNCH, BLOCK, COUNTER, SPEED_UP, ROLL_VOLLEY, DROP_VOLLEY, SWINGING_VOLLEY, CHICKEN_WING) -> HANDS; TWOEY_DRIVE, PASSING -> DRIVE; DEEP_RETURN, CHIP_RETURN -> RETURN; RESET, DRIP, HALF_VOLLEY, lobs, overheads, POACH -> none (no drill sets them up). Reason: the drill's own setup has to produce the shot.
- Basics have practise drills where one fits (SERVE, RETURN, DINK, DRIVE, VOLLEY -> HANDS); DROP, LOB, SMASH have none. Reason: same as above.
- Hidden shots have no trial and ignore `trial_passed`. Reason: the brief unlocks them only by the first landed in a match.
- A shot that unlocks and reaches a tier in the same context gets one reward (the new shot, carrying `tier`), not two. Reason: rule 7 shows a new shot full screen; a bronze toast on top of it is noise.
- Tiers never go down, and a locked shot has tier 0. Reason: a badge once shown stays; tiers belong to shots you have.
- Shot counts follow ProgressBook's counting rule (a mode in `ProgressBook.MODES`, not left early unless rated); a summary without `mode` counts. Reason: practice and lessons move nothing, and a caller that only passes shots is not silently ignored.
- `seen.shots` is written on every apply (other `seen` keys kept). Reason: one shape for the host to read.
- Locked shot without a drill: the detail says "This shot unlocks in matches."; an open shot without a drill says "Play it in your matches."; without a demo the watch line is "Watch it by playing the trial." only when a trial exists, else "Watch it in your matches.". Reason: the brief's lines are wrong for shots that have no trial or are already open.
- The TRIAL button has a line above it: "Land 5 in the trial to open it." (`TRIAL_LANDED`). Reason: the player should know the target before starting.
- Tier chip edges: none = border, bronze = `KIT_GOLD` darkened, silver = `MUTED`, gold = `GOLD`, always with the tier word. Reason: the theme has no bronze or silver; the word carries the meaning.
- Opening a row clears its NEW mark on the screen at once; the saved list is the host's job on `detail_opened`. Reason: the brief gives the save to the host; the screen must not lie meanwhile.
- The book forwards the detail's three action signals. Reason: the host connects once to the book, not to a child it does not create.

## Plan corrections

- A withheld style can only be "landed in matches" if the lock runtime records the style the situation picked even when it played the parent pose (the brief's "or a withheld style key" in `ctx.summary.shots`). The plan should say so in the trials and locks item; without it, locked style shots could only open by trial and the two hidden shots that are pose-file styles (ATP, SCORPION) never.
- `ProgressBook.migrate` (Stage 3) rebuilds progress from its own sections and drops `shots` and `seen`. s4-foundation must keep unknown sections, or the book is wiped on the next match.

## Hand-off

- None for a person in this package. Once s4-you-hub wires You -> Shot book, a phone check of the list's scrolling and the safe area is part of the stage's phone pass.

## Outside my files

- None. (The `--import` run created untracked `.uid` files for other scripts on this tree; they are not mine and were not staged.)
