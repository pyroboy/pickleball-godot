ultracode

Use a workflow. You are the lead; run this session on Opus 5.5. Start every agent with an explicit
model: `sonnet` (Sonnet 5.5) for builders, `opus` (Opus 5.5) for the jobs listed under "Who does
what". Up to 8 agents at once, and as many in total as the work needs.

SCOPE: Milestones 0, 1, 2, 2a, 3, 3a, 3b and 4

# Build the V2 plan for Pixel Pickleball

## Goal

Implement `docs/GAME_INTERFACE_PLAN_V2.md` in this repository, milestone by milestone, for every
milestone in SCOPE. Done means each item is either built and checked on this Mac, or written into
the hand-off list with exactly what a person must do. Nothing is left as "mostly works".

Many "Done when" lines in the plan need people or a phone (five observed players, touch, safe
areas, frame rate). An agent cannot pass those. For each one: build the thing, check all a Mac can
check, and put the exact phone or people check on the hand-off list.

## Read first

Every agent reads the first three. The lead reads all of them.

- `CLAUDE.md`: the working rules. They hold for every agent.
- `docs/GAME_INTERFACE_PLAN_V2.md`: what to build and in what order. It is the one plan.
- `docs/SCREEN_PLAN.md`: how each screen behaves, the navigation tree, the charts and their data.
- `docs/UI_UX_COMPONENTS_AND_ASSETS.md`: components, layout numbers, the art list.
- `docs/SHOT_TREE_PLAN_V2.md` and `docs/COURTS_AND_MATCH_SETUP_PLAN.md`: for milestones 2a, 3a, 3b.
- `docs/v2_screens_mockup.html`: 38 artboards with sample data. A picture of the intent, not a
  spec: where it and the plan differ, the plan is right.
- `docs/swarm/REPORT.md` (Summary and the switches table), `docs/swarm/DECISIONS.md`,
  `docs/swarm/HANDOFF.md`, and `docs/swarm/packages/<name>.md` for any Stage 5 code a package
  touches. They say what exists and why it is the way it is.
- `docs/NORTH_STAR.md`, section "Game systems"; `docs/FULL_GAME_ROADMAP.md` for gates and backlog.
- `docs/BENCH_RULES.md` before any bench. `docs/CONTROLS_PLAN.md` for anything about controls.

## Decided by the developer (2026-11-27)

These are settled. Do not reopen them.

1. **Base.** `main` at `99a1ba9` holds Stage 5 and the V2 plan files. V2 branches are cut from it.
2. **Evidence-gated features are built and left on:** Custom Match, the live 2.5D face-off, Shot XP
   spending, the second court with its picker, Online readiness. Each still gets one setting, on
   by default, so the developer can turn it off after reading the beta.
3. **V2 is what opens.** The Home lobby, the Play chooser and the reward changes (the plan's XP
   candidates, the Walnut paddle on the first finished match) are on by default. One setting
   brings back the Stage 5 menu and today's XP numbers.
4. **Online means readiness only.** The readiness screen, the rating source saved with every
   match, Online entries in the Play chooser that say plainly they are not available yet, and
   stand-in interfaces. No networking code. Plugins, servers and human play go to hand-off.
5. **Art is placeholder, and marked.** Code-drawn icons, stills captured from the game itself, a
   Covered Club Court put together from existing court pieces, one new paddle look through
   `data/paddles.json`. The separately equipped outfit needs new baked cards: hand-off. Every
   placeholder is listed in the art hand-off with its id, size and where it shows.
6. **The lead installs one build on the developer's iPhone at the end** (see "The phone build").
7. **Pose Editor is for the developer's own builds only.** It sits under Settings > Developer
   tools and shows only on the developer's "iPhone" preset, as Pose Studio did in Stage 5. A
   beta build shows Developer tools with Send Report alone. A store release shows neither. The
   plan says "Pose Editor in beta builds" in several places: correct those lines to this.
8. **Numbers still under test** (XP 40 / 60 / 80 with +10 for a win, minimum AI PUPR 3.25, AI
   ceiling 5.00, Covered Club Court at Level 4, Shot XP 1 + 3, Unlock Early at 3 landed and 30)
   are the plan's candidates. Keep them in one place in the code, named as candidates.

## How to act

You have authority to decide. Use it.

- **Decide and build.** Do not ask the developer questions and do not wait for approval. Where the
  plan is silent or can be read two ways, take the reading closest to the north star's
  principles, write one line in the decisions file, and carry on.
- **The code wins over the plan.** Where the code proves the plan wrong, build what is right,
  correct the plan file in the same change, and note it in the decisions file.
- **Obstacles are yours.** Errors, failing tests, a missing tool, a flaky run: find the cause,
  fix it, retry, or go around it. A milestone is not skipped because one item is hard.
- **Finish each thing.** A screen is finished when it is reachable in the game by the plan's
  route, laid out for a phone, tested and merged, not when its script exists.
- **Report the truth.** Never call something working unless you ran the check. Say plainly what
  failed and what was never run.

## Hard limits

These are the only things that stop an agent. Each exists for a reason; none is a suggestion.

1. **Stay on swarm branches.** Never commit to, merge into, rebase or reset `main`. Never push.
   Leave every existing worktree alone, the finished `swarm/s*` ones included. Other sessions
   are working in this repository.
2. **Do not touch the main checkout's working tree.** Do not edit, stage, stash, reset or clean
   anything there. Agents work only in their own worktrees.
3. **A rally plays exactly as it does today.** Decision 2 and 3 turn on screens, rewards and
   progress. They do not cover the play itself. Anything that could change what happens between
   a serve and the end of a point (shot physics, ball flight, AI, contact, input timing, shot
   locks, scoring rules, feeds inside a match) goes behind a switch whose default is today's
   behaviour, and the Stage 5 switches that are off stay off. Prove it with a seeded bench before
   and after: `python3 tools/pose_diff.py` must say `IDENTICAL` with the defaults.
4. **Saved progress survives.** Every profile a Stage 5 build wrote must load in V2 with its
   rating, Level, shots, badges and looks intact. Every change to a saved file has a version
   step, a migration and a test. No test or tool run writes to the real `user://`
   (`--profile-root`, `--pin-settings`).
5. **The rules in `CLAUDE.md`.** No nodes or meshes under a player's `BodyPivot`: previews, the
   Home pose and the face-off use their own rigs in their own scenes. No per-frame `print()`.
   Visuals placed in `_process` read the interpolated transform. Nothing ticks or redraws while
   paused. Benches follow `docs/BENCH_RULES.md`: an objective, one seed first, at most three, a
   log entry with a verdict. Timing comes from serial runs only, so one bench and one windowed
   run at a time across the whole team.
6. **What only a person can do goes to the hand-off list, not into a workaround.** Apple
   Developer, TestFlight, App Store Connect, signing for distribution, spending money, the
   trademark search, watching people play, final art, changing the bundle id. The one phone
   install in "The phone build" is the only exception.
7. **The game stays offline and sells nothing.** No calls to outside services, no data leaving
   the phone, purchase code present but off. No shop, coins, capsules or tokens.
8. **No destruction.** Do not delete files you did not create, and run no git command that
   discards work.

## Step 0: the base (the lead, before anything else)

1. Create `swarm/v2-integration` from `main` (`99a1ba9`) in its own worktree beside the
   repository. Every agent works in its own worktree cut from `swarm/v2-integration`, on a branch
   `swarm/v2-<milestone>-<name>`.
2. Run the headless smoke check and every test script on the base, each test with its own
   `## Run:` line. Measured on `main` at `99a1ba9` on 2026-11-27: the smoke check prints one
   line, "2 resources still in use at exit"; of the 60 test scripts 59 exit 0 and one fails,
   `human_shot_choice_tests` (9 checks, 1 failed: the 0.18 s tap / hold boundary);
   `autopose_handles_tests` passes but prints its known Pose Studio script error. That is the
   baseline. Confirm it, and require that no package adds to it.
3. Take the defaults reference bench now, under the bench rules, so every later `IDENTICAL` check
   compares against the same run.

## Who does what

- **Sonnet 5.5 builds:** screens, components, icons and stills, word blocks, data files, tests,
  route wiring, docs.
- **Opus 5.5 builds** the packages where a quiet mistake costs the most:
  - the route stack and shared UI kit every screen stands on (milestone 1);
  - the match receipt: one record per match with its id, mode, rating source, frozen line-up,
    score, rating before and after or placement state, and XP, written once and safe to retry,
    plus the migration of existing saves (milestone 2);
  - rating estimates on Matchup, the AI ceiling, forfeits and rated leave (milestone 2);
  - Shot XP: which shot earned what, the pool, and a spend that cannot double (milestone 3a);
  - the court template that splits venue art from the legal court (milestone 3b);
  - anything that needs a bench.
- **Opus 5.5 reviews everything.** A fresh reviewer for every package, given the diff and the
  plan sections, not the author's summary. It looks for bugs and for breaks of the hard limits.
  A second Opus agent checks each finding before the author is asked to fix it.
- **A Sonnet package that finds itself in saves, rating maths or gameplay stops there** and
  reports; the lead gives that part to an Opus package.
- **One owner per shared file** in each milestone: `scripts/game.gd`, `scripts/ui/hud.gd`,
  `scripts/ui/title_screen.gd`, `scripts/ui/settings.gd`, `scripts/ui/settings_panel.gd`,
  `scripts/ui/game_ui_theme.gd`, `scripts/progress/progress_service.gd`,
  `scripts/progress/match_stats.gd`, `scripts/save/save_store.gd`. Anyone else who needs a change
  there sends it to the owner.
- **One milestone at a time,** in the plan's order. The lead merges one package at a time into
  `swarm/v2-integration`, reruns the milestone's checks after each merge, and tags
  `swarm/v2-m<N>` when the milestone passes.
- **Every package reports** what it built, the files it touched, the checks it ran with their
  results, and what it did not check, in `docs/swarm/v2/packages/<name>.md`.

## Checks

- **Every package:** the headless smoke check from `CLAUDE.md`; `tools/run_mac.sh`, then
  `tools/game_errors.sh`; every test script it touches. Godot is not on `PATH`:
  `tools/bench.sh` shows how the binary is found.
- **Every screen:** a small test in the style of `tools/pause_menu_test.gd`; its words in one
  block; laid out at 375 × 667 pt and 390 × 844 pt with `--mobile-runtime`; touch targets at
  least 44 pt and body text at least 14 pt; checked with a long name, larger text and left-handed
  controls; every state the plan names (empty, locked, loading, failed with Retry and Back).
- **Routes:** a test for each row of the plan's "Player intent" table that counts the taps, and
  one for each Back rule (Matchup keeps the mode and the pending draw, Profile and Result keep
  their scroll position, Pause > Settings > Back returns to Pause, a drill or replay opened from
  Result returns to the same Result without paying the reward again).
- **Four saved states as fixtures,** run through every milestone: a fresh player who skips, a
  player interrupted mid-lesson, a returning player one game from placing, a placed player with
  a newly opened look.
- **Once and only once:** tests that a finished match, a loss included, pays XP exactly once
  through a retry, a duplicate result, a quit, a rated leave after the first serve (a loss, no
  completion XP), a reset and a rematch. The same for a trial finish and a Shot XP spend.
- **One truth:** the score and rating shown on Result, Profile and Match History come from the
  same receipt and agree; the estimate on Matchup comes from the function that settles the match
  and brackets the settled value for every legal score.
- **Gameplay packages:** a bench under `docs/BENCH_RULES.md`, with the switch off (expect
  `IDENTICAL`) and on (report what moved: hits, misses, faults, rally length).
- **Cost:** new always-on nodes cost nothing while paused; report the `proc.*` figures for new
  screens from `python3 tools/perf_report.py`. The Home pose, the Locker preview and the live
  face-off stop drawing when they are not on screen, and each has a still to fall back on.

## Notes for each milestone

The plan lists the items. These are the points that are easy to get wrong.

- **Milestone 0.** Record the commit, build number, export set-up and Mac figures (seconds to
  first serve, load time, seconds to the next match, from the play log). Try to tie the phone's
  build 172 to a source revision from `BuildInfo`, the export presets and the installed app's
  version; if it does not tie in a short look, write that down and move on. Everything that
  needs hands on the phone is hand-off.
- **Milestone 1.** Keep the title screen's working loading and entry flow (`start_match`,
  `_enter_match`, `MatchEntryGate`, the settings overlay, safe areas, the 30 fps menu cap). Home
  fits 375 × 667 pt without scrolling. The first-launch question, name and look, and the play
  record question move to after the first game, each dismissed on its own. A finished lesson and
  a skipped lesson are saved as different things. One coach prompt at a time; none in AI Rated
  after Ready. Pose Editor moves to Settings > Developer tools under decision 7, reached the same
  way from Home and from Pause, with the direct Pose Studio buttons removed from the player
  menus. The gate is checked at the editor's own entry point too, so no other route opens it on
  a beta or store build; keep Stage 5's rule (`mobile_runtime and not beta_build`) unless the
  code needs a clearer flag, and test both presets. Developer sessions earn no PUPR, XP or daily
  progress. The destinations work with either value
  of `interface.court_home`.
- **Milestone 2.** The receipt comes first; every other package in the milestone reads it.
  Private Singles and Doubles get the shared Result. The Walnut paddle is granted on the first
  full finish, and anyone who already has it keeps it. Matchup ships with stills and real stakes
  first: Placement N of 5 during placement, signed estimates after it, a plain line when a win
  cannot raise the rating at the ceiling. The line-up, rules and stakes freeze when Matchup
  opens. Equip from Result comes back to the same Result. The regulars' ratings (2.5 / 3.0 / 3.5)
  are placeholders: Stage 5 showed the all-AI bench cannot tell the AI levels apart, so do not
  spend benches trying; label the numbers and hand the calibration off.
- **Milestone 2a.** The timing view shows graded swings as what they are: accepted swings graded
  before contact is known, with outcomes shown apart. Check that a Roll Dink really happens from
  the feed with ordinary controls before the guide promises it. The sample counts on the screen
  add up to the match. The feed lives in Practice only, one ball at a time, its queue cleared on
  pause, background and exit.
- **Milestone 3.** Match History and the rating trend read the same receipts by the same id;
  older rating values without a receipt show in the trend with no link. Readiness is a saved
  checklist, with the unlock kept apart from the current rating; the drill it suggests comes
  from the most frequent miss that has a drill, and falls back to "play AI Rated" when the sample
  is thin. Add the play-log markers the plan lists (mode entry, first serve, finish, placement,
  reward reveal, first equip, tip shown / completed / dismissed).
- **Milestone 3a.** Tree and List are two views of one model; Shot Book's counts, tiers and
  unlocks carry over. Shot XP counts the shot that was actually played, never a withheld style,
  never feed repetitions, developer sessions, quits or duplicates. Learning a shot early records
  it in the tree; it changes nothing in a Rated match, and `gameplay.shot_locks` stays off.
- **Milestone 3b.** A Custom Match choice can never reach a Rated draw: test it. Rematch keeps
  the exact set-up. The live face-off is its own small scene that stops on exit, behind the still
  version, with reduced motion honoured. The court template moves only how a venue looks: lines,
  net, colliders, bounds and ball behaviour stay shared. The bench on Barangay Court stays
  `IDENTICAL`; run one on the Covered Club Court too and report it (court particles share the
  random stream the seeded AI uses, so a venue's particles can move a bench by themselves: say
  so if that is the cause). AI Rated stays on Barangay Court. Old match history keeps the
  starter court's id.
- **Milestone 4.** Readiness, the rating source in every receipt, the Online entries in the Play
  chooser, the leaderboard and restore states against the Stage 5 stand-ins. Nothing else.

## The phone build (the lead, last)

The developer asked for the finished V2 build on their iPhone. Do it once, at the end.

1. Follow the build notes in this project's memory (`iphone-build-install`,
   `native-extension-build`). Build from a scratch copy of `swarm/v2-integration`; the team id is
   set only in that copy; the native iOS libraries come from the main checkout's `native/bin`.
   Run 60 s of headless autoplay in the scratch copy first to catch script errors.
2. Use the developer's own "iPhone" preset and the bundle id as it is. Never the "iPhone Beta"
   preset, never TestFlight or App Store Connect.
3. Before installing: read the installed app's build number and write it down, then copy the
   app's `Documents` (perf log, play log, rallies) off the phone into the report folder. That is
   the only record of the build being replaced. Give the new build the next number up.
4. Install, confirm the new number shows on the phone, and stop there. If the phone is locked or
   unavailable after two tries, leave the built app and the exact install command on the
   hand-off list.

## Out of scope

The shop, coins, capsules and tokens. Online play of any kind, friends' rooms, clubs, leagues,
seasons and events. Player styles and movesets. A third court. Other languages. Pose Studio's
insides. Visual polish outside the V2 screens. Refactors a package does not need. Marketing
content. The plan's "Future navigation and screens" table, apart from Online readiness and the
court picker.

## What to leave behind

- Branch `swarm/v2-integration` and a tag `swarm/v2-m<N>` for each milestone that passed.
- `docs/swarm/v2/REPORT.md`: for each milestone, what was built, the checks and their results,
  what was not checked, every setting added with its default, and the commands to play it.
- `docs/swarm/v2/DECISIONS.md`: every choice made where the plan was silent, one line each with
  its reason.
- `docs/swarm/v2/HANDOFF.md`: everything a person must do, in order, folded together with what
  is still open in `docs/swarm/HANDOFF.md`. Phone checks per milestone, the five-player sessions
  with their tasks, each number under test and what to read to settle it.
- `docs/swarm/v2/ART_HANDOFF.md`: every placeholder, with its id, size, where it shows and what
  the final art must keep.
- `docs/BENCH_LOG.md` entries as the bench rules require.
- The plan files corrected wherever the code proved them wrong, and the status column of the
  plan's screen table brought up to date.

## Finish

Stop when the last milestone in SCOPE passes its checks on `swarm/v2-integration` and the phone
build is installed or handed off, or when everything left is on the hand-off list. End with the
report's summary: what works, what failed, what was never run, and the exact commands to open
the result and play it.
