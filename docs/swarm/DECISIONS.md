# Swarm decisions

One line per choice made where the plan was silent, with its reason.

- Setup: package worktrees live in `../pickleball-godot-swarm-wt/<name>` on branches `swarm/<name>`; the integration worktree is `../pickleball-godot-swarm`. Reason: keeps every write out of the main checkout.
- Setup: `docs/BENCH_LOG.md` uses git's union merge (`.gitattributes`). Reason: every package appends to it, and appends should never conflict.
- Setup: inside a stage, an integrator agent merges the packages one at a time and reruns the checks after each merge; the lead verifies the stage and tags it. Reason: the lead stays free to check results instead of resolving merges by hand.
- Setup: each package writes its report, decisions and hand-off lines to `docs/swarm/packages/<stage>-<name>.md`; the stage verifier folds them into the three summary files. Reason: one writer per file.
