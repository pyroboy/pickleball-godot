# Package report: m0-build-provenance (Milestone 0)

Branch `swarm/v2-m0-build-provenance`, cut from `swarm/v2-integration` `eaca85b`. Docs only: no game code, no shared file.

## Built

`docs/swarm/v2/m0/BUILD_PROVENANCE.md`: base commit, BuildInfo, both preset set-ups with a table of differing fields,
the device and its installed build (172, read from the phone), the build 172 verdict, the reproducible recipe up to
signing, and the export fingerprint (pck sha256, file list hash).

## Files touched

- `docs/swarm/v2/m0/BUILD_PROVENANCE.md` (new)
- `docs/swarm/v2/packages/m0-build-provenance.md` (new, this file)

Scratch only (not committed): `scratch/m0-build-provenance/{tree,out,out2,profile,*.log,pck_files.txt}`.

## Checks

| Command | Result |
|---|---|
| `devicectl list devices` / `device info apps --device 00008130-...` (read-only, once) | device "available (paired)"; Pixel Pickleball 0.3.28 build 172 |
| `godot --headless --path . --quit-after 600` in the worktree (after one `--import`) | only "2 resources still in use at exit" (matches BASELINE.md) |
| `-s tools/player_profile_tests.gd -- --pin-settings --profile-root=user://swarm_v2/m0-build-provenance/` | 46/46 checks passed |
| `-s tools/export_presets_test.gd -- --pin-settings --profile-root=user://swarm_v2/m0-build-provenance/` | 7/7 checks passed |
| Scratch `--import` (under lock) | exit 0, 4.8 s |
| Scratch 60 s autoplay (`game.tscn --mobile-runtime --autoplay --doubles --seed=1 --pin-settings`, under lock) | exit 0, 10.4 s, 0 script errors (only "4 resources still in use at exit"); before `--import` it printed 1,816 error lines |
| Scratch `--export-release "iPhone"` (under lock), twice | exit 0 each, 5.4 s; native library and 32 shaders stored; pck sha256 identical both times |

## Not checked

- No xcodebuild, signing, install or launch (decision 6, the lead's final build).
- No Mac timings (first serve, load, next match) and no bench (no gameplay change).
- Whether build 172's tree equalled the main working tree snapshot `967cded` file for file: its scratch tree is gone.
- The `tools/export_presets_test.gd` and `player_profile_tests.gd` exit codes were read from their "checks passed" lines.

## Decisions (one line each)

- Build 172 is recorded as a separate observation, closest source `99a1ba9`; no source claim is made for it.
- The recipe gets a mandatory `--import` step in the scratch copy, because `*.import` files are gitignored and absent from `git archive`.
- `native/bin/libgodot-cpp.ios.xcframework` (gitignored) is copied from the main checkout read-only; the other native files come from the archive after a `cmp` against the main checkout's.
- The xcodebuild scheme and product are `PixelPickleball` (the memory note's `ArjostylePickleball` is from an older project name); the correction goes in the recipe.
- The pck sha256 and file-list hash are recorded as the fingerprint for later comparison; it must be retaken on the final tree.

## Hand-off

- (a) Lead's final phone build: read the installed build (172 on 2026-11-27) again, copy `Documents` off first, pick the next number up, bump both presets and `build_info.gd` in the scratch copy, run `player_profile_tests`, record `git rev-parse swarm/v2-integration` as the build commit, re-hash the pck and both iOS static libraries (libgodot-cpp, libpickle_native) on the final tree against the BUILD_PROVENANCE.md fingerprint, `xcodebuild` with the identity override and scheme `PixelPickleball`, install, confirm the number on the phone.
- (b) Phone was reachable, so the installed name and build are known (Pixel Pickleball 0.3.28 (172)); re-read it at install time.
- (c) Phone captures: Home, the first lesson, a full Casual match and an AI Rated match, each with a clean save and an existing Stage 5 save on the new build; pull `Documents/perf.jsonl` and the play log afterwards (`tools/phone_perf.sh`).
- Fold into `docs/swarm/v2/HANDOFF.md` and `DECISIONS.md`: the lines above. This package did not edit REPORT, HANDOFF, DECISIONS or BASELINE.
- Update the memory note `iphone-build-install` (scheme name, `--import` step, `libgodot-cpp.ios.xcframework` untracked): a person or the lead.

## Art hand-off

None.

## Review fixes (doc-only, no code, no test applies)

- BUILD_PROVENANCE.md: recipe step 1 now archives `swarm/v2-integration` from the integration worktree only, and records its `rev-parse` as the build commit.
- Step 6 (import) now runs under `bin/with_lock.sh`, like steps 7 and 8.
- "What the export holds" now records the sha256 of both iOS static libraries (libgodot-cpp `417dd379...1276`, libpickle_native `f04d53aa...5976`); the lead re-hashes both, the commit and the pck on the final tree.
- Hand-off: at final build time the lead also re-hashes both libraries and records `rev-parse swarm/v2-integration`.
- Review fix 2: recipe now defines `L` as the absolute lock script path; steps 6-8 use `$L`. Hand-off (a) now carries the re-hash and rev-parse step.
