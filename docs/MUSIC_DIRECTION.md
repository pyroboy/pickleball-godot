# Music direction: "Sunny Court"

The game's music is one theme, rendered by `tools/make_music.py` (procedural, seeded, no
licences) and played by `scripts/audio/game_music.gd`. The match mix follows play,
`scripts/audio/music_director.gd`. Test: `tools/music_director_tests.gd`.

## Identity

- **Key and feel:** F major, sunny court funk: steel pan lead, marimba, electric piano, muted
  funk guitar, plucked bass, claps, shakers, tambourine, short horn stabs. Not chiptune, not
  stock "sports rock".
- **The motif, "pick-le-BALL":** short, short, long, rising (C D F). It opens the title hook and
  the rally lead, and every point jingle is built on it:
  - point won: the motif, landing.
  - point lost: the motif slips down a half step instead of landing.
  - side out: one note on the left, the answer on the right (the serve changes sides).
  - match won: the motif twice, climbing, then the whole band.
  - match lost: the motif slowed and turned down.
- **Never imitate the paddle.** Players time their swings by the real pop, so the music has no
  woodblocks, rim clicks or hollow pops, and stays well under the hit sounds (Music bus, -13 dB).
- **Phone speaker first:** the bass carries strong 2nd-6th partials, because an iPhone speaker
  plays almost nothing under 150 Hz. Check with the phone-band numbers, not by eye.

## The match follows play

Five stems of the same 16 bars (100 BPM, 38.4 s), played in sync (`AudioStreamSynchronized`).
Mood changes land on the next eighth note, so layers come in on the beat.

| Moment | Mood | What you hear |
|---|---|---|
| Waiting to serve | SERVE | keys + soft bass, muffled (bus low-pass 1.4 kHz): a held breath |
| Serve struck | RALLY | the filter opens, bass and drums come in on the beat |
| Two soft shots in a row at the kitchen | DINK | drums step back, a kalimba answers left / right like the ball |
| A hard hit (13 m/s and up), or 8+ shots | HEAT | steel pan lead, horn stabs, tambourine |
| Point over | POINT (2.5 s) | the groove drops under the jingle and claps |
| Walking back | BREAK | relaxed groove, filter open |
| Match over | MATCH_END | keys only, quiet |

A speed-up out of a dink exchange beats the dink: the quiet kitchen battle that suddenly turns
into a hands battle is pickleball's big moment, so the horns come in on it.

Thresholds come from real rallies (AI doubles, seed 1): dinks leave the paddle at 5-8 m/s, drives
at 12-20. Check a change with the trace:

```bash
"$G" --headless --path . --fixed-fps 60 --quit-after 7200 res://scenes/game.tscn -- --mobile-runtime --autoplay --doubles --seed=1 --music-trace="$PWD/logs/music_trace.jsonl"
```

One JSON line per mood change and per hit (speed, distance from the net, dink streak).

## Making changes

- Re-render: `python3 tools/make_music.py --stats` (about 95 s). `--preview` also writes
  `logs/music_preview_<mood>.wav` (the stems mixed per mood) to listen to.
- `.import` files are not tracked: `game_music.gd` turns looping on when it loads each file.
- Stem levels per mood are `MIX` in `music_director.gd`; `PREVIEW_MIX` in the generator
  mirrors it for the previews.
