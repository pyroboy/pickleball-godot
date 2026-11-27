# Game Interface Update

Written 2026-11-26, simplified 2026-11-27. This is the original Stage 1–5 implementation plan.
Use the [V2 Master Plan](GAME_INTERFACE_PLAN_V2.md) for the active interface, screen design and
next beta build order.

- The decisions behind it: `docs/NORTH_STAR.md`, section "Game systems".
- Gates between stages, risks and everything parked: `docs/FULL_GAME_ROADMAP.md`.
- The earlier, larger plan: `docs/archive/2026-11-27/`.

**Why it is small.** An audit on 2026-11-27 counted 35 systems across the plans: too many for
one developer, and designed before anyone outside had played. The launch keeps 18 of them, most
in a smaller form. Only three things are built before beta data: Beta 1, the controls lesson and
the smallest open play court (Stages 1 and 2).

**Design canvas:** "Game Interface Update", https://claude.ai/artifact/VF2qecwYidJjhgFcZe1yKY
(private until shared). It still shows the earlier plan (19 screens) and has not been redrawn;
where the canvas and this file differ, this file is right. Values in square brackets there are
placeholders.

## The game in one loop

Open the game and you are at your court. You see who is there, put your paddle in the rack, get
a partner drawn at random, play a short game, read one thing to work on, and go again. Your
rating (PUPR) moves with rated games, your Level moves with everything you play, new shots open
when you show the skill, and Level opens new looks.

## Screen map

```
First launch ── Controls lesson ── Rules lesson ── Name and look ── Play record question ──┐
                                                                                         v
Top bar: player card (PUPR, Level) · settings
Court board (home) ── PLAY: paddle in ── Matchup (while loading) ── Match ── Result ──┐
   ^                                                                                   │
   └───────────────────────────────────────────────────────────────────────────────────┘
   ├─ Tournament          ├─ Daily challenge          ├─ Private game · Practice wall
You ───── rating, stats, badges, Friends and World boards
   └─ Shot book ── Shot detail ── Trial or practice
Locker ── character, paddle, colours
Overlays: settings · pause · Send report (beta) · reward pop-ups · offline and load-failed states
```

No tab bar until three tabs exist; then Play · You · Locker. Before that, You opens from the
player card in the top bar. The tab bar is home navigation, so it shows only on the court board
as home (`interface.court_home`); with the Beta 1 menu as home, You opens from the player card and
the Locker from You.

## Screens

| # | Screen | Shows | Main action | Canvas artboard |
|---|---|---|---|---|
| 1 | Beta 1 menu | Title art, BETA tag, founder note, PLAY DOUBLES, Singles, Practice, Controls lesson, Settings, Send report | Play doubles | `Beta1` |
| 2 | Controls lesson | A first match that teaches move, hit, aim and serve by doing, then (LEARN THE RULES) two-bounce, kitchen and the score in the same match; a skip for returning players | Play the lesson | `Tutorial`, controls only |
| 3 | Court board (home) | Court name, level and rule; who is here (name, look, style, PUPR); the paddle rack in order; Rec / Rated switch; today (games, wins, first-win bonus, daily challenge); entries for Tournament, Private game and Practice wall | PLAY (paddle in) | New. Replaces `Play`, `CourtList`, `Quests`, `King` |
| 4 | Matchup | Both pairs: names, looks, styles, PUPR; your partner as drawn; rating at stake on a Rated court; court and rules | Tap when ready | New. Shown while the court loads |
| 5 | Match | The existing HUD, plus name tags at the start and a RATED tag | — | — |
| 6 | Result | Win or loss, score, who you played; PUPR change and Level bar, revealed in steps; one takeaway; longest rally as a line with Watch (a clean take in photo mode) and Save (into the saved rallies) after open play and cup games | ONE MORE (back to the rack) | `PostMatch`, shorter |
| 7 | You | PUPR with trend and confidence, Level, timing share, records, misses by cause, badges, Friends and World PUPR boards | — | `You`, `Trophies`, `Board`, merged |
| 8 | Shot book | Basics always open; open shots with their badge tier; locked shots with trial-or-matches progress; "???" with a hint | Open a shot | `Shots` |
| 9 | Shot detail | Your character playing the shot at 1× or ¼×; used, PERFECT, landed; badge tiers (looks only) | Trial, or Practise | `ShotDetail`, `Drill` |
| 10 | Tournament | A bracket of four pairs (semis, final) from the open play cast and one cup guest; medals; the next opponents with their styles | Play the next round | `Cup` |
| 11 | Locker | Three slots: character, paddle, colours; what each Level opens | Equip | `Locker`, smaller |
| 12 | Name and look | Name field, six looks | Continue | `Welcome`, without styles |

Parked artboards, not in the small game: `Train`, `Compete`, `Profile`, `Courts`, `Hub`, `Main`.
`TopBar` and `TabBar` stay as shared parts.

## Open play on the court board

- **The court:** 6 to 8 AI regulars, each with a name, one of the six looks and paddles, a style
  and a PUPR. They are labelled AI.
- **The rack** is the order of play. The next four go on; partners are drawn at random.
- **Two rules.** *Winners stay and split* (default): the winners stay on, split up, and come off
  after two games. *Challenge court:* the winners stay together until beaten. This is King of
  the Court; the board shows the current reign and your best.
- **No waiting.** A game you are not in gets a score drawn from the players' ratings and shows
  on the board.
- **Rec court:** the Casual assists are on and nothing counts for PUPR (Level, records and
  stats still move, as the north star's PUPR vs Level table says). **Rated court:** Real speed,
  counts for PUPR.
- **The short game:** to 7, with side-out or rally scoring; Stage 2's test decides which.
- **Private game:** your own four, difficulty and a full game to 11, one tap further. This is
  today's PLAY DOUBLES and Singles.

## Rules for every screen

1. Portrait, inside the safe areas; check a phone 667 pt tall.
2. One main action per screen, docked near the bottom in thumb reach; its options sit above it.
3. Touch targets at least 44 pt; body text at least 14 pt; the pixel font for headings only.
4. One- or two-column cards in the game's colours (`scripts/ui/game_ui_theme.gd`): lime for the
   main action, gold for rewards, blue for information, coral for rivals and warnings. Colour
   never carries a meaning alone.
5. A RATED tag on everything that counts for PUPR.
6. A designed empty state for new players; no tab bar until three tabs exist.
7. Small rewards as toasts, claimed automatically; full screen only for big ones (level up,
   gold badge, new shot).
8. Nothing more than three taps from PLAY; back is one tap or a swipe.
9. Red badges only for real, actionable things, cleared when seen.
10. Looks only: nothing unlocked or bought makes a player stronger; the team colour always
    shows; the ball stays plain neon.

## Build order

Each stage ships to TestFlight, and the beta decides the next stage (north star principle 5).
The gate for each stage is in `docs/FULL_GAME_ROADMAP.md`.

Two habits for every new screen: it ships with a small test in the style of
`tools/pause_menu_test.gd`, and its words sit in one place, not spread through the code, so a
later translation is not a rewrite.

### Stage 1: Beta 1 (next to build)

Rebuild `scripts/ui/title_screen.gd` as rows, without touching its loading and entry flow
(`start_match`, `_enter_match`, `MatchEntryGate`, settings overlay, safe area, 3D menu backdrop,
title art, 30 fps menu cap).

1. **Beta flag:** `static var beta_build := OS.has_feature("beta")` in `scripts/runtime_policy.gd`,
   also true with the `--beta` user arg (custom features exist only in an export, so Mac and
   headless runs need it). The TestFlight export uses the committed preset "iPhone Beta"
   (`custom_features="beta"`, `runnable=false`); preset "iPhone" stays the developer's own build
   with Pose Studio and no file sharing. Before the first upload, settle two names:
   the bundle id (`com.arjomagno.arjostylepickleball.ios` in `export_presets.cfg`), which
   cannot change once the app exists on the store, and the project name (`project.godot` says
   "Pickleball Game", the iPhone name says "Pixel Pickleball"). A new bundle id is a new app on
   the developer's phone, so copy the saved poses across first.
2. **Layout rows:** title art with a BETA tag; founder note (beta only); PLAY DOUBLES
   (`UiTheme.make_primary`) with "You + AI partner vs 2 AI" and "Casual · slow-motion aiming";
   Singles and Practice side by side; Controls lesson and Settings side by side (`make_quiet`);
   Send report (beta only); status, progress bar and the version line. Pose Studio only when
   `mobile_runtime and not beta_build`. Every button stays in `_buttons` so loading disables them.
3. **Founder record and play log:** new `scripts/player_profile.gd` saving `first_played` and
   `first_build` once to `user://profile.cfg`, and a play log: date, build number, mode, result,
   match minutes, finished or quit, seconds from opening the app to the first serve, and seconds
   from the end of one match to the first serve of the next. Both files carry a version number
   from the first build, so later builds can read them. The build number shows which sessions
   follow a TestFlight update. iCloud comes later (it needs a plugin); until then testers are
   told not to delete the app. On first launch the game asks where the player heard about it
   (a friend, a club or group chat, a creator, a social video, other) and logs the answer.
   The match entries come from a `PlayLog` child of the match scene; the title calls
   `PlayerProfile.start_session()` so the founder record exists before any match. Nothing is
   written under `--autoplay` (the bench) or from a tool script on the real `user://`.
4. **Send report:** new `scripts/ui/beta_report.gd` packing `user://perf.jsonl`, the log's
   errors, the 3 newest rallies (`user://rallies`), `device.txt` and the play log into one zip
   (`ZIPPacker`) in `user://reports/`, with one consent line ("this report holds your device
   model and your last rallies"), then telling the tester how to share it from the Files app.
   Export: `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` come from Godot's own
   preset options `user_data/accessible_from_itunes_sharing` and
   `user_data/accessible_from_files_app` (not `additional_plist_content`, which would duplicate
   the keys), on only in the "iPhone Beta" preset. The report needs
   `debug/file_logging/enable_file_logging=true` in `project.godot` (off on mobile by default),
   or it has no errors to read.
5. **Controls and their lesson,** before the first testers outside the friends group.
   `docs/CONTROLS_PLAN.md` is the controls design (tap = touch shot, hold = power shot, flick =
   where). Tap and flick are in the code (`scripts/human_shot_choice.gd`,
   `scripts/ui/mobile_controls.gd`), while the in-game guide text (`scripts/ui/hud.gd`) still
   describes the older spin buttons (and the desktop guide said "E / Q Edit poses", which is F2,
   and advertised Q / E spin keys that do not change a match shot under tap / hold). First
   confirm which controls ship in Beta 1 and make the guide text match. Then build the lesson: a first match that teaches move, hit, aim and serve
   by doing, in place of the Controls paragraph (controls plan, section 6, Learnability).
6. **Before outside testers:**
   - Watch three people play with no help, one of them an older player, and note where each
     gets stuck. The play log cannot show why someone struggles.
   - Name the minimum iPhone and run Beta 1 on it. In the phone data of 2026-11-25 (build 108)
     60 fps did not hold on an iPhone 15 Pro (`docs/PERFORMANCE_PLAN.md`); measure again on the
     current build.
   - Rating name: PUPR is kept (decided 2026-11-27) as the game's own rating of play in this
     game. Search the USPTO and IPOPHL registers before its first public use. Beta 1 shows no
     rating, but from Stage 3 the menu's top bar, the court board and matchup (Rec courts too)
     and the result show it, so the search is due before a Stage 3 build reaches outside testers.
   - Check what TestFlight needs for outside testers (beta review, a contact email, a privacy
     policy link).
   - Check whether photo mode's hide button already gives a clean view for screen recording.
     Checked in code (`tools/photo_clean_view_test.gd`): it works, with gaps. After HIDE only the
     picture and the logo (none with LOGO off) are drawn, also while a saved rally plays; the
     panel is in the first and last frames of a take, so testers trim both ends. Stage 5's
     replay view is not needed for first posts; it adds an auto-hidden start and an upright
     crop. The iOS side (status bar, recording indicator) is a phone check.
   - Close the known rule gap: a serve landing on the far half of the kitchen line counts as
     good today (`docs/ROADMAP.md`, Gameplay v2 G0). This is a gameplay change: rule tests, and
     a bench under `docs/BENCH_RULES.md`. Built behind `gameplay.serve_kitchen_line_short`
     (off); the bench cannot see it (serves land about 4.5 m deep, the human aim is clamped to at
     least 2.6 m), so only flight error reaches the line.
7. **Verify:** headless smoke check; `tools/run_mac.sh` and `tools/game_errors.sh`; a run with
   `--mobile-runtime` and the `beta` feature; `proc.title_screen` cost in
   `python3 tools/perf_report.py`; no bench (menu only); a phone build to check the Files app.

### Stage 2: Three tests and one small court

No rating and no saving yet. Nothing else is designed until these are read.

- **Real speed:** aim with no slow motion, and a short window (about 0.3 s) as the fallback,
  behind a setting. Today's slider stops at 1 s (`gameplay.aim_focus_seconds`,
  `scripts/solo_aim_focus.gd`). Scripted human-seat run first, then testers.
- **The short game:** side-out to 7 and rally scoring to 7, behind a setting, each with rule
  tests; the play log records the minutes of both.
- **The smallest open play court:** one court, six AI regulars all at one AI level (their
  styles give the variety), winners stay and split, the court board and the matchup screen.
- **Three checks:** partner quality (bench with `--bench-human`); changing all four players
  between games without the loading step; the regulars' PUPRs set from an all-AI round robin
  (bench rules apply). The minimum iPhone is named in Stage 1.

Built (swarm, 2026-11-27; `docs/swarm/REPORT.md`, Stage 2). What the code showed:

- Real speed: the all-AI bench never sees it (aim focus runs only for a solo human seat), so
  its check is the scripted human-seat run (`tools/human_seat_bench.sh`). That run kept 160 %
  of Casual's hits at Real speed, so the 0.3 s fallback is not triggered by scripted timing;
  whether people need it is the testers' call.
- Partner quality: `--bench-human` cannot judge the 35-65 % share mark (its stand-in plays
  every ball itself, uncoordinated, so the partner only gets what it leaves: 8-29 %), and the
  scripted seat cannot either (it sends no movement, so the partner covers 83 %). The bench
  answers misses, "neither went" and the middle hole; the share needs people.
- Round robin: at Easy an all-AI 180 s game gives 3-7 rallies, so a style round robin within
  the bench limits cannot separate the regulars; all six keep a placeholder 3.0
  (`data/open_play/regular_ratings.json`). Different PUPRs need different AI levels per player
  (Stage 3) or a far longer run budget.
- Changing all four players between games works without a load: about 8 ms on the Mac, "Tap
  when ready" to the next serve about 0.18 s. The phone decides whether it hitches.
- Open play uses side-out to 7 while Settings says "To 11"
  (`OpenPlayCourt.open_play_format`); the menu's games keep the setting.

### Stage 3: The loop

- **Saving first:** a local profile with a version number, a backup copy and a checksum, so a
  hand-edited file is noticed; then Game Center and iCloud through one tested plugin route
  (`entitlements/game_center` is `false` today). Saved files are plain today, and Stage 1's
  file sharing shows the save folder in the Files app: keep file sharing to beta builds.
- The court board as the home screen, if Stage 2's partner and line-up checks pass; otherwise
  open play stays one button on the menu.
- **AI skill per player,** split from the player's own assists. Today one difficulty number sets
  every AI and also switches on the player's Easy-mode help (`scripts/game.gd`,
  `scripts/input_handler.gd`). Regulars with different PUPRs each need their own level before a
  mixed court can count for rating. Gameplay work, with a bench.
- The result screen; PUPR with five placement games, marked provisional until it settles (well
  over a dozen games for a doubles player with a drawn partner). It is shown as the game's own
  rating, with its own mascot and look and the line "The Pixel Pickleball rating system".
  The rating's name is kept in one place in the code and off the app's title and icon.
- **Result card:** a full-screen picture made for a screenshot (score, who you played, the
  logo, and the rating once placement is done). It needs no plugin.
- Level; the top bar; You.

Built (swarm, 2026-11-27; `docs/swarm/REPORT.md`, Stage 3). What the code showed:

- Saving: Stage 1 already kept file sharing to the "iPhone Beta" preset; Stage 3 locks it with
  `tools/export_presets_test.gd`. Game Center and iCloud go through one interface
  (`scripts/save/cloud_save.gd`, singleton `PixelCloud`) with a local stand-in; the plugin,
  entitlements and Apple setup are a person's work, so "progress survives a reinstall" waits for
  them. Headless runs no longer write the developer's real play log.
- The court board as home is built behind `interface.court_home` (off): Stage 2 could not judge
  partner quality, so it stays off until testers have played both entries.
- AI skill per player is built behind `gameplay.ai_skill_per_player` (off; a Rated court turns
  it on for its own games). Defaults and split-with-equal-levels benches are IDENTICAL to the
  base. The Rated court's pins are one const (`scripts/open_play/court_mode.gd` `RATED_PINS`);
  a Rec game clears them, so the split in Rec comes only from the player's saved setting.
  `gameplay.reaction_button` is read by no code: the Reaction button idles from the timing help
  level, so pinning that key does nothing by itself.
- The regulars' ratings by AI level cannot be measured by the all-AI bench: Easy against
  Medium or Hard is about a 4-point gap on the fit's scale, outside 2.0-8.0, and Medium and Hard
  were not told apart. The ratings are placeholders by level (2.5 / 3.0 / 3.5), a product
  choice; a measurement needs its own schedule (Medium pairs against Hard pairs) and more seeds.
- The touch stamp fix (Stage 2's found bug) is behind `gameplay.touch_stamp_fix` (off). It is
  not stamp-only: the touch also counts as a shot for the AI's tactics, so it changes AI play
  and needs its own bench before it defaults on.
- The result shows the longest rally as a line; Watch / Save wait for photo history to keep a
  game's longest rally. Private games keep today's Rematch panel; their Level and records save.

### Stage 4: Reasons to return

- Shot book, shot detail and trials (shots unlock by trial or in matches).
- About 15 badges, mirrored to Game Center achievements.
- The tournament, with the open play cast; the challenge court rule (King of the Court).
- One daily challenge and the first-win bonus.
- The Locker with three slots; Level opens looks. The tab bar appears: Play · You · Locker.

Built (swarm, 2026-11-27; `docs/swarm/REPORT.md`, Stage 4). What the code showed:

- Shots unlock in matches as well as by trial only if the match records the style the situation
  picked even when the lock played the plain parent shot; it does (`withheld_style`), so a locked
  style shot still counts toward its 10 landed. Locking itself is behind `gameplay.shot_locks`
  (off): every shot plays as today and the book only records, until testers have tried it.
- Trials and practise run in the existing practice drills. Exchange drills stalled on this tree (a
  feed set outside a physics tick was refused by the contact referee and replayed forever); feeds
  now wait for the next physics tick. This changes practice drills only; matches never feed.
- Watch 1x / 1/4x exists only for shots a drill can set up (the dink and fast-hands families);
  the other shots say where to see them.
- The tournament is four pairs, semifinals and final, not quarters: pairs that can meet share no
  player, so quarters need 16 people and semis 8, and the cast is seven (six regulars and you).
  One cup guest (`data/open_play/cup.json`, a placeholder) makes the eighth.
- The court's rule number lives in `lineup.court_rule` (0 split, 1 challenge court);
  `lineup.rule` stays the display text.
- The Locker's colours slot is your colour on the screens (player card, YOU row, result card),
  never a recolour on court: that needs new card art and could hide the team colour (rule 10).
- Rule 8 is read as every screen within three taps of the screen with PLAY. Starting a trial is
  the action on the third screen, and the first START CUP is a one-time setup tap (4 taps to the
  first cup's matchup with the menu as home, 3 with the court board as home).
- Badges mirror to Game Center through the Stage 3 interface; without the plugin they reach the
  no-op backend only.

### Stage 5: Launch

- First-match rule lessons (two-bounce, kitchen, scoring); name and look.
- Game Center boards: Friends and World PUPR.
- A replay view made for the phone's own screen recording (upright, clean HUD). Sharing a rally
  file comes after it.
- Opt-in analytics, privacy policy and labels, age rating, left-handed controls,
  colour-blind-safe team colours, a support contact, the App Store rating prompt (needs a small
  iOS plugin).
- Purchase code in place but off; the founder period's end date announced.
- A share button on the result card and on a saved rally (iOS plugin route).
- **Soft launch first:** release in Canada on iPhone, read day 1, 7 and 30 against the
  launch-ready marks, then launch in the United States and Canada. The App Store lets the
  countries be chosen.

Built (swarm, 2026-11-27; `docs/swarm/REPORT.md`, Stage 5), apart from what only a person can do
(`docs/swarm/HANDOFF.md`: plugins, App Store Connect, the founder date, soft launch). What the code showed:

- Three iOS plugins, not one: the rating prompt (`PixelReview`), the share sheet (`PixelShare`)
  and purchases (`PixelStore`, only when the store opens) each need one; the contracts are in
  `docs/swarm/packages/s5-platform.md`. Until they exist, SHARE is hidden on the phone and the
  rating prompt does nothing.
- The result card had no Back (a tap anywhere closes it since Stage 3); Back is added beside
  SHARE, and only when a share sheet exists, so without the plugin the card is today's.
- Colour-blind-safe team colours reach the words, banners, the LED board, the ring and the card
  accents. The baked outfits themselves are close in colour under colour-blind simulation, so
  the cards alone do not tell the teams apart: new card art is the fix, not a recolour.
- The accessibility item also covers the controls lesson words, the LED board, the result
  screens and the cup screen (they name the stick's side or colour team words).
- Some match buttons are under 44 pt today (PHOTO 41 pt, CANCEL 42 pt, REC and the save-rally
  question 25 pt tall on a 375 pt phone); left-handed controls keep and mirror them. Enlarging
  them is a separate change.
- The first-launch flow is: question, lesson offer (Start the lesson / I already play
  pickleball / I know the controls), the controls lesson in a match, LEARN THE RULES on its done
  card (two-bounce, kitchen, score, in the same match), then back at the title Name and look and
  the play-record question (default off). Each step shows only while it is due, so existing
  testers see Name and look and the record question once.
- A volley is `ball.was_volley` (no bounce since the last hit), not
  `ball.bounces_since_last_hit == 0`, which is 0 at every contact. The serve emits no paddle
  contact, so the two-bounce step counts your return (contact 1) or third shot (contact 2).
- The look picked on Name and look is the "starter": open from Level 1; the other five still open
  by Level in the Locker. Looks only.
- The result's Watch / Save keeps the match's longest rally in its own file
  (`user://rallies_best/match_best.rally`), outside the saved rallies, so RALLY_KEEP, the RALLIES
  list and Send report are unchanged. Watch plays it in photo mode as CLEAN PLAY (panel hidden
  before the first frame, held on the last tick); a 9:16 switch (off) crops to the upright frame;
  SHARE on a saved rally shows only when a share sheet exists.
- Photo mode's older panel rows stay under 44 pt on a 375 pt phone (MATCH, BROADCAST, camera
  presets, RALLIES, PLAY, HIDE, LOGO, DONE); only the new rows meet the target.

Everything after launch is in the backlog of `docs/FULL_GAME_ROADMAP.md`.

## Marketing in the code

Added 2026-11-27. What the game and its tools already give marketing, and the few things to
build. Checked by tool names, file headers and searches, not by running each tool.

### Already built: use it

| What | Where | Use |
|---|---|---|
| Clip recorder: an all-AI match cut into upright 1080×1920 clips of its best rallies | `tools/record_clips.sh` | First posts; needs no new work |
| Cinematic camera: planned moves, slow motion, bullet time, lens blur, wordmark, sound | `tools/track_match.gd`, `tools/cine.gd`, `tools/reel_cut.py` | Trailer shots |
| Replay pipeline: record, find the moments, film a shot list, cut | `tools/replay_record.gd`, `tools/replay_scout.py`, `tools/replay_film.gd`, `tools/replay_cut.py`; `docs/REPLAY_SHOT_GUIDE.md` | Reels from real rallies |
| Photo shoot: framed stills at action moments | `tools/photo_shoot.gd` | Store pictures, press kit |
| Photo mode: free camera, focus, aperture, zoom, logo watermark, hide button | `scripts/ui/photo_mode.gd` | Testers' and creators' own pictures |
| Saved rallies replayed with a free camera | `scripts/fx/photo_history.gd` | Screen-recorded replays |
| Four camera views, first person and ball lock among them | `video.camera_mode` in Settings | Point-of-view reels |
| Shot names over the hitter (25 names, 34 named styles) | `scripts/shot_names.gd`, `scripts/shot_style.gd` | Trick-shot and "what is this shot?" series |
| Timing grades, stamps, rally counter, confetti | `scripts/fx/rally_moments.gd` | "Tap when you'd swing" |
| Four technique demos | `scripts/ui/practice_panel.gd` | Coaching reels |
| Six looks, a reacting crowd, scorer, ball kid, dog, painted signs | `data/sprite_profiles/`, `scripts/environment/` | Story reels |
| Partner paddle tap and between-point reactions | `scripts/graphics/card_partner_tap.gd`, `scripts/graphics/card_reactions.gd` | Short loops, memes |
| The logo on the court, full between points and in photo mode | `scripts/court_branding.gd` | Clips are branded without an overlay |
| Own music and sounds | `tools/make_music.py`, `scripts/audio/` | Posting with sound on |
| Logged events and report tools | `tools/shot_report.py`, `tools/data_report.py` | Real numbers for captions |

Two rules from the north star: clips from the all-AI recorder say "AI vs AI", and "a person
plays" hooks use footage from a phone.

### To build

| What | Stage | Note |
|---|---|---|
| First-launch question: where did you hear about the game? | 1 | Five choices, logged. The only way to tell which channel brought a tester |
| Check photo mode's hide button as a clean view for screen recording | 1 | If it works, the Stage 5 replay view is already done |
| Result card: a full-screen picture made for a screenshot (score, who you played, the logo; the rating once it exists) | 3 | Needs no plugin. "What's your PUPR?" uses it after placement |
| Share button on the result card and on a saved rally | 5 | Built (swarm); shows once the `PixelShare` iOS plugin exists |
| A link button on the menu to the game's page | When the page exists | One button |

Parked in the roadmap's backlog: a creator's or club's name painted on a court sign.

## What changed from the first version

- Five tabs became three; the Train and Compete tabs are parked.
- The Play tab became the court board: open play is the main way to play.
- Real speed is tested before any rated screen is built.
- Beta 1 gained a play log, one-zip reports and a controls lesson.
- The result screen shows one takeaway in steps, not three at once.
- Rated play has no difficulty picker: partners and opponents are drawn.
- Saving moved to the front of the loop.
- Parked: coins, three daily quests with swap and weekly quest, scored drill tries, style
  choice and Style of the week, paddle types, the capsule machine, most leaderboards, five
  cosmetic slots.

## Open questions for the interface

1. Rating name: PUPR is kept, described as "The Pixel Pickleball rating system" (decided
   2026-11-27). Still open: its mascot (suggested: the court dog).
2. The short game: side-out to 7 or rally scoring to 7 (Stage 2 decides).
3. "Club" or "guild" (recommended: club, the word players use).
4. The minimum iPhone (named and tested in Stage 1).
5. Whether the canvas is redrawn to this plan, and when.
