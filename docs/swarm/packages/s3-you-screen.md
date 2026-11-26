# s3-you-screen (Stage 3)

Branch `swarm/s3-you-screen`. The top bar (player card with the rating and Level, Settings) as a
reusable part, and the You screen, both standalone Controls for s3-home to place. No tab bar.

## Built

- `scripts/ui/top_bar.gd` (Control, no class_name, preload by path, no `_process`). Interface:
  `setup(view: Dictionary, options := {})` (options.show_settings, default true),
  `static view_now() -> Dictionary` (`PlayerProfile.get_progress()` -> `ProgressBook.view`; an empty
  progress gives `ProgressBook.view(ProgressBook.empty())`), `refresh()` (re-reads the save),
  signals `you_pressed`, `settings_pressed`, `const HEIGHT := 112.0` (canvas units),
  `bar_height(scale) -> float` (= ceil(HEIGHT * scale), scale = `CourtBoard.scale_of(viewport size)`).
  Left: the player card as ONE Button "PlayerCard" (58.3 pt tall): line 1 "You" (pixel, lime),
  "Level n" and a thin Level bar; line 2 the rating's compact look: its name in gold pixel letters
  (`RatingBrand.NAME`, as on rating_badge), then the value or "Unrated", then the blue PROVISIONAL
  word while provisional. Right: a quiet blue "Settings" button (the word, 45.8 pt tall). It sets its
  own minimum size (height and the row's width), so it drops into a VBoxContainer; the owner gives
  it its width and position.
- `scripts/ui/you_screen.gd` (Control overlay, no `_process`). Interface: `setup(view)`, signal
  `closed`, `_on_close()` (emits `closed` once, calls the optional meta "on_close" Callable, frees
  itself; the settings panel / court board overlay contract). "YOU" title, a scroller with seven
  sections, and a quiet full-width Back docked at the bottom (one tap). Sections:
  - Rating: `rating_badge.make(view, scale)` (large, with the tagline), "n placement games left" and
    a line on how to place while unrated, "Confidence: none yet / low / growing / good / high" with a
    blue bar and "n rated games. It grows with every rated game.", and the trend of the last ratings
    as gold pixel steps (an inner `TrendSteps` Control drawn once, not per frame) with the same in
    words ("Last 20 games: <first> to <last>"); before placement ends: "Your trend shows once placement
    is done."
  - Level: "Level n", a lime bar, "n XP to Level n+1", "Every finished game moves your Level."
  - Timing: "n % of your hits on time" and a bar; empty state before any read.
  - Records: games, wins, best win streak, longest rally (shots), best rating (or "Not yet"); empty
    state before the first game.
  - Misses by cause: up to five causes, most first, in words ("Swung late: 39"); empty state
    "No misses logged yet".
  - Badges: designed empty state (what they will be, looks only; no count, no red mark).
  - Friends and World: designed empty state (they rank by the rating and need Game Center, later).
  Nothing on the screen changes play (rule 10): it only reads the view.
- `tools/you_screen_test.gd`: 523 checks (see Checks).

## Files

scripts/ui/top_bar.gd, scripts/ui/top_bar.gd.uid, scripts/ui/you_screen.gd,
scripts/ui/you_screen.gd.uid, tools/you_screen_test.gd, tools/you_screen_test.gd.uid,
docs/swarm/packages/s3-you-screen.md.

## Checks (command and result)

From the worktree, `G` = the toolchain Godot, each with `< /dev/null`.

| Command | Result |
|---|---|
| Smoke `--headless --path . --quit-after 600` | exactly `ERROR: 2 resources still in use at exit` (baseline) |
| `--fixed-fps 60 -s tools/you_screen_test.gd -- --mobile-runtime` | **523 checks, 0 failed, exit 0**, 0 script errors. States (a) empty, (b) placement game 3 (2 rated games), (c) settled (26 rated games with misses, timing and records), plus a provisional rating (8 games: the widest top bar line); at 720x1280, 375x667 and 390x844. Saves through `PlayerProfile.save_progress` under `user://swarm_test/s3-you-screen/` (PlayerProfile.root), removed after (checked). It prints the baseline "ObjectDB instances leaked" warning (an AudioStreamWAV; `pause_menu_test` prints the same) |
| What that test proved | Top bar: height = `bar_height`; PlayerCard 166.7-194.3 x 58.3 pt, Settings 84.4 x 45.8 pt, both inside viewport and safe area, side by side, card contents inside the card; widest bar (provisional) needs 567 of the 680-unit column; taps (real mouse events through `root.push_input`) fire `you_pressed` and `settings_pressed` once each; `show_settings=false` hides Settings; `refresh()` equals `view_now()`; "Unrated" before placement, the value after, PROVISIONAL only while provisional. You: Back 354.2 x 45.8 pt, inside viewport and safe area, the only button, ends in the lowest 15 % of the safe area, scroller above it; body 1601-1833 units in a 1076-unit scroller (1354 at 390x844; scrolling needed at every size), scrolled to the end the Boards section is fully inside the scroller and Back has not moved; nothing wider than the column; sections in order; each state's empty states / trend / timing / records / misses as listed in Built; the confidence word per state (none yet, growing, high); no red text; Back tap and `_on_close()` each close once and free (a second `_on_close` is a no-op). Both: smallest body text 14.6 pt, the pixel font only on headings (and the badge's own name); the rating's name only in the badge, the bar's brand label, and the two WORDS lines filled from `RatingBrand.NAME`; neither source file contains the name or a `_process` |
| `-s tools/rating_brand_test.gd` | 16 checks, 0 failed (the new scripts are in its scan) |
| `-s tools/progress_model_tests.gd` | 52 checks, 0 failed |
| `-s tools/rule_tests.gd`, `fault_tests.gd`, `flight_tests.gd` | exit 0: 22 checks 0 failed; 62 checks 0 failed (1 known gap); 22 checks 0 failed |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | 151 checks, 0 failed |

## Not checked

- No windowed run and no bench, as the brief says: neither screen is reachable until s3-home places
  them, and no file the match or the title loads changed (three new files, nothing references them).
- No `proc.*` cost: neither part has `_process` or records one; they cost nothing per frame or
  while paused (the trend is drawn once when built or resized).
- The real safe area: headless on the Mac, `mobile_layout.safe_rect` is the full viewport. A notch /
  home indicator inset is applied by `CourtBoard.place_column` on a phone and is not exercised here.
- No phone run. Note the 375x667 and 720x1280 canvases are the same 720-unit width under the
  project's `canvas_items` / `expand` stretch, so both sizes test the same scale (1.0); 390x844 adds
  a taller canvas.
- Real match summaries: the SUMMARY producer (s3-result) is not merged; the test builds progress
  through `ProgressBook.apply_match` with hand-made summaries.

## Decisions

- The rating's compact look in the top bar is built in top_bar.gd from `RatingBrand` words (name in
  gold pixel letters, value / Unrated, PROVISIONAL), because `rating_badge.make` has no compact form
  and its large card does not fit a 112-unit bar; I may not edit rating_badge.gd.
- The card puts "You · Level n + bar" on line 1 and the rating on line 2: one line of all of it would
  not fit 375 pt beside Settings once PROVISIONAL shows.
- The top bar never places itself; it sets its minimum size so s3-home can drop it in a container
  (its width is the owner's; `bar_height(scale)` gives the height).
- `_on_close()` emits `closed`, then calls an optional meta "on_close" and frees itself, like
  settings_panel.gd, so the title's `_overlay` contract and a plain signal both work.
- Back is full width in the dock: it is the screen's only action, and full width keeps it in thumb
  reach on either hand; it is quiet blue (not lime) because it is not a main action.
- Confidence words: none yet (0), low (< 0.35), growing (< 0.7), good (< 0.9), high: `Pupr.confidence`
  reaches 0.95 at settle, so "high" means settled or nearly.
- The trend is hidden while unrated: the rating itself is hidden during placement, and a trend line
  would show it.
- Longest rally is shown as "n shots"; the SUMMARY schema gives an int without a unit, and shots is
  how a rally is counted on court.
- Records and misses show an empty state instead of rows of zeros (rule 6).
- Miss causes are worded ("Swung late", "Into the net") from the takeaway's cause list; an unknown
  cause is shown capitalised, never dropped. Ties follow the takeaway's cause order. The settled test case shows "Swung late: 39", "Out: 26", "Into the net: 25", "Hit while moving: 6"; timing "70 % of your hits on time"; a 20-step trend.

## Plan corrections

- None. (Screens row 7 lists "badges, Friends and World PUPR boards": built as designed empty
  states, as the brief says, since badges are Stage 4 and the boards need Game Center.)

## Hand-off

- s3-home: place `TopBar` at the top of the Beta 1 menu / court board (height `bar_height(scale)`),
  connect `you_pressed` to open `YouScreen` in the title's `_overlay` (`you.setup(TopBar.view_now())`,
  `closed` -> clear `_overlay`, then `bar.refresh()`), and `settings_pressed` to the existing settings
  panel. Then run the windowed check once.
- A person: look at the top bar and You on a phone with a notch (safe area) once s3-home places them.

## Outside my files

- None. (`--import` also wrote .uid files for 35 untracked scripts and shaders that are not mine; I
  deleted those generated files and committed only my own.)

## Review fixes

| Finding | Verdict | Fix |
|---|---|---|
| Blocking, `you_screen.gd` TrendSteps `_draw`: `floorf(top + (1 - frac) * h / px) * px` multiplies `top` by `px` | Real. At the 120-unit box (px 4, top 8, h 100) the highest tread sat at 32 and the lowest at 132, past the 116 baseline and over the TrendWords label | The tread maths moved into two static helpers on `TrendSteps`, `step_px(height)` and `tread_ys(values, height)`, now `top + floorf((1 - frac) * h / px) * px`; `_draw` uses them. At 120: highest 8, lowest 108 (ends at 112, above the baseline row 116-120) |
| Should-fix, `you_screen_test.gd`: the trend check only tested node size and value count | Real (it passed with the overflow) | The test calls the same helpers: for every tread `y >= 0` and `y + px <= height - px` (above the baseline), on the live Trend node at all three sizes, plus a full-range 7-value trend at heights 36-240 and the exact 8 / <= 112 positions at 120; also checks the Trend box ends above TrendWords |

Rerun after the fix, from the worktree: smoke exactly the baseline line; `you_screen_test` **537 checks,
0 failed** (was 523; 14 new); `rating_brand_test` 16/0; `progress_model_tests` 52/0; `rule_tests`
22/0; `fault_tests` 62/0 (1 known gap); `flight_tests` 22/0; `pause_menu_test` 151/0. No bench: only
`you_screen.gd` and its test changed, and nothing the match loads references them.
