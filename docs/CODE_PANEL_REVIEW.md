# Code Panel Review

Written 2026-11-27. Every role from the earlier plan panels, run against the game's code instead
of the plan: 76 roles here, and the 30 marketing roles in `docs/GAME_INTERFACE_UPDATE.md`,
section "Marketing in the code".

**How it was done.** One reviewer took each role in turn. The facts below come from counting
files, reading file headers and searching the code; nothing was run on a phone and no tool was
executed. The verdicts are judgements.

**Verdicts**
- **Good:** the code already does what this role wants.
- **Planned:** missing in the code, and already in the build plan or the backlog.
- **New:** missing or wrong in the code, and in no plan yet.
- **Risk:** could hurt the beta or the launch.

## The code in numbers

| Fact | Value |
|---|---|
| GDScript | 340 files, 98,447 lines |
| C++ extension | 1,287 lines; builds for Mac and iPhone |
| Tools | 89; shaders 56; scenes 9 |
| Largest scripts | `studio/pose_studio.gd` 3,006 (a tool), `environment/barangay_world.gd` 2,521, `player_ai_brain.gd` 2,516, `game.gd` 2,182 |
| Tests | 17 test and smoke scripts, about 240 checks (fault 42, rules 24, shot styles 79, Bert 30, pair positions 26) |
| TODO or FIXME marks | 0 |
| Modes | Doubles, singles, wall practice, four watch-only demos |
| Match content | 25 shot names, 34 named styles, 8 serve types, 5 AI styles, 3 AI levels, stamina, Erne and Bert |
| Looks | 6 player profiles, picked so no two players on court share one; paddle designs as data |
| Courts | One, built by hand in code |
| Saved on the phone | Settings, the last 10 rallies, a rotating performance log |
| Connection code | None. One peer check in `solo_aim_focus.gd` and a `pvp_mode` flag in the HUD |
| Purchases, Game Center, notifications, translations | No code for any of them |
| Export | iPhone only, iOS 15.0 and up, version 0.3.28 (31), tracking off, push off, Game Center off |
| Controls | Tap = touch shot, hold = power shot, flick = aim: live (`human_shot_choice.gd`, `ENABLED := true`) |
| Frame rate | Phone default is Adaptive: 60 while the phone holds it, else a steady 30 |
| Last phone reading in the performance plan | Builds 111 and 112: 35 to 41% of the time at 60 |

## First panel

| Role | Finding from the code | Verdict |
|---|---|---|
| Game director | The match is deep: named shots, serves, stamina, AI styles, Erne and Bert. Nothing exists outside the match | Good |
| UX designer | Tap and hold controls are live and tuned from phone logs. The in-game guide (`ui/hud.gd`) still describes the old spin buttons | Planned |
| Economy designer | No purchase, store or currency code: nothing to undo | Good |
| Producer | 98,447 lines and 89 tools for one court and three modes. The largest script is a tool | Risk |
| Tech lead | No TODO marks, a C++ twin for hot loops; two big files carry the match (`game.gd`, `player_ai_brain.gd`) | Good |
| Data analyst | The performance log holds 35 kinds of events, a match summary among them. Nothing records sessions or returns | Planned |
| Growth lead | The game films itself; nothing shares | Planned |
| Pickleball player | Rules are tested (42 fault checks, 24 rule checks). One gap is still open: a serve on the far half of the kitchen line counts as good | New |
| Legal and safety | Tracking off, push off, no purchases, no connection code: today's privacy label would be close to "no data collected" | Good |

## Second panel

| Role | Finding from the code | Verdict |
|---|---|---|
| New player | Help is one paragraph, and it names buttons the live controls no longer use | Planned |
| Player psychologist | Skill feedback is rich: timing grades, shot names, mishit pop-ups, stamina tips. Nothing remembers the player except settings | Planned |
| Rating-system designer | The match end already logs score, winner and difficulty: enough to start a rating | Planned |
| AI programmer | Confirmed: `game.gd` gives every AI the same level, and that number also switches on Easy-mode help | Planned |
| QA and release manager | About 240 checks, nearly all on rules, shots and positions. Two cover screens (pause menu, wall drill) | New |
| Accessibility specialist | Present: shake and hit-stop sliders, blur switches, timing vibration, 20-point default text. Absent: a left-handed layout, a flash switch, a text-size setting | Planned |
| Solo developer | Today's menu has Play doubles, Play singles, Practice, Controls and Settings. No beta flag exists, so Pose Studio still shows on phones | Planned |
| Content creator | Photo mode stamps the logo; nothing saves or shares a picture | Planned |
| Art director | Looks are picked so no two players on court share one. Six looks cover four players, not a court of eight | Good |

## Retention panel

| Role | Finding from the code | Verdict |
|---|---|---|
| Habit researcher | Nothing in the code changes from one day to the next; push is disabled in the export | Planned |
| Skill-game designer | A rematch restarts inside the same scene, with no reload. "One more" can be fast; nobody has timed it | Good |
| Retention designer | No progression code of any kind | Planned |
| Progression designer | Special moments, rally moments and shot names are already logged as events: badges have their hooks | Good |
| Ranked player | Three AI levels and five styles; special shots come from fixed chance tables by level | Planned |
| Social designer | No connection code | Planned |
| Re-engagement specialist | No notification code | Planned |
| Lapsed player | Losses explain themselves: the fault tests check that every fault has an explanation | Good |
| Wellbeing researcher | No timers, prompts or purchases anywhere | Good |

## Thirty-role panel

| Role | Finding from the code | Verdict |
|---|---|---|
| Pickleball coach | Four demos exist, watch-only. Shot names and point endings are logged per rally but never shown back | Planned |
| Senior player | The tap window was widened from 0.18 to 0.30 s after phone logs showed 5 of 57 presses were quick enough | Good |
| Tournament player | Three AI levels | Planned |
| Tennis player | The AI has kitchen logic of its own (`ai_match_tactics.gd`: attack chance, lob share against a net player) | Good |
| Casual mobile gamer | Games go to 11 with side-out scoring (15 is supported). No short format | Planned |
| Teenager | Six looks and paddle designs; no way to share a picture | Planned |
| Philippine club member | The court world is the most detailed thing in the game; the export is iPhone only | Good |
| Parent | No chat, purchases, ads or tracking | Good |
| Venue owner | The court is built by hand in code. There is no court template or court data, which the venue idea depends on | New |
| App Store editor | iPhone only, iOS 15 and up, no Game Center; haptics present | Planned |
| Publisher scout | Nothing measures return and nothing can be sold | Planned |
| Store listing specialist | The project is "Pickleball Game" with "Pixel Pickleball" as its iPhone name; the bundle id contains "arjostylepickleball" and cannot change after release | New |
| Pricing specialist | No purchase code | Planned |
| Brand sponsor | Paddle designs are data (`data/paddles.json`), so a sponsored paddle is a data entry | Good |
| Tournament director | No bracket code; scoring already supports games to 11 and 15 | Planned |
| Community and support lead | No report or feedback code; the log and saved rallies it would attach exist | Planned |
| Touch-controls specialist | Tap, hold and flick are live; the old buttons remain behind a switch. No left-handed layout | Planned |
| Game-feel animator | Wrist lag, hit-stop, shake, motion blur, reactions, the partner tap: the most developed area | Good |
| Sound designer | Two music tracks from a project script, a generated sound bank, menu taps, park ambience | Good |
| Teaching designer | The demos are watch-only. No code teaches by doing | Planned |
| Writer | AI players have no names: the HUD says "Your team" and "Opponents". The crowd already has personalities | Planned |
| Performance engineer | Last recorded phone data: 35 to 41% of the time at 60, dropping to 30 within seconds. The C++ card build came after and has no phone reading in the plan | Risk |
| Apple platform engineer | No plugin code. The C++ extension already builds for iPhone, so the native route exists | Planned |
| Network engineer | 30 Hz physics with interpolation and seeded randomness are a usable base. Slow motion is one global clock, which cannot work online | Planned |
| Anti-cheat engineer | Everything saved is a plain file | New |
| Trademark lawyer | "PUPR" appears nowhere in the code or scenes | Good |
| One-star reviewer | "The help told me to press buttons that aren't there" | Risk |
| Game journalist | "Deep where it counts: a named shot for everything and 42 checks on the rules" | Good |
| Rival designer | 98,000 lines is a moat for feel and a weight on every change | Risk |
| Devil's advocate | 89 tools and 17 test scripts exist; a beta flag, a report button and a player profile do not. The unbuilt part is the shipping part | Risk |

## Strange panel

| Role | Finding from the code | Verdict |
|---|---|---|
| Nine-year-old | Six buttons on the menu, and Pose Studio is one of them on a phone | Planned |
| Exploit hunter | Nothing to exploit yet: no rating, no saved progress | Good |
| Chess coach | No rating code to judge | Planned |
| Night-shift worker | Thirteen scripts handle the app being paused or losing focus; timing vibration works with the sound off | Good |
| Comedian | The "ouch" bubble, the applause, the ball kid and the dog are in the code. The menus have none of it | Good |
| Detective | Two names for the project; the guide text and the live controls disagree | New |
| Tricycle driver | No connection code, so it plays with no signal | Good |
| Cheater | Plain files, with nothing worth editing yet | New |
| Referee | Every fault has an explanation; the kitchen-line serve gap is open | New |
| Filipino abroad | The iPhone name is right, and the court is home | Good |
| The other side's lawyer | The rating's name is not in the code | Good |
| The court dog | "I'm in `barangay_world.gd` and I already react to the match" | Good |

## Studio departments

| Role | Finding from the code | Verdict |
|---|---|---|
| Analytics | Events are logged; sessions are not | Planned |
| User research | Phone logs have already changed a control setting: deciding from data is an existing habit | Good |
| Rating design | Nothing to review | Planned |
| Production | One build flavour: no beta flag, no soft-launch switch | Planned |
| Market research | English only: no translation calls, and the words are written in the code | New |
| Monetisation | No code | Planned |
| Player psychology | Feeling able is served; choice and other people are not in the code | Planned |

## Consensus

| Verdict | Roles |
|---|---|
| Good | 26 |
| Planned | 36 |
| New | 9 |
| Risk | 5 |

**New findings (six, after merging repeats)**
1. **Courts are hand-built in code.** The venue idea in the north star assumes a template; none exists.
2. **The kitchen-line serve gap** is listed as open in `docs/ROADMAP.md` and scheduled nowhere.
3. **Saved files are plain.** Fine today; it matters the day progress is saved.
4. **Screens have almost no tests,** and the plan adds about ten screens.
5. **English only,** with the words written in the code.
6. **Two project names,** and a bundle id that cannot change after release.

All six were added to the plan on 2026-11-27: build plan Stages 1 and 3, the roadmap's backlog
and the north star's venue section.

**Risks**
- The effort so far sits in tools and feel; the shipping parts (beta flag, report, profile) do not exist.
- 60 fps did not hold in the last recorded phone data.
- The in-game guide describes buttons the live controls no longer use.

**Where the code corrects the earlier panels**
- "Three spin buttons and a cancel circle": tap and hold are live. The guide text is what is out of date.
- "Nothing has been measured": phone logs already changed the tap window.
- "One more needs a reload": the rematch stays in the same scene.
- "Six looks means lookalikes": not with four players on court.
- "No help with the sound off": timing vibration exists.
