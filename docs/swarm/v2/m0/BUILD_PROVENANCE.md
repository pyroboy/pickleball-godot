# Build provenance (Milestone 0)

Written 2026-11-27 by package `m0-build-provenance`, branch `swarm/v2-m0-build-provenance`.
Nothing here changes game code; the only thing run on the phone was a read-only `devicectl` listing.

## 1. The build that will be tested

| Field | Value |
|---|---|
| Base | `swarm/v2-integration` at `eaca85b` ("V2 Step 0: baseline and reference bench") on top of `99a1ba9` (= `main`: Stage 5 + the V2 plan files). Code outside `docs/` at `99a1ba9` is identical to `857facd` (`swarm/integration`, Stage 5). |
| Version / build in the repo | `scripts/build_info.gd`: `VERSION "0.3.28"`, `BUILD 31`. Both presets: `short_version="0.3.28"`, `version="31"`. |
| Bundle id | `com.arjomagno.arjostylepickleball.ios` (both presets; never changes) |
| App name on the phone | "Pixel Pickleball" (`config/name.ios`); Xcode project, scheme and product are `PixelPickleball` |
| Min iOS | 15.0 |
| `app_store_team_id` | empty in the repo (both presets). Set only in a scratch copy (the memory note gives `R5TBVBKJR4`). |
| Renderer | `gl_compatibility` (desktop and mobile) |
| Engine | Godot 4.6.3 stable (`7d41c59c4`), `$HOME/Documents/Codex/2026-10-15/task/duos-integration/toolchain/Godot.app/Contents/MacOS/Godot` (iOS templates inside the app's `editor_data/`) |
| Native library | C++ GDExtension `PickleNative` / `PickleCards`, `native/pickle_native.gdextension`; iOS libs in `native/bin` |
| Preset for the developer's phone | **"iPhone"** (`custom_features=""`). Never "iPhone Beta". |
| Device | the developer's iPhone 15 Pro (iPhone16,1), `00008130-001675341460001C`, listed by `xcrun devicectl list devices` as "available (paired)" on 2026-11-27 |
| Installed on that device now | `Pixel Pickleball`, version 0.3.28, **build 172** (read-only: `xcrun devicectl device info apps --device 00008130-001675341460001C`) |

### How `RuntimePolicy.beta_build` is set

`scripts/runtime_policy.gd`: `beta_build = OS.has_feature("beta") or OS.get_cmdline_user_args().has("--beta")`.
The "beta" feature exists only in an export whose preset has `custom_features="beta"` ("iPhone Beta"). On the Mac
and in headless tests use the `--beta` user arg (after `--`). The "iPhone" preset therefore gives `beta_build = false`,
which with `mobile_runtime` is what keeps the developer-only screens (Pose Studio today, Pose Editor under Settings >
Developer tools in V2) on the developer's own build.

### The two presets: every field that differs

Checked with `diff` of `[preset.0]` against `[preset.1]` in `export_presets.cfg`. Everything else (platform, filters,
bundle id, version, min iOS, icon, entitlements, plist content, arm64, `export_project_only=true`, tracking off) is equal.

| Field | "iPhone" (preset.0) | "iPhone Beta" (preset.1) |
|---|---|---|
| `name` | `iPhone` | `iPhone Beta` |
| `runnable` | `true` | `false` |
| `custom_features` | `""` | `"beta"` |
| `user_data/accessible_from_files_app` | `false` | `true` |
| `user_data/accessible_from_itunes_sharing` | `false` | `true` |

`tools/export_presets_test.gd` (7 checks) and `tools/player_profile_tests.gd` (46 checks) guard the presets and
that preset versions equal `BuildInfo`.

## 2. Build 172: tied to source or not

**Verdict: build 172 source is not reproducible from git as a tree. It stays a separate observation.** It is the
build-171 scratch tree plus the swarm's changes, and that scratch tree no longer exists. The closest commit is
`99a1ba9` (same code as `857facd`), and everything that is known to be in build 172 is present in it.

Evidence (all read-only):

- Memory note `iphone-build-install` (entries 2026-11-26 to 2026-11-27): build 172 = build 171's scratch tree
  (`.../eadfc2e2-0977-4567-abda-8a80801689a2/scratchpad/b172`) + `git diff swarm/base..swarm/integration` (docs left
  out), exported with the "iPhone" preset; 205 files added, 31 copied, 1 merged with `git merge-file`, 1 conflict
  (`tools/bench.sh`, taken from the branch). Version bumped to 172 in both presets and `build_info.gd` in that tree only.
- Build 171's scratch tree (`.../24fef437-.../scratchpad/b171`) and the b172 tree are gone: `/private/tmp/claude-501/`
  holds no scratchpad with either name. Nothing to diff against.
- `swarm/base` = `967cded` is "a snapshot of the main checkout working tree (2026-11-27)", an ancestor of `99a1ba9`.
  The builds 168 to 171 changes are in it and in `99a1ba9`: `stroke_stride_steps` (`player_leg_ik.gd`, `perf_toggles.gd`)
  and `hold_continues_prepose` / `_hold_start_pose` (`human_contact_controller.gd`, `perf_toggles.gd`).
- `git diff 967cded 99a1ba9` on those three files: only `human_contact_controller.gd` differs, by the Stage 4
  `lock_options(game)` merge into the two shot dictionaries (16 lines added, 2 changed). That is a Stage 5 change that
  build 172 also carried.
- `git diff 857facd 99a1ba9 -- . ':!docs'` is empty: code in `main` equals `swarm/integration`.

What cannot be proved: whether the main checkout's working tree (snapshotted as `967cded`) equalled build 171's scratch
tree file for file. Build 171 was assembled from a chain of scratch trees (b161 to b171), not from git, so a small
difference is possible. What differs from `99a1ba9` as far as can be told: version/build (172 vs 31 in the repo), and
possibly files outside the listed changes. The phone's build 172 has no recorded commit; treat its play as "Stage 5
as of 2026-11-27" and compare by behaviour, not by hash.

## 3. Reproducible phone build recipe (up to, not including, signing and install)

Proved on 2026-11-27 from `swarm/v2-integration` `eaca85b` content, under the team lock, in
`scratch/m0-build-provenance/` (`S` below = `/Users/arjomagno/Documents/github-repos/pickleball-godot-v2-wt/scratch/m0-build-provenance`).
`G` = `$HOME/Documents/Codex/2026-10-15/task/duos-integration/toolchain/Godot.app/Contents/MacOS/Godot`.
`L` = `/Users/arjomagno/Documents/github-repos/pickleball-godot-v2-wt/bin/with_lock.sh` (the team lock; absolute, so run from any folder).

1. **Scratch copy.** `mkdir -p $S/tree $S/out $S/profile`, then
   `git -C /Users/arjomagno/Documents/github-repos/pickleball-godot-v2 archive swarm/v2-integration | tar -x -C $S/tree`
   (always the integration branch, never a package worktree). Record `git -C /Users/arjomagno/Documents/github-repos/pickleball-godot-v2 rev-parse swarm/v2-integration` as the build's commit (`eaca85b573d53c72a8140bee1b1e90fe4b87e768` when proved).
2. **Import cache.** `cp -R <integration worktree>/.godot $S/tree/.godot`.
3. **Native libraries.** `native/` is tracked except `native/bin/libgodot-cpp.ios.xcframework/` (gitignored). Copy it:
   `cp -R /Users/arjomagno/Documents/github-repos/pickleball-godot/native/bin/libgodot-cpp.ios.xcframework $S/tree/native/bin/`.
   The other three files in the archive (`libpickle_native.ios.a`, `libpickle_native.macos.dylib`, the ios xcframework)
   were byte-identical to the main checkout's (checked with `cmp`).
4. **Team id, scratch copy only.** In `$S/tree/export_presets.cfg` set `application/app_store_team_id="R5TBVBKJR4"` on
   preset.0 ("iPhone") only (`sed -i '' '/^\[preset.0.options\]/,/^\[preset.1\]/ s/app_store_team_id=""/app_store_team_id="R5TBVBKJR4"/'`).
5. **Version.** Leave 0.3.28 / 31 until the lead has read the installed build (now 172) and picks the next number up.
   **Bump rule:** set `application/version` in BOTH presets AND `BUILD` (and `VERSION` if the short version moves) in
   `scripts/build_info.gd`, in the scratch copy only. `tools/player_profile_tests.gd` fails if they differ; run it in
   the scratch copy after the bump.
6. **Import (new step found here).** `*.import` files are gitignored, so a `git archive` has none and the first run fails
   with "no resource loaders" for `.wav`, `.png` and the pixel font. Run once, under the lock:
   `$L perl -e 'alarm 600; exec @ARGV' "$G" --headless --path $S/tree --import` (4.8 s with the copied cache; writes 55 `.import` files and `.godot/extension_list.cfg` = `res://native/pickle_native.gdextension`).
7. **60 s autoplay, script errors.**
   `$L perl -e 'alarm 600; exec @ARGV' "$G" --headless --path $S/tree --fixed-fps 60 --quit-after 3600 res://scenes/game.tscn -- --mobile-runtime --autoplay --doubles --seed=1 --pin-settings --profile-root=$S/profile`
   Result: exit 0, 10.4 s wall, 0 lines matching `script error|parse error|error:` other than the usual
   "4 resources still in use at exit" (exit noise). Without step 6 the same command printed 1,816 error lines.
8. **Export.**
   `$L perl -e 'alarm 600; exec @ARGV' "$G" --headless --path $S/tree --export-release "iPhone" $S/out/PixelPickleball.xcodeproj`
   Result: exit 0, 5.4 s. Output: `PixelPickleball.xcodeproj`, `PixelPickleball.pck`, `PixelPickleball.xcframework`, `MoltenVK.xcframework`,
   `PixelPickleball/` (plist, entitlements, assets, `dylibs/native/bin/{libpickle_native.ios.xcframework,libgodot-cpp.ios.xcframework}`).
9. **Not done here (the lead's final build, decision 6):** `xcodebuild`, `devicectl install`.
   The memory note's command with the scheme name corrected (this project's scheme is `PixelPickleball`, the note's
   `ArjostylePickleball` is from an older name):
   `xcodebuild -project $S/out/PixelPickleball.xcodeproj -scheme PixelPickleball -configuration Release -destination id=00008130-001675341460001C -allowProvisioningUpdates DEVELOPMENT_TEAM=R5TBVBKJR4 CODE_SIGN_IDENTITY="Apple Development" CODE_SIGN_STYLE=Automatic build`
   (add `-derivedDataPath <dir>`), then `xcrun devicectl device install app --device 00008130-001675341460001C <...>.app`.
   Before that: read the installed build, copy `Documents` off (`xcrun devicectl device copy from --domain-type appDataContainer --domain-identifier com.arjomagno.arjostylepickleball.ios --source Documents --destination <dir>`; retry on "Connection interrupted"), give the next number up.

### What the export holds (to compare a later build against)

| Item | Value |
|---|---|
| Export log | `$S/export.log` (1,234 lines); warnings: "Detected another project.godot at res://tools/bench_window" (ignored folder), "Property not found: application/boot_splash/fullsize"; no errors |
| Native library stored | `res://native/pickle_native.gdextension` stored in the pck; `PixelPickleball/dylibs/native/bin/` holds both iOS xcframeworks; the pbxproj names `pickle_native` 3 times |
| Shaders stored | 32 `*.gdshader` lines stored (plus `.gdshaderinc` files), e.g. `ball_soft`, `card_shadow_soft`, `pixel_card_soft`, `paddle_blur` |
| Files stored in the pck | 1,118 "Storing File" lines; sorted list `$S/pck_files.txt`, sha1 of that list `36ee38bf4c8dd4009b1762aee35303da823941b7` |
| `PixelPickleball.pck` | 8,375,724 bytes, sha256 `a72ad3bccec6822c09f394b175e4503a87b0d20d4445f257beba8a730ba74f8c` |
| `libgodot-cpp.ios.xcframework` (gitignored, copied from the main checkout; linked by xcodebuild, not in the pck) | sha256 of `ios-arm64/libgodot-cpp.ios.template_release.arm64.a`: `417dd379032a3b8b5469eec3f38e25f3ff3481221625a12960bad8a5cfc31276` |
| `libpickle_native.ios.xcframework` (tracked; linked, not in the pck) | sha256 of `ios-arm64/libpickle_native.ios.a`: `f04d53aad99981920cbdf62ab652d8dc542caf59bd72d333603c3b2747c45976` |
| Repeatable | a second export of the same tree gave the identical pck sha256 |
| Xcode settings | `MARKETING_VERSION 0.3.28`, `CURRENT_PROJECT_VERSION 31`, `PRODUCT_BUNDLE_IDENTIFIER com.arjomagno.arjostylepickleball.ios`, `DEVELOPMENT_TEAM R5TBVBKJR4` (scratch only), `IPHONEOS_DEPLOYMENT_TARGET 15.0`, display name "Pixel Pickleball" |

The pck hash is for the content of `eaca85b`; any package merged later changes it. The lead records the pck hash, the commit and both library hashes again on
the final tree (rebuilding the native libraries in the main checkout changes the binary without changing the pck).

## 4. Not covered

Seconds to first serve, load time and seconds to the next match from the play log (the plan asks for them in M0) were not
measured here: the brief gave this package provenance and the recipe only. Whether the Mac build runs on the phone,
frame rate, heat and any phone capture are hand-off.
