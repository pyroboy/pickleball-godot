# Pixel Pickleball: Full Game Roadmap

Written 2026-11-26, cut down 2026-11-27. The road from Beta 1 to a full mobile game with other
people in it: the gate after each stage, what to measure, the risks, and a backlog of everything
that is not in the small game.

- Active V2 production and design sequence: [V2 Master Plan](GAME_INTERFACE_PLAN_V2.md#build-order-and-gates).
- Original Stage 1–5 implementation sequence: [Game Interface Update](GAME_INTERFACE_UPDATE.md).
- Rules and decisions: `docs/NORTH_STAR.md`.
- Look, performance and gameplay: `docs/ROADMAP.md`.
- The long first version of this file (review, comparisons with other games, the full open play
  design, spending table): `docs/archive/2026-11-27/`.

Comparisons with other games come from general knowledge up to mid-2026, not re-checked on the
web. Numbers marked "about" are estimates until the beta replaces them.

## Where the plan stands

Audit of 2026-11-27. One reviewer took nine roles in turn; the scores are judgements.

| View | Score | Main point |
|---|---|---|
| Game director | 6 | Right core, but 35 systems were designed before one stranger played |
| UX designer | 5 | Menus were planned well; the hard part to learn is inside the match |
| Economy designer | 4 | Nothing to buy yet, so no currency at launch |
| Producer | 3 | No sizes, no date, Beta 1 not on TestFlight |
| Tech lead | 6 | The small game is buildable; online is the hard part |
| Data analyst | 2 | Nothing measured; a friends-only beta cannot answer the return question |
| Growth lead | 6 | Open play sells; the share loop and the launch market are unclear |
| Pickleball player | 8 | Feels like the sport; rally scoring and the PUPR name need care |
| Legal and safety | 6 | The risky parts come later |

**Result:** of 35 systems, 18 stay for launch (most in a smaller form), 12 wait, 5 are cut or
merged. Three things are built before beta data: Beta 1 with a play log, the controls lesson and
the smallest open play court.

## Gates

A stage is finished when its gate is read, not when its code is done. Write the number in the
last column.

The stage numbers below refer to the original Stage 1–5 build. The [V2 milestones](GAME_INTERFACE_PLAN_V2.md#build-order-and-gates) describe the follow-up work, and the V2 phone beta supplies evidence for these release gates.

| Phase | Stage in the build plan | Gate | Read |
|---|---|---|---|
| 1. Beta 1 | Stage 1 | Before outside testers: three people watched playing with no help, Beta 1 run on the minimum iPhone. Then, on outside testers: day-1, day-7 and day-30 return read from the play log and set against the launch-ready marks (about 35%, 15%, 5%); match minutes and time to first serve known | |
| 2. Tests and a small court | Stage 2 | Testers finish Real speed games and choose it again; one short format takes under about 5 minutes and testers accept its scoring; more games in a sitting at open play than from the menu; the three checks done | |
| 3. The loop | Stage 3 | Progress survives a reinstall; PUPR is shown as provisional until it settles, and the number of games that takes is measured; testers can say who they play next | |
| 4. Reasons to return | Stage 4 | Day-7 return higher than in Phase 1; asked why they opened the game, testers name a goal | |
| 5. Launch | Stage 5 | Soft launch in Canada on iPhone: day 1, 7 and 30 near the launch-ready marks. Then the full launch in the United States and Canada | |
| 6. First update | One backlog item | Chosen by what players ask for; first income reading | |
| 7. Playing with people | Section below | Each step is used before the next is built | |

**Sample size:** with 20 friends, "a third came back" means 33% plus or minus about 21 points;
with 100 testers, about 9. Friends alone cannot pass or fail the Phase 1 gate.

**Comparison:** the median mobile game keeps about 3.4 to 3.9% of its players at day 7.
Launch-ready marks in soft-launch guides are about 35%, 15% and 5% at day 1, 7 and 30. Both
cover all game types and are rules of thumb; the sources are in the north star's Evidence table.

**Numbers to log from Beta 1** (local play log, sent with Send report; opt-in upload from
launch): day-1, day-7 and day-30 return, games in a sitting, share of matches finished, match minutes,
seconds from opening the app to the first serve, seconds from the end of one match to the first
serve of the next. Each session records its build number: a session that follows a TestFlight
update may have been prompted by the update, so read the return figure with and without those.

## Risks to retire early

1. **Real speed is not fun on touch.** Everything rated depends on it, and so does online:
   slow-motion aiming cannot exist with other people. Fallback: a short aim window.
2. **The iOS plugin route.** Game Center, iCloud, purchases and the rating prompt all need
   native plugins. Test the route once, early.
3. **AI partner quality.** With partners drawn at random, players will blame the game for a
   partner's play.
4. **Changing the line-up between games.** A rematch path exists for the same four players; a
   new four without the loading step is unchecked.
5. **Older iPhones.** In the phone data of 2026-11-25, 60 fps did not hold on an iPhone 15 Pro.
   A minimum phone is named and tested in Stage 1.
6. **No sizes and no date.** Give each stage a size in weeks and pick a launch month.
7. **One difficulty for every AI.** The same number also switches on the player's Easy-mode
   help. Regulars with different ratings need it split before PUPR (Stage 3).
8. **Learning the controls.** They are the first thing a new player meets, and the top worry of
   a 30-role review on 2026-11-27 (8 of 30). Stage 1 confirms which controls ship and watches
   three people play with no help.

## Playing with people (after launch)

The open play court is the model: it runs with any number of people, with labelled AI in the
other places, so there is no four-person queue to fill.

1. Friends' boards and shared replays (Game Center, no server).
2. Friends as guests: a friend's player card at your court, played by AI and labelled so.
3. A same Wi-Fi court: two to four phones, nothing rated.
4. Online courts by region and level, Rec first, then Rated. Needs Real speed, the two-copy
   delay test for ping limits, and servers.
5. Clubs and venue courts: a venue's court with its real members in the rack.

- **With strangers:** AI is always labelled AI; no free-text chat (preset calls, paddle tap, a
  "good partner" commend); report and block; someone who leaves mid-game is replaced by AI and
  takes the loss.
- **Netcode (from the north star, provisional):** each hit is one message and every phone draws
  the flight from the planned trajectory; each phone decides its own player's contacts. Rated
  under about 120 ms round trip, casual under about 200 ms; servers in Southeast Asia and the
  United States.

## Spending, when a store comes

- **Never:** paid loot boxes, paid power, coin stakes per match, energy timers, offers after a
  loss, prices that differ per player, paying to keep a streak, paying to open coins already
  earned, a monthly subscription, ads at launch.
- **Sell, in this order:** a supporter pack (looks, a badge, extras that never touch PUPR);
  cosmetics at a shown price; a season pass if decided, with a paid track that never expires;
  an optional founder pack; venue courts paid by venues; a bought currency last, if ever.
- **Currency:** none at launch. Coins arrive with the first store, once there are about 40
  things to buy.
- **Cosmetics sell only where they are seen:** the matchup screen, the winner's pose, shared
  replays, board rows.

## Backlog

Not in the small game. An item comes into the build plan one at a time, and only when its "back
when" is true. Fuller notes on each are in `docs/archive/2026-11-27/`.

| Item | Back when |
|---|---|
| **Gameplay work (each needs its own bench)** | |
| Styles as movesets, and Style of the week (decided to exist) | Gameplay v2; three styles first |
| Paddle types and ball speed factors | Gameplay v2 |
| AI skill in more than three steps | Courts by level need it |
| AI that reads your habits; a scouting line on the matchup | After styles |
| **After launch** | |
| Coins and a store | About 40 items exist |
| Capsule machine (decided: coins only, odds shown, no repeats) | With the store |
| More look slots: head, shoes, trail, titles, frames, poses, emotes | The store is used |
| Three daily quests, swap, weekly quest, days played | The one daily challenge is used |
| Scored drill tries and drill boards | Players ask to compete at drills |
| More boards: court, club, records, weekly, season | A server or a club exists |
| Weekly league | A server exists |
| A court template: surface, lines, signs and backdrop as data. Today the one court is built by hand in `scripts/environment/barangay_world.gd` | Before a second court or any venue court |
| More courts, the court picker, courts by level | A second court is built |
| Regulars who remember (records, rematches); standing at a court | Open play is the home screen |
| More rotation rules: four on four off, round-robin mixer, up and down the river | Open play is the most-used mode |
| Tournaments by skill bracket with a back draw; a named Tour | Most players finish the one tournament |
| Auto highlights, a saved library, rally file sharing, video export | The replay view is used |
| Hints between points; shot discovery pop-ups | The lessons are done |
| A creator's or club's name painted on a court sign | A creator or club asks |
| Other languages: the words are written in the code today, with no translation files | Before a push in a market that needs one |
| Seasons and a season pass | Steady players for eight weeks |
| Rule twist of the week; a daily point everyone plays | Weekly return is flat |
| **With people** | |
| Friends as guests, same Wi-Fi court, online courts, clubs, venue courts, chat | "Playing with people", in order |
| **Cut** | |
| Tokens, season stars, XP boosters, rested bonus | Not planned: extra meters with no clear gain |

## Open decisions

1. **Paid difficulty or a rated ladder.** The north star's recommended model sells Medium and
   Hard, but PUPR, the tournament and the online gate all need harder opponents. Recommended:
   nothing PUPR depends on is paid; a supporter pack instead.
2. **The short game.** Side-out to 7 or rally scoring to 7 (Stage 2's test decides).
3. **Launch market: decided 2026-11-27** (now in the north star). iPhone in the United States
   and Canada first, with Canada as the soft launch; the Philippines when Android exists.
4. **Launch month, hours a week, and a size for each stage.**
5. **The minimum iPhone** (named and tested in Stage 1).
6. **A cap on PUPR earned against AI,** for example 5.0, with more only from people.
7. **What opens when a player returns.** V2 tests the hero lobby with Court Board one tap away. Review the returning entry after partner and lineup checks. [V2 decisions](GAME_INTERFACE_PLAN_V2.md#decisions-to-review)

## How to use this file

- Build the V2 interface from the [V2 Master Plan](GAME_INTERFACE_PLAN_V2.md). Use this roadmap for release gates, risks and the backlog.
- When a decision is answered, move it to `docs/NORTH_STAR.md` as Decided, with the date.
- Before adding anything new, count: the launch holds 18 systems. Something comes in only if
  something else goes out or its "back when" is true.
