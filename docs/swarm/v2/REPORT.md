# Pixel Pickleball V2 build: report

- Run start: 2026-11-27
- Scope: Milestones 0, 1, 2, 2a, 3, 3a, 3b, 4 of `docs/GAME_INTERFACE_PLAN_V2.md`
- Integration branch: `swarm/v2-integration`, cut from `main` at `99a1ba9`

## Summary

_Filled in at the end of the run._

## Step 0

- Integration worktree `/Users/arjomagno/Documents/github-repos/pickleball-godot-v2` on `swarm/v2-integration`
  at `99a1ba9`; `.godot/` already imported.
- Baseline confirmed as the brief expects (details per test in `BASELINE.md`): smoke plain and with
  `-- --mobile-runtime --beta` prints only "2 resources still in use at exit"; 60 test scripts, 59 exit 0,
  `human_shot_choice_tests` 1 failed of 9 (0.18 s tap / hold boundary); `autopose_handles_tests` 54 / 0 with its
  known `studio_viewport.gd:646` script error (2 lines).
- `settings_keys_test` must run without `--pin-settings` (it tests unpinned reads itself): 193 / 0 that way,
  7 failed with the flag.
- Defaults reference bench `v2_base` (seed 1, 60 s, Easy, serial, team lock): 0 script errors, points 3, serves 4,
  rally 7.0 s, AI hits 22; scoped tick 2.89 ms (OK), worst tick 8.1 / 8.7 ms (over 6, as in Stage 5); IDENTICAL to
  the Stage 5 swarm base. Reference files and the comparison command: `pickleball-godot-v2-wt/ref/README.md`.
