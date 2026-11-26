ultracode

Use a workflow: fan out Opus agents (model `opus` for every agent you start), up to 8 at once and
as many in total as the work needs. You are the lead.

SCOPE: Stages 1 to 5

# Build the plan for Pixel Pickleball

## Goal

Implement `docs/GAME_INTERFACE_UPDATE.md` in this repository, stage by stage, for every stage in
SCOPE. Done means each item in those stages is either built and checked, or written into the
hand-off list with exactly what a person must do. Nothing is left as "mostly works".

## Read first

Every agent reads the first two. The lead reads all of them.

- `CLAUDE.md`: the working rules. They hold for every agent.
- `docs/GAME_INTERFACE_UPDATE.md`: what to build. It is the one plan.
- `docs/NORTH_STAR.md`, section "Game systems": the decisions and rules behind the plan.
- `docs/FULL_GAME_ROADMAP.md`: gates, risks and the backlog. Backlog items are out of scope.
- `docs/CODE_PANEL_REVIEW.md`, "The code in numbers": what already exists.
- `docs/BENCH_RULES.md` before any bench. `docs/CONTROLS_PLAN.md` for anything about controls.

## How to act

You have authority to decide. Use it.

- **Decide and build.** Do not ask the user questions and do not wait for approval. Where the
  plan is silent or can be read two ways, take the reading closest to the north star's
  principles, write one line in the decisions file, and carry on.
- **The code wins over the plan.** Where the code proves the plan wrong, build what is right,
  correct the plan file in the same change, and note it in the decisions file.
- **Obstacles are yours.** Errors, failing tests, a missing tool, a flaky run: find the cause,
  fix it, retry, or go around it. A stage is not skipped because one item is hard.
- **Finish each thing.** A screen is finished when it is reachable in the game, laid out for a
  phone, tested and merged, not when its script exists.
- **Report the truth.** Never call something working unless you ran the check. Say plainly what
  failed and what was never run.

## Hard limits

These are the only things that stop an agent. Each exists for a reason; none is a suggestion.

1. **Stay on swarm branches.** Never commit to, merge into, rebase or reset `main`. Never push.
   Leave the other worktrees alone (`pickleball-godot-iphone-duos`, `pickleball-godot-pixel`,
   `pickleball-godot-poses`). Other sessions are working in this repository.
2. **Do not touch the main checkout's working tree.** It holds about 190 changed or new files
   from other sessions, these plan files among them, none committed. Do not edit, stage, stash,
   reset or clean anything there. Step 0 copies it.
3. **Today's game plays exactly as it does until a switch is turned on.** Every change that
   could alter gameplay goes behind a setting or switch whose default is today's behaviour:
   Real speed, both short game formats, AI skill per player, the kitchen-line serve fix, the
   open play draw. Prove it with a seeded bench before and after:
   `python3 tools/pose_diff.py` must say `IDENTICAL` with the defaults.
4. **The rules in `CLAUDE.md`.** No nodes or meshes under a player's `BodyPivot`. No per-frame
   `print()`. Visuals placed in `_process` read the interpolated transform. Nothing ticks or
   redraws while paused. Benches follow `docs/BENCH_RULES.md`: an objective, one seed first, at
   most three, a log entry with a verdict. Timing comes from serial runs only, so one bench runs
   at a time across the whole team.
5. **What only a person can do goes to the hand-off list, not into a workaround.** Anything on
   a phone, Apple Developer, TestFlight, App Store Connect, signing, spending money, the
   trademark search, watching people play, choosing between the two short formats, changing the
   bundle id.
6. **The game stays offline and sells nothing.** No calls to outside services, no data leaving
   the phone, purchase code present but off.
7. **No destruction.** Do not delete files you did not create, and run no git command that
   discards work.

## Step 0: a safe base (the lead, before anything else)

1. Copy the main checkout's working tree, tracked changes and untracked files alike, into a new
   branch `swarm/base` without changing the checkout, its index or its branch. Use a temporary
   index: set `GIT_INDEX_FILE` to a scratch file, `git add -A`, `git write-tree`,
   `git commit-tree` on top of `HEAD`, then `git branch swarm/base <commit>`.
2. Create `swarm/integration` from it in its own worktree. Every agent works in its own
   worktree cut from `swarm/integration`.
3. Run the headless smoke check and the rule tests on the base. Whatever fails there is the
   baseline: record it, and require that no package adds to it.

## How to organise the work

- **One stage at a time,** in the plan's order. Inside a stage, split the work into packages
  that own different files.
- **One owner per shared file.** `scripts/game.gd`, `scripts/ui/hud.gd`,
  `scripts/ui/title_screen.gd` and `scripts/ui/settings.gd` each have a single owner per stage;
  anyone else who needs a change there sends it to that owner.
- **A fresh reviewer for every package.** Give the reviewer the diff and the plan, not the
  author's summary. It looks for bugs and for breaks of the hard limits.
- **The lead merges one package at a time** into `swarm/integration` and reruns the stage's
  checks after each merge. Tag `swarm/stage-N` when a stage passes, then start the next.
- **Every package reports** what it built, the files it touched, the checks it ran with their
  results, and what it did not check.

## Checks

- **Every package:** the headless smoke check from `CLAUDE.md`; `tools/run_mac.sh`, then
  `tools/game_errors.sh`; every test script it touches.
- **Every new screen:** a small test in the style of `tools/pause_menu_test.gd`, its words kept
  in one place, the ten screen rules in the plan, portrait at 720×1280 and on a phone 667 pt
  tall, run with `--mobile-runtime`.
- **Rules:** `tools/rule_tests.gd`, `tools/fault_tests.gd`, `tools/flight_tests.gd` and the
  other test scripts. Each exits 1 on a failure.
- **Gameplay packages:** a bench under `docs/BENCH_RULES.md`, with the switch off (expect
  `IDENTICAL`) and on (report what moved: hits, misses, faults, rally length).
- **Cost:** new always-on nodes cost nothing while paused; report the `proc.*` figures for new
  screens from `python3 tools/perf_report.py`.
- Godot is not on `PATH`. `tools/bench.sh` shows how the binary is found.

## Notes for each stage

The plan lists the items. These are the points that are easy to get wrong.

- **Stage 1.** Keep the working loading and entry flow of the title screen. The profile and the
  play log carry a version number from the first build. Send report makes one zip. The in-game
  guide text must describe the live tap and hold controls (`scripts/human_shot_choice.gd`), not
  the old spin buttons. The kitchen-line serve fix ships behind its switch, off.
- **Stage 2.** Real speed and both short formats are settings with rule tests. The smallest open
  play court has six AI regulars at one AI level, a random draw, the court board and the
  matchup screen shown while the court loads. Measure partner quality with `--bench-human`.
  Changing all four players between games must not need the loading step.
- **Stage 3.** Saving first: version number, backup copy, checksum. Game Center and iCloud sit
  behind one small interface with a local stand-in, and the real plugin goes to the hand-off
  list. AI skill becomes per player and separate from the human's assists. The rating's name
  lives in one place in the code, shown with the line "The Pixel Pickleball rating system" and
  marked provisional until it settles.
- **Stage 4.** The tab bar appears only when three tabs exist. Badges and unlocks are looks
  only.
- **Stage 5.** Check photo mode's hide button before building a replay view. Boards and the
  share button use the same interface as saving. Analytics is opt-in and local until a person
  chooses a service.

## Out of scope

The backlog in `docs/FULL_GAME_ROADMAP.md`. Pose Studio. Visual polish outside the new screens.
Refactors a package does not need. Marketing content.

## What to leave behind

- Branches `swarm/base` and `swarm/integration`, and a tag `swarm/stage-N` for each stage that
  passed.
- `docs/swarm/REPORT.md`: for each stage, what was built, the checks and their results, and
  what was not checked.
- `docs/swarm/DECISIONS.md`: every choice made where the plan was silent, one line each with
  its reason.
- `docs/swarm/HANDOFF.md`: everything a person must do, in order. Phone tests, TestFlight, each
  switch to turn on with its bench result, plugin choices, the trademark search.
- `docs/BENCH_LOG.md` entries as the bench rules require.
- Plan files corrected wherever the code proved them wrong.

## Finish

Stop when the last stage in SCOPE passes its checks on `swarm/integration`, or when everything
left is on the hand-off list. End with the report's summary: what works, what failed, what was
never run, and the exact commands to open the result and play it.
