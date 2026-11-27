# Pixel Pickleball: North Star

Written 2026-11-26. This file is the product and business direction: who the game is for, how it
reaches them, how it earns, and what gets built after launch. The look, performance and gameplay
direction stays in `docs/ROADMAP.md`. Reel scripts and research are in `docs/marketing/`.

Each item is marked **Decided** (the developer said so), **Recommended** (proposed, not yet agreed)
or **Open** (needs an answer).

## The one line

**The pickleball game that plays like pickleball.** (Recommended)

A doubles pickleball game for iPhone, made by one developer, where real pickleball skill decides
the point: dinks, the kitchen, the two-bounce rule, shot choice at the net.

## Who it is for

1. **Pickleball players first.** (Recommended; supported by the friends test below)
2. Filipino viewers and pixel-art fans second: some reels are for them, the core message is not.
3. People who don't play pickleball come later, once the game teaches the rules in play.
4. **Launch market (Decided 2026-11-27):** the launch is aimed at iPhone players in the United
   States and Canada first, with Canada as the soft launch. The push in the Philippines waits
   for Android, which most players there use.

## Evidence so far

| Fact | Source |
|---|---|
| Friends played it, laughed because they were amazed, and found it easy to understand once they knew pickleball's rules | Developer, 2026-11-26 |
| Those friends agree to be filmed | Developer, 2026-11-26 |
| The two console pickleball games were reviewed as "a worse version of tennis"; mobile ones sit at 2 to 3 stars because of ads; no pickleball game has broken out | Web research, 2026-11-26 (critic reviews, small store samples) |
| Top complaints about the others: thin content, plays like tennis, poor hit detection, online missing, rules taught by text, cheating AI, ads | Same |
| Players' most repeated frustrations: mismatched levels and waiting at open play, unsolicited coaching, bangers, lobbers, partner problems, rating obsession, line-call arguments | Web research, 2026-11-26 (second-hand quotes; Reddit could not be opened) |
| Philippines: about 277 clubs and 18,000 federation players (Oct 2025); paddles cost ₱800 to ₱18,000 | Web research, 2026-11-26 |
| About 1 TikTok in 358 passes 100K views; views turn into installs at under 1%; posting volume is the best-supported lever | Vendor data and developer write-ups |
| Return rates: the median day-7 return across 11,600 mobile games is about 3.4 to 3.9%, and three quarters of games are under 3% by day 28. Launch-ready marks in soft-launch guides: day 1 at 35 to 50%, day 7 at 15 to 25%, day 30 at 5 to 15% | Web research, 2026-11-27 (GameAnalytics benchmarks through summaries; vendor guides; all game types, not sports alone) |
| United States: 19.8 million pickleball players in 2024 and 24.3 million in 2025; 7.48 million play eight or more times a year; ages 13 to 24 have the highest participation rate; the average age is just under 35 | Web research, 2026-11-27 (SFIA reports through news summaries) |
| Philippine phones: Android about 85 to 89%, iPhone about 11 to 14% | Web research, 2026-11-27 (StatCounter, mid-2026) |
| Tutorials raised play time by up to 29% in the most complex of three games tested with 45,000 players, and made no real difference in the two simpler ones | Web research, 2026-11-27 (Andersen and others, CHI 2012) |
| Placing a player takes about 12 games one against one and 46 in two teams of four, up to three times more in practice; the figure for two against two was not found | Web research, 2026-11-27 (Microsoft TrueSkill) |
| Roughly one player in a hundred pays in a typical mobile game; the figure varies by source and time window | Web research, 2026-11-27 (secondary sources) |

**Limits:** friends are kind. The stronger test is whether testers play again in week two without
being asked. No hook or plan here can promise a viral result.

## Principles

These hold for marketing, monetisation and every feature below.

1. **Skill decides.** No paid power, no hidden dice. (Decided: the developer's "justifiable
   skill" rule)
   - **Decided (2026-11-26): shots unlock by showing the skill,** through the shot's trial drill
     or by doing it well enough in matches (see Drills and shot unlocks). Basics (serve, drive,
     dink, drop, lob) are never locked.
   - **Recommended:** mastery comes from PERFECT hits, not from mere use, and gives badges and
     looks only, no accuracy bonus. Add a small, capped, visible timing bonus later only if
     testers want more reward; never sold, and equal for everyone in rated, tournament and guild
     play.
2. **Every claim is real.** Numbers come from the game's data; footage is real play; AI vs AI is
   said plainly. (Decided)
3. **A person plays.** The developer or friends on a phone, not a render. (Decided)
4. **Direct channels before the feed.** Clubs, group chats and creators with a build come before
   hoping a reel spreads. (Recommended)
5. **The beta decides what gets built next,** not the wish list. (Recommended)

## The campaign

| Phase | What happens | Pass mark |
|---|---|---|
| **1. Foundation** | Join the Apple Developer Program (US$99 a year). Open TestFlight. Same name and look on all four apps. Decide price and ads. Add a "share this rally" button. | A stranger can install the beta from one link |
| **2. Proof** | Film friends playing (two phones, sound on, no instructions, real reactions, their permission). Post three repeating series, about 12 posts in 4 weeks. | One series holds 70% or more "viewed vs swiped away" on Shorts, or one post does 10 times the median |
| **3. Beta with real players** | Friends first, then each friend's club or group chat. Builds to 10-20 small pickleball creators and coaches. Post testers' real clips. | 100+ outside testers; day-1, day-7 and day-30 return read from the play log and set against the launch-ready marks (about 35%, 15% and 5%) |
| **4. Launch** | A soft launch in Canada on iPhone to read day 1, 7 and 30, then the full launch: App Store pre-order page, pitch pickleball media, Apple featuring nomination, daily posts in launch week. | Soft launch near the launch-ready marks; the rest set after the beta numbers are in |

**Decided (2026-11-26):** buy the Apple Developer Program membership, put the game on TestFlight
and have others play it. Friends go in as external testers by public link (limit 10,000).

**Hooks to film first** (all grounded in what the game does):
- "I handed my friend my pickleball game. No instructions."
- "This is not a tennis game." (a dink exchange at the kitchen)
- "Tap when you'd swing." (the game's timing grade answers)
- "I built this AI. It beats me." (the developer's real score)

Later, once the rating exists: "What's your PUPR?" (a rating revealed after five placement
games, on a card to share).

No paid ads until a post has worked for free.

What the game's code and tools already give marketing (a clip recorder, a photo shoot, photo
mode with the logo, shot names, demos), and the few things to build for it, are listed in
`docs/GAME_INTERFACE_UPDATE.md`, section "Marketing in the code".

## How it earns

**Decided (developer, 2026-11-26):** the game will be monetised eventually. It does not have to
earn at launch.

**What "eventually" means for launch (Recommended):**
- Launch free, to grow the audience first.
- Decide before launch what will be paid later, and say it early ("the full game will be a
  one-time purchase later"). Players accept paying for new things; they punish a game that takes
  away what was free.
- So: anything free at launch stays free. Paid items are new content (harder difficulties, AI
  styles, tournaments, cosmetics) added after.
- Add the purchase code before launch even if nothing is sold yet, so turning it on later is an
  update, not a rebuild.

**Founder's items (developer's idea, 2026-11-26; details Recommended):**
- Everyone who plays before monetisation starts gets founder's items, free and for good: for
  example a founder's paddle, an outfit and a badge beside their name.
- Looks only, never an advantage. Never sold or given out afterwards, or the word "founder"
  means nothing.
- The launch build must record the first day played (saved on the phone and in iCloud, so it
  survives a reinstall). It cannot be worked out afterwards.
- It gives every reel a real reason to act: "Play now, keep the founder's paddle forever."
- Optional later: a paid founder's pack for early supporters who want to pay, also looks only.

**Email and redeem codes (developer's question, 2026-11-26; Recommended, Apple's rules to be
re-checked before building):**
- Email is optional, never required to play. Collect it on a simple sign-up page outside the
  game (launch news, Android news, founder updates). A required email adds a drop-off point and
  Apple's rules don't allow demanding personal data the app doesn't need.
- Collecting email needs a privacy policy, the App Store privacy label, and care under the
  Philippine Data Privacy Act.
- Founder status comes from the first day played, not from a code.
- No home-made redeem codes inside the iPhone app for paid content: Apple's rules forbid an
  app's own codes for unlocking. Use Apple's own promo codes for creators and giveaways.

**Coins and gems (developer's question, 2026-11-26; Recommended, Apple's and other countries'
rules to be re-checked before building):**
- Start with one currency: coins, earned by playing (matches, drills, daily challenges,
  trophies), spent on cosmetics only.
- Sell a few items directly for real money at a shown price instead of through a paid currency.
- The supporter unlock stays a plain one-time purchase; venue guilds pay real money directly.
- Founders may get a coin bonus when monetisation starts.
- Gems (a bought currency) only later, if the store works and players ask for faster ways to get
  things, and then: the real price shown beside every gem price; packs that match item prices,
  with no unusable remainder; never an advantage (no faster shot levels, no stamina refills); no
  loot boxes (random items must show odds and are restricted in several countries); bought
  currency never expires.
- Order: launch with no currency; first store with coins plus direct sales; gems last.

**The model, recommended, not yet decided:**

- Free to download, **no ads**.
- One purchase unlocks the full game (about US$2.99 to $4.99, lower in the Philippines, about ₱99
  to ₱149).
- Free part: complete matches on Easy, rally replays and sharing (sharing is marketing, it stays free).
- Paid part: Medium and Hard, the five AI styles, first-person camera, photo mode, later modes.
- Later: cosmetic packs, then sponsors once there are player numbers to show.
- Never: ads at launch, energy timers, loot boxes, paid power, a subscription.

**Honest expectation:** the first year is unlikely to be real income. Its value is an audience,
reviews and proof that people come back.

## After launch

The developer's stated plans (2026-11-26): tournaments, a store, progression. Recommended order
and rules:

| Step | Feature | Rule |
|---|---|---|
| Before launch | **PUPR skill rating** (2.0 to 8.0) in place of power levels | Moves with Real speed results only; Level unlocks things, never strength |
| Before launch | **Cups against AI and King of the Court** (decided) | Doubles throughout; harder each round; no server |
| After launch, if players return | **Store:** paddles, outfits, player looks, courts | Looks only. If paddles get stats, they are trade-offs, earnable by play, never better for money |
| After launch | **Ball spin effects** | Open: the developer earlier asked for a plain ball with no glow. A short pixel trail or spin marks on heavy spin, no glow, would respect that |
| Only if the game is growing | Weekly shared challenge, then online play | Largest cost and risk; servers to pay for |

## Badges

**Decided (developer, 2026-11-26): a badge system.** Details below are Recommended.

- Badges are earned for real pickleball skills and feats, never bought: a 20-dink rally, a clean
  third-shot drop, an Erne, a rally won on low stamina, a tournament won.
- Each has tiers (bronze, silver, gold) so there is always a next one in reach.
- Shot mastery shows as a badge on that shot.
- A player picks a few to show beside their name: in matches, on shared rallies, in a guild.
- Some badges bring a look (a paddle or trail style) that can only be earned.
- Founder's items include a founder's badge.
- The developer's picture (2026-11-26): like trophies. Show them on a trophy shelf in the game,
  and mirror them to Apple's Game Center achievements so they appear on the player's Apple
  profile and friends can compare.

## Player styles

The developer's idea (2026-11-26): style or character growth, like a fighting game where each
character has its own moveset. Details are Recommended; the decision is Open.

- Styles differ in kind, not in power: each has signature shots, a visible spread of strengths
  with real trade-offs, and its own look. A new or paid style is never stronger than a free one.
- Start from what exists: the five AI styles (All-Rounder, Power Attacker, Patient Dinker,
  Counterpuncher, Lob Tactician) and the named shot styles.
- Growth inside a style: playing it well unlocks its signature shots and its looks. This is where
  the shot unlock hierarchy lives.
- The game can read how someone plays and name it ("60% dinks: you play like a Patient Dinker").
  That is an identity to share and a hook for reels.
- Doubles adds team choice: your style plus your partner's.
- Cost: every moveset is new poses and balance testing. Start with three styles, one or two
  signature shots each, built as shot styles (differences from existing poses), not new pose sets.

**Stats and matchmaking (Recommended, 2026-11-26):**
- Record stats (timing rate, longest rally, win rate, shots used) describe the player and give
  no advantage.
- Attribute stats belong to a style, come from one fixed budget (more power means less touch),
  and are shown before a match. No attribute is bought or levelled above the budget.
- Stamina (developer's point, 2026-11-26: it affects move speed and power): keep it as a visible
  resource inside a match and as one of a style's attributes in the fixed budget. Do not let the
  stamina tank grow with level; that is power by time played.
- **Style of the week (decided with the capsule decision, 2026-11-26):** one style rotates free
  to try each week; it unlocks for good by playing it well or passing its trial. Moved to after
  launch on 2026-11-27, together with styles as movesets (see Game systems, Scope).
- Matchmaking uses PUPR only. Against AI it works offline: AI teams carry fixed
  ratings and the game offers opponents near the player's rating. Real players' most repeated
  complaint is mismatched levels, so "always a fair game" is a selling point.
- Matching against people comes with online play, and needs enough players to avoid long waits.

## Venue courts and guilds

The developer's long-term idea (2026-11-26). Details are Recommended.

**The idea:** a real venue gets a digital version of its court in the game. It pays a fee and
sends videos of its court to register a "guild": its court, name and players. AI does most of the
court building. At scale (the developer's picture: 1,000 courts) guilds run tournaments and groups.

**Rules**
- One game. The venue brands its court and its invitation ("Play our court in Pixel
  Pickleball"), never a separate app.
- Courts are built from a template (surface colours, lines, logos, banners, backdrop), filled in
  by AI from the venue's footage, then checked by a person before it goes live.
- Ask venues for a fixed shot list (court from each corner, the surface up close, logos, the
  surroundings), not free video: the result is more reliable.
- Proof that the sender runs the venue, and written permission for its name and logo, before a
  guild is registered.
- Network features serve playing (leaderboards, tournaments, groups), not booking or payments.

**Ladder**
1. One free pilot court at the venue where the developer's friends play. Ask for a poster with a
   QR code, a post and permission to film. Count installs and matches from that court.
2. Charge from the second or third venue, with the pilot's numbers. The price is untested.
3. At about 20 venues, decide on building the network: accounts, guild pages, court-versus-court.
4. Real-time online tournaments last: the most expensive work on the list.

**Needed along the way:** a court template (the one court is built by hand in code today), a
court picker, a record of which court each match was played on,
Android (most players at Philippine venues), accounts and a server for guilds.

**Open:** the word. Pickleball players say "club"; "guild" is a gamer's word. Test both.

## Keeping players

Added 2026-11-26 (Recommended). The aim is players who want to return, not players who can't
stop: no pressure tactics. Losing to a visible, fixable cause ("LATE") brings people back, so the
skill rule is already a retention feature.

**Five reasons players return**

| Reason | What to build |
|---|---|
| Getting better | The skill rating, plus progress stats: longest rally, PERFECT timing rate, fastest smash |
| A goal in reach | Tournaments and a ladder of AI teams, each beatable with a bit more skill |
| Something new today | A daily challenge: one short task ("win a 10-dink rally", "beat the lobbers") |
| Other people | Share a rally, compare ratings, a weekly challenge everyone plays |
| Collecting | Cosmetics earned by playing, not only bought |

**What matters more than features**
1. The first five minutes: a winnable first match that teaches the kitchen and two-bounce rules in
   play and ends with a clear "you improved" moment.
2. Short sessions: a quick match of a few minutes, to 7 or 11 points.
3. Fair difficulty: every loss has a cause the player can see.

**Beta versus launch:** none of this is needed for the first beta. Beta 1 is the game as it is
today, to learn whether players return for the core match. Add the rating in a later beta, using
what testers say. "Before launch" below means before the public App Store release.

**Build order**
1. Rating and progress stats (before launch).
2. Tournament ladder (before launch).
3. Daily challenge (soon after launch).
4. Rally sharing and rating comparison (with the launch build if possible; it also drives word of mouth).
5. Earnable cosmetics (when the store arrives).

**Measure:** the share of players who return after 1, 7 and 30 days, read from the play log on
outside testers (friends return more than strangers). Launch-ready marks in soft-launch guides
are about 35%, 15% and 5%; the median game is far lower, about 3.4 to 3.9% at day 7 (see
Evidence; all game types, not sports alone). Ask testers what made them open the game the
second time.

**Never:** streaks that punish a missed day, more than one notification a day, energy timers, or
anything that stops people playing when they want to.

## Game systems

Designed with the developer on 2026-11-26, simplified on 2026-11-27 after an audit counted 35
systems across the plans. This section keeps the decisions and rules only.

- Active UI and design sequence: [V2 Master Plan](GAME_INTERFACE_PLAN_V2.md). The [Game Interface Update](GAME_INTERFACE_UPDATE.md) records the original Stage 1–5 plan.
- Gates, risks and everything parked: `docs/FULL_GAME_ROADMAP.md`.
- The full text this section replaced: `docs/archive/2026-11-27/NORTH_STAR.md`.
- Design canvas (the earlier, larger plan; not redrawn):
  https://claude.ai/artifact/VF2qecwYidJjhgFcZe1yKY.

### Scope (Decided 2026-11-27)

- **The launch is the small game:** an open play court, a short game, Rec and Rated play, PUPR,
  Level, a short result screen, the Shot book with trials, about 15 badges, one tournament
  format, three look slots, one daily challenge, Friends and World boards, the controls and rule
  lessons, and saved progress.
- **Only three things are built before beta data:** Beta 1 with a play log, the controls
  lesson, and the smallest open play court.
- **Open play is the main way to play:** a court of AI regulars, a paddle rack and a partner
  drawn at random each game. V2 tests the hero lobby with Court Board one tap away. Review
  the returning-player landing after partner quality and lineup variety are checked. See
  the [V2 decisions](GAME_INTERFACE_PLAN_V2.md#decisions-to-review).
- **No currency at launch,** as "How it earns" already says: Level opens looks. Coins come with
  the first store.
- **Moved to after launch, still decided to exist:** the capsule machine and Style of the week.

### Decisions kept from 2026-11-26

- **PUPR runs from 2.0 to 8.0.**
- **Name (Decided 2026-11-27): PUPR is kept.** It is the game's own rating: it rates play in
  this game, not real-court players, and it has its own mascot and look (suggested: the court
  dog). The line under the name reads "The Pixel Pickleball rating system"; PUPR is a name, not
  initials. The name is kept in one place in the code and off the app's title and icon, so a
  fallback is one update away. It is marketed with "What's your PUPR?" once the rating exists, and never with DUPR's
  name. Before its first public use the developer searches the USPTO and IPOPHL registers,
  ideally with a trademark lawyer before launch. It is one letter from DUPR, so the risk that
  remains is a complaint to Apple or a takedown of a reel. Fallbacks if that happens: PIX
  rating, Pixel Rating (avoid "PPR", already used by a pickleball coaching body). Never claim a
  PUPR equals a DUPR or use DUPR's logo.
- **Shots unlock by showing the skill:** by passing the shot's trial drill, or by doing it well
  enough in matches (for example 20 clean roll dinks). Trials teach the shot and have unlimited
  tries. Scored tries and drill boards are parked.
- **Cups against AI and King of the Court at launch.** In the small game: one tournament format
  with the open play cast, and King of the Court as open play's challenge-court rule.
- **No paid gacha.**
- **Online Rated gates:** rule lessons (kitchen, two-bounce, scoring), a Real Speed qualifier
  (win once against Medium AI), five AI placement games and a minimum AI PUPR. The threshold
  needs AI beta calibration. Leave eligibility independent of shot unlocks, level, time played
  and purchases. Online itself comes after launch. See [V2 readiness](GAME_INTERFACE_PLAN_V2.md#offline-ceiling-and-online-readiness).

### Rules (Recommended)

| Mode | What the player gets | Counts for |
|---|---|---|
| Rec (Casual) | Aim slow motion, shot arc and landing preview, Reaction Hit Button, perfect-training accuracy, movement guide, stamina tips | Personal bests and badges |
| Rated (Real speed) | No slow motion or guides; the ball shadow and the timing grade only | PUPR, boards, the tournament, later online play |

Every Casual assist is already a setting. Turning aim slow motion off is not (the slider's
minimum is 1 s), so Real speed needs a change in `scripts/solo_aim_focus.gd`, tested with the
scripted human-seat run before any rated screen is built.

| | PUPR (skill) | Level (effort) |
|---|---|---|
| Moves | Rated results only, by surprise (beating stronger pairs gains more), score margin a little; doubles from team averages | Everything played; never goes down |
| Gives | Matching, boards, later online access | Looks; screens revealed over the first hour or two |

- **Rating:** starts after five placement games, "Unrated" until then, and is marked
  provisional until it settles: five games cannot place a doubles player with a drawn partner
  (see Evidence), so expect well over a dozen. AI regulars carry fixed
  PUPRs, set from an all-AI round robin, so rated play works offline. A confidence figure grows
  with games; the rating never drops for being away. One-time milestone rewards at 3.0, 3.5,
  4.0 and up, kept if the rating falls back.
- **Fair rating:** rated partners and opponents are drawn, not picked. Nothing PUPR depends on
  should be paid (open decision 1 in `docs/FULL_GAME_ROADMAP.md`).
- **Looks only:** nothing unlocked or bought makes a player stronger. The team colour always
  shows; the ball stays plain neon; the paddle's shape never changes. A free paddle tap for
  everyone, between points only; no taunts, no forward folds.
- **Daily:** one challenge, and the first win of the day gives double Level progress. No streak
  that resets.
- **Result screen:** one takeaway that names a visible cause, and the best rally.
- **New players:** the first match is the tutorial, controls first, then the rules (two-bounce,
  kitchen, dinking and score) and a winnable game. "I already play pickleball" gives the
  controls only. The rule lessons double as the online gate.
- **Red badges** only for real, actionable things, cleared when seen. The app icon badge only
  with notification opt-in.
- **App Store rating:** Apple's own prompt only, after a win, a badge or a level-up; never in
  the first session or after a loss. Needs a small iOS plugin.
- **Replays and data:** the last 10 rallies are kept today (`scripts/fx/photo_history.gd`).
  Testers send data through Send report, with a consent line; automatic upload only with
  opt-in, a privacy policy and the App Store privacy label. A player's rally in marketing needs
  that player's permission per clip.

## Android

**Decided:** only if the iPhone version succeeds.

- Godot exports to Android from the same project; the renderer is already the widely compatible
  one; every C++ function has a GDScript twin.
- Work needed: Android export and signing, an Android build of the C++ extension, screen shapes,
  and above all 60 fps on mid-range phones (untested).
- Google Play: US$25 once; a new personal account needs a closed test with 12 testers for 14 days.
- Until then, answer "Android?" in comments with: "iPhone first. Comment if you want Android so I
  can count."

## Known gaps

- **No online play.** Reviewers and players ask for it.
- **Amount of content.** One court and one mode invites "thin".
- **Rules for newcomers.** Non-players need the kitchen and two-bounce rules taught in play.
- **Contact gap.** The ball sits slightly off the paddle at contact in slow frames; keep contact
  out of slow motion in videos.
- **Saving progress.** Everything lives on the phone; levels, PUPR, trophies and coins need Game
  Center plus iCloud before progression goes live (Android later).
- **Age and children.** App Store age rating, no personal data from under-13s, care with the
  capsule machine and chat.
- **Accessibility.** Left-handed controls, colour-blind-safe team colours, text size, haptics.
- **Legal basics.** Privacy policy, terms of use, the PUPR trademark check, sound licences.
- **Support.** Restore purchases, a contact email, an FAQ, refunds.
- **Measuring.** No analytics yet for 1, 7 and 30 day returns.
- **Notifications.** At most one a day, opt-in, only for something real.
- **Events and seasons, name moderation, an end game for high PUPR, languages.**

## Open decisions

1. Launch month.
2. Price model: monetise eventually (decided). Still open: which paid items, when they switch
   on, and whether "no ads" is a promise.
3. What is free at launch and stays free forever.
4. Whether the developer appears on camera (face, or hands and voice).
5. Hours a week for marketing.
6. Ball spin effects: keep the plain ball, or allow a no-glow trail.
7. Ping limits for online play (provisional until the delay test).
8. Which ball speed factors to build (running, stamina, paddle type).
9. A fair-play gate for online (offered, not chosen for now).
10. "Guild" or "club" as the word.

## How to use this file

- Check a new feature or video against the Principles before starting it.
- Change a **Recommended** or **Open** item to **Decided** with the date when the developer answers.
- When evidence changes (beta numbers, post results), update the Evidence table first, then the plan.
