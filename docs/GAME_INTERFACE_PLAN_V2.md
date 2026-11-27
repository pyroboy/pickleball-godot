# Pixel Pickleball V2 Master Plan

27 November 2026 · Follow-up to the completed Stage 5 integration

Make **Play** the obvious first tap. After one short game, a player should understand what they earned, where to equip it, and how to start earning PUPR. The existing court, lessons, results, stats and cosmetics are the foundation. V2 makes them feel like one game.

[Plan and design map](#plan-and-design-map) · [Navigation map](#navigation-map) · [Next beta](#next-beta) · [Open decisions](#decisions-to-review) · [Build order](#build-order-and-gates)

**Decisions from the developer.** Home has one large Play button, a centered player pose, a Profile header and visible side shortcuts. Pose Editor belongs under Settings in beta builds. Future Online Rated requires completed rules, a Real Speed win, five AI placements and a minimum AI PUPR. After placements, show estimated rating gains and losses before play. If a player misses the online threshold, offer a short drill based on the strongest supported miss. Decide how AI and Online PUPR appear on the profile after the AI beta. Build 172 is the reference for the developer's phone experience.

## Plan and design map

| Reference | What it decides |
| --- | --- |
| [North Star](NORTH_STAR.md) | Product rules, skill fairness, launch scope and economy boundaries. |
| [Full Game Roadmap](FULL_GAME_ROADMAP.md) and [Gameplay and Art Roadmap](ROADMAP.md) | Release evidence, platform and multiplayer gates, gameplay changes and on-device performance. |
| This master plan | V2 build order, milestone acceptance, what is built and open decisions. |
| [Screen Plan](SCREEN_PLAN.md) and [HTML gallery](v2_screens_mockup.html) | Screen behavior, navigation, timing, data visualization and a clickable review of 38 artboards with sample data. |
| [UI Components and Assets](UI_UX_COMPONENTS_AND_ASSETS.md) | Visual system, phone layouts, 2.5D staging, icon and cosmetic production, states and motion. |
| [Shot Tree](SHOT_TREE_PLAN_V2.md) and [Courts and Match Setup](COURTS_AND_MATCH_SETUP_PLAN.md) | Training, shot mastery, bot selection, court progression and Matchup behavior. |
| [Interface Update v1](GAME_INTERFACE_UPDATE.md) | Original Stage 1–5 build plan and the baseline for comparing V2 work. |

**Design status.** The Home layout, main routes, shared component direction and primary screens are ready for wireframe review. The gallery demonstrates interactions for equipment, rating history, score timelines, training and the later Shop. The first production art review still needs the actual equipped rig, the court crop, readable icon silhouettes, the first reward and safe-area checks on a phone. Human matchmaking, reconnect, and restore still need platform-specific designs and recorded behavior.

### How the systems link

| Player journey | Dependency and sign-off |
| --- | --- |
| **Home → Guided Casual → Result → Equip → next Matchup** | Milestones 1–2. Start play in one tap. Show one cue at a useful moment. A completed loss still earns XP and can earn the first paddle. Equip uses the same item on Home and in the next match. [Home lobby](SCREEN_PLAN.md#home-lobby) · [Art and component review](UI_UX_COMPONENTS_AND_ASSETS.md#production-sequence-and-sign-off) |
| **Play → AI Rated → stakes → Result → Profile → Match History** | Milestone 2 saves one result per match. Keep the lineup, score, placement or before-and-after rating, and Level XP under the same ID. The history UI can ship once those records agree with Result and the rating chart. Its current build slot is milestone 3. [Data visualization plan](SCREEN_PLAN.md#data-visualization-by-player-question) |
| **Result or Practice → Shot Viewer → Auto Feed → back to the source** | Milestone 2a proves one shot and a real return path. Milestone 3a expands the tree. Link accepted swing timing to the actual shot before offering shot-specific timing advice. Test optional Shot XP after the free learning loop and preserve a common Rated moveset. [Shot Tree plan](SHOT_TREE_PLAN_V2.md#build-order-and-phone-gates) |
| **Court Board or Custom Match → lineup and court → Matchup** | Polish the existing board in milestone 3. Milestone 3b pilots bot seats and the live face-off. The court template and a playable second venue precede full court selection and Level unlocks. [Courts and Match Setup](COURTS_AND_MATCH_SETUP_PLAN.md#build-order-and-player-checks) |
| **Profile → Online Readiness → missing step → human play** | Milestone 3 validates the AI qualifier and drill recommendation. Milestone 4 follows the roadmap from platform features to human Rec and then Rated. Keep rating source in the data and defer the AI versus Online Profile presentation until the AI beta. [Multiplayer sequence](FULL_GAME_ROADMAP.md#playing-with-people-after-launch) |
| **Level → Locker; later Shop → buy → equip** | Launch with Level and earnable cosmetics. Grow the outfit and paddle assortment after proving equip. Open the coin shop after launch when the catalog and return evidence support it. Friends and World boards need verified platform data. [Shop and currency](UI_UX_COMPONENTS_AND_ASSETS.md#store-coins-and-tokens) · [Release gates](FULL_GAME_ROADMAP.md#gates) |

## What v1 delivered

The implementation baseline is `swarm/integration` at `857facd`, tagged `swarm/stage-5`. The `main` checkout at `a7fd6e6` still has the older title. The integration presets and `BuildInfo` report build 31. The installed build 172 has yet to be tied to a source revision. The route and behavior findings below apply to the Stage 5 integration. See the [v1 interface plan](GAME_INTERFACE_UPDATE.md), [North Star](NORTH_STAR.md), [full game roadmap](FULL_GAME_ROADMAP.md) and [gameplay and art roadmap](ROADMAP.md). The integration's `docs/swarm/REPORT.md` and `docs/swarm/HANDOFF.md` track its automated checks, device checks and release work.

| Roadmap stage | Implemented in Stage 5 | What remains |
| --- | --- | --- |
| 1 · Beta and learnability | Menu rows, founder record, play log, report export, interactive controls lesson and practice. | The first-launch acquisition question precedes the lesson. Give the first serve priority. Validate touch, phone layout, report export and observed first play. |
| 2 · Real Speed and open play | Real Speed, short-window option, two short formats, named AI regulars, rotating lineups, court board and matchup. | Choose the short format from match length and player feedback. Check Real Speed fun and AI partner quality with people. Surface AI Rated before the player has to understand the rack. |
| 3 · PUPR, results and saves | Rated assist rules, five placements, provisional PUPR through game 19, a trend of the last 20 saved rating values, local profile and backup, result screen, Level and You. | Add expected win and loss movement after placement and define the AI ceiling. Match History and its links from the trend need saved match snapshots. Private Singles and Doubles feed stats and XP, while the rich reward result is wired through Open Play and Cup. Cloud restore waits on the iOS bridge. |
| 4 · Reasons to return | Daily challenge, first-win bonus, badges, Shot Book and trials, Locker, Cup and King of the Court. | Surface what is available and what it earns. All eligible modes use the same XP formula today. Locker has character, paddle and profile accent. Shot locking is off by default. |
| 5 · Launch UX and platform | First-match rule lessons, name and look, replay controls, local opt-in play record, accessibility options and iOS bridge interfaces. | Phone and tester gates, real Game Center and iCloud behavior, sharing and launch validation. Gameplay roadmap's 60 fps target still needs an on-device pass. |
| After launch · Play with people | Offline systems can support a readiness path. | A persisted qualification checklist and a minimum AI PUPR gate, human matchmaking and placement, authoritative outcomes, and Online Rated. Follow the roadmap's Rec-first multiplayer sequence. |

**Verified routes with court home off.** Tap the player card → **You** → **Locker** or **Shot Book**. Tap **Open play** → **Rated** or **Tournament**. Tap **PLAY DOUBLES** for a private AI game. With court home on, the board exposes **Play · You · Locker** and the board's You screen drops its Locker link because the tab is present. `interface.court_home` defaults to `false`. Their labels, hierarchy and context make the routes easy to miss. The phone title shows Pose Studio on non-beta builds, and Pause has its own entry. Main menu, home routing, Open Play and progression suites passed 1,332 headless checks on the Mac. UI suites reported resource cleanup diagnostics at exit. These checks cover code paths and simulated sizes. Build 172, physical touch and first-time discovery still need direct checks.

## Main menu and first session

Place **Profile** and its portrait, Level and AI PUPR or placement at top left. Put **Court** and **Settings** at top right. Flank the equipped player with **Locker / Practice** on the left and **Today / Court Board** on the right when available. Dock one contextual goal above the large **Play** button. Keep **Cup** in Play and **Shot Tree** in Practice, with shortcuts from Profile and Result. Keep Locker reachable from Profile. See the [Home lobby layout](SCREEN_PLAN.md#home-lobby) and [clickable mockup](v2_screens_mockup.html#home).

Move Pose Editor into **Settings → Developer tools → Pose Editor** in beta builds. Both Home and Pause open the same Settings route. Remove the direct Pose Studio buttons from player menus. Apply the beta gate at the editor entry point as well as in Settings. Exclude developer sessions from PUPR, XP and daily progress.

Reuse the Barangay Court and the equipped player rig in a ready pose. Keep the face, paddle, and shoes visible between the rails. Use lime for Play, gold for the next unlock, and a readable sans for explanations. Give the Play button a clear press response and an earned cosmetic one distinct reveal. Keep one primary action in thumb reach at the 375 × 667 pt layout, with at least 44 pt tap targets and clear safe areas.

| Player state | Where Play goes | What follows |
| --- | --- | --- |
| Fresh install | **Play your first game**, a short guided Casual match. **Skip guidance** starts Casual. | Coach move, hit, aim and serve when each skill is needed. Offer rules during safe breaks and from Practice. Show XP and the next cosmetic in the first result. Name and look follow as a skippable invitation. Ask where the player heard about the game and offer opt-in analytics after play, with independent dismissal. |
| First match complete | **Play** opens a compact mode chooser with **Casual** and **AI Rated**. Preselect Casual and show one recommendation to try Real Speed. | Explain AI Rated in a line. Draw the lineup and show the matchup before confirming. Keep Casual reachable without detouring through the rating path. |
| Returning player | **Play** opens the chooser with the last mode selected. | One tap to the matchup. Show the next PUPR step or next unlock on Home. **Play again** on Result returns to the same mode, with a fresh matchup when applicable. |

For the first beta, put the recommendation above the big Play button and keep its label stable after the first session. Reuse the current lesson prompts. Persist completion and skip states independently of the optional name and look. Allow returning players to replay any lesson from Practice. Reveal Online in the Play chooser when it is playable. Before that, a compact **Online readiness** card under AI Rated or Profile can show the current requirements and the next action, with clear wording that says when Online is unavailable.

## Navigation map

Home owns the choice of destination. Matchup owns the decision to start a specific match. Keep **Open Play** as the default match flow through shared lineups and court rotation. **Court Board** gives players who enjoy the rack and the regulars a direct place to see them. It lives under Play in V2.

```text
Home
├─ Play
│  ├─ First visit → Guided Casual → Result
│  └─ Returning → Play chooser
│     ├─ Casual / AI Rated → Matchup face-off → Ready → Match → Result
│     ├─ Court Board → Split / Challenge rule → Matchup
│     │  └─ Change court → Courts · when a second court is ready
│     ├─ Cup → Bracket → Matchup → Result → Bracket
│     ├─ Custom Match → Format / Court / Bot seats → Matchup
│     ├─ Current court → Courts · when a second court is ready
│     └─ Today → Daily challenge and first-win progress
├─ Profile → AI PUPR, Level, stats and next step
│  ├─ PUPR trend / Match History → selected match → View Stats when available
│  ├─ Locker → Character / Paddle / Profile accent → Equip
│  │  └─ Outfit → preview and equip · when separately equipable
│  ├─ Shot Tree → same tree and viewer as Practice
│  ├─ Badges → Badge detail
│  ├─ Edit Profile → Name and starter look
│  ├─ Online readiness → Missing step → Rule lesson / Drill / AI Rated
│  └─ Leaderboards → Friends / World · when platform service is live
├─ Locker → same Locker as Profile
├─ Practice
│  ├─ Shot Tree → Shot Viewer → Watch / Try It / Start Trial
│  │  └─ Try It → Auto Feed or Manual → Done → Shot Viewer
│  └─ Controls / Rules / Drills
├─ Today / Court Board · right-rail shortcuts when available
├─ Court → Courts · top-right utility when the picker is ready
└─ Settings → Controls / Video / Audio / Accessibility / About
   └─ Developer tools → Send Report / Pose Editor · beta only

Match → Pause → Resume / Settings / Leave
Result → Play Again / Home / Equip / Practise / Watch Replay
Custom Result → Rematch same setup / Edit setup
Venue unlock → View Court → Court detail
Result → Shot Progress → How to use → specific Shot Viewer
Pause and Result → Replay viewer → Save / Share when available
```

| Player intent | Exact route and tap budget |
| --- | --- |
| Start playing on a fresh install | **Play your first game** opens Guided Casual in one tap. Skip guidance is available in the guided flow. Profile, Locker and Practice are available from the start. |
| Play another Casual or AI Rated match | **Home → Play → mode card → Ready**. Two taps reach stakes, three confirm entry. Emphasize the last mode played. Either mode card opens its matchup directly. |
| Find stats or change a look | **Home → Profile** or **Home → Locker** in one tap. **Home → Profile → Locker** in two taps. **Result → Equip** opens the same Locker focused on the new item. |
| Learn a rule or a shot | **Home → Practice → Rules → lesson** or **Home → Practice → Shot Tree → shot**. Profile also reaches the tree. **How to use** on Result opens the shot's viewer in one tap. A readiness drill recommendation opens the relevant practice preset in one tap. |
| Find the court regulars or a competition | **Home → Play → Court Board** or **Home → Play → Cup** in two taps. A player coming from the board can still open Cup there. |
| Choose teammates, opponents or a court | **Home → Play → Custom Match** opens the lineup and court setup in two taps. The **Current court** row under Play opens the same court picker once a second venue is playable. Rated draws the lineup. |
| Change settings or leave safely | **Home → Settings** or **Pause → Settings**. Back closes the current sheet or pops one screen. Leaving an active rated match after the first serve shows the loss consequence and asks for confirmation. |

Every screen title should match its entry label. Use **Profile**, **Locker**, **Casual**, **AI Rated**, **Court Board**, and **Cup** consistently. Each nested screen shows a visible Back label. Back from a matchup returns to its source with mode and choices intact. Back from a child of Profile or Result restores that screen and its scroll position. Back in a match opens Pause. Pause → Settings → Back returns to Pause. A completed Cup round returns to the bracket with the next round in view. **Play Again** keeps the current mode and shows the new matchup when the lineup changes. A loading failure keeps the selected mode and shows **Retry** and **Back** in place.

## Screen design brief

The [UI components and asset plan](UI_UX_COMPONENTS_AND_ASSETS.md) specifies control placement, component states, the 2.5D scenes, the outfit and paddle backlog, and the release gates for the shop, wallet and leaderboards. The [Shot Tree plan](SHOT_TREE_PLAN_V2.md) covers branches, viewer, feeds and spendable Shot XP. The [courts and match setup plan](COURTS_AND_MATCH_SETUP_PLAN.md) covers the court picker, bot selection, play styles and [pregame face-off](COURTS_AND_MATCH_SETUP_PLAN.md#pregame-face-off-and-loading-screen).

### Visual direction

- **Home.** Stage a full-body hero pose between two narrow shortcut rails. Keep Profile and Court and Settings on calm dark surfaces. Keep the lime Play button 56–64 pt tall in the bottom dock with one next step. Fit the visible destinations on a 375 × 667 pt screen without scrolling. Check the pose, top bar and buttons with longer names and larger type.
- **Play and Profile.** Give each root screen one thing to look at first. Play leads with mode and who you play. Profile leads with the equipped portrait and a clear PUPR or placement state. Separate PUPR and Level with their names, units and state. Keep the court context and player names visible on matchups. Use pixel art or the player's actual preview to show what a Locker item changes.
- **Shared UI.** Extend `game_ui_theme.gd` with reusable screen headers, action docks, mode cards, stat rows and empty states. Use pixel type for short headings and readable sans for copy and numbers. Start with 16 pt page gutters, 8 pt between related items and 16–24 pt between groups. Put a clear label beside every meaningful icon. Reserve lime for the primary action, gold for earned progress, sky for information, and coral for warnings. Pair colors with words or symbols and check contrast over the final art.
- **Motion and sound.** Prototype a quick button press, the paddle dropping into the rack, and one short XP fill or equip reveal. Keep moving court details subtle. Make the result reveal advanceable with one tap and respect reduced motion and haptics preferences. Use a static court image if the animated menu compromises the phone's load or frame budget.
- **Design against real states.** Give each screen an obvious action and legible content with large text, one-handed reach, safe areas and left-handed controls. Design selected, pressed, focused, loading, empty, locked, offline and retry states where applicable. Keep locked items readable and state the exact unlock condition. Avoid dead-end placeholders on Home. The first design review should use actual portraits, long names and empty saves on the smallest supported layout.

### Offline, beta and launch screens

Statuses refer to the Stage 5 integration. **Built** means a route or screen exists in source. **Partial** means the destination, contract or platform-dependent behavior still needs work. **New** means V2 adds the screen or view.

| Screen | Status | First thing the player sees and what they can do |
| --- | --- | --- |
| Home | Built · redesign | Equipped hero pose at center, Profile and stats at top left, Court and Settings at top right, and labeled rails for Locker, Practice, Today and Court Board. Use a welcome, placement or next-unlock state above the docked **Play** action. |
| Play chooser | New | Two clear cards. **Casual · vs AI · assists on** and **AI Rated · vs AI · Real Speed · counts for PUPR**. Tap either to see the matchup. Surface Court Board, Cup, Custom Match and Today below the cards. |
| Guided first match and lesson picker | Partial | Reuse the controls and rule lessons. Add guided entry, skip and resume. The picker groups Controls, Rules and Drills, marks completed lessons, and opens one lesson at a time. |
| Court Board and King of the Court | Built · resurface | **Your next game** above the full rack, with AI labels on regulars. Use **Join next game** and a short explanation of Split or Challenge. Show reign and personal best when Challenge is active. |
| Custom Match | Partial | Combine private Singles and Doubles. Choose named AI partners and opponents or use Auto. Choose an available court when the picker ships. Put difficulty, styles and Casual assists under Options, then **See matchup**. Label the mode Casual and show completion XP. |
| Matchup face-off | Partial | Stage the two sides facing inward across the net using the game's 2.5D art. Keep partner, opponents and mode readable, with finish XP, placement or rating estimates and one eligible daily challenge. Preload on this screen, show actual loading state, and dock **Ready** once the court is ready. Provide Back, retry and a still fallback. |
| Match HUD and Pause | Built · refine | Give the ball, score and serve cue priority. Pause leads with **Resume** and offers Settings, replay and Leave. Put rated leave consequences in the confirmation. |
| Result, reward reveal and result card | Partial | Score and outcome first, then rating or placement, XP and the next unlock. Use **Play Again** for ordinary matches or **View bracket** for Cup. Offer **Equip**, **Practise** and **Watch Replay** when relevant. Private matches receive the shared result flow. |
| Profile, Stats and edit | Built · redesign | Portrait, PUPR, Level and the next action. Show the rating trend by rated match with a **Match History** link. Show wins, games and timing before detailed misses. New saves show what the next finished match will unlock. Let the player edit their name and starter look from Profile. |
| Match History | New | Filter **All / AI Rated / Casual**. Selecting a match shows its score, stakes or placement outcome, Level XP and Stats when recorded. A linked rating point and history record share the same match ID. |
| Locker and Equip | Built · redesign | Full player and paddle preview with Character, Paddle and Profile Accent selectors. Show owned, equipped and locked states. **Equip** updates the preview and next matchup. Keep focus on a newly earned item when entered from Result. |
| Shot Tree, Shot Viewer and Trial | Partial | Reuse Shot Book as the List view and add a visual tree. Open a node for shot conditions, inputs and a demo at normal or slow speed where verified. Dock **Try It** for Auto Feed or Manual practice. **Start Trial** and the proposed **Unlock Early** live in the viewer's progress card. |
| Badges and badge detail | Partial | Show earned and next badges under Profile. A badge detail explains what earned it or the exact next target. Use a detail sheet for the first version. |
| Cup and bracket | Built · resurface | Next opponent and round above the bracket. **Start Cup** or **Play next round** opens its matchup. Show the medal and final placing on completion. |
| Today | Partial | Surface the existing daily challenge and first-win bonus from Play. Show objective, eligible modes, progress and XP. Use a card or sheet with **Play eligible match** and an automatic completion state. |
| Online readiness | New | Show rules, qualifying win, five placements and the target AI PUPR, with one action for the next missing step. A player below the rating threshold sees a short suggested drill. Keep the beta copy explicit about Online availability. |
| Replay viewer and sharing | Partial | Offer **Watch best rally** from Result and the existing rally list from replay tools. Explain save status, provide clean 9:16 playback, and return to the originating screen. Enable Share with the verified platform bridge. |
| Settings, accessibility and About | Built · refine | Group controls, video, audio and accessibility. Add a guidance preference and a quick visual preview for handedness and team colors. Put replayable lessons under Practice and privacy, support and save status under About. |
| Beta developer tools | Partial | Show **Send Report** with included data and explicit consent. Put **Pose Editor** here behind the beta gate. Both Home and Pause use the same Settings route. |
| Save recovery and restore | Partial | Open via **Settings → About → Saved Progress**. Show local/cloud status, last known sync and a guided restore or retry with clear save provenance when iCloud is ready. |
| Friends and World leaderboards | Partial | Open via Profile when the service works. Show rank scope and the player's own row, with sign-in, offline, empty and retry states. Explain which rating is shown when that presentation is decided. |

### Future navigation and screens

These routes reserve a place for the roadmap's later systems. Each screen is exposed when its feature is ready and its existing roadmap gate is met. The earlier Train, Compete and Hub artboards map to Practice, Play and Home. Court browsing grows out of Court Board. Add links within the applicable destination before considering another Home shortcut.

| Future screen | Route | What the screen needs |
| --- | --- | --- |
| Play with Friends and room | **Play → Play with Friends** | Start with AI friend guests, clearly labeled, then add local Wi-Fi host and join. Room shows seats, connection status and Ready. Include invalid invite, full room and lost-host states. |
| Online and queue | **Play → Online → Online Casual / Online Rated** | Ship Casual first. Show region or connection quality, current search state and Cancel. Rated routes ineligible players to the exact missing requirement. Match found opens the human matchup. Handle cancel, timeout and dropped queue. |
| Reconnect and online result | **Online match → Reconnect / Result** | Give reconnect time and status. On Result show whether the rating outcome is confirmed, pending or a forfeit and offer a safe return to Online. Put commend, report and block on the relevant player row. |
| Court picker and unlocks | **Play → Current court → Courts**, also from Court Board, Custom Match and Practice | Add after a second court exists. Preview the venue and see its Level requirement or select it. Keep the first court available and use only approved venues for AI Rated. |
| Clubs and venue courts | **Play → Court Board → Courts → club or venue** | Identify club and venue, show membership or guest state, and offer an available next match. Follow the venue pilot after the second court and picker work. |
| Skill cups, Tour and weekly league | **Play → Cup → Events** | Entry requirements, schedule, bracket or standings, next match and completed results. Place ranked and seasonal boards under the corresponding Profile leaderboard filter. |
| Expanded challenges and rule events | **Play → Today → Challenges** | Show daily and weekly progress, eligible modes, finish reward and any rule twist. One entry per goal. Add swap or a shared daily point when the current single challenge proves useful. |
| Styles, drill scoring and discovery | **Practice → Shot Tree / Drills**, **Play → Style of the week** | Teach a style or shot, show record and trial target when relevant, and offer one drill or match action. Add stance or paddle gameplay choices only with the gameplay roadmap's balancing work. |
| Saved replays and export | **Profile → Replays** and **Result → Watch Replay** | Browse saved rallies, preview the chosen clip, and export or share with clear progress and failure states. |
| Cosmetic shop, expanded looks and capsule machine | **Locker → Shop** | Show owned/equipped state, exact price or earn requirement, currency balance and purchase receipt. If capsules ship, show odds and remaining outcomes before spending. Keep unlock and equip reachable from the same Locker, including future clothing, poses and other slots. |
| Season rewards and supporter offers | **Play → Today → Season**, **Locker → Shop → Supporter** | Describe what each track grants, how progress is earned, and what is claimable. Put purchase restore in Settings. |
| Language and notification preferences | **Settings → Preferences** | Expose language selection when translations ship. Provide a preview and opt-in for supported notifications when there is a recurring event worth announcing. |

## Onboarding and coaching

The first visit teaches play in context. The player sees the court and can start, skip guidance or open another destination. Coach prompts appear at the control or dead-ball moment where the player can act. Give the player one instruction at a time and advance when the action succeeds.

| Trigger | Prompt or action | When it clears and where it can be replayed |
| --- | --- | --- |
| First controllable moment on court | **Move the stick to get behind the ball.** Highlight the movement control briefly. | Clear on useful input. Repeat once if the player stops, or leave it in the Controls lesson. |
| First reachable ball or a safe practice feed | **Tap Hit as the ball reaches you.** Highlight Hit and use the existing timing feedback. | Clear after the attempt succeeds. After repeated misses, cue the next safe attempt with one shorter instruction and offer a way to continue. |
| First setup that gives the player time to aim | Introduce the current touch aim gesture with a short directional cue. Use the control words selected for the build. | Clear once aim is used. Provide the full gesture demo in Controls so the first game can continue without mastery. |
| First player serve, before the serve starts | Show the serve input and diagonal box. **Aim across the net, then serve.** | Clear on serve. Allow a fresh cue after a failed attempt during the dead ball. |
| First relevant rules moment | Teach two-bounce after the first relevant point or fault. Teach kitchen after a kitchen situation. Explain scoring at a natural score call. | Present between points. Save progress by rule. Skipping guidance leaves incomplete rule lessons available from Practice and readiness. |
| First completed match | Reveal score, XP and the first unlock. When a paddle opens, **Equip Walnut paddle** links directly to it. | One guided interaction, dismissible. Reopen from Locker later. |
| First visit to AI Rated | Explain **Real Speed** in one line and show **Placement 1 of 5** before Ready. | Remember that the player has seen the intro. Keep placement count and rating terms available on Profile and Matchup. |
| Fifth AI placement completes | Show the first visible provisional PUPR and what changes it. | Show once on Result. The rating explainer remains available on Profile. |
| First match yields useful shot progress | Show one recognized shot in Result with **How to use**. | Open the viewer for that shot. Return to the same Result without replaying the reward. Introduce spending only when an eligible shot and balance exist. |
| Player misses the future online threshold | Offer one supported drill based on the most frequent actionable miss from recent rated matches. **Try the return drill** links to that drill. | Keep the recommendation on readiness and relevant results. Return to the same readiness or Result screen. Fall back to the next qualifying match when there is too little evidence. |
| New feature becomes actionable | Give a one-line cue at its destination, such as **Your new paddle is in Locker** or **Your next Cup game is ready**. | Mark it seen once the player opens the destination. Keep the main menu free of recurring tutorials. |

**Timing rules.** Use one coach prompt at a time. Prioritize current input guidance and rule feedback over feature discovery. Keep live play responsive and leave Hit, the stick, score, serve cue and ball visible. After onboarding, offer at most one optional coaching cue per Casual match during a dead ball and only when the player has guidance on. Give a longer explanation on Result or in Practice if the dead-ball window closes. Keep AI Rated free of instructional overlays once Ready starts the match. Move rated feedback to Result or Practice. Suppress repeated cues once mastered or dismissed. Persist completed steps independently from skipped prompts, and resume onboarding at the next safe unfinished step after interruption. Completing an eligible rule lesson earns readiness credit. Player-facing XP, rating deltas, goals and daily progress stay outside the match.

## PUPR, stakes and rewards

PUPR is the game's skill rating. XP fills a Level bar and advances cosmetic unlocks. Use both existing systems. The North Star's launch economy stays at one earned progression track, with coins when a store exists. Use the [beta decisions](#beta-decisions) for proposed reward amounts and rating thresholds.

| Mode | What players get | PUPR |
| --- | --- | --- |
| Casual · vs AI | Slow-motion aiming, guides and other Casual assists according to the player's settings | — |
| AI Rated · vs AI | Real Speed, fixed rated assist rules, drawn lineups | Moves with wins and losses up to the AI ceiling |
| Online Rated · vs people, later | Real Speed and human matchmaking | Moves with human results under the online rating rules |

Award XP for every completed match in those modes, including losses, plus an eligible win bonus. Apply the existing first-win bonus once daily and tune the existing Daily Challenge against the new scale. Test awarding the existing Walnut paddle on the first full match finish, including a loss. Preserve ownership for players who already opened it through Level. Compare the new pace with today's 40 base XP, 4 per point, 20 for a win and a 100 XP daily bonus. Practice and repeatable lessons keep their trial and shot-unlock rewards. Reward the first guided match once when its full match ends. Show the equipped paddle in the next matchup.

Give the player something on three timescales. **This game** shows a quick XP reveal. **This session** lands a paddle they can equip, then shows the next Level unlock. **Over the week** placements, skill badges and daily challenges give them goals to return to. When the cosmetic shop has a real assortment, test earned coins with clear purchase prices and an early item players can afford.

**Before a match.** Reuse `matchup_card.gd` for a pregame face-off that shows the actual lineup and court while the match preloads. Keep names and stakes in flat UI below the 2.5D scene, with **Ready** fixed at the bottom. Casual shows **Finish +40 XP**, available bonuses and today's eligible challenge. AI Rated shows **Placement 3 of 5** until placement ends. Afterward show estimates from the drawn teams and the same rating function used to settle the match, for example **Win +0.07 to +0.08 · Loss −0.06 to −0.07**, based on legal score margins. Put the current rating and AI ceiling in a short line. When a win cannot raise PUPR above the ceiling, show that clearly and still advertise XP. Freeze the lineup, rules and stakes for the confirmed matchup. When Online ships, show estimates after the matchmaker locks the lineup.

**During a match.** Keep XP, PUPR deltas and daily tasks off the live HUD. Keep the score, serve cues and existing match feedback. A compact Rated label at match entry identifies the active rules. Challenge completion can wait for Results.

**After a match.** Start with the score and actual PUPR change or placement progress. Reveal XP, the next unlock and any new item in one short sequence with a skip. Credit bonuses automatically and show where they came from. Offer **Play Again** or **View bracket** first, **Home** second and **Equip** when there is something new. Keep one coaching tip grounded in the match. Make results consistent for Casual, AI Rated, Custom Match and Cup, with mode-appropriate actions and Cup results preserved. Return from Locker, replay or a trial to the screen the player came from.

**Shot progression pilot.** Use the result's existing shot stats for a featured-shot card with **How to use**. If the Shot XP experiment passes, animate the per-shot contribution to a separate spendable balance. Players can use that balance to learn an eligible shot early. Free trial and match mastery unlocks remain available, and Rated players use the same moveset. Test the [Shot Tree proposal](SHOT_TREE_PLAN_V2.md#shot-xp-and-unlocks) before enabling a new balance by default.

### Offline ceiling and online readiness

- Test the proposed AI ceiling within the existing 2.00–8.00 scale. Calibrate the AI regulars first. Their current level placeholders are 2.50, 3.00 and 3.50. Keep AI Rated playable at the ceiling, allow losses to move PUPR down, and keep XP and records earning as usual.
- Keep the minimum AI PUPR for Online configurable until the beta supports a value. See the [decision criteria](#beta-decisions).
- Count a win in a Real Speed AI Rated lineup at Medium-equivalent or harder toward the qualifier and, during placements, toward the five games. Give credit for completed rules and offer the next missing action. Below the threshold, use the player's most frequent actionable miss over recent rated games to offer one short drill, with **Play AI Rated** as an alternate action. Example **AI PUPR 3.18 / 3.25 · Late returns → Practise returns**. When samples are sparse or a miss has no supported drill, offer the next rated match. Use a one-time readiness unlock once the requirement is met, with completion tracked separately from current rating.
- Keep the rating source explicit in data and record which mode produced a result. Preserve existing AI history when migrating. A player-facing single-rating or two-rating presentation is deferred until AI beta feedback. Measure online seeding separately before trusting an AI number for human matchmaking. Keep online qualification and outcomes verifiable by the future online service. Confirm how it recognizes fully offline play during the multiplayer design.
- Give Online Rated more **XP**. Use match outcome, opponent strength and rating confidence to size PUPR movement. A fixed Online PUPR multiplier would reward mode selection with rating gains and complicate a future comparison between modes.

## Next beta

Use this plan for scope and acceptance gates, the [Screen Plan](SCREEN_PLAN.md) for player-facing behavior, and the [HTML mockup](v2_screens_mockup.html) for visual review. The [data visualization plan](SCREEN_PLAN.md#data-visualization-by-player-question) names what each chart answers and the records it needs. Try the [PUPR trend and Match History](v2_screens_mockup.html#profile-pupr) with sample data. The playable beta milestones below still define the build order.

| Journey | What the beta must prove |
| --- | --- |
| **Home → Guided Casual → Result → Equip Walnut → Play Again** | Include a loss. Four of five observed newcomers reach the first serve in under 90 seconds and equip their first reward in under 30 seconds of seeing it, without help. |
| **AI Rated → still-art Matchup → Ready → Result → rematch** | Players can say what is at stake before starting and explain the difference between PUPR and Level XP afterward. Test placement, placed win and loss, the candidate ceiling and retry. Ready stays visible with long names and larger text. |
| **Result → View Stats or How to use → one relevant drill → Result** | Show honest match-level timing first and prove one shot guide and automatic feed. Players can start practice and return to a result whose rewards were saved once. Offer a shot-specific diagnosis after the required timing evidence is available. |

Watch five players without coaching, including a pickleball beginner, a regular player and an older or casual mobile player. Record the build, device, task outcome and where each player hesitates. Before testing, check mode entry, first serve, match finish, reward reveal, equip and repeat-play events against a known run. Add any missing markers to the local play log. Use the wider beta to compare first-serve time, match completion, second-match rate, placement dropout and XP per minute. Follow the [full roadmap's release gates](FULL_GAME_ROADMAP.md#gates) for retention and platform validation.

## Beta decisions

Use these candidates in test fixtures and illustrative copy. Record the observed result before promoting a value or presentation choice to the [North Star](NORTH_STAR.md).

| Decision | Candidate | Evidence needed |
| --- | --- | --- |
| **Level XP pace** | 40 Casual, 60 AI Rated, 80 future Online Rated per completed match, with a +10 win bonus. | Compare XP per minute, match length and first-cosmetic timing across modes. Check how much first-win and daily bonuses contribute. |
| **Minimum AI PUPR for Online** | Test 3.25 alongside 3.00 and 3.50. | Count how many players qualify after placements, how many extra games others need, and whether the threshold predicts readiness for human play. |
| **AI PUPR ceiling** | Test 5.00 after calibrating the regulars. | Check how ratings distribute across AI levels, what skill the ceiling represents, and whether play at the ceiling still feels worthwhile. |
| **First court unlock** | Test Covered Club Court at Level 4 once playable. | Measure time to reach it and whether players find, understand and use the unlock. |
| **AI and Online PUPR on Profile** | Review one rating or separate displays after the AI beta. | Check whether players can explain the source and meaning of each displayed number. Validate AI-to-human seeding separately. |

### Decisions to review

| Open choice | Current planning assumption |
| --- | --- |
| **What opens on return** | Use the hero lobby as V2 Home and give Court Board a one-tap path. Revisit an optional Court Board landing after testers prove the open play loop. |
| **Match History in the next phone beta** | Save the match records in milestone 2 and build the full timeline and linked PUPR chart in milestone 3. Bring the UI forward if the next beta's main goal is testing progression over repeat sessions. |
| **Art for the first phone test** | Test Home, Matchup, Result and first Equip with existing game art and readable components. Use still-art Matchup for the first stakes test. Use the actual Home rig and live face-off as later polish once the routes work on a phone. |
| **First expansion after the offline loop** | Prioritize the full Shot Tree and drills because they extend the Result-to-practice pilot. Custom setup and the venue pilot or a deeper Locker can lead if testing points to replay variety or collection as the stronger reason to return. |

## Build order and gates

Sizes are focused solo development days for planning. Phone access, release setup and time waiting for player feedback are outside those estimates.

| Milestone | Changes | Done when |
| --- | --- | --- |
| **0 · Establish the beta baseline** · 1 day | Match build 172 to its export and source when possible. If the source remains unknown, record a fresh reproducible phone build from the validated integration base. Run clean and existing saves and capture Home, the first lesson, a full Casual match and an AI Rated match on the phone. | Record the commit, build number, export setup and device for the tested binary. Establish first-serve, loading and next-match baselines. Build 172 remains a separate observation if its source is unknown. |
| **1 · Make Home and the first game clear** · 3–5 days | Start with a clickable flow and visual mockups of Home, Play and Guided Casual using real game art. Update `title_screen.gd`, `top_bar.gd`, `first_launch.gd`, the lesson flow, `settings_panel.gd`, `pause_menu.gd` and `you_screen.gd`. Reuse `court_board.gd` as a Play destination and preserve `MatchEntryGate`. Move optional prompts behind first play and Pose Editor behind beta Settings. | Fresh and returning saves both have a clear Play action. Profile and Locker each take one tap from Home. Locker also opens from Profile. Core destinations work with either legacy court-home value. Editor entry requires beta. Coach prompts appear at the intended trigger, avoid the controls and resume at the correct step. |
| **2 · Ship the rewarding AI loop** · 4–6 days for the interface and progression slice | Pass a match ID, mode and immutable lineup snapshot from entry through `match_stats.gd` and `progress_service.gd`. Reuse the existing PUPR, Level, rewards, Matchup and Result logic. Add still art, a shared result, a retry-safe receipt and Equip from Result. Retain the settled score, rating or placement, and XP in the receipt for Match History. Check Real Speed and collect initial bot calibration before presenting placed ratings as measured skill. | The loading screen shows the actual lineup and stakes before Ready. Every eligible finish, including a loss, awards XP exactly once and shows it. Placement, capped wins, losses, forfeits, reset and rematch behave consistently. A rated leave after first serve keeps the current loss rule and earns zero completion XP. Equip persists and shows in the next matchup and match. |
| **2a · Prove one way to improve** · size after verifying the first preset | Show overall graded swings and a Result deep link to the Roll Dink Viewer and Auto Feed. Use recorded shot evidence for the link. Join a timing grade to the actual shot before offering a shot-specific timing filter or drill diagnosis. | The sample counts reconcile with the match. A player can open the guide, start or pause the feed, and return to the same Result without re-awarding XP. |
| **3 · Finish the offline screens and validate the AI ladder** · 5–8 days plus beta observation | Apply the shared UI to Court Board, Cup, Today, Practice, badges and the replay routes. Build Profile's linked PUPR trend and Match History from saved receipts. Refine AI calibration and short formats using beta play, and implement readiness and its drill recommendation. Use the existing play-log/report workflow for mode entry, first serve, finish, placement, reward reveal and first equip. | Players can find Cup, Practice and Match History without coaching, explain XP and PUPR, and follow their recommended next action. Score and rating agree across Result, Profile and Match History. Below-threshold players reach a relevant drill and can return to AI Rated. The placement, threshold and cap are backed by observed games. The developer chooses how the profile will present AI and human ratings. |
| **3a · Expand the Shot Tree and test equipment** · size after the first shot and outfit | Expand the verified viewer and feed to Tree and List, with shortcuts from Practice and Profile. Beta-test Shot XP spending after the free learning loop. Produce the first new outfit and paddle preview before expanding the approved batch. | A player opens the tree from Practice or Profile and follows a shot into a guide or feed. The equipment preview matches its look in play. Spending, if enabled, preserves rated parity and passes retry checks. |
| **3b · Pilot Custom Match and the live face-off** · size after testing the still version | Use the existing court and named bots to prove seat selection, independent difficulty and style choices, and same-setup rematch. Stage the live 2.5D loading scene once the static matchup works. The venue template, second court and Level unlocks follow their roadmap gates. | Players can choose a bot in Custom and explain how Rated draws teams. The live face-off keeps Ready and stakes accessible and meets the phone load budget. |
| **4 · Prove platform and Online separately** · estimate after the AI beta | Preserve the full-roadmap phone and TestFlight gates. Connect and verify the iOS save, boards and share features as scheduled. Follow the multiplayer sequence toward human Rec and then Rated, including match authority, latency, reconnects, forfeits and qualification. | Reinstall restore and platform features pass on iPhone. Rated human queues have completed the prior multiplayer gates. Online entry, rating, rewards and readiness work end to end before the public Rated button appears. |

Use milestones 0–2a for the next beta. Stage the live 2.5D face-off, selectable bot roster, second venue, Shot XP spending and shop behind the relevant later gates. Run the route and save suites on each milestone. Follow the gameplay roadmap and existing bench protocol when changing rules, assists, AI behavior or scoring.

Design QA runs through four saves or states on the target phone. Check a fresh player who skips, a player interrupted mid-lesson, a returning player who is one game from placing, and a player with a placed rating and a newly unlocked look. Verify Back from Matchup, Locker, Shot Viewer, Replay and Pause settings. Review one complete Casual and AI Rated session for tip timing, incorrect overlays and the number of taps needed to repeat play. Check large text, left-handed controls, reduced motion, the safe areas and touch targets on the 375 × 667 pt design layout and the chosen minimum phone. Track tip shown, completed and dismissed counts in the local beta log so repeat prompts can be tuned from observed friction.

## Player panel and trade-offs

These are simulated player perspectives for design review. The first beta should test them with real players.

| Player | What would frustrate them | The call for v2 |
| --- | --- | --- |
| New to pickleball | Four setup questions before getting to hit a ball. | Play starts a guided game. Teach one thing at a time and offer a skip. |
| Casual mobile player | A giant Play button that hides the good stuff. | Keep Profile, Locker and Practice visibly named. Give Casual its own clear reason to play and a complete reward screen. |
| Competitive pickleball player | A mystery rating formula and a long qualification checklist. | Show gain/loss estimates and combine the qualifier with placement. Use a threshold only after checking who it actually filters out. |
| Collector | Earning points for a future shop they cannot use. | Unlock a real paddle early and put Equip on the result. Give the equipped look a place to show up. |
| Returning player | Daily tasks that compete with the ball, or a weak mode they feel forced to grind. | One optional challenge before and after play. Maintain a quick route to Casual or AI Rated and check XP per minute. |

