# Pixel Pickleball Courts and Match Setup Plan

27 November 2026 · Companion to [Interface Plan v2](GAME_INTERFACE_PLAN_V2.md)

Keep **Casual** and **AI Rated** fast to enter. Use **Custom Match** when the player wants to pick a court, bring a favorite doubles partner, or practise against a type of opponent. Make unlocking a venue feel like discovering a new place to play, with a clear path to see and use it.

## What exists and what is missing

| Existing in Stage 5 | Work for this plan |
| --- | --- |
| One hand-built barangay venue, existing match and title camera paths, an AI roster and a court board. | A reusable venue definition before a second venue, plus preview art, unlock state and a picker once a second playable venue exists. |
| Six named AI regulars, five AI styles, per-seat style settings and a per-player skill option. | A player-facing named-bot selector in Custom Match, the ability to choose individual seats, and a recommendation tied to a practice goal. |
| Open Play draws pairs and rotates the rack. AI Rated uses Real Speed pins and the drawn lineup. The existing Matchup card loads the scene and enables Ready. | Stage that card as a 2.5D team face-off with readable stakes. Verify the draw and rating input cannot inherit a custom choice. The current regular ratings are marked placeholders and need calibration. |
| A player shot-trait setting and shot-style code. | A readable description and preview for any player choice that ships. Full player movesets and weekly style features remain gameplay roadmap work. |

Baseline is `swarm/stage-5` at `857facd`, including `data/open_play/regulars.json`, `data/open_play/regular_ratings.json`, `scripts/ai_playing_styles.gd`, and `scripts/open_play/open_play_court.gd`. The [North Star](NORTH_STAR.md#player-styles) distinguishes style from strength, and the [full roadmap](FULL_GAME_ROADMAP.md#backlog) calls for a court template before a second venue.

## Navigation and match choices

```text
Home → Play
├─ Casual → pregame face-off + Level XP → Ready
├─ AI Rated → pregame face-off + placement or PUPR stakes → Ready
├─ Court Board → rack / regulars → Join next game
│  └─ Change court → Courts → Preview → Select court
├─ Custom Match → Setup → See matchup → Ready
│  ├─ Format → Singles / Doubles
│  ├─ Court → same Courts picker
│  ├─ Partner / Opponent → Pick a bot / Auto
│  └─ Options → length, assists, optional bot skill or style override
├─ Current court → Courts · appears once two venues exist
└─ Cup / Today → their existing destinations

Result → Rematch / Edit setup / View unlocked court / Home
Practice → Pick a court where available → existing drill or Shot Viewer
Profile → Stats → Courts / Partners when enough data exists
```

| Mode | Court and lineup rule | Progress and next action |
| --- | --- | --- |
| **Casual** | Use the current unlocked Casual court. Open Play draws the lineup from regulars, with assists according to the player's settings. | Eligible completion earns Level XP. **Ready** starts the match and **Play Again** goes to the next matchup. |
| **AI Rated** | Use the approved court and drawn teams at Real Speed. Standardize ranked player style settings before enabling a choice. | PUPR and Level XP follow the rated rules. **Ready** confirms this lineup. Back preserves the pending draw for the next entry. |
| **Custom Match** | Choose any unlocked court and named bots. Fill unselected seats automatically. Singles shows one opponent. Doubles shows one partner and two opponents. | Label **Casual · earns Level XP**. Let players see the lineup, rematch the same setup, or change it. PUPR applies in AI Rated. |
| **Practice** | Use the last unlocked practice court with the existing drills. Preset feeds and teaching guides can keep their approved venue until checked elsewhere. | Use the existing trial and shot learning rules. Keep the ability to replay a drill independent of the court collection. |
| **Cup and future Online** | Cup uses its bracket and designated venue. Future Online follows its matchmaking and venue rules. | Show entry requirements and rewards in its own flow. Keep individual bot selection in Custom Match. |

## Court progression and picker

**Recommendation: unlock venues by Level.** Level rewards completed play across modes and already opens cosmetics. PUPR continues to describe competitive skill. A new venue stays unlocked and opens a visual change of scene. Keep the starter court available for Guided Casual, Practice, and the first AI Rated ladder. A venue unlock adds an option and leaves the selected court in place until the player chooses the new one.

| Proposed venue | Starting unlock to test | Initial visual direction |
| --- | --- | --- |
| **Barangay Court** | Available from the first session | Existing outdoor concrete, bunting, painted signs and local regulars. |
| **Covered Club Court** | Level 4, tune against time-to-unlock | Bright roof panels, columns, a painted club board and calmer background lighting. Build this one next to prove the venue pipeline. |
| **Rooftop Court** | Level 8, later concept | A sunset skyline and windbreak outside the playing space, with a clear bright ball against the background. |

**Built 2026-11-28:** the second venue is playable as **Club Court** (`scripts/environment/club_court_world.gd`, catalogue `scripts/environment/courts.gd`, setting `gameplay.court`): indoor, no audience, maple floor, blue acrylic court on a green run-off, padded walls, clerestory windows, trusses with LED rows, scoreboards. Chosen in Settings > Gameplay > Court or by tapping the court name on Home; no unlock rule or picker yet. Since 2026-11-28 it is the default court for players; benches and pinned tool runs stay on the barangay (`Settings.PINNED_DEFAULTS`) unless they pin `SETS=gameplay.court=1`. Start with the existing court and one real second venue. Keep later concept art outside the live picker until playable. Each card shows a still image, venue name and **Current**, **Available**, or **Unlocks at Level 4**. Tap a card for a larger preview and the exact requirement. Dock **Select court** for available venues. On a locked detail, show **Play Casual to earn XP** or a return to the originating setup, depending on how the player entered. A small progress line such as **Level 3 · 70 XP to Level 4** is enough. Use the existing Result reward sequence to open **View Court** on first unlock. Resume the same Result if the player backs out.

Create a venue definition with stable court ID, scene and still references, camera anchors, unlock rule, art and audio references, and approved mode tags. Keep line positions, net, collider dimensions, player bounds and ball behavior shared. Scope stage-specific geometry and surfaces to visual presentation first. Preserve old match history under the starter court ID when migrating. If a venue is unavailable or fails to load, show Retry and a route back to the starter court while preserving the rest of setup. For later club venues, put membership and guest information inside the court detail and follow the existing venue pilot plan. See the [North Star venue plan](NORTH_STAR.md#venue-courts-and-guilds).

## Custom Match and bot selection

**Setup wireframe.** Put **Custom Match** and **Casual · earns Level XP** at the top. Follow with a **Singles / Doubles** selector, then a clear team layout with **You** and **Partner** above **Opponents**. Each bot seat is a portrait row showing its role, name, an **AI** label and its style. Keep **Court** and **Options** below the seats. Dock **See matchup** in thumb reach. Use the venue preview and match confirmation UI from the shared flows.

| Choice or button | What it does |
| --- | --- |
| **Auto fill teams** | Picks distinct eligible bots for the open seats at the chosen default difficulty. Named picks start at their roster difficulty. Give players a clear per-seat override under Options when supported. Preserve selected seats and court when other options change. |
| **Choose partner / Choose opponent** | Opens a sheet for that seat. Show **Auto** and named bots. Offer a one-tap practice goal such as **Learn the soft game** or **Handle pace**. Use existing style descriptions to suggest a bot and say why. |
| **Choose Mara** | Applies the highlighted bot to the current seat only. Keep unavailable duplicates identifiable and offer **Swap seats** when it makes sense. Singles keeps the saved Doubles setup for later. |
| **Options** | Shows match length, assists and optional difficulty or style overrides. Keep difficulty and style in separate labeled controls. Preserve saved defaults and apply overrides to this match session. |
| **See matchup / Ready** | Lock the resolved venue, lineup, skills, style, assists and match rules through both screens. Prevent stray taps during load. Back opens the same editable setup. |
| **Rematch / Edit setup** | Rematch keeps the exact lineup, venue and rules. Edit returns to Setup with the selections intact and allows a new lineup. |

Start with the six current regulars. Label **Mara · Patient Dinker**, **Dex · Power Attacker**, **Lito · Counterpuncher**, **June · Lob Tactician**, and **Rafa / Pia · All-Rounder** from the current roster. A player practising soft rallies might choose Mara. A beginner looking for a lower default difficulty can choose Pia. Explain a suggestion with concrete text such as **Mara tends to use dinks, drops and resets**. Keep XP and rating incentives away from bot cards. Recommend a partner for the chosen goal and show their difficulty beside the style.

Start player style with a **Your play style** observation under Profile → Stats, using real shot mix and enough samples. Keep shot-trait experiments in Custom options or Practice until the game can show what a choice changes. For later explicit player movesets, prototype three play styles with recognizable signature shots and visible trade-offs. Bench them as gameplay changes under the North Star's fixed-budget, fair-power approach. At that point a **Style preview** can show a short stroke clip and link into Shot Viewer or Practice. Keep the launch default automatic by situation.

## Pregame face-off and loading screen

Use one **Matchup** screen for the face-off, the stakes and the load. The visual reference is the anticipation of a versus presentation. Render it as a Pixel Pickleball scene with the court net and lit lines between the two teams. Put your side in the left foreground and rivals on the right facing inward. In doubles, stagger each teammate behind the front player so all four faces and paddles read. Singles puts one player on each side. Show the actual equipped looks and picked or drawn bot roster from the match. Stage the shot in a small 3D set using the existing pixel-card rigs, local arena art and soft pixel shadows.

```text
Back                                      AI Rated
Barangay Court · Doubles · Game to 7

  YOUR TEAM          2.5D FACE-OFF         OPPONENTS
  You · Mara AI            net             Dex AI · June AI

  AI PUPR         estimated win / estimated loss
  Level XP        finish XP · eligible win bonus
  Today           one eligible challenge, if present

  Loading court… · progress when measured
                       READY
```

| Area | Design and behavior |
| --- | --- |
| **Header** | Back, mode label and a short court/format line. If Rated, add **Teams drawn · Real Speed** under the names or in the mode detail. If Custom, label the actual assists and **Casual · Level XP**. |
| **Face-off scene** | Use a low three-quarter camera, inward-facing stances, a diagonal net and a distinct venue accent. Reuse four neutral ready poses or two in Singles. Keep nameplates and the **AI** marks in flat screen-space UI so they remain legible. Give **You** and **Partner** clear text labels. On portrait, keep standings and names outside the moving composition. |
| **Stakes** | On Rated after placement, show two equal-width cells **If you win** and **If you lose**, with signed PUPR estimates from the locked lineup. Show **Placement 3 of 5** during placements and a ceiling note if a win has zero gain at the AI cap. Level XP has a separate line beneath it. Casual and Custom show completion XP and applicable bonuses. Today gets a single line when eligible. |
| **Loading and Ready** | Start preload when the locked lineup opens. Present cached stills and full stakes immediately. Bring in the 3D team scene when ready to display. While loading, show real progress when available or **Loading court…**. Dock **Ready** in the same place and enable it once the court is ready. Wait for the player's tap before entering. |
| **Back, retry and fallback** | Back returns to Court Board, Custom Setup or the mode entry as appropriate, preserving choices and any pending Rated draw. A load failure keeps names, stakes and the court in place with **Retry** and **Back**. Use the same composition as a flat still or assembled portraits for reduced motion and when the 3D preview is unavailable. |

Use a short entrance that settles into a single readable composition. Start by testing **300–500 ms** for player poses to settle. Nameplates, stake values and Ready remain stable. Use one soft hit or court sound that respects settings. Allow a tap on the art to skip the reveal, independent of Ready. If loading completes first, Ready becomes active right away. Keep the preview rendering budget separate from loading the match and stop the scene on exit. Test a cold load and a warm rematch on the minimum phone. As a first milestone, ship the readable card and its still fallback, then add live 2.5D staging only after the loading and touch gates pass. Reuse `matchup_card.gd`, title preloading and `MatchEntryGate`.

## Data visualization

Every visual should answer a specific player question. Use counts or clear qualitative behavior descriptions, direct labels, and the mode and time window for measured data. Keep purchase status, PUPR and Level progression in their own contexts.

| Player question | Visual and placement | Data and interpretation |
| --- | --- | --- |
| **Which court am I close to unlocking?** | In Courts, a compact Level progress line on the next locked court and a three-state collection list. | Current Level, exact XP to the next level when applicable, and unlock condition. Result can show the newly unlocked court once. |
| **What will this bot do?** | In the picker, a small top-down court diagram or stroke icon plus two plain-language tendencies. | Use known style preferences, e.g. dinks and resets for Mara or drives and attacks for Dex. Label this as how the bot tends to play. |
| **How do the bots play differently?** | Later, an optional **Compare** sheet with paired horizontal shot-mix bars. | Use measured shot-group shares from comparable offline sessions, same skill and rules, with number of contacts. Use qualitative cards when measured data is sparse. |
| **How did this match feel for me?** | Result shows one observation and **View stats**. Profile → Stats filters by **Mode**, then **Court** or **Partner** for repeat play. | Use match count, win/loss, recognized shot mix and timing counts where tracked. A row can say **With Mara · 3 completed matches · 2 wins**. Treat it as history, with no verdict about who caused a result. |
| **Where did my shots land?** | Later, a small shot plot inside **Result → View stats** using the same court artwork as the bot diagram. | Requires real landing coordinates, shot IDs and mode, normalized to the player's view. Start with dots and a sample count. Keep the shot-timing chart separate. |

Record court ID, mode, format, roster and resolved skill and style on the completed match receipt. Preserve **Your timing** as your own timing and keep assist conditions visible when comparing Casual and Rated. Keep result rewards and the suggested drill usable without opening stats. Reserve team ratings and PUPR deltas for the rated matchup and result. The existing all-AI round robin output labels its numbers **placeholder**. Calibrate before showing them as measured skill.

## Graphics, icons and motion

| Asset | First batch or behavior |
| --- | --- |
| **Venue scenes and stills** | Existing court plus one covered club scene built from the shared definition. For each, deliver a portrait hero still, smaller list crop, lighting setup and one subtle signature detail such as moving bunting or a turning ceiling fan outside the play space. Review ball, team and line contrast under match camera views. |
| **Roster and seat art** | Six square portraits from the actual looks, a team card frame and four role glyphs **Court**, **Partner**, **Opponent**, **Auto**. Use names and role labels alongside art. Reuse the Locker pose/portrait pipeline. |
| **Five style marks** | Two balanced strokes for All-Rounder, a straight drive for Power Attacker, a low soft arc for Patient Dinker, a rebound mark for Counterpuncher, and a high arc for Lob Tactician. Draw on the existing pixel grid and pair with names and examples. |
| **Matchup scene kit** | One reusable net and lighting setup, Singles and Doubles stage positions, four neutral pose crops, equipment attachments through the existing rigs, and venue background stills. Add a caption-safe fallback and AI, partner and mode icon treatments. |
| **Readable data art** | One simple top-down half-court/full-court graphic with separate position and trajectory layers. Use it on the bot detail and later in the shot plot. Show axes and sample counts in UI. |
| **Selection and matchup motion** | A brief portrait press and a snap into its seat. On Matchup, reveal drawn portraits once and then hold still. Tapping can finish the reveal immediately. Haptics and sound follow settings. |
| **Court unlock and transition** | Animate the new venue card lifting into view or a painted sign lighting up, followed by a stable **View Court** action. Crossfade or cut between available stills. Use a simple static state for reduced motion. Keep the ball, input and existing score presentation clear during play. |

Motion confirms something the player just did or earned. Run the face-off reveal during loading and keep **Ready** responsive as soon as resources are available. Use a still fallback for the court picker and keep detailed previews active only while visible. Reuse the color, focus, touch-target and asset export specifications in the [UI asset plan](UI_UX_COMPONENTS_AND_ASSETS.md).

## Build order and player checks

1. **Pregame screen on the starter court.** Prove the loading and stakes layout with stills for Singles and Doubles. Verify that Rated receives only a drawn lineup and approved session rules. Check long names, larger text, retry and entry touch gating on the minimum phone.
2. **Custom lineup and live face-off pilots.** After the core beta, add the lineup sheet with existing bots and styles. Verify chosen seats, same-setup rematch, default fill and Back. Reuse the actual pixel rigs and equipment for the face-off. Check name and ball contrast, safe areas, reduced motion and both the live and still paths. Loading and readability drive whether the live scene is used.
3. **Court template → second court → picker.** Separate venue art from legal geometry. Prove Covered Club Court runs and reads on the minimum phone, then add Level unlock, preview and selection. Check older saves, locked states, offline selection, cancellation and retry. Scope an unlock reveal into the existing Result.
4. **Add the useful data.** Ship court progress and qualitative bot descriptions first. Log actual lineup and court scope. Add measured shot-mix comparison and court/partner history only when the collected sample supports them.
5. **Expand after the pilots.** Add more court art and the style previews when users choose the first court or use the custom setup. Bring full player movesets, court leagues, venue members and Online in through their own roadmap gates.

Watch five players on a phone. Ask them to start a normal Casual match, choose a partner and run a Custom Match, tell what a bot tends to do, find the next unlock requirement, and explain why the Rated screen draws their team. Check that four out of five can do the core tasks without coaching. Confirm court selection leaves the shared court rules and behavior intact. Check menu load time and frame budget on device. Use the existing [bench rules](BENCH_RULES.md) for changes to AI skill, style, contacts, scoring or venue behavior.
