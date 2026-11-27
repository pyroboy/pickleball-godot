# V2 decisions

Every choice made where the plan was silent or the code proved it wrong, one line each with its reason.

- Step 0: test runs use `--profile-root=user://swarm_v2/<package>/`, because `player_profile.gd` ignores a non-`user://` root and would fall back to the real profile.
- Step 0: `settings_keys_test` runs with its own Run line, without `--pin-settings`, because it tests unpinned settings reads and spawns its own pinned child.
