# Pixel Pickleball: Full Game Roadmap

Written 2026-11-26. Three things in one file: a review of `docs/GAME_INTERFACE_UPDATE.md`, what
that plan still lacks next to other mobile games, and the order to build it all in, from Beta 1
to a full mobile game with multiplayer.

- Product and business direction stays in `docs/NORTH_STAR.md`.
- Screens and layout rules stay in `docs/GAME_INTERFACE_UPDATE.md`.
- Look, performance and gameplay stay in `docs/ROADMAP.md`.

Everything here is **Recommended** unless marked **Decided** (already in the north star) or
**Open** (needs the developer's answer; collected in section 10).

**Sources and limits**
- Comparisons with other games come from general knowledge of those games up to mid-2026.
  Nothing was re-checked on the web for this file; check a game's current state before copying
  a detail from it.
- Match length and economy numbers are estimates, to be replaced by beta data.
- The review read the plan, the north star, three canvas screens in full (Play, Post-match,
  Compete) and the current menu code. The other canvas screens were checked by name only.

## 1. Review of the interface plan

**Verdict:** a sound screen plan with the right rules (staged build, beta gates, looks-only
upgrades, tabs that appear as features exist). Three things hold it back: the rated game is
designed around a mode that does not exist yet (Real speed), Beta 1 cannot measure its own pass
mark, and the plan stops at a single-player frame (no matchup screen, seasons or friends).

**Ahead of other games already (keep):** post-match takeaways with the cause of each miss, shots
unlocked by showing the skill, the Shot book, rally replays, badges only for real actions, no
streaks that punish, limits that never stop play.

### Fix before building

| # | Finding | Why it matters | Fix |
|---|---|---|---|
| 1 | **Real speed is unproven.** PUPR, leaderboards, cups, the league and online all count Real speed only, and aiming with no slow motion on a phone has never been played (the slider's minimum is 1 s, `gameplay.aim_focus_seconds`). | If it is not fun on touch, every rated screen is built on nothing. | Make it a go / no-go test before any rated screen (Phase 2). Have a fallback ready: a short aim window (about 0.3 s) instead of none. |
| 2 | **Beta 1 cannot measure "a third play again in week two".** There are no analytics and the plan adds none. | The beta's one question goes unanswered. | `player_profile.gd` also keeps a play log (date, mode, result, match minutes, quit or finished); Send report includes it. Also read the sessions per tester that TestFlight shows. |
| 3 | **Controls are taught by one paragraph of text** (the Controls button), and strangers arrive in campaign phase 3. Friends learned with the developer beside them. | "Rules taught by text" is a top complaint about the other pickleball games. | Move a controls-only first match (move, hit, aim, serve) from Stage 4 to before the first outside testers. |
| 4 | **Paid Medium and Hard contradict the rated game.** The north star's recommended model sells Medium, Hard and the five AI styles; the online gate needs a win against Medium, and cups and PUPR need harder teams. | A free player's rating would be capped by a paywall: paid power by another route. | Open decision 1. Recommended: nothing PUPR depends on is ever paid. |
| 5 | **Match length is missing.** PLAY says "to 11" with side-out scoring. The all-AI bench runs about 20 s per rally including the time between points; a side-out game to 11 needs about 25 to 45 rallies. | Roughly 8 to 15 minutes a match (estimate). Mobile matches that people replay run 2 to 5. | Add a Quick match (section 3) and log match minutes in Beta 1. |
| 6 | **Rated play still shows a difficulty picker** ("Doubles · Medium · to 11"), and PUPR uses the team average. | Picking an easy opponent or a weak partner to change the average is a way to farm rating. | Rated: the game offers 2 or 3 opponent teams near your PUPR. Your AI partner in rated play always carries your own PUPR. Difficulty stays for Casual. |
| 7 | **PUPR earned against AI can be farmed**, and Game Center boards trust the phone. | One exploit against the AI, or an edited save, tops the world board. | Friends scope first (as planned). Cap what AI matches can earn (Open decision 5). Label world boards as unverified until a server checks them. |
| 8 | **Saving progress is last in Stage 2** but PUPR and Level need it first. `entitlements/game_center=false` in `export_presets.cfg`; Game Center, iCloud, purchases and the rating prompt all need native iOS plugins. | A lost phone or a deleted app loses rating, level and founder status. | Move saving to the front of the core loop. Test the plugin route once, early, for all four needs. Until then tell testers not to delete the app; later tie founder status to the Game Center account. |

### Design fixes

| # | Finding | Fix |
|---|---|---|
| 9 | No matchup screen, although loading already takes several seconds ("Loading court resources…", "Preparing shot visuals…"). | Loading becomes the matchup screen (section 8). No added waiting. |
| 10 | Play tab: PLAY sits mid-screen with the Casual / Real speed switch under it and three cards below; eight blocks fill 844 pt with no scroll. Rule 2 says the main action is near the bottom. | Dock PLAY and its switch (switch above the button) directly above the tab bar; cards scroll above. Check a 667 pt tall phone. |
| 11 | Post-match shows eight blocks at once, has a Claim button, and names neither the opponent nor the next goal. | Reveal in steps (result, rating bar moves, rewards count up, one takeaway, then the rest); claim quests automatically; show who you beat and "Next: [team]". |
| 12 | You, Profile and Locker all show identity (open question 4 of the plan). | Locker = what you own and equip (paddle type, looks, inventory, capsules). You = what you have done (rating, stats, Shot book, trophies, highlights). Profile = the public card others see. Mastery ladders live in Shot detail; no separate Upgrades tab. |
| 13 | Stage 2 shows a tab bar with two tabs. | No tab bar until three tabs exist; reach You from the top-bar player card. |
| 14 | The Screens table has no rows for the setup sheet, loading, match HUD changes, pause, highlight viewer, rule lessons, reward pop-ups, or offline and error states. | Add them, even as one line each, so nothing is designed at build time. |
| 15 | Send report copies several files to a folder the tester must find in the Files app. | Pack one zip (Godot's `ZIPPacker`) so there is one file to share; keep TestFlight's own feedback as the easy path. |
| 16 | "3 tries left" on a drill reads like an energy timer. | Word it as what counts: "3 scored tries today · practice is unlimited". |
| 17 | Cosmetics have few places where anyone sees them. | Matchup screen, winner pose, shared rally clips, leaderboard rows (section 7). |

## 2. What other games have that this plan lacks

| Feature | Seen in | In the plan? | Verdict |
|---|---|---|---|
| Fixed short match, 2 to 5 minutes | Clash Royale, Rocket League Sideswipe, Marvel Snap, Tennis Clash | No | Build (Quick match) |
| Matchup (versus) screen | Fighting games, Tennis Clash, most player-versus-player games | No | Build |
| Seasons as the clock for everything: ranks, rewards, themes | Nearly every live game | Boards only | Build at launch + 1 |
| Season pass, free and paid tracks | Fortnite, Brawl Stars, Clash Royale | No | Open decision 3 |
| Career or tour with named rivals | Retro Bowl, New Star Soccer, Mario Tennis story modes | Partly (cups, rival rematch) | Build (Tour) |
| A session of short games where partners and opponents keep changing | Open play at real courts; draft and run modes (Hearthstone Arena, EA FC Draft) | Partly (King of the Court) | Build as the main way to play (Open play, section 4) |
| Rotating rule twists and limited modes | Brawl Stars events, Rocket League limited modes | No | Build after launch |
| Same daily challenge for everyone, one result to share | Wordle, daily runs in roguelikes | Later (weekly challenge cup) | Move earlier: cheap, the match is already seeded |
| Play a friend without both being online (ghosts, score challenges) | Forza Drivatars, Game Center challenges | No | Build before live online |
| Friends list, invites, party | All multiplayer games | No | With multiplayer |
| News, inbox and events calendar | All live games | No | Build with seasons |
| Store with a rotating shelf and one starter offer | All free-to-play games | Locker, later | Build, fair version (section 7) |
| Numbers tuned without an app update (remote config) | All live games | No | Build before launch |
| Analytics for 1, 7 and 30 day return | All | No (known gap) | Build before launch, opt-in |
| Clubs | Clash Royale, Brawl Stars | Later | Keep later |
| Emotes and preset chat | Clash Royale, Rocket League | Later | Keep with online |

**The consensus in one paragraph:** games that last pair a short, fair core match with three
longer clocks (day, week, season), put other people in view early (friends' boards before live
play), and make variety from systems (modes, twists, matchups) instead of hand-made content. A
one-developer game cannot feed a weekly content treadmill, so every return reason below is built
from what already exists: seeds, AI styles, shots, courts and rules.

## 3. Replayability

| Loop | Clock | Planned | Missing |
|---|---|---|---|
| Hit | 1 s | Timing grade, PERFECT sparks | Nothing |
| Rally | 20 s | Stamps, rally counter | Nothing |
| Match | 3 to 15 min | Post-match report | Quick format, matchup screen, a named next opponent |
| Session | 10 to 20 min | Quests, first win, cup round | An open play session (section 4) |
| Week | 7 days | League, style of the week, days played | Rule twist, daily shared challenge |
| Season | 8 to 10 weeks | Board seasons | Season theme, rank rewards, pass, soft reset of the league only |
| Career | Months | Level, PUPR milestones, trophies | Tour, an end game for high PUPR |

**Additions, in order of value for the work:**

1. **Quick match.** One short format as the default for Casual and for most rated play, for
   example rally scoring to 7, win by 2 (Open decision 2). Rally scoring is already listed under
   Gameplay v2 G5; it needs its own rule tests. Full side-out games to 11 stay for cups and finals.
2. **Open play.** Turn up at a court with a group of strangers, paddle in the rack, a new
   partner and new opponents every game. The main way to play; the whole design is section 4.
3. **Tour.** Tournaments by skill bracket (3.0, 3.5, 4.0, 4.5, 5.0, Open) from the home court to
   a national final, with medals. The teams are the same people met at open play, so the rival
   card has a face. It is the offline answer to "no online". Uses the five AI styles, the shot
   traits (`scripts/player_traits.gd`: Roller, Slicer, Banger, Trickster, Poacher, Lobber) and
   existing courts; new content is names and looks.
4. **Seasons.** Eight to ten weeks. Each has a theme, a featured style and shot, a cup, a
   cosmetic set and league rewards. PUPR never resets; the weekly league tier does, softly.
5. **Rule twist of the week.** One changed rule in a Casual side mode: skinny singles, dinks
   only, target zones worth 2, windy court, first to 5. Never rated. Each is a gameplay change
   with its own bench.
6. **Daily point.** Everyone gets the same seeded situation once a day (for example "down 9-10,
   you receive"). One try, a result card to share, a friends board. No server needed.

## 4. Open play: the main way to play

Added 2026-11-27 at the developer's direction: open play as a system, not only a word.

**At a real court:** people turn up without a partner, put a paddle in the rack and play whoever
is next. Partners and opponents change every game, games are short, nobody books and anybody
can leave.

**Why it belongs at the centre of this game**
- It is how the audience really plays (pickleball players first).
- Variety from what already exists: on a court of 8 you can be in 105 different line-ups (7
  partners, 15 pairs of opponents), each with its own mix of styles.
- It fixes doubles rating: partners are random, so over ten games your own results show, and
  nobody can pick a partner to carry them or to farm rating (section 1, finding 6).
- It fixes the online population problem: a court works with one person or eight, AI fills the
  empty places, and nobody waits for four people to be matched at once.
- The frustrations players listed in the north star become design targets: mismatched levels
  (courts by level), waiting (short games, a skip), partner problems (a partner lasts one game).

### A session, step by step

1. **Pick a court.** Each court shows its level (All levels, 3.0 to 3.5, 4.0 and up), its
   rotation rule and who is there now: 6 to 8 players with name, look, style and PUPR.
2. **Paddle in the rack.** The rack is the order of play, shown as a row of paddles. The world
   already has a next-game queue beside the court (two seated players with paddles,
   `scripts/environment/barangay_world.gd`); it shows who is waiting.
3. **Next four on.** Partners are drawn at random and shown on the matchup screen ("Your
   partner: [name], 3.4, Dinker").
4. **Play a Quick match** (rally scoring to 7).
5. **Paddle tap,** back to the court board. The rotation rule decides who stays on.
6. **Leave whenever.** A session summary: games, wins, points, best partner, people met.
   Leaving costs nothing.

### Rotation rules

Each is a real rule and gives the session a different feel. The court sets the rule.

| Rule | How it works | Use |
|---|---|---|
| Winners stay and split | Winners stay on but split up, each with a new partner; off after two games | Default |
| Four on, four off | All four leave, the next four go on | Busy courts: shortest waits |
| Challenge court | Winners stay together until beaten | This is King of the Court (Decided): the same system with one rule |
| Round-robin mixer | A fixed four: you partner each of the other three once, three games, your own points decide the winner | A session with an end and a winner, about 10 minutes |
| Up and down the river | Several courts: win and move up a court, lose and move down, partners split | Weekly league night, later |

### Waiting

Waiting is players' top complaint about real open play, so the game does not copy it.
- **With AI:** you never wait unless you choose to. A game you are not in is settled in seconds
  and its score appears on the board, or you watch it from the bench.
- **With people:** waits are real, so courts hold at most 6, games go to 7, and there is
  something to do while off: watch live, cheer, or warm up at the wall.

### The strangers

- **AI first.** Each court has regulars: a name, one of the six looks and paddles, a style, a
  shot trait, a PUPR and one habit ("lobs when tired"). They come and go between sessions.
- **They remember.** Your record with and against each one; "wants a rematch"; someone you
  play with often becomes a regular you can ask for in a Rec game or a tournament.
- **One cast for everything.** The same people fill open play, the Tour and King of the Court.
- **Needs:** AI skill in more steps than Easy, Medium and Hard. `ai_difficulty` is already set
  per player, with three levels. Start with three bands (about 3.0, 4.0 and 5.0) and let styles
  give the variety; finer steps are gameplay work with the bench.

### Rating and standing

- **Rated courts** use Real speed and count for PUPR at Quick-match weight. **Rec courts**
  allow the Casual assists and do not count.
- **Standing at a court:** Newcomer, Regular, then Local (top 3 on that court's board). The
  Courts screen in the interface plan already shows your record and the court's top 3.

### With real people (later, same screens)

The court board stays the same; people take the places of AI in the rack.

1. **Friends as guests.** A friend's player card (look, style read, PUPR) turns up at your court,
   played by AI and labelled so. Shared by Game Center or a code; no live connection.
2. **Same Wi-Fi court.** Two to four phones on one court, AI in the other places.
3. **Online courts** by region and level. People drop in and out between games; someone who
   leaves mid-game is replaced by AI and takes the loss.
4. **Venue courts.** A venue's court with its real members in the rack: the north star's venue
   idea, with open play as the reason to be there.

Rules with strangers: AI is always labelled AI; no free-text chat (preset calls, paddle tap,
"good partner" commend); report and block.

### Where the other real formats go

| At real courts | In the game |
|---|---|
| Rec game with people you choose | Private game: pick your partner and opponents; Casual |
| Open play | The main PLAY (this section) |
| Challenge court | King of the Court |
| Round-robin mixer | The three-game session; later, friends' and club events |
| Ladder night (up and down the river) | Weekly league |
| Tournament by skill bracket, with medals and a back draw | Cups and the Tour: enter at your level; playing up allowed, playing down never; a first loss drops you to the back draw to play for bronze |
| Drilling with a partner | Train |
| Beginner clinic | First-match lessons |
| Skinny singles (half court) | A singles variant and a rule twist |
| Club and league night | Clubs, later |

## 5. Game theory: reasons to think, not only react

All of these change gameplay, so each goes through Gameplay v2 with the bench.

- **Style triangle.** Target: power beats lobs (smashes), lobs beat kitchen crowding, soft
  blocks and resets beat power; All-Rounder has no bad matchup and no great one. It must come
  from the mechanics, never from a hidden multiplier (north star principle 1). Check with an
  all-AI round robin by style: no style above about 55% overall, each with one good and one bad
  matchup.
- **Choices before the match.** Paddle type and partner style are picked on the matchup screen
  after seeing the opponents' styles and one scouting line ("lobs 40% of third shots"). This is
  where the trade-offs get used.
- **Opponents that read you.** Over a match the AI notices a habit (cross-court dinks 7 of 8)
  and shades its position. The cause is shown in the report: "They read your cross-court dink."
  It rewards mixing shots and keeps the "every loss has a visible cause" rule.
- **Risk shown as numbers.** The report gives the win rate of each choice ("third-shot drives
  won 30%, drops 55%"), so players learn the real game's trade-offs.
- **Rating that cannot be gamed.** At open play partners and opponents are drawn, not picked,
  so there is nothing to choose in your favour. In a private rated game opponents are offered,
  and the AI partner mirrors your PUPR. Everywhere: the stake is shown before the game (win
  +0.04, lose −0.03); leaving a rated game is a loss; AI-earned PUPR is capped; milestone
  rewards are one-time (already planned); no decay for being away (already planned).
- **Stakes without money.** A tournament ends on a loss, or drops you to the back draw for
  bronze, and pays by round reached, with free entry. Retrying a lost round at once, with no
  cost, removes the tension that makes a tournament a tournament.
- **Economy as a balance.** Every coin source has a sink. Write one table (coins per match and
  per day, price of each item, days to finish a set) and tune from it. No-repeat capsules
  already bound the cost of a set, which is the fair answer to gacha.

## 6. Rewards, currencies and tokens

**Keep one spendable currency (coins) until the store has run for a season.** Other games carry
two to four; each extra one hides prices, which the north star rules out.

| Thing | Earned by | Gives | Bought? |
|---|---|---|---|
| Coins | Matches, drills (capped), quests, trophies, cups, level-ups | Cosmetics, capsule pulls | No (Decided for capsules; gems only later, under the north star's rules) |
| XP and Level | Everything played | Coins, a cosmetic every 5 levels, tabs | Never |
| PUPR | Real speed results | Matchmaking, leagues, milestone rewards | Never |
| Season stars (new) | Quests and wins in a season | Steps on the season track | The paid track may be; stars never |
| Tokens (new, small) | Quests, cups, level-ups | One use each: swap a quest, an XP booster for 3 matches, a named capsule colour | Never |
| Trophies and badges | Real actions on court | Display, earned-only looks | Never |

**Reward rhythm (starting marks to tune):** something every match (XP, coins, one takeaway); a
daily first-win bonus; a cheap cosmetic about every 3 sessions; a capsule pull about every 2
days of play; a full capsule set in about one season; one big full-screen moment (level, gold
trophy, new shot) every session or two for a new player, weekly for a veteran. Price the
catalogue from the earn rate, not the other way round.

**Rewards other games have that are missing here:** a season track; first-time rewards (first
win with each style, first clean use of each shot); a collection album with a cosmetic for a
finished set; an invite reward where both friends get a look (fits "direct channels first");
club rewards later. Already planned and good: rested bonus, days played with no reset, earned
boosters.

## 7. Spending

"Spending traps" are the mechanics that earn by pressure or confusion. Most are already ruled
out by Decided principles; the table says which fair version, if any, does the same job.

| Mechanic | How it earns | Here |
|---|---|---|
| Paid loot boxes, gacha | The price of the wanted item is unknown | Never (Decided) |
| Paid power: gear cards, upgrades, faster progress | Pay to win | Never (Decided) |
| Coin stake per match (Golf Clash, Tennis Clash) | A losing run empties the wallet; the shop refills it | Never: betting in all but name |
| Energy timers and refills | Pay to keep playing | Never |
| Bought currency in odd pack sizes | Hides prices, leaves a remainder | Only under the north star's gem rules, last |
| Offers shown after a loss, prices per player | Sells at the weakest moment | Never |
| Pay to keep a streak | Sells relief from a punishment the game made | Never (no such streaks exist) |
| Pay to open coins already earned (piggy bank) | Charges for the player's own reward | Never |
| Monthly VIP subscription | Drip | Never (north star) |
| Rewarded ads | Watch to double a reward | Never at launch (north star); the other pickleball games sit at 2 to 3 stars because of ads |
| Countdown offers, "90% off" starter anchors | Hurry and a false comparison | One starter pack, honest price, no timer |
| Season pass that expires | Paid, then must be ground out in time | Pass: Open decision 3. If built: the paid track never expires |
| Rotating shop | Buy today or lose it | Fair version: rotation with a "returns on" date; only the founder set is truly one-time |

**What a fair game sells (order to add):**
1. **Supporter pack**, one-time: a look set, a badge, and extras that never touch PUPR (video
   export, more saved rallies, custom match rules). Replaces "pay for Medium and Hard".
2. **Direct cosmetics** at a shown price, plus the same items earnable with coins where possible.
3. **Season pass**, looks only, if decided.
4. **Founder pack** (optional, north star).
5. **Venue courts** paid by venues: the one income line no other game has.
6. Gems last, if ever.

**Honest expectation:** this earns less per player than pay-to-progress. It relies on audience
size and goodwill, which is the game's position ("skill decides") and its marketing.

**Cosmetics sell only where they are seen.** Places to show them: the matchup screen, the
winner pose after match point, shared rally clips and result cards, leaderboard rows, the
profile card, the partner's and opponents' view online.

## 8. Screens still to design

### Match flow

| Screen | Shows | Notes |
|---|---|---|
| **Court board** (open play) | Court name, level and rotation rule; who is here (name, look, style, PUPR); the paddle rack in order; game in progress and its score; PUT PADDLE IN | The home of open play (section 4). Same screen with AI or with people |
| Session summary (open play) | Games, wins, points, best partner, people met, standing at this court | Shown on leaving the court |
| Setup sheet (private game) | Mode (Quick, Full), Casual or Real speed, court; Casual: difficulty and styles; Rated: 2 or 3 offered teams | Replaces the subline on PLAY |
| **Matchup** | Both teams: names, looks, styles, PUPR, three badges; rating at stake; head-to-head record; one scouting line; your paddle type and partner (changeable until ready); court and rules; REAL SPEED tag | Shown while the court loads, then "Tap when ready". Online: both sides ready |
| Serve draw | Who serves first, which end | Two seconds; part of the entrance |
| Match HUD additions | Opponent and partner name tags at the start; Real speed tag; online: ping dot, partner calls ("Mine", "Yours", "Switch") | Cross-check with Phase 5 of `docs/ROADMAP.md` |
| Result | Staged reveal (finding 11), winner pose, "Next: [team]", Rematch | Online adds: commend, report, add friend |
| Highlight viewer | Watch, save, share; a result card image for sharing | Exists in part (photo mode RALLIES) |

### Multiplayer

| Screen | Shows |
|---|---|
| Court list (online) | Open courts by region and level: people there now, places free, rule, ping |
| Court board (online) | The same board as offline, with people and labelled AI in the rack |
| Arrive with a friend | Invite a friend to the same court; ask to be drawn together or apart |
| Friends | Game Center friends who play, their PUPR and style, which court they are at, recent players |
| Off court | Watch the live game, cheer, warm up at the wall; "You're next" |
| Connection states | Reconnecting, opponent left (AI takes over, rating protected), lost connection, forfeit rules |
| Report and block | Reasons list, block, what happens next |
| Club page (later) | Members, court, club board, events |

**Doubles needs four people, and a small game cannot fill a four-person queue.** An open play
court does not need one: it runs with any number of people and AI in the other places. The
ladder to live play:

1. Friends' boards and shared rallies (Game Center, no server).
2. Friends as guests at your court, and the daily point (no live connection).
3. Same Wi-Fi court: two to four phones. The safest first netcode: no rating at stake.
4. Online open play courts by region and level, Rec first, then Rated.
5. Clubs and venue courts, club events, live tournaments.

AI players are always labelled as AI (north star principle 2); no bots passed off as people.

### Seasons, store and system

| Group | Screens |
|---|---|
| Season | Season page (theme, dates, track, league rewards), season end summary |
| Store | Shelf, item preview on your character, purchase confirm, restore purchases |
| Live | News and inbox (gifts, fixes, what's new), events calendar |
| Account | Game Center sign-in, cloud save conflict ("keep this phone or the cloud?"), delete my data |
| Settings pages | Controls (left-handed), accessibility (text size, colour-blind team colours, haptics), privacy, support and FAQ, language, credits and licences |
| States | Offline, update required, maintenance, load failed, age check, notification ask (asked once, after a good moment, never on first launch) |

## 9. The roadmap

Each phase ships to TestFlight and has a gate; the beta can reorder what follows (north star
principle 5). "Stage" is the stage in `docs/GAME_INTERFACE_UPDATE.md`.

### Phase 1: Beta 1 — is the core match worth returning to? (Stage 1)

- Stage 1 as planned: beta flag, menu rows, founder record, Send report.
- Add: the play log (finding 2), one zip per report (15), the controls-only first match (3)
  before testers outside the friends group.
- **Gate:** at least a third of testers play again in week two; median match minutes known.

### Phase 2: Prove the unknowns (start of Stage 2, one new screen)

- Real speed: aim with no slow motion, and the short-window fallback, behind a setting. Test
  with the scripted human-seat run, then on the phone with testers.
- Quick match: rally scoring to 7 behind a setting, with rule tests.
- Round robin of the five AI styles for the style triangle (bench rules apply).
- Open play, smallest version: one court, six AI regulars, winners stay and split, no rating.
  It needs only a roster, a random draw and a board, so it can be tried before any other
  system exists.
- **Gate:** testers finish Real speed matches and choose it again; a Quick match takes under
  about 5 minutes; testers play more games in a sitting at open play than from the plain menu. If Real speed fails, rated play uses the short window and the plan's tags
  change before any rated screen is built.

### Phase 3: The loop (Stage 2)

- Saving first: local profile with a version number and a backup copy, then Game Center and
  iCloud through one tested plugin route.
- Court board, matchup screen on loading, staged result, session summary, top bar, You (no
  tab bar yet); the setup sheet for private games.
- PUPR from Rated courts (random partners) and private rated games (offered opponents, mirror
  partner); Level and XP.
- **Gate:** progress survives a reinstall; a tester's PUPR settles within about 15 matches;
  testers can say who they play next.

### Phase 4: Reasons to return (Stage 3)

- Open play in full: regulars who remember, courts by level, the other rotation rules
  (challenge court = King of the Court, round-robin mixer), standing at a court.
- Tour by skill bracket with the same cast; cups as its chapters, with medals and a back draw.
- Drills, trials, Shot book, Train tab; trophies; daily quests; first-win bonus.
- Second court and the court picker; Profile and Shot detail.
- **Gate:** week-two return is higher than in Phase 1; asked why they opened the game, testers
  name a goal (a team, a shot, a trophy).

### Phase 5: Launch (Stage 4)

- Tutorial first match; name, look and style.
- Game Center boards, friends scope first; daily point with a share card.
- Table stakes: opt-in analytics, remote numbers and news from one hosted file, crash reports,
  privacy policy and labels, age rating, restore purchases, delete my data, left-handed
  controls, colour-blind-safe team colours, support contact, rating prompt.
- Purchase code in place and off; founder end date announced.
- **Gate:** the north star's launch pass marks.

### Phase 6: Season 1 — a live game without a server

- Seasons, season track, news and calendar, rule twist of the week, weekly league.
- Store shelf, supporter pack, capsule machine; season pass if decided.
- Friends screen and friend challenges.
- **Gate:** eight weeks of new things to do with no app update needed; first income reading.

### Phase 7: Multiplayer ladder

- Friends as guests, then a same Wi-Fi court, then the two-copy delay test for ping limits,
  then online open play courts (Rec, then Rated), then clubs and venue courts on a server.
- Each rung starts only when the one before is used (for example: enough players have a
  friend who plays before arriving together is built).
- **Gate per rung:** median wait under about 30 seconds at the planned ping limit, or the rung
  stays in testing.

### Not yet, whatever other games do

- A four-person matchmaking queue: open play courts replace it.
- Free-text chat.
- A second currency.
- A sixth tab.
- Any content that needs a new hand-made asset every week.

## 10. Open decisions

1. **Paid difficulty or rated ladder.** Recommended: nothing PUPR depends on is paid; a
   supporter pack replaces "Medium and Hard are paid".
2. **Quick match format.** Rally scoring to 7, side-out to 5, or other; and whether Quick
   matches count for PUPR (recommended: yes, at a lower weight than a full game).
3. **Season pass.** Yes or no; if yes, the paid track never expires (recommended).
4. **Tour.** Build named rival teams as the main single-player line (recommended), and who
   they are.
5. **Cap on AI-earned PUPR.** For example 5.0 from AI, higher only from people or verified
   events.
6. **First online step.** A same Wi-Fi court (recommended) or online courts straight away.
7. **Analytics in the beta.** Local play log only (recommended for Beta 1), or opt-in upload.
8. **Open play as the main PLAY button** (recommended), with private games one tap further,
   or open play as one mode among others.
9. **Open play details.** People on a court (recommended 6 to 8 with AI, at most 6 with
   people); the default rotation rule (recommended winners stay and split); whether games you
   are not in are skipped or watched by default (recommended skipped).

## How to use this file

- Fix section 1's findings in `docs/GAME_INTERFACE_UPDATE.md` before Stage 1 is built.
- Move an Open decision to `docs/NORTH_STAR.md` as Decided, with the date, when it is answered.
- When a phase's gate is read, write the number here and reorder what follows if it says so.
