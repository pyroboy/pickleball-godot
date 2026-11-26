# s4-cup-model

Stage 4, "Reasons to return": the tournament model (the Court 1 Cup) with the open play cast, and
the challenge court rule (King of the Court) as open play's second court rule. Pure logic and
data: no screens, no file writes, no nodes. The board's rule switch and reign line are
s4-court-board; the cup screens and in-match flow are s4-cup-screens. No class_name: preload by path.

## Built

- `scripts/open_play/open_play_court.gd`
  - `const RULE_SPLIT := 0` (default), `const RULE_CHALLENGE := 1`; `set_rule(r)` (anything but 1
    reads as split; a change clears the reign), `rule() -> int`.
  - WORDS gains `"rule_challenge": "Challenge court"`; `"rule"` stays "Winners stay and split".
  - `board()` adds `"rule"` (the shown words for the current rule), `"rule_id"`, `"reign"`
    ({"team": [ids], "games": n} under challenge after a game, {} under split) and `"best_reign"`.
  - `reign() -> Dictionary`, `best_reign() -> int` (your longest reign this session).
  - `lineup_for(...)` adds `"rule": rule()`.
  - `_apply_rule(winner)`: split runs exactly today's code; challenge calls `_apply_challenge`: the
    winning pair stays together (no two-in-a-row limit), the losers go to the rack end, the next two
    from the rack front come on together (no draw, no RNG), reign games +1 for the same staying
    pair, 1 for a new one. `_pair(four, stayers, together := false)` has the together case; you
    always end in team_a, listed first. `draw_next()` keeps the pairs under challenge.
  - `play_unseen_games()` works under both rules (unchanged code; the rule is inside `_apply_rule`).
- `scripts/open_play/tournament.gd` (RefCounted, preload by path)
  - `_init(rng_seed := -1, rated := false, format := FORMAT_SIDE_OUT)`; `static cast()` (six regulars as
    the court loads them, ratings from regular_ratings.json, then the guest from cup.json);
    `start() -> bool` (partner drawn from the six, the other six paired at random, four pairs seeded
    by mean team rating, ties keep draw order; semis 1 v 4 and 2 v 3); `is_started()`.
  - `bracket()` -> {name, rated, format, rounds: [{id "semi"|"final", name, matches: [{team_a, team_b,
    score, winner -1|0|1, has_you}]}], seeds, medal, over}.
  - `next_match()` -> {round_id, team_a (you first), team_b} or {}; `play_unseen()` draws the current
    round's matches without you (OpenPlayCourt.draw_score) and builds the final when both semis are in;
    `record_result(you_won, [yours, theirs])` stores the score on your side, draws the rest of the round,
    and when you are out draws the final too so the bracket is complete.
  - `medal()` "" / bronze / silver / gold; `is_over()`; `opponents_view()` (id, name, look, style,
    style_name, rating, level); `player(id)`; `lineup_for()` (actors 1-3 like the court's, plus
    format, rated, event "tournament", round, rule 0).
  - `to_dict()` / `static from_dict(d)` (null for anything that is not a valid cup with today's cast;
    survives a JSON round trip; RNG state kept as text so the draws to come are the same).
  - WORDS: "Court 1 Cup", Semifinal, Final, Gold, Silver, Bronze.
- `data/open_play/cup.json`: version 1, name "Court 1 Cup", guest Nico (look speedster, style 1
  Power Attacker, level 1, rating 3.0, placeholder true).

## Files

- scripts/open_play/open_play_court.gd (changed)
- scripts/open_play/tournament.gd, scripts/open_play/tournament.gd.uid (new)
- data/open_play/cup.json (new)
- tools/open_play_tests.gd (changed: split golden, challenge tests)
- tools/tournament_tests.gd, tools/tournament_tests.gd.uid (new)
- docs/BENCH_LOG.md (the s4cup_off entry and verdict, as the bench rules ask)
- docs/swarm/packages/s4-cup-model.md (this note)

## Checks

- Golden capture BEFORE editing: a scratch script ran the unedited court (seeds 7 and 31, you paddled
  in, 20 games, rack/court/results per game, final RNG state); the strings are `SPLIT_GOLDEN` in
  tools/open_play_tests.gd. After the edit the same scratch script printed byte-identical output.
- Smoke `--headless --quit-after 600`: only "ERROR: 2 resources still in use at exit" (baseline).
- `-s tools/open_play_tests.gd`: 67 checks, 0 failed (44 before + 23 new; the Stage 3
  `DRAWS_BEFORE` check still passes).
- `-s tools/tournament_tests.gd`: 28 checks, 0 failed, exit 0. Prints one expected WARNING
  (record_result after the cup is over, a guard being tested).
- `-s tools/rule_tests.gd` 22/0; `tools/fault_tests.gd` 62/0 (1 known gap, baseline);
  `tools/flight_tests.gd` 22/0.
- `--fixed-fps 60 -s tools/pause_menu_test.gd -- --mobile-runtime`: 153 checks, 0 failed.
- `--fixed-fps 60 -s tools/open_play_screens_test.gd -- --mobile-runtime`: 322 checks, 0 failed (unchanged file).
- Bench `tools/bench.sh s4cup_off 60` under the lock (OBJ, WHY set): 0 script errors, points 3 /
  serves 4 / rally 7.0 s; `pose_diff` against swarm_base: IDENTICAL within 1.00 mm. Budget: scoped
  tick 2.66 ms (budget 3, OK), worst tick mean 7.9 / p90 8.3 ms (over 6 ms, as on the base: not raised).
  Verdict filled in docs/BENCH_LOG.md. This also is the match-load compile check.
- Windowed check (`tools/run_mac.sh`, 25 s, `tools/game_errors.sh`) under the lock: one line, the
  title-screen "Physics interpolation ... MenuBallScene Camera3D (possibly benign)" warning; no error.

## Not checked

- No switch-on bench: the challenge rule never runs inside a match (it only reorders the rack between
  games); nothing turns it on yet (s4-court-board adds the switch).
- No screen, so no layout or proc.* cost: this package records no PerfMonitor label.
- Not played on the phone.

## Decisions

- The challenge court keeps counting `_streak` the same way (it consumes no RNG and nothing reads it
  under challenge), so a switch back to split mid-session behaves as split always has.
- `set_rule` takes effect when the game on court ends and clears the reign: a reign belongs to one
  rule's run, so switching cannot carry a stale count.
- Under challenge the losers join the rack end before the next two are taken from its front: with
  six or seven players the rack holds two or three, so the losers always sit out at least one game;
  no rest rule is needed (plain King of the Court).
- `board().best_reign` / `best_reign()` is your best this session only: the plan's "your best" needs
  saving across sessions, which belongs to the screens' profile (s4-court-board).
- The pair that stays on is listed as team_a unless you are in the challengers (you are always team_a).
- `draw_next()` returns the court unchanged under challenge: the rule sets the pairs, a redraw would
  break "the winners stay together".
- Your rating in the cup is 3.0 (DEFAULT_RATING), as the open play court uses for you, so seeding is
  the same maths as the court; the real PUPR lives in the profile and is not in this model.
- Seeding ties keep the draw order (your pair first, then as shuffled): stable and deterministic.
- The cup plays open play's short game: format goes through `OpenPlayCourt.open_play_format` (0 or
  unknown becomes side-out to 7).
- Losing a semi draws the rest (other semi and final) at once, so the bracket shows a winner and the
  screen has no waiting: the plan's "no waiting" rule.
- `record_result` draws the other match of the round itself, so a screen that never calls
  `play_unseen` still gets a full bracket; `play_unseen` stays for showing the other result first.
- Only a started cup saves; `from_dict` rebuilds the cast from today's data and refuses a saved cup
  whose ids are not in it (a renamed guest makes an old save null, the screens then start fresh).
- Guest "Nico", look speedster, style Power Attacker, level 1: a placeholder (all six looks are taken
  by the regulars, so the guest shares one).
- The lineup test checks `_valid_lineup` on the dict (as it travels, a tree meta), not after JSON:
  JSON turns the style ints into floats, which game.gd refuses for every lineup, the court's too.
- tools/tournament_tests.gd runs in `_initialize` and `load`s game.gd there: a preload of game.gd
  in a -s script fails to compile (the Settings autoload is not up yet at `_init`).

## Plan corrections

- Plan screen 10 says "A bracket of pairs from the same cast: quarters, semis, final". Proven by
  counting: any two pairs that can meet must not share a player, so quarters need 8 pairs = 16
  different people, and even semis plus a final need 4 pairs = 8 people. The cast is 7 (six regulars
  and you). Built: the smallest bracket that works, 4 pairs, semifinals and final, from you, a
  partner drawn from the six, the other five regulars and ONE tournament guest
  (data/open_play/cup.json, `placeholder: true`). The open play court keeps reading only
  data/open_play/regulars.json, so today's court is unchanged. Medals: gold (win the final), silver
  (lose it), bronze (lose a semifinal). Correct the row to "A bracket of four pairs (semis, final)
  from the open play cast and one cup guest; medals; the next opponents with their styles".

## Hand-off

- Name and look of the tournament guest: data/open_play/cup.json `guest` (now "Nico", look
  speedster, Power Attacker, level 1, rating 3.0). The developer chooses the name, the look (one of
  the six in assets/pixel_cards/cards_meta.json, or a new seventh look) and the style, then sets
  `"placeholder": false`. Changing the guest's id makes any saved "cup_active" from an older build
  read as no cup (by design).

## Outside my files

- docs/BENCH_LOG.md: the s4cup_off bench appended its entry (tools/bench.sh does it) and I filled
  its Verdict, as docs/BENCH_RULES.md requires.
