# s5-share-card

Stage 5 "A share button on the result card and on a saved rally (iOS plugin route)": the result
card half. The saved-rally share is s5-replay-view.

## Built

- `scripts/ui/result_card.gd`: when `ShareSheet.available()` is true, a row under the picture holds
  a quiet Back (blue) and a quiet SHARE (lime), 88 canvas units tall, the picture shrinking to
  leave room. SHARE: hides the row, the hint (self_modulate, so the fade tween is untouched) and
  the failure line, waits for `RenderingServer.frame_post_draw` (one process frame on the headless
  dummy renderer), takes `get_viewport().get_texture().get_image()` (or `capture_override`), shows
  the row again, saves the PNG to `PlayerProfile.root + "share/result_card.png"` only when
  `PlayerProfile._writes_allowed()`, then calls `ShareSheet.share_image(globalize_path(path), text)`.
  A press while a capture runs does nothing; taps and Back wait out a capture. An empty image or a
  failed write shares nothing and shows "Could not make the picture"; a share sheet that refuses
  shows "Could not share the picture".
- Share text: "My Pixel Pickleball game", and after placement "My Pixel Pickleball game · What's
  your " + Brand.NAME + "?". All new words are in the card's WORDS.
- With a saved PlayerName your side reads "<your name> & <partner>"; else today's "You & <partner>".
- Without a backend (the iPhone until the plugin, every headless run) the card is today's card:
  no buttons, tap anywhere closes.
- `tools/result_card_share_test.gd`: 45 checks (see Checks).

## Files

- scripts/ui/result_card.gd
- tools/result_card_share_test.gd
- docs/swarm/packages/s5-share-card.md
- docs/BENCH_LOG.md (the bench appends its entry; verdict filled)

## Checks

- Smoke `--headless --path . --quit-after 600 | grep ...`: only `ERROR: 2 resources still in use at exit` (baseline).
- `tools/result_card_share_test.gd -- --mobile-runtime`: 45 checks, 0 failed (none backend: no SHARE;
  stand-in at 720x1280 and 375x667: Back and SHARE inside viewport and safe area, 272x88 pt / 142x46 pt,
  captions fit, captions 27 / 14.1 pt, text >= 14 pt, under the picture; press: one capture for two
  presses, row and hint hidden during the capture and shown after, PNG under the test root,
  shared once with the globalized path, the text and image/png; Back waits during the capture;
  empty image: nothing written or shared, the line shows; saved name "Arjo & Lito" only after saving).
  Ran three times, all pass; the test root is deleted afterwards.
- `tools/result_screen_test.gd`: 122 checks, 0 failed. `tools/open_play_screens_test.gd`: 434, 0 failed.
  `tools/pause_menu_test.gd`: 153, 0 failed. `tools/rating_brand_test.gd`: 16, 0 failed.
  `tools/rule_tests.gd` 22/0, `tools/fault_tests.gd` 62/0 (1 known gap, baseline), `tools/flight_tests.gd` 22/0,
  `tools/team_colours_test.gd` 94/0, `tools/platform_tests.gd` 75/75.
  (Several of these print the usual "ObjectDB instances leaked at exit" warning; so does the new test on some runs.)
- Bench `s5share_off` (60 s, seed 1, under the lock): 0 script errors; pose_diff against the swarm
  reference: IDENTICAL within 1.00 mm; points 3 / serves 4 / rally 7.0 s as the base. Verdict in docs/BENCH_LOG.md.
  No switch-on run: there is no gameplay switch; the button exists only on the after-match card.
- Windowed check (`tools/run_mac.sh`, 25 s, then `tools/game_errors.sh`): no errors, 0 error lines in logs/game.log.
- perf: the card records no proc.* note (a static screen with no _process).

## Not checked

- The real capture (`get_viewport().get_texture().get_image()`) on a real renderer: the windowed
  check did not play a match to the result card, and tests use `capture_override`.
- The Mac stand-in end to end by hand (SHARE pressed in a window).
- Anything on an iPhone: there is no share plugin yet, so SHARE is hidden there.

## Decisions

- The card had no Back (a tap anywhere closes it); I added Back beside SHARE only when SHARE exists, so the card without a backend is exactly today's.
- The row sits under the picture, not on it, so the picture stays clean and result_screen_test's "no buttons on the picture" still holds.
- Your name goes where "You" was ("Arjo & Lito"), not after the partner as the brief wrote: it keeps today's order, your side first.
- The shot is the whole viewport, as the brief says (the card's backdrop fills it); no cropping to the frame.
- The hint is hidden for the shot too: "Take a screenshot · tap to close" on a shared picture reads wrong.
- A share sheet that returns false shows "Could not share the picture", so a press never fails silently.
- Headless runs wait one process frame instead of frame_post_draw: the dummy renderer never emits it (the test hung on it).

## Plan corrections

- The brief's "beside the card's Back": the result card has no Back button (Stage 3 made it tap-to-close). Back is added with SHARE.
- `RenderingServer.frame_post_draw` never fires under the headless dummy renderer; code that awaits it needs a headless fallback or tests hang.

## Hand-off

- Build the iOS share plugin (singleton `PixelShare`, `is_available()` and `share_file(path, mime, text)`
  presenting UIActivityViewController; see docs/swarm/packages/s5-platform.md), add it to the iOS
  export, sign and install on a phone.
- On the phone: finish a match, open the result card, press SHARE, check the share sheet opens with
  the picture and the text, that the picture shows no buttons and no hint, and that the saved picture
  (`share/result_card.png` under the phone's PlayerProfile.root) looks right on the notch / home-bar
  areas. Send it to yourself to see it arrives whole.

## Outside my files

- docs/BENCH_LOG.md: the s5share_off entry that tools/bench.sh appends, with its verdict filled.
