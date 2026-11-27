# Hand-off: what a person must do

One ordered list for the whole run (Stages 1 to 5), duplicates folded. Each line says what to do and
why an agent could not. The switches the run added, with their defaults, are listed in `REPORT.md`
(Summary). `[S1-4]` style tags name the stage the item came from.

## A. Take the work into the game

1. Review `swarm/integration` and decide whether and how it joins `main` (your call: agents never touch
   `main`). `swarm/base` was a snapshot of the main checkout's working tree on 2026-11-27 01:46, with its
   uncommitted pose, serve and native changes; the main checkout has kept changing since, so a merge
   needs care. Until then play it from the integration worktree (commands in `REPORT.md`, Summary).
   Playing there uses this Mac's real `user://` (settings, poses, profile): the first run migrates
   `profile.cfg` to `profile.json`; set `PIXEL_PROFILE_ROOT=user://swarm_play/` to keep it apart.
2. Settle the bundle id before any App Store Connect record, Game Center or iCloud (`export_presets.cfg`,
   now `com.arjomagno.arjostylepickleball.ios`): it cannot change once the app exists, and a new id installs
   as a new app, so copy the saved poses (`user://mobile_*_v1.json`) across first. [S1-1, S3-1, S5-1]
3. Settle the project name: `project.godot` `config/name` "Pickleball Game", `config/name.ios` "Pixel
   Pickleball". Changing `config/name` moves the Mac user data folder (`app_userdata/<name>`). [S1-2]
4. Search the USPTO and IPOPHL registers for PUPR (ideally with a trademark lawyer) before any build that
   shows the rating reaches outside testers: Stage 3 on shows it on the top bar, board, matchup, result and
   You. If it must change, edit the one `NAME` line in `scripts/progress/rating_brand.gd` (fallbacks PIX
   rating, Pixel Rating; avoid PPR); `tools/rating_brand_test.gd` keeps it in one place. [S1-10, S2-9, S3-2]
5. Choose the rating's mascot (open question 1, suggested the court dog) and supply its art for the 96 px
   `MascotSlot` in `scripts/ui/rating_badge.gd`. [S3-3]

## B. Builds and Apple setup

6. Create the app record in App Store Connect. Build each TestFlight upload with the "iPhone Beta" preset
   from a tree that has `native/bin/libgodot-cpp.ios.xcframework` (the main checkout has it, the swarm
   worktrees do not); bump `application/version` and `short_version` in both presets and in
   `scripts/build_info.gd` (`tools/player_profile_tests.gd` fails if they differ); set the team id only in a
   scratch copy; sign and upload. If App Store Connect complains about `ITSAppUsesNonExemptEncryption` twice
   in Info.plist, drop it from `additional_plist_content`. [S1-3, S1-13, S2-2, S3-7, S4-7, S5-12]
7. For outside testers: pass TestFlight beta review with a contact email. Fill `scripts/launch_info.gd`
   `SUPPORT_CONTACT` (an email you will answer) and `PRIVACY_POLICY_URL`; both are "" and their Settings >
   About lines stay hidden until set. [S1-6, S5-2]
8. Edit `docs/PRIVACY_POLICY_DRAFT.md` (ideally with a lawyer; it mentions the Philippine Data Privacy Act),
   host it, put its URL in `launch_info.gd` and App Store Connect. Fill App Privacy from
   `docs/APP_PRIVACY_LABELS_DRAFT.md` (Data Not Collected); in the exported Xcode project check
   `PrivacyInfo.xcprivacy` and the required-reason APIs against what Godot 4.6 writes; confirm the developer
   Pose Studio link (`--pose-studio=`, 127.0.0.1) cannot start in a release build. Answer the age-rating
   questionnaire from `docs/AGE_RATING_DRAFT.md` (4+; Kids category not proposed). Tell testers not to
   delete the app until iCloud ships (item 11). [S1-6, S5-3, S5-4, S5-5]
9. Analytics: choose whether an outside analytics service is wanted at all. Until then the opt-in play
   record stays on the phone and leaves only inside Send report; update the policy and labels before any
   sending is built. [S5-10]

## C. iOS plugins (none exists; agents built the interfaces and stand-ins only, nothing was downloaded)

10. Game Center and iCloud: enable both capabilities for the bundle id, create the iCloud container, add a
    Godot 4.6 iOS plugin to `ios/plugins` bound as one `PixelCloud` singleton (`is_available`,
    `is_signed_in`, `push_save(text)`, `pull_save()`, `submit_score(board, value)`,
    `report_achievement(id, percent)`, `load_scores(board, scope, limit)` answered from its own cache;
    `scripts/save/cloud_save.gd`, `docs/swarm/packages/s5-boards.md`), set `entitlements/game_center=true`
    (and iCloud) in both presets, add `NSGKFriendListUsageDescription` to Info.plist. In App Store Connect
    create the leaderboard `pp_rating` (integer, 2 fixed decimals, high to low, 200-800) and the 45
    achievements `pp_badge_<id>_<bronze|silver|gold>` from `scripts/progress/badges.gd` (names and words from
    `WORDS`, a 512 or 1024 px picture each, suggested points 5 / 10 / 20). [S3-4, S4-2, S5-7]
11. With that plugin on a phone: play, delete the app, reinstall, sign in, and confirm rating, Level and
    records come back with a `save_restored` `from: "cloud"` play-log line: the Stage 3 gate "progress
    survives a reinstall". [S3-5]
12. Add `PixelShare` (share sheet) and `PixelReview` (SKStoreReviewController) to `ios/plugins` and the export
    plugin list, per `docs/swarm/packages/s5-platform.md`. Until then SHARE is hidden on the result card and
    on a saved rally, and the rating prompt (asked once per result screen after the reveal) does nothing;
    check on TestFlight that it shows nothing and on an App Store build that it shows. [S5-6]
13. Purchases stay off. Decide what will be paid and at what price (`docs/NORTH_STAR.md`). Only when turning
    the store on: sign the Paid Apps agreement and banking / tax forms, create the products, fill
    `scripts/platform/store.gd` `PRODUCT_IDS`, ship `PixelStore` (StoreKit), set `PURCHASES_ON = true`; a
    screen with prices is new work and `tools/platform_tests.gd`'s price scan changes with it. [S5-8]
14. Founder period: set `scripts/progress/founder.gd` `END_DATE` ("YYYY-MM-DD", last day that counts),
    approve its words ("plays before <date>"; "by <date>" may read better) and decide the founder's items
    (not built). Nothing is announced until the date is set. [S5-9]

## D. Phone checks (your iPhone and a 375 pt iPhone; the Mac never signs off safe areas, touch or frame rate)

15. Beta menu at a glance (rows clear of notch and home bar, BETA pill, founder note, Send report, no Pose
    Studio); play one match, Send report > MAKE REPORT, then Files > On My iPhone > Pixel Pickleball:
    `reports/` holds the zip; unzip it (perf.jsonl, errors.txt, rallies/, device.txt, play_log.jsonl,
    profile.json and its .bak). Your own non-beta build still shows Pose Studio and no Files folder. [S1-4]
16. Start a match, background the app, return and finish: `Documents/play_log.jsonl` holds a `backgrounded`
    and a `finished` entry with one `match_id`. [S1-5]
17. On a beta build, hand-edit `profile.json` in Files (one number), relaunch: a `save_restored` line with
    `from: "backup"`, `problem: "checksum"`, a `profile.json.bad` holding the edit, the value restored. [S3-6]
18. First launch on a fresh install: the question, the lesson offer's three choices, the controls lesson
    (guide text matches tap / hold / swipe / serve wheel; coach card under the score pill), LEARN THE RULES
    (two-bounce, kitchen, the score question between points; is 3.5 s enough for a fault line), Name and
    look (the real keyboard does not cover the field or CONTINUE, the fold, the return key, autocorrect;
    all six looks), the play-record question. [S1-7, S5-13, s5-first-match]
19. Name the minimum iPhone and run a 3-10 minute match on it; pull `Documents/perf.jsonl` and read it with
    `python3 tools/perf_report.py` (recipe in `docs/PERFORMANCE_PLAN.md`; build 108 did not hold 60 fps on
    an iPhone 15 Pro). Also 3-10 minutes of open play (read `open_play.lineup_swap` and the frames after
    it) and one match on Real speed. [S1-9, S2-3]
20. Open play end to end: Title > Open play > board > PLAY > matchup (Tap when ready) > match > result >
    board; a tap on the board, matchup, result, card, toasts, pop-ups or the trial coach card must never
    reach the touch controls underneath; the first serve after Tap when ready is yours. [S2-3, S3-8, S4-8]
21. The screens: result reveal (0.4 s steps, a tap shows all), ONE MORE, the result card as a real iOS
    screenshot, the top bar (PLAY DOUBLES visible without scrolling at 667 pt), You to the end (boards
    offline state; real boards once item 10 ships), Rec / Rated and RATED tags, Settings > Gameplay with a
    Rated court ("Set by the Rated court"), Shot book > detail (Watch 1x and 1/4x, Trial, Practise), a trial
    to its pop-up and back, Locker equip (look and paddle in the next match, team colour clear, ball plain
    neon), the rule switch and reign card, daily challenge and first-win lines, a full cup (bracket readable
    at 375 pt), with court home on the tab bar clear of the home indicator, red dots in the safe area,
    practice drills looping. [S3-8, S4-8]
22. Settings > Left-handed controls in a real match (pads mirrored, PHOTO / REC not under your thumb, aim
    directions unchanged, timing ring and MOVE CLOSER near the left edge). Settings > Team colours with a
    colour-blind tester if possible (banner, partner and server told apart without the words) and in
    daylight. Settings > About: play record on, SEE, DELETE. [S5-13]
23. Screen recording: pause > Photo mode > RALLIES > a rally > CLEAN PLAY with Control Center recording,
    9:16 off and on (status bar, recording indicator, game sound, the HIDE / LOGO / DONE row above the home
    indicator, the 1080x1920 crop). Then a full open-play game and a cup game to the result: WATCH plays the
    longest rally, DONE returns to the result, SAVE puts it in RALLIES. With PixelShare: SHARE on the result
    card (picture without buttons or hint, arrives whole) and on a saved rally. Read
    `docs/swarm/packages/s1-photo-clean-view.md` first. [S1-11, S5-14, s5-replay-view]

## E. With people (no agent can watch a person play)

24. Watch three people play with no help (one older player, one who does not play pickleball): where they
    get stuck in the controls and rule lessons, whether the swipe step is found, Skip pressed by mistake,
    whether "I already play pickleball" is understood, whether new players reach KITCHEN in a first match,
    whether the score question is noticed. [S1-8, S5-15]
25. Real speed: testers set Aim speed to Real speed (Short window 0.3 s as fallback); gate: do they finish
    and choose it again. [S2-4]
26. The short game: testers play Side-out to 7 and Rally scoring to 7; read minutes per format (play log
    `format`) from their Send report zips, ask whether they accept the scoring, then choose (open question
    2; open play's default is `OpenPlayCourt.open_play_format`). Before launch. [S2-5, S5-11]
27. Watch people on the board, matchup and in doubles with an AI partner (one game per regular's style, the
    Lob Tactician first): can they say who they play next and who their partner is, do they find Tap when
    ready, balls both or neither went for, the partner's share (the only check of the 35-65 % mark). [S2-7,
    S3-12]
28. From testers' play logs: games per sitting in open play vs the menu (S2-6); how many rated games
    placement takes to settle (event `progress`, S3-12); the Stage 4 gate (day-7 return above Phase 1, and
    testers name a goal: a shot, a badge, a medal, the daily challenge, S4-10); whether people find the Shot
    book, understand a locked shot and its trial, read the 1/4x demo, follow the cup (S4-9).

## F. Your calls on switches and numbers (benches are in `docs/BENCH_LOG.md`)

29. Court board as home (`interface.court_home`, off): decide from item 27-28 and partner quality; the
    default is one line in `scripts/ui/settings.gd` DEFAULTS. [S2-6, S3-13]
30. `gameplay.serve_kitchen_line_short` (off): `s1_kline_on` moved nothing (the bench never serves near the
    line); play matches with short serves at the 2.6 m minimum before defaulting it on. [S1-12]
31. `gameplay.touch_stamp_fix` (off; the point stamp after a paddle touch that is not a shot): it changes AI
    play (the touch counts as a shot), so it needs its own bench before defaulting on. Read
    `s3core_touch_false / _true`. [S2-10, S3-9]
32. `gameplay.ai_skill_per_player` (off; Rated games turn it on for their own games) and the Rated pins in
    `scripts/open_play/court_mode.gd` `RATED_PINS` (Real speed, Normal timing help, no Reaction button, no
    guides, AI reaction delay 0; Wide vs Normal is a feel call). Read `s3core_split_*`. [S3-9, S3-10]
33. `gameplay.shot_locks` (off): read `s4locks_hs_off / _on`, play with it on, decide. [S4-6]
34. The colours slot: "your colour on the screens" or clothing colourways (needs new baked card art that keeps
    the team colour readable; the same goes for colour-blind-safe outfits). [S4-5]
35. Names and numbers: the six regulars (`data/open_play/regulars.json`) and their levels and placeholder
    ratings (`regular_ratings.json` 2.5 / 3.0 / 3.5; a wider gap via `tools/round_robin_fit.py --levels
    --write`); the cup guest "Nico" and "Court 1 Cup" in `data/open_play/cup.json` (then
    `"placeholder": false`; changing the guest id voids a saved `cup_active`); the pace numbers
    (`shot_book.gd` 10 / 5 / 10-50-150, `badges.gd` targets, `daily.gd` +100 XP, `locker.gd` `OPENS_AT`).
    [S2-8, S3-11, S4-3, S4-4]

## G. Launch

36. Store listing: name, subtitle, description, keywords, screenshots (`tools/photo_shoot.gd`,
    `tools/record_clips.sh`; AI-vs-AI clips say so), support URL, privacy URL, age rating, category; submit
    for App Review. [S5-16]
37. Soft launch: Pricing and Availability, Canada only, iPhone; read day 1 / 7 / 30 returns against the marks
    (about 35 %, 15 %, 5 %) in App Store Connect App Analytics (the game sends no analytics). [S5-17]
38. If the marks are met, add the United States (keep Canada) and launch. After that: the backlog in
    `docs/FULL_GAME_ROADMAP.md`. [S5-18]

Folded or closed: S4-11 (decide the best rally Watch / Save) is built in Stage 5 (`s5-replay-view`) and
checked on the phone in item 23. The per-stage TestFlight, bundle id and trademark lines are items 2, 4 and 6.
