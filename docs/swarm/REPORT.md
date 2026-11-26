# Swarm report

Run started 2026-11-27. Scope: Stages 1 to 5 of `docs/GAME_INTERFACE_UPDATE.md`.
Branches: `swarm/base` (copy of the main checkout's working tree), `swarm/integration` (the result).

## Baseline (on `swarm/base`, before any package)

- Headless smoke check: one line, `ERROR: 2 resources still in use at exit` (present before the swarm).
- Tool tests: all pass except
  - `tools/human_shot_choice_tests.gd`: 9 checks, 1 failed ("tap/hold boundary at 0.18 s of a 0.45 s charge"). Present before the swarm.
  - `tools/autopose_handles_tests.gd`: passes (54 checks) but prints one script error (`Invalid access of index '3' on ... PackedByteArray`). Present before the swarm.
  - `tools/fault_tests.gd`: 41 checks, 0 failed, 1 known gap (the kitchen-line serve).
- Bench `swarm_base` (seed 1, 60 s, Easy): 3 points, 0 script errors. A second run of the same seed is `IDENTICAL`, so `IDENTICAL` against it proves "plays as today".
