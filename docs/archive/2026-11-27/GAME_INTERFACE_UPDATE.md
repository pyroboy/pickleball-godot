# Game Interface Update

Written 2026-11-26. The plan for the game's new menu and screens: what each screen shows, how
they connect, the rules every screen follows, and the order to build them in. The systems behind
the screens (PUPR, drills, cups, coins, capsules, online gates) and which parts are Decided or
Recommended are in `docs/NORTH_STAR.md`, section "Game systems".

**Design canvas:** "Game Interface Update", https://claude.ai/artifact/VF2qecwYidJjhgFcZe1yKY
(private until shared from its Share menu). Values in square brackets there, such as [3.44] or
[Player], are placeholders: those numbers don't exist yet. None of these screens are in the game
yet except the parts of Beta 1 that already exist.

## Screen map

```
First launch ── First match (tutorial = rule lessons) ── Name, look and style ──┐
                                                                                 v
Top bar: mini player card (PUPR, Level) · coins · settings          (every tab screen)
Tabs:    Play · Train · Compete · Locker · You                      (every tab screen)

Play ──── Courts · Daily quests · Style of the week
  └─ PLAY ── setup sheet ── loading ── match ── Post-match report ── highlight viewer
Train ─── Practice · Drill screen · Rule lessons
Compete ─ Cup bracket · King of the Court · Weekly league / Leaderboard · Online checklist
Locker ── Paddle type · paddle looks · outfits · emotes · trails · titles · Capsule machine
You ───── Profile (character, loadout, Stats / Shots / Inventory / Upgrades)
            ├─ Shot detail (animation, mastery upgrades)
            ├─ Shot book · Trophies · Highlights
Overlays: settings · pause · Send report (beta) · reward and unlock pop-ups
```

## Screens

| Screen (canvas artboard) | Shows | Main action |
|---|---|---|
| Beta 1 menu (`Beta1`) | Title art, BETA tag, founder note, PLAY DOUBLES, Singles, Practice, Controls, Settings, Send report | Play doubles |
| Play tab (`Play`) | Player card (look, style, PUPR, Level, three badges, founder mark), Style of the week, court chip, PLAY with Casual / Real speed switch and mode line, first-win bonus, daily quests with a red badge, rival rematch | PLAY |
| Post-match report (`PostMatch`) | Result and score, PUPR change, XP and coins, level bar, best rally (Watch, Save, Share), three takeaways including the speed breakdown, quest claim, trophy progress | Play again |
| Train tab (`Train`) | Practice, drill list with SCORED and TRIAL tags and tries left, locked trial, rule lessons, drill-coin cap | Open a drill |
| Drill screen (`Drill`) | Court with target, best today / all time / friends rank, 3 scored tries with reset time, coin cap, which shot it helps unlock | Scored try (Practice beside it) |
| Compete tab (`Compete`) | Cups, King of the Court, weekly league card, leaderboards entry, online checklist (rule lessons, Real speed qualifier, 5 placement matches) | Continue a cup |
| Cup bracket (`Cup`) | Quarters, semis, final; champion rewards; next opponent with style and a tip | Play the next round |
| King of the Court (`King`) | Current reign, best reign, this week's longest, challengers in line with styles | Next challenger |
| You: PUPR and stats (`You`) | PUPR with trend and confidence, Level, style read, timing share, records, misses by cause, links to Shot book, Trophies, Highlights | — |
| Profile (`Profile`) | Full character with every equipped slot (paddle look, paddle type, top, bottom, head, shoes, emote, trail), turnable; tabs Stats, Shots, Inventory, Upgrades; learned shots with Watch | Watch a shot |
| Shot detail (`ShotDetail`) | The player's own character playing the shot (wind-up, contact, finish) at 1× or ¼×, forehand or backhand; used, PERFECT, landed; mastery upgrade ladder (looks only) | Practise this shot |
| Shot book (`Shots`) | Tiers Basics (always open), Control, Touch, Advanced; open shots with mastery, locked shots with trial-or-matches progress, undiscovered "???" with a hint; closest unlock | Start its trial |
| Trophies (`Trophies`) | Count and coins earned, "Almost there", category tabs, shelf (earned by tier, silhouettes, hidden), detail with Show on my card | — |
| Locker (`Locker`) | Category chips, paddle type (Power / Balanced / Control, free, changes play), paddle looks (equipped, owned, coins, money, founder, earn-only), capsule machine (coins, odds, no repeats until a set is complete) | Equip / Pull |
| Daily quests (`Quests`) | Three quests easy to hard with mode tags, rewards, Play and Swap; days played this week with no reset; weekly quest | Claim / Play |
| Courts (`CourtList`) | Filters, home court with your record and the court's top 3, club court, real venue with Join club, locked court with how to open it, venue sign-up | Play here |
| Leaderboard (`Board`) | Scope chips, podium, rows with style, promotion line, your row pinned, fair-play notes | — |
| First match lesson (`Tutorial`) | Lesson progress, skip for pickleball players, the lesson card, the kitchen marked on court, the KITCHEN fault stamp, move stick and HIT | Play the lesson |
| Name, look and style (`Welcome`) | Name field, six looks, three styles with trade-off bars | Continue |
| Shared parts (`TopBar`, `TabBar`) | Top bar and tab bar used by every tab screen; the tab bar takes the active tab and a badge | — |

Earlier menu options on the canvas: "Play first" (recommended launch menu), tile hub, court picker
as menu. The tab-bar frame above replaces them; "Play first" became the Play tab.

## Rules for every screen

1. Portrait, inside the safe areas.
2. One main action per screen, in thumb reach near the bottom.
3. Touch targets at least 44 pt; body text at least 14 pt; the pixel font for headings only.
4. One- or two-column cards in the game's colours (`scripts/ui/game_ui_theme.gd`): lime for the
   main action, gold for rewards, blue for information, coral for rivals and warnings.
5. A REAL SPEED or RATED tag on everything that counts for PUPR.
6. A designed empty state for new players; tabs appear only when their feature exists.
7. Small rewards as toasts; full screen only for big ones (level up, gold trophy, new shot).
8. Nothing more than three taps from Play; back is one tap or a swipe.
9. Red badges only for real, actionable things, cleared when seen.
10. Upgrades and cosmetics are looks only; the team colour always shows; the ball stays plain neon.

## Build order

Each stage ships to TestFlight; the beta decides the next stage (north star principle 5).

### Stage 1: Beta 1 menu (next to build)

Rebuild `scripts/ui/title_screen.gd` as rows that later grow into the Play tab, without touching
its loading and entry flow (`start_match`, `_enter_match`, `MatchEntryGate`, settings overlay,
safe area, 3D menu backdrop, title art, 30 fps menu cap).

1. **Beta flag:** `static var beta_build := OS.has_feature("beta")` in `scripts/runtime_policy.gd`;
   the TestFlight export sets the `beta` custom feature (in the scratch export copy, so the
   developer's own phone builds keep Pose Studio).
2. **Layout rows:** title art with a BETA tag; founder note (beta only); PLAY DOUBLES
   (`UiTheme.make_primary`) with "You + AI partner vs 2 AI" and "Casual · slow-motion aiming";
   Singles and Practice side by side; Controls and Settings side by side (`make_quiet`); Send
   report (beta only); status, progress bar and the version line. Pose Studio only when
   `mobile_runtime and not beta_build`. Every button stays in `_buttons` so loading disables them.
3. **Founder record:** new `scripts/player_profile.gd` saving `first_played` and `first_build`
   once to `user://profile.cfg` (iCloud later, needs a plugin).
4. **Send report:** new `scripts/ui/beta_report.gd` copying `user://perf.jsonl`, the log's
   errors, the 3 newest rallies (`user://rallies`) and `device.txt` into
   `user://reports/<date-time>/`, then telling the tester how to share it from the Files app.
   Export: `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` in
   `export_presets.cfg` `additional_plist_content`.
5. **Verify:** headless smoke check; `tools/run_mac.sh` and `tools/game_errors.sh`; a run with
   `--mobile-runtime` and the `beta` feature; `proc.title_screen` cost in
   `python3 tools/perf_report.py`; no bench (menu only); a phone build to check the Files app.

### Stage 2: the core loop

- Real speed: a way to turn aim slow motion off (`scripts/solo_aim_focus.gd`), tested with the
  scripted human-seat run; the Casual / Real speed switch on the Play tab.
- Post-match report with takeaways and the best rally.
- PUPR (2.0 to 8.0) with placement matches, Level and XP; the top bar.
- The tab-bar frame with only Play and You visible.
- Saving progress safely (Game Center sign-in, iCloud) before any of this matters to players.

### Stage 3: reasons to return

- Drills, trials and the Shot book (shots unlock by trial or in matches); Train tab.
- Cups against AI and King of the Court; Compete tab.
- Trophies, mirrored to Game Center achievements; daily quests; first-win bonus.
- Second court (plain club court) and the court picker.
- Profile with the loadout and Shot detail (plays the game's real stroke poses on the pixel cards).

### Stage 4: launch

- Purchase code in place but off; founder period end date announced.
- Game Center leaderboards (PUPR, drills, records, longest reign).
- Tutorial first match and the name, look and style screen.
- App Store rating prompt (needs a small iOS plugin), feedback button.

### Later

- Locker store and capsule machine (coins first; no paid gacha).
- Weekly league, club and court boards (need a server); venue courts and guilds.
- Online play behind its gates; quick chat; free-text club chat last.

## Open questions for the interface

1. Rating name: "PUPR" is kept for now, pending the trademark check before launch.
2. Which ball speed factors to build (running, stamina, paddle type); each needs its own bench.
3. "Guild" or "club" as the word on the Courts and Compete screens.
4. Where Inventory and Upgrades live long term: Profile tabs (as drawn) or the Locker.
