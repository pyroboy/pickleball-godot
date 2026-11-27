# V2 hand-off

Everything a person must do, in order, folded together with what is still open in `docs/swarm/HANDOFF.md`.

## Milestone 0

From `docs/swarm/v2/packages/m0-build-provenance.md`; recipe and fingerprint in `docs/swarm/v2/m0/BUILD_PROVENANCE.md`.

1. (Lead, final phone build) Re-read the installed build (172 on 2026-11-27: Pixel Pickleball 0.3.28 (172)) and copy the app's `Documents` off the phone first. Pick the next number up; bump both presets and `build_info.gd` in the scratch copy; run `player_profile_tests`; record `git rev-parse swarm/v2-integration` as the build commit; re-hash the pck and both iOS static libraries (libgodot-cpp, libpickle_native) on the final tree against the BUILD_PROVENANCE.md fingerprint; `xcodebuild` with the identity override and scheme `PixelPickleball`; install; confirm the number on the phone.
2. (Person, phone) Capture Home, the first lesson, a full Casual match and an AI Rated match, each with a clean save and with an existing Stage 5 save on the new build; pull `Documents/perf.jsonl` and the play log afterwards (`tools/phone_perf.sh`).
3. (Person or lead) Update the memory note `iphone-build-install`: scheme `PixelPickleball`, the `--import` step in the scratch copy, `libgodot-cpp.ios.xcframework` is untracked and copied from the main checkout.
4. (Open) Mac timings for Milestone 0 (seconds to first serve, load time, seconds to the next match) were not taken by this package.
