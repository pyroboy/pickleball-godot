# App Store privacy labels: proposed answers (DRAFT)

**DRAFT. Not legal advice. A person reviews it and enters the answers in App Store Connect ›
App Privacy.** Written for build 0.3.28 (31). The answers must match what the shipped build does:
check them again before every release that adds a plugin or an online feature.

Apple's question is about data **collected**: sent off the phone to the developer or a third
party and kept longer than needed to serve one request. Data that only lives on the phone is not
"collected".

## This build: Data Not Collected

| App Store Connect question | Proposed answer | Why |
|---|---|---|
| Do you or your third-party partners collect data from this app? | **No, we do not collect data from this app** | The game keeps everything on the phone (`docs/PRIVACY_POLICY_DRAFT.md`). It has no accounts, no ads, no analytics service, no crash reporter, no network calls in the game. |
| Tracking (data used to track across apps and websites) | **No** | No advertising identifier, no ad networks, no data brokers. The export presets have `privacy/tracking_enabled=false` in both iPhone presets (`export_presets.cfg`). |
| Privacy policy URL | `LaunchInfo.PRIVACY_POLICY_URL` once hosted | Required for every app; a person hosts the policy (hand-off). |

Notes for the person filling it in:

- **The opt-in play record** (`analytics.jsonl`, Settings › About) stays on the phone. It is not
  collected.
- **Send report** makes a zip that the player shares by hand (Files app, mail, messages). Apple
  treats data the user chooses to send by email or similar as not collected by the app, as long as
  the app does not send it itself. The zip holds the device model, iOS version, play log, profile
  (including the player's name if given) and saved rallies. If reports are later sent by the game
  itself (an upload button), the answers change: Diagnostics (crash data, performance data),
  Usage Data (product interaction) and possibly User Content and Identifiers, "not linked to
  identity" unless reports are tied to a person.
- **The player's name** stays in `profile.json` on the phone: not collected.
- **Developer link:** `scripts/debug/pose_studio_link.gd` opens a local (127.0.0.1) TCP port only
  when the game is started with the `--pose-studio=` command-line argument, which an iPhone app
  never receives. A person confirms it cannot start in the release build.
- **PrivacyInfo.xcprivacy:** Godot writes a privacy manifest into the exported Xcode project. A
  person opens the exported project and checks it: `NSPrivacyTracking` false, no tracking domains,
  no collected data types, and the "required reason" APIs the engine uses (file timestamps, system
  boot time, disk space, user defaults) listed with reasons Apple accepts. Apple rejects uploads
  whose manifest is missing reasons. This cannot be checked from the repository.

## What changes later

| When this ships | Changes to the answers |
|---|---|
| **Game Center** (leaderboards, achievements) | Apple's own Game Center data is Apple's, but Apple asks apps using Game Center to declare: **Identifiers › User ID** (the Game Center player id) and **Gameplay content / Other usage data** if scores are posted, "Used for App Functionality", "Linked to the user" (Game Center account), "Not used for tracking". |
| **iCloud save** (CloudKit or iCloud key-value) | Progress stored in the player's own iCloud is generally not "collected" (the developer cannot read it). If a CloudKit **public** database or a developer-readable store is used, declare **User Content › Other user content** / **Gameplay content**, App Functionality, linked to the user. |
| **A purchase plugin** (StoreKit) | **Purchases › Purchase history**, App Functionality, linked to the user, if the game or a server keeps or sends purchase records. StoreKit alone, with receipts checked on the device, usually needs nothing beyond that line. |
| **An analytics service** (any SDK or upload of the play record) | **Usage Data › Product interaction** (and **Diagnostics** if crash or performance data is sent), purpose Analytics; "Linked to the user" if an id ties lines to a person; **Tracking: Yes** only if combined with other companies' data. The opt-in switch stays, and the privacy policy must be updated first. |
| **Share button** (iOS share sheet) | Nothing: the player chooses where the picture goes. |
| **App Store rating prompt** (SKStoreReviewController) | Nothing. |

Every SDK added brings its own privacy manifest; a person reads each one into these answers.
