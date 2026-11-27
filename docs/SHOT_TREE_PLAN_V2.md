# Pixel Pickleball Shot Tree Plan

27 November 2026 · Companion to [Interface Plan v2](GAME_INTERFACE_PLAN_V2.md)

The **Shot Tree** turns the existing Shot Book into a visual map of how players learn. After a match, a player can see which shot earned progress, open its viewer, learn when it works, and get repeatable feeds to try it. The same screen holds the unlock and mastery status, so the journey ends back where it began.

## Navigation and buttons

```text
Home → Practice → Shot Tree → Shot Viewer
Home → Profile → Shot Tree → same tree and viewer
Result → Shot Progress → How to use → that shot's viewer

Shot Viewer → Try It → Auto Feed → Done → same viewer
Shot Viewer → Start Trial → Trial Result → same viewer
Shot Viewer → Unlock Early → Confirm → same viewer, Learned

Back from Viewer → originating Tree node or match Result
Practice → Drills → generic drills for Serve, Return, Drive, Dink and Fast Hands
```

| Screen | Placement and action |
| --- | --- |
| **Practice** | Put a labeled **Shot Tree** card near the top, above Controls, Rules and Drills. It shows one suggested shot or the last one viewed. Keep the same labeled entry under Profile, near the player's progress. Both paths reach the tree in two taps from Home. |
| **Shot Tree** | Back and title in the top bar, a **Tree / List** toggle beside it, and branch tabs beneath that wrap on a small phone. The selected branch graph fills the body. Each node shows its name and unlock state. One tap opens the viewer. |
| **Shot Viewer** | Back and shot name at the top. Show a 2.5D demo and playback controls, followed by **When to use**, **How to hit**, and a compact unlock or mastery card. Dock **Try It**. **Start Trial** and **Unlock Early** sit in the progress card when relevant. |
| **Auto Feed** | Show shot and rep feedback in a shallow band away from Hit, stick and the ball. Put **Pause Feed / Resume Feed**, **Next Ball** in Manual mode, and **Done** where they can be used between reps. Use **Feed Settings** for optional controls such as side and pace. |
| **Trial Result** | Show successful reps, goal, and earned unlock. Use **Back to Shot** after success and **Try Again** as the first action if the player ended a trial early. |
| **Match Result** | Show Shot Progress below score, PUPR and Level XP. Display one featured shot and expandable details for the rest. **How to use** jumps to that shot's viewer in one tap. Back returns to the same Result and preserves the reveal state. |

Keep **Shot Tree** as the player-facing name and offer the existing Shot Book as the **List** view of the same progress. Remember the selected node and branch when a player comes back from a feed or a trial. A rank-readiness tip can still link straight into the relevant drill and return to readiness. These routes fit the [Plan v2 navigation map](GAME_INTERFACE_PLAN_V2.md#navigation-map).

## What the visual tree looks like

Make it a chalkboard playbook with stepped court-line connectors, shot silhouettes and short labels. Scroll vertically within a branch on a small phone. The branch tabs keep the whole collection reachable without requiring pinch or horizontal panning. Below is an example learning path. Lines group related shots. Any required skill check belongs on its own node in words.

```mermaid
flowchart TD
    START[Shot Tree]
    START --> SERVE[Serve and Return]
    START --> BASE[Baseline and Transition]
    START --> DINK[Kitchen]
    START --> HANDS[Fast Hands]
    SERVE --> RETURN[Return]
    RETURN --> CHIP[Chip Return]
    BASE --> DRIVE[Drive]
    DRIVE --> PASS[Passing Shot]
    DINK --> SOFT[Dink]
    SOFT --> ROLL[Roll Dink]
    HANDS --> VOLLEY[Volley]
    VOLLEY --> PUNCH[Punch Volley]
```

Basics such as Serve, Return, Dink and Drive start as **Available**. Show **Locked**, **Ready to learn**, **Learned** and earned mastery tiers with both words and distinct marks. Tap a locked shot to learn about it and see its trial or match requirement. Keep the existing hidden specials as hint silhouettes until discovered through play. Show the Shot XP balance only on the Tree and relevant unlock cards once the spending feature is enabled.

## Shot XP and unlocks

**Recommendation for the beta.** Keep Level XP flowing to cosmetics. Add a separate earned **Shot XP** balance so the player can choose which eligible shot to learn early. Use actual contact and outcome evidence. Preserve the North Star's free trial and mastery routes, and label Shot XP as an optional shortcut after a player has demonstrated the basic shot condition.

| Route | What the player gets |
| --- | --- |
| **Free trial** | An available trial can be retried for free. Pass its goal and learn the shot immediately. Stage 5's current trial target is five landed reps. |
| **Free match mastery** | Land the shot enough times in eligible matches and learn it automatically. Stage 5 currently uses ten landed for these unlocks. Hidden specials keep their discovery route. |
| **Spend Shot XP** | Prototype **Unlock Early** after a small amount of shot-specific proof, such as three naturally landed Roll Dinks, and enough pooled XP, such as 30. Put the exact cost, prerequisite and benefit on the node and confirmation. After confirming, the chosen shot becomes Learned and the balance updates. |

**Match earnings example.** A valid, recognized contact could earn **1 Shot XP**, plus **3** on a clean landing. Three qualifying Roll Dinks give **+12 Shot XP** to the shared pool. Result shows **Roll Dink · 3 landed · +12 Shot XP**. Animate that row and the pool once, with a tap to skip and a static reduced-motion state. On a completed match, settle and save actual per-shot deltas once. Keep Level XP separate, and exclude repeated feed attempts, developer sessions, quits and duplicate results. Use caps only if the beta shows that one farmable shot crowds out learning other shots.

**Fair play.** Keep core shots available from the start and give all Rated players the same move set, independent of ownership or wallet balance. In the first beta, learning a shot records it in the tree and opens its earned mastery path. Its viewer and practice access are available while locked so a player can work toward it. If players want learned shots to affect Casual, test a selectable style preference that still needs the right ball and position. Treat any change to shot execution as a separate gameplay change with a bench. The XP option is a proposed addition to the [North Star's skill-based rule](NORTH_STAR.md#principles). Test whether players understand the new balance and value the shortcut before enabling it by default. Coins, cosmetics and the online qualifier stay independent of shot ownership.

## Viewer and coaching content

Give each verified shot a short silent loop from actual game playback or a verified demonstration setup. Begin with **1×**, **¼×**, play/pause and a replay button. Place playback controls directly under the scene. Add **Side / Player** views and a contact stepper where those captures make the motion clearer. Show a bounce marker, contact cue and target zone on demand. The picture should still read at phone size with the overlays hidden.

Every shot's guide shows the same three things:

- **When to use it.** Show court position, incoming ball and legal bounce or volley condition. Add height, pace, side or hold information only if it matters to how the current game picks the shot.
- **How to hit it.** Use the current build's control words and one or two actionable cues. Example for Roll Dink, after validating its runtime trigger: get to the kitchen line, let the ball bounce into a comfortable contact window, and use the touch input for a short cross-court target.
- **What success looks like.** Show the contact and landing area in the demo. Explain one common miss and offer the exact feed that trains it. Use evidence such as **Late** or **Into the net** when the runtime can identify it.

The lab can show a **Guided demo** that deliberately selects a style. The practice or trial route should be labeled for whatever rules it actually uses. Verify at least one natural trigger on the target build for each shot before promising the same result in a match. Keep the viewer available as a guide with diagrams while a shot's playable demo or drill is still in production. The initial copy and verified recipes should come from `shot_style.gd`, the active posture resources and the selected control scheme, with the [Shot Styles Plan](SHOT_STYLES_PLAN.md) and [Controls Plan](CONTROLS_PLAN.md) as references.

## Auto Feed and drills

Reuse `practice_launcher.gd` and `shot_trial.gd` for the first lab. Have the player choose **Try It** then **Start Feed**, with a shot-specific preset for starting spot, bounce or volley, and target. The first ball waits for Start Feed. **Auto** repeats when the previous attempt has resolved and the player has reset. **Manual** uses **Next Ball**. Offer alternative side and pace presets in free practice. Keep the preset fixed for a trial so it has a consistent target. Use one controlled ball at a time. Clear queued feeds on pause, background, mode change or exit, and require an explicit resume when returning from background. Use the existing physics-frame queue and reset flow so contact order stays consistent.

| Pilot preset | Feed and objective |
| --- | --- |
| **Roll Dink** | Repeat a cross-court bounce near the kitchen with a marked short target. Confirm the natural shot tag and use a softer preset for the first lesson. |
| **Punch Volley** | Feed an airborne ball just outside the kitchen and show where to wait. Watch for a legal volley, short hold and the correct shot tag. |
| **Chip Return** | Feed a legal serve to a repeatable lane. Show the required bounce and a deep target just inside the opposite baseline. |

Keep per-rep feedback to outcome and a single useful correction. Count a trial rep only when its required shot and target conditions are met. Preserve legacy unlocks and award new trial credit when the goal passes. Serve practice uses the player's own serve setup. Add presets for unfamiliar shots in groups only when the target, feed and guide agree. Use real touch controls and test both handedness settings. The feeder belongs to Practice and Shot Viewer flows and never enters a Rated session.

## Current foundations and missing work

| Stage 5 already has | Planned work |
| --- | --- |
| Flat Shot Book, shot detail, locked and hidden shots, landed and timing counters, badges | Tree and List sharing one model, visual branches and cross-links from Practice, Profile and Result |
| Per-shot match summaries in `shot_tracker.gd` and proven `shot_book.gd` aliases | A saved Shot XP receipt, per-shot result rows and spending with duplicate-safe unlocks. Track serves explicitly before showing serve XP. Preserve intended and actual shot IDs where a practice or lock override can differ. |
| `shot_trial.gd` with trials, practice and Dink/Fast Hands demos at 1× and ¼× | A dedicated viewer, shot-specific guides and capture presets, and verified natural examples. Start with the three pilot shots. |
| `practice_launcher.gd` already repeats drills and queues feeds for the physics frame | Player-facing Start, Auto, Manual, Pause and Done, shot-specific presets, mastery feedback and clean return routing |
| Existing character and paddle previews in Locker | Shot branch icons, viewer overlays and launcher prop, plus the expanded outfit and paddle pack in the [asset plan](UI_UX_COMPONENTS_AND_ASSETS.md#outfit-and-paddle-expansion) |

The baseline is `swarm/stage-5` at `857facd`. It tracks `used`, `perfect` and `landed`. Stage 5's tracker can count a withheld style as the intended shot when the experimental lock is on, and its ordinary paddle-hit signal excludes serves. Validate actual-shot evidence before using those counters for spending eligibility. When migrating, retain existing counts, earned tiers and unlocked shots. A trial finish, match award and XP spend should each survive retries without double-crediting or deducting twice.

## Build order and phone gates

1. **Result and one complete shot.** Add **How to use** for recorded Roll Dink progress and make its Viewer and existing feeder work end to end. Validate Start, Auto, Pause, Manual, resume and Done on the phone. Back restores the same Result. Keep the existing free trial and match unlocks available throughout.
2. **Tree and routes.** Convert the Shot Book to Tree and List, add Practice and Profile routes, and verify the other two pilot presets. Back from a shot restores its selected node. Add branches, verified clips and feeds in small groups.
3. **Optional XP spend pilot.** Add the saved Shot XP pool after results attribution matches real play. Test the optional early unlock against free trials. A player must be able to explain which balance they are spending and why their shot is eligible. Verify older saves, rated parity, completion receipts and interrupted spend recovery.
4. **Equipment.** Build the first outfit plus paddle preview across both team palettes, then produce the rest of the [cosmetic batch](UI_UX_COMPONENTS_AND_ASSETS.md#outfit-and-paddle-expansion).

For the first usability session, ask players to find a shot from Home, learn its trigger, replay it slowly, start a feed and return to the same viewer without help. Run the existing shot, trial, practice, route and progression checks as applicable. Run the [gameplay bench](BENCH_RULES.md) for any change to contact, shot selection, style locks or feed behavior. The first delivery target is a single useful shot journey from **Result → How to use → Try It → Auto Feed**.
