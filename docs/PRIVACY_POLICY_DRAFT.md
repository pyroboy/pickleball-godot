# Pixel Pickleball: privacy policy (DRAFT)

**DRAFT. Not legal advice. A person reviews it, fills in the placeholders, hosts it at a public
web address, and puts that address in App Store Connect and in `scripts/launch_info.gd`
(`PRIVACY_POLICY_URL`).** Written for build 0.3.28 (31) and the Stage 5 launch plan
(`docs/GAME_INTERFACE_UPDATE.md`). Check it again against the build that ships: anything added
after this draft (a plugin, a purchase, an online feature) must be added here first.

Placeholders: `[SUPPORT_CONTACT]` = the value of `LaunchInfo.SUPPORT_CONTACT`; `[DATE]` = the day
the policy is published; `[DEVELOPER]` = the developer's legal name as on the App Store.

---

Last updated: [DATE]

Pixel Pickleball is made by [DEVELOPER]. This policy says what the game keeps, where, and who can
see it. The short version: **the game keeps your play on your iPhone, and nothing leaves your
phone unless you send it yourself.**

## What the game keeps on your iPhone

All of these files live in the game's own folder on your iPhone. Deleting the app deletes them.

| File | What is in it |
|---|---|
| `profile.json` (and its backup `profile.json.bak`) | Your progress: level, rating, shot book, badges, looks, records; the date and build of your first game; small choices such as whether you finished the controls lesson, where you heard of the game (if you answered), and the name you gave your player (if you gave one). |
| `play_log.jsonl` | One line per session, game, lesson and a few game events: date and time, build number, game mode, format, result, score, minutes played and how the game ended. Used to show your history and, if you send a report, to help fix problems. |
| `analytics.jsonl` (only if you turn it on) | Your **play record**, off until you turn on Settings › About › "Keep a play record". A short copy of the session, game and lesson lines: date, build, mode, result, how it ended, minutes, format, lesson steps and seconds, and the number of days since your first game. No device model, no name, no rally data. You can see every line (SEE) and delete it (DELETE); turning it off deletes it. |
| `settings.cfg` | Your settings (sound, camera, controls, difficulty and so on). |
| `rallies/` | Rallies you chose to save (REC or "save this rally"), for replays and photo mode. The newest 10 are kept. |
| `perf.jsonl` and its older copies | Frame times and how hard the phone worked, to find slow spots. No personal data. |
| `logs/` | The game engine's error log. |
| `reports/` | Reports you made with Send report (below). The newest 5 are kept. |
| Other game files | Custom poses and layout choices from the built-in pose tools. |

## What leaves your phone

**Nothing, by itself.** The game has no accounts, no ads, no tracking, no analytics service and
makes no network connections.

- **Send report (test builds).** When you press MAKE REPORT, the game packs one zip file into the
  `reports` folder. It holds: the performance logs, a list of the game's error messages, your 3
  newest saved rallies, a device file (iPhone model, iOS version, processor, graphics chip, screen
  size, language setting, build number), the play log, your profile files, and your play record
  if you keep one. The zip stays on your phone until **you** share it (for example from the Files
  app). Whoever you send it to can read it. We use reports only to fix the game and delete them
  when the problem is fixed.
- **Game Center and iCloud (once added).** A later version may save your progress to iCloud and
  show leaderboards and achievements through Game Center. That data goes to Apple under Apple's
  privacy policy; Game Center shows the alias you chose in Game Center, never the name you gave
  your player in the game. This policy will be updated before that version ships.
- **Purchases.** There are no purchases yet. If they are added, Apple handles the payment; the
  game only learns what was bought.

## Your name in the game

If you give your player a name, it is saved in `profile.json` on your phone and shown on your
own screens and on result pictures you choose to share. It is not sent anywhere by the game.

## Children

The game is made for everyone, children included. It collects no personal information from
anyone, has no chat, no accounts and no way for players to contact each other, and shows no ads.
A child's play stays on the phone in the same way.

## Your choices

- Turn the play record on or off, see it and delete it in Settings › About.
- Delete everything by deleting the app.
- Never press Send report, or delete a report in the Files app before sharing it.

## Changes

If this policy changes, the new version is posted at this address with a new date, and the game
will not start sending anything new without asking you first.

## Contact

Questions about privacy: [SUPPORT_CONTACT]
