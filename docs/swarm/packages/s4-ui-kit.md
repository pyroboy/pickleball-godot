# s4-ui-kit (Stage 4)

Branch `swarm/s4-ui-kit`. The shared Stage 4 interface parts: reward toasts, the full-screen
reward pop-up, the red badge and the tab bar component. Plan items: rule 7 (small rewards as
toasts, claimed automatically; full screen only for big ones), rule 9 (red badges only for real,
actionable things, cleared when seen), "The tab bar appears: Play · You · Locker" (the component
only; where it shows is s4-court-board and s4-home-wiring). Nothing here is loaded by the match
or the title yet: wave-2 packages wire them in.

## Built

All four: no class_name (preload by path), no `_process` / `_physics_process`, no `print`, every
word in one `WORDS` const, colours from `scripts/ui/game_ui_theme.gd`, sizes in canvas units at 720
wide scaled by `CourtBoard.scale_of`, placed inside `Layout.safe_rect`.

- `scripts/ui/reward_toast.gd` (CanvasLayer, `LAYER := 98`, `process_mode` PAUSABLE).
  - `static split(rewards: Array) -> {"big": [...], "small": [...]}` (non-dictionaries dropped).
  - `static show_rewards(host: Node, rewards: Array) -> Node`: adds one layer named
    `RewardToasts` to `host` showing only `big == false` rewards, one at a time, 2.0 s each
    (0.2 fade in, 1.6 hold, 0.2 fade out), then frees itself. Returns null when nothing is small.
    A second call while a layer runs on the same host appends to its queue (never two toasts at
    once) and returns that layer. Also `add_rewards(list)`, `current() -> Dictionary`,
    `elapsed() -> float`.
  - Look: a navy plate with a gold frame, full column width (up to 680 units), at the top of the
    safe area below the top bar (24 + 112 + 16 units down); the title in the pixel font (gold),
    the line in body text (INK, 14.6 pt). No button, nothing to claim. Every Control is
    MOUSE_FILTER_IGNORE. The fade is one tween bound to the layer: it stops while the tree is
    paused, so nothing redraws.
- `scripts/ui/reward_popup.gd` (Control, full screen, backdrop that takes the touches).
  - `setup(reward: Dictionary, opts := {})`; opts `{"action_caption": String, "action_id": String}`
    (action_id defaults to the reward's id; no caption, no second action).
  - Eyebrow saying what it is (LEVEL UP / NEW BADGE / NEW SHOT / NEW LOOK, else REWARD, gold
    pixel), the big title (pixel font, 54 units), the tier line for badges ("Gold tier"; tiers
    1 Bronze, 2 Silver, 3 Gold, via `static tier_word(tier)`), the reward's line in body text;
    the dock at the bottom: the optional quiet blue second action above the lime main action
    "Nice" (both 88 units = 45.8 pt).
  - Signals `closed` and `action_pressed(kind: String, id: String)`. Nice and `_on_close()` emit
    `closed` once, call the optional meta "on_close" Callable and free the pop-up (you_screen.gd
    contract). The second action emits `action_pressed`, then closes the same way.
  - `static queue(host: Node, bigs: Array, queue_opts := {}) -> void`: one pop-up after another
    (the next opens when the last closes). queue_opts (optional, beyond the brief):
    `{"actions": {kind: opts}, "on_action": Callable(kind, id), "on_done": Callable()}`.
  - No tween (nothing can stall while paused); it inherits the host's process_mode.
- `scripts/ui/red_dot.gd` (PanelContainer, MOUSE_FILTER_IGNORE).
  - `static attach(target: Control, count: int) -> Control` (child `RedDot` of the target; attach
    again updates the same node; count <= 0 clears), `static clear(target)`, `static has_dot`,
    `static text_for(n)` ("NEW" for 1, the number, "99+"), `static caption_rect(target)`.
  - Container targets: on a Container the badge sits under a Node2D anchor `RedDotAnchor`
    (no Container sorts a Node2D), so a PanelContainer never stretches it and a BoxContainer gives
    it no slot. `static dot_of(target)` returns the badge either way; `clear` removes the anchor too.
  - White sans text (27 units = 14.1 pt) on the kit red (`UiTheme.TEAM_RED` x 0.8). Placed in the
    target's top-right corner, inside its rect; if that covers the caption (a Button's text, or
    the target's first Label) it moves above the caption, else beside it, else shrinks until it
    fits clear of the caption. It re-places itself on the target's `resized`.
- `scripts/ui/tab_bar.gd` (Control).
  - `const TABS := ["play", "you", "locker"]`, `WORDS` Play / You / Locker,
    `setup(selected: String, dots := {})`, `set_dots(dots)` (merged; 0 clears), `set_selected(id)`,
    `tab_button(id)`, signal `tab_pressed(id: String)`, `bar_height(scale) -> float`
    (= ceil(112 x scale), 58.3 pt), `const HEIGHT := 112.0`.
  - Three equal Buttons laid out on `resized` (115 x 58 pt each in the 680-unit column). Selected:
    filled SURFACE_HOVER plate with a bevel, the word in INK and a lime underline bar under it;
    others: no plate, MUTED word, no bar (selection shown by plate, bar and ink, not colour alone).
    A 46-unit band above the caption keeps room for a full-size "NEW" badge.
  - It sets its own minimum height, so it drops into a VBoxContainer; the owner gives it its width
    and adds the bottom safe inset. Preload it as e.g. `GameTabBar`, not `TabBar` (a native class).
- `tools/reward_ui_test.gd`: 208 checks (below).

## Files

scripts/ui/reward_toast.gd, scripts/ui/reward_toast.gd.uid, scripts/ui/reward_popup.gd,
scripts/ui/reward_popup.gd.uid, scripts/ui/red_dot.gd, scripts/ui/red_dot.gd.uid,
scripts/ui/tab_bar.gd, scripts/ui/tab_bar.gd.uid, tools/reward_ui_test.gd,
tools/reward_ui_test.gd.uid, docs/swarm/packages/s4-ui-kit.md.

## Checks (command and result)

From the worktree, `G` = the toolchain Godot, each with `< /dev/null`.

| Command | Result |
|---|---|
| `--headless --path . --import` | class cache refreshed; .uid files made for the new scripts |
| Smoke `--headless --path . --quit-after 600` | exactly `ERROR: 2 resources still in use at exit` (baseline) |
| `--fixed-fps 60 -s tools/reward_ui_test.gd -- --mobile-runtime` | **208 checks, 0 failed, exit 0**, no script errors. Prints the baseline "ObjectDB instances leaked" warning (`--verbose`: AudioStreamWAV / playbacks from the button sounds, as in pause_menu_test and you_screen_test) |
| What that test proved (720x1280 and 375x667) | split: 2 small, 1 big, junk dropped. Toasts: only the small rewards queued; layer 98 (above 95, below 100); one plate at a time; plate 680 x 103 units inside viewport and safe area, below the top bar, in the top 30 %; gold frame; no button; every Control MOUSE_FILTER_IGNORE and a real tap on the toast reaches a full-screen button under it; text 14 pt+, pixel font on the title only; the tree paused for 1.5 s: toast time stays at 0.53 s, alpha and toast unchanged; then shown in order, one at a time, layer freed 3.50 s after the pause (2 s each); a second batch joins the running layer. Pop-up: two actions inside viewport and safe area, 354 x 45.8 pt, captions fit; Nice ends in the lowest 15 % with the quiet action above it; Nice's plate is ACCENT, the second is see-through; title in the pixel font, larger than the eyebrow; "Gold tier"; eyebrow "NEW BADGE"; every label inside the column; text >= 14 pt; Nice tap closes once and frees; second action tap emits `("shot", "roll_dink")` then closes (signal and meta on_close once each); a level up has Nice only and no tier; `_on_close` twice closes once; `queue` shows LEVEL 5 alone, then PUNCH VOLLEY with the queue's "See shot", whose tap gives `("shot", "punch_volley")`, then `on_done` once. Red dot: "NEW", inside the target, clear of the caption, no input (a tap on it reaches the target), white text; attach again updates the same node to "3"; 99+ cap; follows a resize; clear removes it; attach(0) and a second clear are no-ops; inside a 44 x 30 target. Tight corner (caption near the corner): shrinks to 12 pt to keep the caption clear; roomy corner: 14.1 pt. Tab bar: Play / You / Locker, height = bar_height, three equal 115.1 x 58.3 pt targets inside viewport and safe area, side by side; selected = filled plate + underline bar under the caption + INK word, the others none of the three; dot only on Locker reading "2" (14.1 pt) and "NEW" (14.1 pt), inside the tab and clear of the word; taps emit play, you, locker; set_dots clears / adds; set_selected moves the bar. Source: no `_process`, `_physics_process` or `print(` in the four files; each has `const WORDS` |
| `-s tools/rule_tests.gd` | exit 0, 22 checks, 0 failed |
| `-s tools/fault_tests.gd` | exit 0, 62 checks, 0 failed, 1 known gap |
| `-s tools/flight_tests.gd` | exit 0, 22 checks, 0 failed |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | exit 0, 153 checks, 0 failed |
| Windowed check (`with_lock.sh bash -c 'tools/run_mac.sh; sleep 25; pkill ...; tools/game_errors.sh'`) | no errors; one warning, the title's menu-ball camera "Physics interpolation ... (possibly benign)", not from this package (nothing here is loaded by the title) |
| Match load / bench | not run: no file the match or title loads was changed (four new files, referenced only by the test), so the switch-off pose diff is IDENTICAL by construction |
| perf `proc.*` | none: these parts are event-driven (no per-frame work) and record no PerfMonitor label |

## Not checked

- On a phone (real safe-area insets, touch, the look of the pixel text at phone scale).
- The headless canvas stays 720 x 1280 at both window sizes (stretch mode; 375x667 has the same
  aspect), as in the earlier screen tests; a notched phone's safe area comes only from the phone.
- How the parts look next to the real screens: none is placed in the game yet (wave 2).
- A pop-up shown over a paused tree: it inherits the host's process_mode; an owner doing that must
  set PROCESS_MODE_ALWAYS (documented in the header), not tested.

## Decisions

- Toast layer 98: above the open play layer (95, where the court board and result live in the
  match), the HUD, banners and the controls lesson; below the pause menu (100) so pausing covers it.
- Toast `process_mode` PAUSABLE explicitly (not inherited): the brief says toasts stop while the
  tree is paused, even when the host is an ALWAYS overlay.
- A second `show_rewards` on a host with a running toast layer joins its queue: rule 7 wants one
  toast at a time, and two callers (match end, result) could otherwise stack.
- `show_rewards` returns null when there is nothing small: no empty layer to free.
- Pop-up has no fade tween: a pausable tween over a paused tree would leave it invisible; it
  appears at once instead.
- Pop-up eyebrow names the kind (LEVEL UP / NEW BADGE / NEW SHOT): the words say what was won, so
  gold does not carry it alone.
- Tier numbers 1 Bronze, 2 Silver, 3 Gold, 0 none (docs/NORTH_STAR.md "bronze, silver, gold");
  s4-foundation defines the dict but not the numbers yet.
- The second action closes the pop-up after emitting: the owner navigates (e.g. to Shot detail)
  and a queue moves on, rather than leaving a stale pop-up on top.
- `queue` takes an optional third `queue_opts` (per-kind actions, on_action, on_done): the brief's
  two-argument form gives a queue no way to offer "See shot" or report it.
- Red dot text in the sans at 27 units (14 pt), white on `UiTheme.TEAM_RED` x 0.8: coral
  (`UiTheme.RED`) is too light for white text; the deepened kit red reads.
- Red dot shrinks (rather than overhanging the edge) when the corner, above and beside the caption
  are all too small: the brief asks for it inside the target and never over the caption.
- Tab bar 112 units tall (the top bar's height) with a 46-unit band above the caption: at 104
  units "NEW" on Locker had to shrink to 9.4 pt; the band keeps it at 14 pt.
- Tab bar lays its three Buttons out itself on `resized` (no HBoxContainer): equal widths exactly,
  whatever the caption widths.
- Tapping the selected tab still emits `tab_pressed`: the owner may use it (scroll to top).

## Plan corrections

None.

## Review fixes

- **RedDot on Container targets (should-fix, real).** `attach()` added the badge as a plain child,
  so a PanelContainer fitted it to the whole card (covering the caption) and a BoxContainer gave it a
  layout slot that shifted the other children. Fix: on a Container target the badge goes under a
  Node2D anchor named `RedDotAnchor` at the target's origin. Containers sort only Control children,
  so the badge keeps its hand placement; it still inherits the target's transform (ancestor moves,
  scrolling), visibility and clipping, and stays MOUSE_FILTER_IGNORE. Non-Container targets keep the
  old structure (`RedDot` direct child), so `tab_bar.gd` is unchanged. New `static dot_of(target)`
  finds the badge in both shapes (use it, not `get_node`); `has_dot` and `clear` use it, and `clear`
  frees the anchor. The badge also re-places on the Container's `sort_children` (its caption moves
  after the container's own resize). `caption_rect` now finds the first visible Label or Button with
  text anywhere inside the target (through nested containers) and uses the text's extent inside a
  Label (alignment, stylebox margins; a wrapping or multi-line Label counts as all text), not the
  Label's whole rect, which in a PanelContainer is the whole card.
- Tests added to `tools/reward_ui_test.gd` (`_dot_container_case`, at 720x1280 and 375x667): a
  PanelContainer card with a "Locker" Label: badge found by `dot_of`, smaller than half the card,
  inside it, clear of the caption, updates in place, follows a resize, clear removes badge and
  anchor; an HBoxContainer of three buttons: every child keeps its rect after attach, badge small
  and inside, clear of the first caption, a tap on it reaches the button under it, clear removes it.
- Rerun: reward_ui_test **234 checks, 0 failed** (was 208); smoke exactly the baseline line;
  rule_tests 22/0, fault_tests 62/0 (1 known gap, baseline), flight_tests 22/0, pause_menu_test
  153/0. No bench: no file the match loads was touched (red_dot.gd is loaded only by tab_bar.gd and
  the test; nothing in the match or title preloads either yet).

## Hand-off

Nothing for a person in this package. When wave 2 places these on screens, the phone check
(3-10 minute session, look at a toast, a pop-up and the tab bar with real safe areas) belongs to
the Stage 4 phone batch.

## Outside my files

None. (The `--import` run also wrote .uid files for other existing scripts in this worktree; they
are not staged or committed.)
