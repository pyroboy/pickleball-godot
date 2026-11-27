# Package s5-platform (Stage 5, plugin-route interfaces)

Branch `swarm/s5-platform`. Three small interfaces in the shape of `scripts/save/cloud_save.gd`:
the share sheet, the App Store rating prompt and purchases (off). No screens, no plugin built or
downloaded, no network call, no `OS.shell_open` / `OS.execute`. No class_name: callers preload by path.
Nothing the match loads changed, and nothing in the game calls these files yet (callers are
s5-replay-view and s5-share-card).

## Built

- `scripts/platform/share_sheet.gd` (`const ShareSheet = preload("res://scripts/platform/share_sheet.gd")`).
  `PLUGIN_SINGLETONS = ["PixelShare"]`. Static `available() -> bool`,
  `share_file(path, mime, text) -> bool`, `share_image(path, text) -> bool` (image/png),
  `last_request() -> Dictionary` (`{path, mime, text, ok, kind}`, `{}` before any), `backend()`
  with `kind()` "none" | "standin" | "ios_plugin". Choice per call: plugin singleton; else on macOS
  with a window and `PlayerProfile._writes_allowed()` a Mac stand-in copying into
  `PlayerProfile.root + "shared/"`; else none (iPhone without the plugin, headless, tool runs on the
  real user://). A missing source file returns false before the backend. The plugin is handed
  `ProjectSettings.globalize_path(path)`. Tests: `use_standin(folder)`, `use_plugin_for_test(obj)`,
  `clear_standin()`; the stand-in keeps `requests`.
- `scripts/platform/rating_prompt.gd` (`RatingPrompt`). `PLUGIN_SINGLETONS = ["PixelReview"]`.
  `would_ask(won, context) -> String`: "loss" -> "mode" (only `open_play`, `tournament`) ->
  "first_session" (no founder record, or `first_played >= now - ticks_msec/1000`) -> "cooldown"
  (last ask < 120 days, or 3 asks in the last 365 days) -> "no_backend" -> "".
  `consider(won, context) -> bool` asks only on "", then saves
  `PlayerProfile.set_value("review_prompt", {"version": 1, "asked": [unix, ...]})`.
  `context.now_unix` overrides the clock. `asked_times()` reads the list. Tests: `use_standin()`
  (returns the stand-in, counts `requests`), `use_none()`, `use_plugin_for_test(obj)`, `clear_standin()`.
- `scripts/platform/store.gd` (`Store`). `const PURCHASES_ON := false`, `const PRODUCT_IDS := []`,
  `PLUGIN_SINGLETONS = ["PixelStore"]`. `is_open()`, `status()` ("store_closed" while off; would be
  "no_backend" / "open" once on), `products()` ([] while closed; only ids in PRODUCT_IDS once open),
  `buy(id)` / `restore()` -> `{"ok": false, "reason": "store_closed"}` while closed (and
  "unknown_product" for an id not in PRODUCT_IDS once open), `owns(id)` false.
  `use_backend_for_test(obj)`, `clear_test_backend()`.
- `tools/platform_tests.gd`: 75 checks under `user://swarm_test/platform_tests/` (deleted at the end):
  share none / stand-in copy / missing file / partial and empty fake plugins / full fake plugin gets the
  absolute path; every rating rule (loss with badge and level-up, five non-asking modes, no mode,
  founder from this process and no founder, 119 vs 121 days, three asks 121 days apart then a fourth
  at +363 d refused and +366 d allowed, none backend, plugin missing `request_review`), the asks list
  saved only on a real ask and surviving a reload; store closed, products empty, buy and restore refuse
  with the none backend and with a fake plugin that would sell (its counters stay 0); a scan of
  scripts/ and data/ for `.buy(` / `Store.buy` and for anything loading store.gd; a scan of string
  literals under scripts/ui/ and the text of data/ for `$`+digit, ₱, €, £, USD, PHP and "price"
  (case-insensitive), plus a self-check of that pattern.

## Files

- scripts/platform/share_sheet.gd (new)
- scripts/platform/rating_prompt.gd (new)
- scripts/platform/store.gd (new)
- tools/platform_tests.gd (new)
- docs/swarm/packages/s5-platform.md (new)
- the matching `.uid` files Godot made for the new scripts

## Checks

| Command | Result |
|---|---|
| `"$G" --headless --path . --import` | done once after adding the scripts |
| `"$G" --headless --path . -s tools/platform_tests.gd` | 75/75 passed, exit 0 |
| `tools/rating_brand_test.gd` | exit 0 |
| `tools/save_store_tests.gd` | 83/83 passed, exit 0 |
| `tools/player_profile_tests.gd` | 42/42 passed, exit 0 |
| `tools/rule_tests.gd`, `tools/fault_tests.gd` (62 checks, 0 failed, 1 known gap), `tools/flight_tests.gd` | exit 0 each |
| `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime` | exit 0, no script errors |
| smoke `--quit-after 600` | baseline only: "ERROR: 2 resources still in use at exit" |
| windowed check (`PIXEL_PROFILE_ROOT=user://swarm_test/windowed/`, with_lock, run_mac 25 s, game_errors) | one physics-interpolation warning on the title's menu-ball camera (existing, "possibly benign"); no errors |
| bench | not run: nothing the match loads changed (no file under scripts/ that the match preloads was touched; the three new files are loaded by nobody yet) |

## Not checked

- The Mac stand-in of the share sheet in a window: no screen calls it yet, so the windowed run never
  reached it; its copy code is the same `StandinBackend` the tests drive. The callers' packages
  check the visible button.
- Any real iOS plugin, the system share sheet, Apple's review prompt and StoreKit: none exist yet
  (hand-off). No phone run.
- proc.* cost: no screen here, nothing records one.

## Decisions

- The share and rating backends are chosen on every call, not cached as in cloud_save.gd: the Mac
  stand-in depends on `PlayerProfile.root` and `_writes_allowed()`, which tests and windowed runs change,
  and the choice is a few cheap checks.
- The Mac stand-in reports `kind() == "standin"` (the brief's three kinds); it differs from the test
  stand-in only in its folder.
- `share_file` refuses a path that does not exist before calling the backend, so a plugin never gets
  a dangling path; the refusal is still recorded in `last_request()`.
- A share plugin missing either `is_available` or `share_file` is "not available", so a half-built
  plugin hides the button instead of showing a dead one.
- A missing founder record counts as "first_session" (the player has not had a session that ended).
- Rating rule order is loss, mode, first_session, cooldown, no_backend, so the reason names the
  game's own rule before the device's limit.
- The rating plugin's `request_review()` return value is ignored: the call is the ask (Apple decides
  whether it shows and never says), so the ask is saved once the call is made.
- `store.status()` returns "store_closed" while `PURCHASES_ON` is false, else "no_backend" or "open";
  `buy` / `restore` carry the same word as their reason.
- A store fake plugin counts as available only with all of `products`, `buy` and `restore`.

## Plan corrections

- None to the plan text. Note for the verifier: Stage 5 says the rating prompt "needs a small iOS
  plugin"; the share sheet and purchases need one each too (three singletons below).

## Hand-off (what a person must do)

1. **PixelShare** (share sheet iOS plugin, Godot 4.6 iOS plugin / GDExtension registering an Engine
   singleton named exactly `PixelShare`):
   - `is_available() -> bool`: true on iOS once the plugin is loaded.
   - `share_file(path: String, mime: String, text: String) -> bool`: `path` is an absolute file path
     (the game passes `ProjectSettings.globalize_path`); present `UIActivityViewController` with the
     file URL and the text from the key window's root view controller (on iPad set the popover source);
     return at once, true when the sheet was presented. mime is "image/png" for result cards.
2. **PixelReview** (rating prompt plugin, singleton `PixelReview`):
   - `request_review()`: call `AppStore.requestReview(in: windowScene)` (iOS 16+) or
     `SKStoreReviewController.requestReview(in:)`; return at once. The game already limits asks
     (wins in open play or a tournament, not in the first session, 120 days apart, 3 a year).
   - Check on a TestFlight build that the call does nothing visible (Apple never shows it in
     TestFlight) and that an App Store build shows it.
3. **PixelStore** (StoreKit 2 plugin, singleton `PixelStore`), only when purchases are wanted:
   - `products() -> String`: a JSON array `[{"id","title","display_price"}]` for the configured ids,
     answered from its own cache (load products at start-up; never wait on the network in the call).
   - `buy(id: String) -> bool`: start the purchase; true when started. `restore() -> bool`:
     `AppStore.sync()`; true when started. Results come back later; the game side for them (signal,
     entitlement save, `owns()`) is still to be built when the store opens.
   - Sign the **Paid Apps agreement** (App Store Connect > Business: agreement, tax forms, bank
     details), create the in-app products in App Store Connect, add the In-App Purchase capability to
     the app id and the provisioning profile.
   - Then fill `PRODUCT_IDS` and set `PURCHASES_ON := true` in `scripts/platform/store.gd`; a screen
     showing prices is new work (no screen shows one today; the test scan fails on a price string in
     scripts/ui/ or data/, so that rule must be updated in the same change).
4. Add each built plugin to the iOS export (`export_presets.cfg` plugins list) and run a phone build;
   the game picks the plugins up by singleton name with no code change.

## Outside my files

- None.
