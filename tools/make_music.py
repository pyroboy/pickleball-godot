#!/usr/bin/env python3
"""Renders the game's music and point jingles: "Sunny Court", in F major.

  python3 tools/make_music.py            # writes assets/audio/music/*.wav and assets/audio/cues/*.wav
  python3 tools/make_music.py --stats    # also prints length, peak and loudness per file
  python3 tools/make_music.py --preview  # also writes logs/music_preview_<mood>.wav (stems mixed per mood)

Music direction (docs/MUSIC_DIRECTION.md):
- One theme with a three-note motif, "pick-le-BALL" (short, short, long, rising C D F). It opens
  the title hook, the rally lead and every point jingle, so the game sounds like itself.
- Sunny court funk, not chiptune: steel pan lead, marimba, electric piano, muted funk guitar,
  round plucked bass, claps and shakers.
- No paddle-like percussion (no woodblocks, rim clicks or hollow pops): the players time their
  swings by the real paddle pop, so the music never imitates it.
- The match music is five stems of the same 16 bars, played in sync by scripts/audio/game_music.gd
  and mixed by the match moment (scripts/audio/music_director.gd):
    bed    electric piano chords + shaker      always on in a match (the serve wait)
    bass   plucked bass + muted guitar chops   the rally groove
    drums  kick, claps, hats                   the rally groove
    dink   kalimba ping-pong, left / right     a dink exchange (drums step back)
    heat   steel pan lead, horn stabs, tambo   long rallies and hard hits

Needs numpy and scipy. Everything is seeded, so a re-run gives the same files. Music is 32 kHz and
loops end to end; Godot compresses it on import (QOA, loop forward, set in the .import files).
"""
import os, sys, wave
import numpy as np
from scipy.signal import butter, lfilter, resample_poly

SR = 44100
MUSIC_SR = 32000
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
QUALITIES = {"maj7": (0, 4, 7, 11), "m7": (0, 3, 7, 10), "7sus": (0, 5, 7, 10), "7": (0, 4, 7, 10),
             "m": (0, 3, 7), "": (0, 4, 7), "6": (0, 4, 7, 9)}
MOTIF = [(0, .5, "C5"), (.5, .5, "D5"), (1, 1, "F5")]   # "pick-le-BALL"


def midi(name):
    """'C4', 'F#5', 'Bb3' -> MIDI number."""
    return NOTES[name[0]] + name.count("#") - name.count("b") + (int(name[-1]) + 1) * 12


def hz_m(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def hz(name):
    return hz_m(midi(name))


def chord(name, octave=3):
    """'Bbmaj7' -> MIDI tones climbing from the root in the given octave."""
    root = name[0] + ("b" if name[1:2] == "b" else "#" if name[1:2] == "#" else "")
    quality = name[len(root):]
    base = midi(root + str(octave))
    return [base + i for i in QUALITIES[quality]]


# ---------------------------------------------------------------- instruments (mono)

def _t(seconds):
    return np.arange(int(seconds * SR)) / SR


def additive(freq, seconds, partials, attack=0.002, release=0.03):
    """partials: (ratio, amplitude, decay per second). A struck or plucked tone."""
    t = _t(seconds)
    out = np.zeros_like(t)
    for ratio, amp, decay in partials:
        if freq * ratio > SR * 0.45: continue
        out += amp * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * decay)
    out *= np.minimum(t / attack, 1)
    r = min(int(release * SR), len(t))
    out[len(t) - r:] *= np.linspace(1, 0, r)
    return out


def marimba(f, seconds=0.7):
    return additive(f, seconds, [(1, 1, 6), (3.93, .35, 28), (9.2, .12, 60)], 0.0015)


def kalimba(f, seconds=0.55):
    return additive(f, seconds, [(1, 1, 7), (5.95, .22, 40), (2.0, .08, 18)], 0.001)


def steel_pan(f, seconds=0.6):
    """Bright and round: a strong octave partial, a sweet twelfth, a slight beating detune."""
    t = _t(seconds)
    out = additive(f, seconds, [(1, 1, 3.2), (2.0, .55, 4.5), (3.0, .22, 7), (1.003, .35, 3.5), (4.0, .08, 11)], 0.006)
    return out * (1 + 0.03 * np.sin(2 * np.pi * 5.2 * t))


def epiano(f, seconds):
    """Electric piano: a soft fundamental, a little bark, a bell tine on the attack."""
    t = _t(seconds)
    body = additive(f, seconds, [(1, 1, 1.1), (2, .28, 2.5), (3, .08, 4.0)], 0.004, 0.25)
    tine = additive(f, seconds, [(7.02, .09, 22), (14.1, .03, 40)], 0.001, 0.05)
    trem = 1 + 0.12 * np.sin(2 * np.pi * 4.3 * t)
    return (body + tine) * trem


def guitar_chop(f, seconds=0.11):
    """Muted funk guitar: many harmonics that die almost at once."""
    return additive(f, seconds, [(k, 1 / k, 25 + 9 * k) for k in range(1, 12)], 0.001, 0.02)


def bass_pluck(f, seconds):
    """Round plucked bass. Strong 2nd-6th partials carry it on a phone speaker, which plays
    almost nothing under 150 Hz; the fundamental holds under them on headphones."""
    return additive(f, seconds, [(1, .8, 1.8), (2, .9, 4), (3, .65, 7), (4, .45, 10), (5, .28, 14), (6, .16, 18)], 0.003, 0.04)


def horn(f, seconds):
    """Short horn stab: swelling harmonics, a little vibrato."""
    t = _t(seconds)
    vib = np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 6 * t)) / SR)
    out = sum(np.sin(2 * np.pi * vib * k) / k ** 1.3 for k in range(1, 9) if f * k < SR * 0.45)
    a = min(int(0.025 * SR), len(t))
    env = np.ones_like(t)
    env[:a] = np.linspace(0, 1, a)
    env *= np.exp(-t * 3)
    r = min(int(0.05 * SR), len(t))
    env[len(t) - r:] *= np.linspace(1, 0, r)
    return out * env


def lowpass(x, cutoff, order=2):
    b, a = butter(order, cutoff / (SR / 2))
    return lfilter(b, a, x, axis=0)


def highpass(x, cutoff, order=2):
    b, a = butter(order, cutoff / (SR / 2), btype="high")
    return lfilter(b, a, x, axis=0)


def bandpass(x, lo, hi):
    b, a = butter(2, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return lfilter(b, a, x, axis=0)


def kick(seconds=0.24):
    t = _t(seconds)
    body = np.sin(2 * np.pi * np.cumsum(50 + 120 * np.exp(-t * 35)) / SR) * np.exp(-t * 13)
    knock = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 45) * 0.8    # audible on a phone speaker
    return body + knock


def clap(rng, seconds=0.2):
    """Three quick hand slaps and a short room after them."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    noise = bandpass(rng.uniform(-1, 1, n), 900, 5200)
    env = np.exp(-np.maximum(t - 0.022, 0) * 24)
    for start in (0.0, 0.009, 0.017):
        s = int(start * SR)
        env[s:s + int(0.006 * SR)] += 0.8 * np.exp(-np.arange(int(0.006 * SR)) / SR * 400)
    return noise * env


def hat(rng, seconds=0.045, decay=95.0):
    n = int(seconds * SR)
    return highpass(rng.uniform(-1, 1, n), 7500) * np.exp(-np.arange(n) / SR * decay)


def shaker(rng, seconds=0.07):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    return bandpass(rng.uniform(-1, 1, n), 4000, 11000) * np.minimum(t / 0.012, 1) * np.exp(-t * 45)


def tambourine(rng, seconds=0.12):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    jingle = highpass(rng.uniform(-1, 1, n), 6000) * (1 + 0.6 * np.sin(2 * np.pi * 38 * t))
    return jingle * np.exp(-t * 30)


# ---------------------------------------------------------------- mixing

class Stem:
    """A stereo buffer that notes are panned into."""

    def __init__(self, seconds):
        self.buf = np.zeros((int(seconds * SR), 2))

    def add(self, at, sig, gain=1.0, pan=0.0):
        start = int(at * SR)
        end = min(start + len(sig), len(self.buf))
        if end <= start: return
        angle = (pan + 1) * np.pi / 4
        part = sig[:end - start] * gain
        self.buf[start:end, 0] += part * np.cos(angle)
        self.buf[start:end, 1] += part * np.sin(angle)


def reverb(stereo, mix=0.18, size=1.0):
    """Small Schroeder room: four combs and two all-passes per side, the sides a little apart."""
    out = stereo.copy()
    for ch, spread in ((0, 0), (1, 23)):
        x = stereo[:, ch]
        wet = np.zeros_like(x)
        for d, g in ((1116, .80), (1188, .79), (1277, .78), (1356, .77)):
            d = int((d + spread) * size)
            a = np.zeros(d + 1); a[0] = 1; a[d] = -g
            wet += lfilter([1], a, x)
        for d in (556 + spread, 341 + spread):
            b = np.zeros(d + 1); b[0] = -0.5; b[d] = 1
            a = np.zeros(d + 1); a[0] = 1; a[d] = -0.5
            wet = lfilter(b, a, wet)
        out[:, ch] += lowpass(wet, 5500) * mix * 0.25
    return out


def echo(stereo, delay, feedback, mix):
    """Ping-pong echo: each repeat lands on the other side."""
    d = int(delay * SR)
    out = stereo.copy()
    tap = stereo.copy()
    for _ in range(4):
        tap = np.roll(tap[:, ::-1], d, axis=0) * feedback
        tap[:d] = 0
        out += lowpass(tap, 4000) * mix
    return out


def fold(stereo, loop_seconds):
    """Fold the tail past the loop point back onto the start, so the loop joins cleanly."""
    n = int(round(loop_seconds * SR))
    out = stereo[:n].copy()
    tail = stereo[n:]
    out[:len(tail)] += tail
    return out


# ---------------------------------------------------------------- the theme
# (chord, beats) per bar. A: a sunny turnaround; B: lifts to Bb and climbs home.
PROGRESSION = [
    [("Fmaj7", 4)], [("Em7", 2), ("A7", 2)], [("Dm7", 4)], [("Cm7", 2), ("F7", 2)],
    [("Bbmaj7", 4)], [("Am7", 2), ("D7", 2)], [("Gm7", 4)], [("C7sus", 2), ("C7", 2)],
    [("Bbmaj7", 4)], [("C7", 4)], [("Am7", 4)], [("Dm7", 4)],
    [("Gm7", 2), ("Am7", 2)], [("Bbmaj7", 2), ("C7", 2)], [("Fmaj7", 2), ("D7", 2)], [("Gm7", 2), ("C7sus", 2)],
]


def _motif(first, second, third):
    return [(0, .5, first), (.5, .5, second), (1, 1, third)]


# (beat, beats, note) per bar; every bar that opens with the motif shape says "pick-le-BALL"
MELODY = [
    MOTIF + [(2, .5, "A5"), (2.5, .5, "G5"), (3, 1, "E5")],
    _motif("D5", "E5", "G5") + [(2, 1, "A5"), (3, .5, "G5"), (3.5, .5, "E5")],
    [(0, 1.5, "F5"), (1.5, .5, "E5"), (2, 1, "D5"), (3, 1, "A4")],
    _motif("G4", "Bb4", "Eb5") + [(2, 1, "Eb5"), (3, .5, "C5"), (3.5, .5, "A4")],
    _motif("D5", "F5", "A5") + [(2, .5, "G5"), (2.5, 1.5, "F5")],
    _motif("E5", "G5", "C6") + [(2, 1, "A5"), (3, .5, "F#5"), (3.5, .5, "D5")],
    [(0, 1, "Bb5"), (1, .5, "A5"), (1.5, .5, "G5"), (2, 1, "F5"), (3, 1, "D5")],
    [(0, 1.5, "F5"), (1.5, .5, "G5"), (2, 1, "E5"), (3, .5, "G5"), (3.5, .5, "Bb5")],
    _motif("D5", "F5", "Bb5") + [(2, .5, "A5"), (2.5, 1.5, "F5")],
    _motif("E5", "G5", "C6") + [(2, .5, "Bb5"), (2.5, 1.5, "G5")],
    _motif("E5", "G5", "C6") + [(2, 1, "A5"), (3, 1, "G5")],
    [(0, 1, "F5"), (1, .5, "E5"), (1.5, .5, "D5"), (2, 2, "A5")],
    _motif("G5", "A5", "Bb5") + [(2, .5, "A5"), (2.5, .5, "C6"), (3, 1, "E6")],
    [(0, 1, "D6"), (1, 1, "A5"), (2, 1, "C6"), (3, 1, "Bb5")],
    [(0, .5, "C6"), (.5, .5, "A5"), (1, 1, "F5"), (2, 1, "F#5"), (3, 1, "A5")],
    [(0, 1, "Bb5"), (1, 1, "G5"), (2, .5, "C5"), (2.5, .5, "D5"), (3, 1, "F5")],
]


def chords_in_bar(bar):
    """[(start beat, beats, chord name)] for one bar."""
    out, at = [], 0
    for name, beats in PROGRESSION[bar]:
        out.append((at, beats, name))
        at += beats
    return out


def swing(step, beat):
    """A light sixteenth swing: the off sixteenths come a touch late."""
    return beat * 0.05 if step % 2 else 0.0


def render_theme(bpm, parts, seed):
    """Renders the 16 bars into the named stems. Returns ({stem: stereo}, loop seconds, beat)."""
    rng = np.random.default_rng(seed)
    beat = 60 / bpm
    bar_len = beat * 4
    loop = bar_len * len(PROGRESSION)
    total = loop + 3.0
    stems = {name: Stem(total) for name in parts}

    def has(name):
        return name in stems

    for bar in range(len(PROGRESSION)):
        start = bar * bar_len
        last_bar_of_phrase = bar % 8 == 7
        for at, beats, name in chords_in_bar(bar):
            tones = chord(name, 3)
            t0 = start + at * beat
            # bed: electric piano, voiced up an octave and a half, played on 1 and pushed "and of 2"
            if has("bed"):
                voicing = [m + 12 for m in tones[1:]] + [tones[0] + 24]
                hits = [(0, beats * 0.55)] if beats == 2 else [(0, 1.4), (1.5, 2.4)]
                for off, length in hits:
                    for i, m in enumerate(voicing):
                        stems["bed"].add(t0 + off * beat + i * 0.008, epiano(hz_m(m), length * beat + 0.4), 0.16, -0.25 + 0.17 * i)
            # bass: root on the one, octave pop, a walk to the fifth
            if has("bass"):
                root = tones[0] - 12 if tones[0] > midi("C3") else tones[0]
                pattern = [(0, .75, root), (.75, .25, root + 12), (1.5, .5, root + 7)]
                if beats == 4: pattern += [(2, .75, root), (2.75, .25, root + 12), (3.5, .5, root + 10)]
                for off, length, m in pattern:
                    stems["bass"].add(t0 + off * beat, bass_pluck(hz_m(m), length * beat * 0.95), 0.55 if off % 1 == 0 else 0.42)
                # muted funk guitar on the off sixteenths
                for step in range(beats * 4):
                    if step % 4 in (1, 3) or (step % 8 == 6):
                        for i, m in enumerate(tones[1:]):
                            stems["bass"].add(t0 + step * beat / 4 + swing(step, beat) + i * 0.004,
                                              guitar_chop(hz_m(m + 12)), 0.07 if step % 4 == 3 else 0.05, 0.5)
            # dink: kalimba on the off-beats, each note answering from the other side
            if has("dink"):
                up = [m + 24 for m in tones] + [tones[0] + 36]
                for k in range(beats):
                    side = -0.75 if (int(at) + k) % 2 == 0 else 0.75
                    high = up[(k * 2 + bar) % len(up)]
                    low = up[(k * 2 + bar + 2) % len(up)]
                    stems["dink"].add(t0 + (k + .5) * beat, kalimba(hz_m(high)), 0.34, side)
                    if (bar + k) % 2 == 0:
                        stems["dink"].add(t0 + (k + .75) * beat + swing(1, beat), kalimba(hz_m(low), 0.3), 0.16, side)
            # heat: horn stabs on the push into each chord
            if has("heat") and beats == 4:
                for i, m in enumerate(tones[1:]):
                    stems["heat"].add(t0 + 3.5 * beat, horn(hz_m(m + 12), beat * 0.45), 0.09, -0.3 + 0.3 * i)
        # bed shaker: soft sixteenths, the off ones lighter
        if has("bed"):
            for step in range(16):
                stems["bed"].add(start + step * beat / 4 + swing(step, beat), shaker(rng), 0.08 if step % 2 else 0.13, -0.45)
        # drums: a laid-back four-on-the-floor-ish funk beat
        if has("drums"):
            for at in (0, 1.75, 2.5):
                stems["drums"].add(start + at * beat, kick(), 0.85 if at == 0 else 0.6)
            for at in (1, 3):
                stems["drums"].add(start + at * beat, clap(rng), 0.5)
            for step in range(8):
                stems["drums"].add(start + step * beat / 2 + swing(step, beat), hat(rng), 0.22 if step % 2 else 0.14, 0.35)
            if last_bar_of_phrase:
                for k in range(4):
                    stems["drums"].add(start + (3 + k / 4) * beat, clap(rng, 0.12), 0.18 + 0.08 * k)
        # heat: the lead, plus tambourine
        if has("heat"):
            for at, beats, name in MELODY[bar]:
                length = beats * beat * 0.95 + 0.25
                stems["heat"].add(start + at * beat, steel_pan(hz(name), length), 0.32, 0.12)
            for step in range(16):
                if step % 2:
                    stems["heat"].add(start + step * beat / 4 + swing(step, beat), tambourine(rng), 0.06 if step % 4 == 1 else 0.1, 0.5)
        if has("lead_marimba"):
            for at, beats, name in MELODY[bar]:
                stems["lead_marimba"].add(start + at * beat + 0.003, marimba(hz(name) / 2, min(beats * beat, 0.7)), 0.22, -0.3)

    out = {}
    for name, stem in stems.items():
        sig = stem.buf
        if name == "bed": sig = reverb(lowpass(sig, 6500), 0.35)
        elif name == "bass": sig = reverb(lowpass(sig, 3500), 0.08)
        elif name == "drums": sig = reverb(sig, 0.12)
        elif name == "dink": sig = reverb(echo(sig, beat * 0.75, 0.3, 0.3), 0.3)
        elif name in ("heat", "lead_marimba"): sig = reverb(echo(sig, beat * 0.75, 0.25, 0.18), 0.28)
        out[name] = fold(sig, loop)
    return out, loop, beat


MATCH_STEMS = ["bed", "bass", "drums", "dink", "heat"]
# Mood mixes in dB per stem, mirrored by scripts/audio/music_director.gd (MIX); used for --preview.
PREVIEW_MIX = {
    "serve": {"bed": 0, "bass": -9},
    "rally": {"bed": 0, "bass": 0, "drums": 0},
    "dink": {"bed": -2, "bass": -5, "drums": -16, "dink": 0},
    "heat": {"bed": 0, "bass": 0, "drums": 0, "heat": 0},
}


def match_stems():
    stems, loop, _ = render_theme(100, MATCH_STEMS, 23)
    full = sum(stems.values())
    gain = 0.8 / np.max(np.abs(full))      # one gain for all, so the stems keep their balance
    return {k: v * gain for k, v in stems.items()}, loop


def title_theme():
    """The whole band at once, a little quicker, the lead doubled by marimba."""
    stems, loop, _ = render_theme(112, ["bed", "bass", "drums", "heat", "lead_marimba"], 11)
    song = stems["bed"] * 0.9 + stems["bass"] + stems["drums"] + stems["heat"] * 1.15 + stems["lead_marimba"]
    song = np.tanh(song / np.max(np.abs(song)) * 1.1)
    return song / np.max(np.abs(song)) * 0.72, loop


# ---------------------------------------------------------------- point jingles

def jingle(notes, seconds, extras=None):
    """notes: (start, length, name, gain, instrument, pan). Stereo, with the theme's room."""
    rng = np.random.default_rng(5)
    stem = Stem(seconds + 0.6)
    voices = {"pan": steel_pan, "marimba": marimba, "kalimba": kalimba,
              "horn": lambda f, s: horn(f, s), "ep": lambda f, s: epiano(f, s)}
    for at, length, name, gain, inst, pos in notes:
        stem.add(at, voices[inst](hz(name), length + 0.2), gain, pos)
    for at, kind, gain in (extras or []):
        sig = {"clap": clap(rng), "tamb": tambourine(rng), "kick": kick()}[kind]
        stem.add(at, sig, gain)
    out = reverb(stem.buf, 0.3)[:int(seconds * SR)]
    fade = int(0.08 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return out / np.max(np.abs(out)) * 0.7


def jingles():
    p = "pan"
    return {
        # the motif, answered by a sparkle on top
        "point_won": jingle([(0, .1, "C5", .7, p, -.2), (.09, .1, "D5", .7, p, 0), (.18, .35, "F5", 1, p, .2),
                             (.18, .35, "A4", .35, "marimba", -.3), (.3, .3, "C6", .35, "kalimba", .5)], 0.9,
                            [(.18, "clap", .25)]),
        # the motif loses its footing: it slips down a half step instead of landing
        "point_lost": jingle([(0, .14, "C5", .7, "marimba", 0), (.14, .14, "Bb4", .7, "marimba", 0),
                              (.28, .45, "Gb4", .8, "ep", 0), (.28, .45, "Db4", .4, "ep", 0)], 0.95),
        # the serve swaps sides: one note on the left, its answer on the right
        "side_out": jingle([(0, .14, "F5", .8, "kalimba", -.7), (.16, .3, "C5", .8, "kalimba", .7),
                            (.16, .3, "A4", .3, "marimba", .7)], 0.75),
        # the motif twice, climbing, then the whole band on F
        "match_won": jingle([(0, .11, "C5", .7, p, 0), (.11, .11, "D5", .7, p, 0), (.22, .25, "F5", .9, p, 0),
                             (.5, .11, "F5", .7, p, 0), (.61, .11, "G5", .7, p, 0), (.72, .25, "A5", .9, p, 0),
                             (1.0, 1.1, "C6", 1, p, 0), (1.0, 1.1, "F4", .35, "horn", -.4), (1.0, 1.1, "A4", .3, "horn", 0),
                             (1.0, 1.1, "C5", .3, "horn", .4), (1.0, 1.1, "F5", .5, "marimba", .2)], 2.4,
                            [(.22, "clap", .3), (.72, "clap", .3), (1.0, "kick", .6), (1.0, "clap", .4),
                             (1.1, "tamb", .3), (1.2, "tamb", .25), (1.3, "tamb", .2)]),
        # the motif slowed and turned down, ending on a soft D minor
        "match_lost": jingle([(0, .3, "F5", .7, "marimba", 0), (.3, .3, "D5", .7, "marimba", 0),
                              (.6, .3, "C5", .7, "marimba", 0), (.9, 1.0, "A4", .7, "ep", 0),
                              (.9, 1.0, "D4", .45, "ep", 0), (.9, 1.0, "F4", .4, "ep", 0)], 2.2),
    }


# ---------------------------------------------------------------- output

def write_wav(path, data, rate=SR):
    data = np.asarray(data)
    with wave.open(path, "wb") as f:
        f.setnchannels(1 if data.ndim == 1 else 2)
        f.setsampwidth(2)
        f.setframerate(rate)
        f.writeframes((np.clip(data, -1, 1) * 32767).astype("<i2").tobytes())


def to_music_rate(song, loop):
    """Resample three loops and keep the middle one, so the loop point stays seamless."""
    frames = int(round(loop * MUSIC_SR))
    wide = resample_poly(np.concatenate([song, song, song]), MUSIC_SR // 100, SR // 100, axis=0)
    return wide[frames:frames * 2]


def stats(name, data, loop=None):
    rms = 20 * np.log10(np.sqrt(np.mean(data ** 2)) + 1e-9)
    peak = 20 * np.log10(np.max(np.abs(data)) + 1e-9)
    join = "" if loop is None else "  loop %.2fs" % loop
    print("%-14s %6.2fs  peak %5.1f dB  rms %5.1f dB%s" % (name, len(data) / SR, peak, rms, join))


def main():
    show = "--stats" in sys.argv
    music_dir = os.path.join(ROOT, "assets/audio/music")
    cue_dir = os.path.join(ROOT, "assets/audio/cues")
    os.makedirs(music_dir, exist_ok=True)
    os.makedirs(cue_dir, exist_ok=True)
    song, loop = title_theme()
    if show: stats("title_theme", song, loop)
    write_wav(os.path.join(music_dir, "title_theme.wav"), to_music_rate(song, loop), MUSIC_SR)
    stems, loop = match_stems()
    for name, data in stems.items():
        if show: stats("match_" + name, data, loop)
        write_wav(os.path.join(music_dir, "match_%s.wav" % name), to_music_rate(data, loop), MUSIC_SR)
    if "--preview" in sys.argv:
        os.makedirs(os.path.join(ROOT, "logs"), exist_ok=True)
        for mood, mix in PREVIEW_MIX.items():
            out = sum(stems[k] * 10 ** (db / 20) for k, db in mix.items())
            write_wav(os.path.join(ROOT, "logs/music_preview_%s.wav" % mood), np.concatenate([out, out]))
    for name, data in jingles().items():
        if show: stats(name, data)
        write_wav(os.path.join(cue_dir, name + ".wav"), data)


if __name__ == "__main__":
    main()
