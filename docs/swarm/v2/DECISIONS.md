# V2 decisions

Every choice made where the plan was silent or the code proved it wrong, one line each with its reason.

- Step 0: test runs use `--profile-root=user://swarm_v2/<package>/`, because `player_profile.gd` ignores a non-`user://` root and would fall back to the real profile.
- Step 0: `settings_keys_test` runs with its own Run line, without `--pin-settings`, because it tests unpinned settings reads and spawns its own pinned child.
- [m0-build-provenance] Build 172 is recorded as a separate observation with closest source `99a1ba9`; no source claim is made for it, because its scratch tree is gone.
- [m0-build-provenance] The phone build recipe has a mandatory `--import` step in the scratch copy, because `*.import` files are gitignored and absent from `git archive` (without it the autoplay printed 1,816 error lines).
- [m0-build-provenance] `native/bin/libgodot-cpp.ios.xcframework` (gitignored) is copied read-only from the main checkout; the other native files come from the archive after a `cmp` against the main checkout's.
- [m0-build-provenance] The xcodebuild scheme and product are `PixelPickleball`; the memory note's `ArjostylePickleball` is an older project name, corrected in the recipe.
- [m0-build-provenance] The pck sha256, file-list hash and both iOS static library hashes are the export fingerprint (`docs/swarm/v2/m0/BUILD_PROVENANCE.md`); they are retaken on the final tree.
