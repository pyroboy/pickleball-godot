# Screen Plan

27 November 2026 · Pixel Pickleball V2

This is the screen and navigation reference for V2. The [V2 Master Plan](GAME_INTERFACE_PLAN_V2.md) tracks what is built, the build order and phone checks. Use the [North Star](NORTH_STAR.md) and [full roadmap](FULL_GAME_ROADMAP.md) for product decisions and release gates. The [asset plan](UI_UX_COMPONENTS_AND_ASSETS.md), [courts and match setup plan](COURTS_AND_MATCH_SETUP_PLAN.md), and [Shot Tree plan](SHOT_TREE_PLAN_V2.md) detail their respective screens.

Use the [clickable Home mockup](v2_screens_mockup.html#home) to walk the player routes. The gallery also includes [first visit](v2_screens_mockup.html#home-first), [match setup](v2_screens_mockup.html#custom-match), [Locker and Shop](v2_screens_mockup.html#locker), [Practice](v2_screens_mockup.html#practice), and [Match History](v2_screens_mockup.html#match-history).

## Navigation

```text
Home
├─ Play
│  ├─ First visit → Guided Casual → Result
│  └─ Returning → Play chooser
│     ├─ Casual / AI Rated → Matchup face-off → Ready → Match → Result
│     ├─ Court Board → rack / Split or Challenge → Join next game → Matchup
│     ├─ Custom Match → format / AI seats / options → See matchup → Matchup
│     ├─ Cup → Bracket → Matchup → Result → Bracket
│     ├─ Today → Daily Challenge / first-win progress
│     └─ Current Court → Courts → Preview → Select Court · when ready
├─ Profile → AI PUPR / Level / Stats
│  ├─ PUPR trend → select a rated match → Match History detail
│  ├─ Match History → All / AI Rated / Casual → select a match → View Stats when available
│  ├─ Locker / Shot Tree / Badges / Edit Profile
│  ├─ Online Readiness → rule lesson / drill / AI Rated
│  └─ Leaderboards → Friends / World · when service is ready
├─ Left rail
│  ├─ Locker → Character / Paddle / Accent → Preview → Equip
│  │  ├─ Outfit → Preview → Equip · when ready
│  │  └─ Shop → Item Detail → Confirm → Equip · when ready
│  └─ Practice → Shot Tree / Controls / Rules / Drills
│     └─ Shot Tree → Shot Viewer → Watch / Try It / Start Trial
│        └─ Try It → Start Feed → Auto or Manual → Done → Shot Viewer
├─ Right rail → Today / Court Board · when those routes are available
├─ Court utility → Courts → Court Detail · when the picker is ready
└─ Settings → Controls / Video / Audio / Accessibility / About
   └─ Developer Tools → Send Report / Pose Editor · beta only

Match → Pause → Resume / Settings / Replay / Leave
Result → Play Again / Home / Equip / View Stats / Watch Replay
Result → Shot Progress → How to use → specific Shot Viewer
Custom Result → Rematch same setup / Edit Setup
Court unlock → View Court → Court Detail
```

Home has one large **Play** action. A fresh player reaches the guided game in one tap. A returning player reaches match stakes in two taps through Play and enters on the third with **Ready**. The last mode can be highlighted in the chooser. The shortcuts reuse the same destinations. Custom Match and Court Board share the venue picker once a second venue works.

Use a visible **Back** on nested screens. Back restores the source, selection and scroll position. Matchup preserves the setup or pending Rated draw. A drill or replay opened from Result returns to that result without replaying rewards. **Pause → Settings → Back** returns to Pause. Leaving a Rated match after its first serve explains the loss before confirmation.

## Shared layout and art

Design for the 375 × 667 pt safe-area layout and review on the taller 390 × 844 pt layout too. Keep touch targets at least 44 pt, explanatory copy at least 14 pt, and the main action in thumb reach. On Home, fit Play, Profile, Settings and the available rail shortcuts without scrolling. Keep long names, large text, keyboard focus and left-handed controls in the phone review.

Use the existing dark teal theme and pixel font for short headings, with sans for body copy, names and numbers. Lime marks the main action, gold earned rewards, sky information and coral warnings. Pair colors and icons with short labels. Frame Home around the barangay net, court lines, bunting and a visible player or rack. Keep names and text on quiet surfaces.

Give each animation a job. A paddle snaps into its seat when selected, an earned item or venue gets one short reveal, and XP fills once on Result. Keep primary actions ready as soon as they are usable. Offer a skip for reveals and a still presentation for reduced motion. See the [component and asset specifications](UI_UX_COMPONENTS_AND_ASSETS.md#layout-and-components).

## Home lobby

| Position | Component and navigation |
| --- | --- |
| **Top left** | One Profile button combines a square equipped portrait, display name and two separate labels for Level and AI PUPR. A first visit shows **Unrated**. Placements show the count completed out of five. A placed player sees their current AI PUPR and can tap for the trend. Keep the stat labels visible when a long name wraps or truncates. |
| **Top right** | **Court** uses a court icon and text. Open Courts when the picker is available. With one venue, use the current venue as a plain context label. The **Settings** text button opens Settings, with Pose Editor inside beta Developer Tools. |
| **Left rail** | **Locker** opens the equipped preview. **Practice** opens Shot Tree, Controls, Rules and Drills. Each button has an icon and a label. |
| **Center** | Stage your actual equipped character in a three-quarter ready pose at Barangay Court, with face, paddle and feet readable between the rails. Reuse the same outfit, paddle and accent shown in Locker. Keep a cached still ready and make any idle motion subtle. |
| **Right rail** | **Today** opens the eligible daily challenge and first-win progress. **Court Board** opens the next lineup and rotation. Show each when its route is active. The Play chooser also links to both. Reserve open space around the pose when there are fewer destinations. |
| **Bottom dock** | Show one relevant line above a full-width **Play**. First visit offers the Walnut first-finish reward and **Play your first game**, with **Skip guidance** below. Returning states pick the next placement or nearest unlock. The dock stays in thumb reach with longer names and larger text. |

Use the portrait, side rails and sticky Play dock as the first wireframe checkpoint on a phone. Watch where first-time players tap to start, change a paddle, learn a move, or find a daily goal. Shop, rank and event links live in their destinations. The [Home artboards](v2_screens_mockup.html#home) use sample data for both a first visit and a returning player.

## Play, setup and pregame screens

| Screen | What appears and where the player goes |
| --- | --- |
| **Home** | Profile and basic stats at top left, Court and Settings at top right, and the equipped player between the Locker and Practice rail and the Today and Court Board rail. The bottom dock holds one next step and **Play**. |
| **Play chooser** | Lead with **Casual · vs AI · assists available** and **AI Rated · vs AI · Real Speed · counts for PUPR**. Tap a card for its drawn matchup. Put Court Board, Custom Match, Cup and Today below the two modes. |
| **Court Board** | Show the next game, whether it is Casual or AI Rated, and the AI regulars above the paddle rack. Put Split and Challenge beside the rack heading. In Challenge, show current and best reign. **Join next game** opens Matchup. |
| **Custom Match** | Label **Casual · earns Level XP**. Choose Singles or Doubles, pick a named AI partner or opponents, or use Auto. Show a bot's style and difficulty separately, with a useful tendency such as “Mara tends to dink and reset.” Put assists, length and optional per-seat overrides in **Options**. **See matchup** previews the exact setup. Rematch keeps it. |
| **Courts and Court Detail** | Reveal when a second venue is playable. Use a still, name and **Current**, **Available** or **Unlocks at Level N**. A detail shows the requirement and **Select Court** when available. Show the next unlock progress and offer **View Court** from Result. |
| **Cup** | Show the next opponent, round and match rules before the bracket. **Play next round** opens Matchup. A finished Cup shows the medal and placing and returns to the bracket. |
| **Today** | Show one daily challenge, its eligible modes and the first-win bonus. **Play eligible match** enters the applicable flow. Earned bonuses appear automatically on Result. |

### Matchup face-off

Matchup is the pregame loading screen. Stage the actual lineup in a small 3D court scene using the 2.5D player rigs and equipped gear. Your side faces inward from the left and the opponents face inward from the right, with the net between them. Singles uses two players. Doubles staggers four poses so faces and paddles read. Put names, roles and AI labels in flat UI below the moving scene.

```text
Back                                      AI Rated
Barangay Court · Doubles · Game to 7

         YOUR TEAM  →  net  ←  OPPONENTS
          You · Mara (AI)     Dex (AI) · June (AI)

         IF YOU WIN            IF YOU LOSE
         +0.07 to +0.08        −0.06 to −0.07
         Estimated AI PUPR · illustrative values

         Finish +60 Level XP · eligible bonus
         Today · one eligible challenge, when applicable
         Loading court…
                            Ready
```

Start preloading when the lineup opens. Show the lineup and stakes immediately with cached stills. Use actual load progress when available. Enable **Ready** in its fixed bottom dock when the court is ready. A tap on the art can skip the reveal. The separate **Ready** tap enters the match. **Retry** keeps the lineup, stakes and court in view when a load fails.

During the five AI placements, use **Placement N of 5** in place of win/loss estimates. After placement, calculate signed estimates from the resolved teams and the same rating rules as Result. Show a short ceiling note when a win would award zero PUPR. Casual and Custom show completion XP, applicable bonuses and the actual assist settings. AI Rated always draws teams at Real Speed. See the [matchup and loading specification](COURTS_AND_MATCH_SETUP_PLAN.md#pregame-face-off-and-loading-screen).

### Live match and Pause

Give the ball, score, serve cues and playable inputs priority. Show the mode at match entry. Keep rating deltas, XP, daily goals and stat charts off the live HUD. Lead Pause with **Resume** and place Settings, replay and Leave below it.

## Onboarding and coaching

**Play your first game** starts a short Guided Casual match. Offer **Skip guidance** and persist skips separately from completed skills. Resume at the next safe unfinished step. Practice always offers the lessons again.

| Moment | Cue and timing |
| --- | --- |
| **First controllable moment** | Highlight the stick and show one movement instruction. Clear it when the player moves into position. |
| **First reachable ball** | Cue Hit and use the existing timing signal. After repeated misses, offer one shorter cue at the next safe attempt and a way to continue. |
| **First useful aim opportunity and serve** | Teach the build's actual aim gesture, then point to the diagonal service box before the player's first serve. |
| **First relevant rules moment** | Teach two-bounce, kitchen or scoring during the dead ball, tied to the situation the player just saw. Record completed rules for future readiness. |
| **First result and first rated visit** | Explain the first earned reward on Result. Name and look, referral and opt-in questions come after play as optional steps. Introduce Real Speed and placements on the first AI Rated matchup. |

Use one coach prompt at a time. Give a normal Casual game at most one optional dead-ball coaching cue when guidance is enabled. Move AI Rated coaching to Result or Practice after the player taps Ready. Keep prompts clear of the ball, stick, Hit, serve cue and score.

## Result, stats and next action

**Result order** is score and outcome, rating or placement, Level XP and the next reward, then one useful lesson or reward action. Show **Play Again** as the primary action for ordinary games and **View Bracket** for Cup. Add **Equip**, **Try a drill**, **How to use**, or **Watch Replay** where it applies. A finished loss still earns completion XP. The Walnut paddle is the proposed first-finish reward. Keep a consistent result layout across modes.

**View Stats** opens the detail. Start with the number of graded swings, an on-time count and four directly labeled timing bars **Perfect**, **Good**, **Early**, and **Late**. Good plus Perfect is on time. The current signal grades accepted swings before contact is known. Show outcomes such as net and out separately. Put the point-by-point timeline here when scoring events are available. Connect each timing grade to the actual shot before offering a shot-type filter or a shot-specific diagnosis. Profile can show trends by mode and comparable assist settings when there is enough data.

Offer a single actionable drill from repeated evidence, for example **3 of 6 graded returns were late → Try return timing drill**. A sparse result can show counts and leave **Practice** available. Keep partner and court history descriptive. Use measured samples for comparisons and label bot style diagrams as tendencies. See the [court and bot data visualizations](COURTS_AND_MATCH_SETUP_PLAN.md#data-visualization).

### Data visualization by player question

| Player question | Screen and chart | Data gate |
| --- | --- | --- |
| Did my rating move and which match changed it? | **Profile** leads with current AI PUPR and a line chart indexed by rated match. The first point is the placement reveal. Selecting a point shows the match score, before and after PUPR, signed change and separate Level XP. | Stage 5 saves up to 20 rating values. Match selection needs saved match snapshots. During placement, show completion out of five. Show legacy rating values in a compact trend with match links only where records exist. |
| What happened in that match? | **Match History** opens newest first with mode filters. Each row shows date, result and mode, plus a signed change, placement status or Level XP. Select a row for the score and where and with whom it was played. Open that match’s **View Stats** when saved. | Save each match once under a stable ID with time, mode and rating source, finish reason, score, court and lineup, rating before and after or placement state, Level XP and available stats or replay references. Keep history and chart in sync using that ID. |
| Where did the score turn? What should I practise? | **View Stats** shows four timing grade bars with counts and outcomes separately. A score-margin step chart shows the tie line and score at the selected scoring point. The highest-confidence practice suggestion opens the relevant drill. | Timing bars require graded swings. The score timeline requires scoring events. Shot-specific coaching requires grades linked to those shots and a sufficient sample. |
| Am I improving at this shot? Where is it landing? | **Profile → Stats**, then **Shot Viewer** or **Drill recap**. Show practice and matches in labeled views. Use a landing dot plot for a short sample and compare results over time in the same mode and assist settings. | Save shot ID, outcome, landing coordinates and attempt count. Show the exact number of attempts and the comparison window. |
| What can I earn or unlock next? | **Result**, **Shot Tree**, **Today** and **Courts** use a progress bar or checklist with the current amount, target and reward. **Shop** shows the exact price and resulting balance at confirmation. | Use actual saved progress and the configured earn or unlock rule. Animate earned progress once, with a static reduced-motion state. |
| How close am I to online? Where do I rank? | **Online Readiness** shows the AI PUPR threshold on a labeled ruler and the other requirements as a checklist. **Leaderboards** use ranked rows, rating source and a persistent **You** row. | Show online availability separately. Use verified rank data when the service ships. The AI and Online PUPR profile treatment remains a post-beta decision. |

Use one chart per player question. Label units, denominators and filters in the chart. Keep the same scale when comparing groups, and show a readable values list for touch and accessibility. Use count labels and a next action in early or sparse states. Keep the live HUD free of post-match analysis.

## Profile, Locker and Practice

| Screen | Layout and action |
| --- | --- |
| **Profile and Stats** | Equipped portrait, name and **Edit Profile**. Put the AI PUPR trend or placement progress above a separate Level card and next reward. Place **Match History** next to the trend. Show games, wins and timing in Stats. Add Locker, Shot Tree, Badges, and later Leaderboards and Online Readiness paths. |
| **Leaderboards** | Open from Profile when the service is ready. Use **Friends / World** filters with the rating source labeled. Show rank, portrait, name and rating, with a visible **You** row. Give sign-in, offline, unplaced and retry states a clear next action. |
| **Online Readiness** | Show completed rules, the Real Speed win, placements and the minimum AI PUPR as a checklist. The missing step opens its rule lesson, relevant drill or AI Rated. State availability in the preview. |
| **Locker** | Full-body preview and **Character · Paddle · Accent** tabs. Show owned, equipped and locked states with the exact earn condition. An item tap previews it. **Equip** saves it and the same item appears in Matchup and on court. Add an **Outfit** selector after the independent equip test. |
| **Practice** | Put a labeled Shot Tree card above **Controls**, **Rules**, and **Drills**. Keep repeatable feeds available for Serve, Return, Drive, Dink and Fast Hands where supported. |
| **Shot Tree** | Show visual branches for Serve and Return, Baseline and Transition, Kitchen, and Fast Hands. Offer **Tree / List** and a one-tap node-to-viewer route. Reuse the Shot Book list and mastery model. Locked shots can be studied and practised. |
| **Shot Viewer and feed** | Demo at 1× or ¼× where verified, then **When to use**, inputs and what success looks like. Dock **Try It**. **Start Feed** begins a shot-specific auto cycle or manual **Next Ball**. Provide Pause Feed and Done. **Start Trial** appears when supported. |
| **Badges** | Show earned and target silhouettes with named tiers. A detail says what earned it or how to earn it. Use the badge or medal visual when it has a clear meaning. |
| **Replay, Settings and About** | Return to the originating Result or Pause after watching. Enable sharing and cloud restore after platform checks. Settings groups controls, guidance, video, audio and accessibility. **Developer Tools** houses Pose Editor and Send Report in beta, with consent for reports. |

The first shot journey is **Result → How to use → Roll Dink Viewer → Try It → Start Feed**. Use actual shot conditions and control words for the build. Try Punch Volley and Chip Return after the first journey works. Verify one new outfit and paddle from preview through Matchup and the live court in both team palettes. Then expand toward the proposed [three outfits and six paddle looks](UI_UX_COMPONENTS_AND_ASSETS.md#outfit-and-paddle-expansion).

## Progression and rollout gates

| System | What the player sees |
| --- | --- |
| **PUPR** | The skill rating. Rated results move it up or down. Show five AI placements and a provisional rating after the reveal. Test the AI ceiling and decide how AI and Online PUPR appear after the AI beta. |
| **Level XP** | Effort and cosmetic progress. Show completion XP, eligible bonuses and progress toward the next reward. Use values from the beta decisions when building fixtures. |
| **Shot mastery** | Free trials and match mastery teach and unlock shots. Keep the Rated moveset equal. If the separate earned **Shot XP** pilot passes, show its per-shot earnings on Result and offer an optional early unlock once the player has demonstrated the shot. |
| **Venue unlocks** | Level opens new places to play. Keep Barangay Court available. Build the shared court template and a second venue before exposing the picker. Test the first unlock level after that venue is playable. |
| **Economy** | Launch with Level and earnable looks. Later, use **Locker → Shop → Item Detail** for an earned coin balance, item preview, exact price, confirm and equip. Capsules follow the shop gate. Tokens and gems are deferred. |
| **Online readiness** | Future eligibility uses completed rules, a qualifying Real Speed win, five placements and a minimum AI PUPR. Offer one relevant drill if the player is below the threshold and enough evidence supports it. |
| **Platform and events** | Enable Friends and World boards, save restore and sharing when verified on a phone. Online Casual precedes Online Rated. Club venues, leagues, expanded daily quests and player movesets follow their own [roadmap gates](FULL_GAME_ROADMAP.md#backlog). |

Review **Home, Play, AI Rated Matchup, Result and Walnut Equip** together on a phone. Prove the matchup with stills, real stakes, working Back and Ready before adding live staging. Follow the [next beta journeys](GAME_INTERFACE_PLAN_V2.md#next-beta) for sign-off and the [beta decisions](GAME_INTERFACE_PLAN_V2.md#beta-decisions) for tuning values.
