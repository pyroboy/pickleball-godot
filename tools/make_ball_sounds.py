#!/usr/bin/env python3
"""Bakes the paddle hits, ball bounces, net hits, partner paddle taps, shoe squeaks / steps /
scuffs and body hits into assets/audio/ball/<venue>/.

Original deterministic synthesis, no recordings. Each sound is a contact force pulse
driving damped resonant modes (modal synthesis). A hit is stored as two parts that the
game plays together:
  hit_*   the direct sound: paddle core + ball + where the ball met the face + speed
  room_*  the venue's answer to it: echoes and reverberant tail, no direct sound
so a far hit loses its direct sound but keeps the room, as it does in a real hall.

Targets from published measurements and test criteria:
  - an impulsive sound of 10-20 ms with peak energy near 1 kHz; the most energy in the
    first 3-5 ms, abrupt onset (pickleball sound consultant study, 2023)
  - narrow-band 200-500 Hz energy from the paddle body plus the ~1 kHz peak (lab spectra)
  - contact lasts about 2-4 ms (paddle impact tests)
  - Blue List (paddle sound grading): the reference is a 1/2 inch polymer honeycomb with a
    fibreglass face. "Reduced sound" = 3 dB quieter with its main pitch under 900 Hz;
    "extra quiet" = 8 dB quieter, under 700 Hz; both with the main mode under 10 % within
    5 ms (no clear pitch). Old Nomex / aluminium cores were louder and higher pitched.
    This game uses full-volume competition paddles only (no quiet category).
  - reviews: thermoformed foam-edge pros (Selkirk Boomstik, JOOLA Perseus / Hyperion Pro IV)
    are "loud, explosive", a "sharp, loud crack", stiff and hollow
  - shoe squeaks (Harvard / Nature 2026): sole ridges lock slip pulses into a steady train, a
    clear tone (e.g. 0.2 ms pulses = 5 kHz); flat or gritty contact gives a broad scrape
  - balls: outdoor = 40 small holes, harder, thicker ("click"); indoor = 26 large holes,
    softer ("thud")
  - halls: a gym or sports hall rings for about 2 s (a triple hall 2.6 +- 0.8 s); the
    Club Court hall (22 x 36 x 12 m, steel roof, wall pads) gets ~1.9 s mid-band
The paddle's resonances do not change pitch with hit speed: a harder hit is louder (set by
the game) and brighter (a sharper first contact of the ball's shell, baked here).

Run:  python3 tools/make_ball_sounds.py          (writes WAVs + manifest)
      python3 tools/make_ball_sounds.py --report (prints the checks only)
"""
import json
import sys
import wave
from pathlib import Path

import numpy as np
from scipy.ndimage import maximum_filter1d
from scipy.signal import fftconvolve, lfilter, resample_poly

SR = 44100
ROOM_SR = 24000            # the room parts hold little above 8 kHz
SEED = 240611
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "ball"

# Must match scripts/ball_audio_synth.gd.
HIT_SPEEDS = [2.0, 4.5, 8.0, 13.0, 19.0]       # dink, soft block, drive, hard drive, smash
HIT_VARIANTS = 3                               # sweet spot .. off centre
BOUNCE_SPEEDS = [1.0, 3.0, 5.0, 7.0, 10.0, 14.0]
BOUNCE_VARIANTS = 2
GROUP_SPEEDS = {"hit": [3.0, 8.0, 16.0], "bounce": [2.0, 6.0, 12.0]}   # room part per group

# Paddle cores: modes (Hz, Q, gain) = body bending/torsion, main face mode, upper modes.
# level_db: A-weighted loudness (the dBA a sound meter reads) of a sweet-spot drive, relative
# to the Blue List reference (1/2 inch polymer honeycomb, fibreglass). The generator measures
# each core and calibrates to it. Only full-volume competition paddles: no "quiet" category
# (those sit >= 3 dB under the reference); the softest here is within 1.5 dB of it.
CORES = {
    "thermo_foam": {  # thermoformed unibody, foam core / foam-injected edge (Selkirk Boomstik,
        # JOOLA Perseus / Hyperion Pro IV): reviewed as a "sharp, loud crack", stiff and hollow
        "modes": [(262, 10, 0.16), (380, 11, 0.12), (540, 12, 0.10), (1160, 15, 1.0),
                  (1330, 13, 0.36), (1720, 12, 0.42), (2500, 10, 0.14)],
        "level_db": 2.5, "snap": 1.30, "contact": 0.95},
    "thermo16": {  # thermoformed 16 mm polymer, raw carbon (JOOLA Gen 3 / CFS 16 class): crisp pop
        "modes": [(245, 9, 0.18), (352, 10, 0.13), (500, 11, 0.11), (1060, 14, 1.0),
                  (1220, 12, 0.34), (1650, 11, 0.26), (2400, 9, 0.10)],
        "level_db": 1.5, "snap": 1.18, "contact": 0.97},
    "polymer16": {  # 16 mm polymer honeycomb, raw carbon, edge guard (Selkirk Vanguard / Luxx class):
        # the lower, rounder "thock"
        "modes": [(232, 8, 0.22), (338, 9, 0.16), (472, 10, 0.13), (960, 12, 1.0),
                  (1110, 11, 0.32), (1580, 10, 0.18), (2350, 9, 0.07)],
        "level_db": -1.0, "snap": 1.0, "contact": 1.03},
    "polymer13": {  # 13 mm polymer honeycomb, fibreglass face: the classic park pop (the reference)
        "modes": [(240, 9, 0.20), (345, 10, 0.14), (490, 11, 0.12), (1120, 18, 1.0),
                  (1290, 15, 0.34), (1800, 12, 0.20), (2600, 10, 0.08)],
        "level_db": 0.0, "snap": 1.0, "contact": 1.0},
    "nomex": {  # old Nomex (aramid paper) honeycomb, thin, hard face: loud, high, ringing
        "modes": [(250, 10, 0.18), (362, 11, 0.12), (520, 12, 0.10), (1380, 26, 1.0),
                  (1590, 20, 0.40), (2250, 16, 0.22), (3100, 12, 0.10)],
        "level_db": 4.0, "snap": 1.10, "contact": 0.92},
    "wood": {  # 7-ply wood: heavy and solid, a hard wooden knock
        "modes": [(185, 8, 0.26), (420, 9, 0.22), (700, 9, 1.0), (1040, 8, 0.38), (1600, 7, 0.14)],
        "level_db": -1.5, "snap": 1.10, "contact": 0.88},
}

# Balls: hollow plastic shell modes (Hz, Q, gain).
BALLS = {
    "outdoor": {"modes": [(1790, 16, 1.0), (2790, 12, 0.34), (3920, 10, 0.11)],
                "contact": 1.0, "snap": 1.0, "mix": 0.16, "level_db": 0.0},
    "indoor": {"modes": [(1350, 9, 1.0), (2150, 8, 0.30), (3050, 7, 0.10)],
               "contact": 1.2, "snap": 0.75, "mix": 0.12, "level_db": -1.5},
}

# Venues: the ball they play and the floor under a bounce (the room is in ROOMS).
VENUES = {
    "outdoor": {"ball": "outdoor",  # Barangay Court: cement slab, open air, houses around
                "floor": [(640, 4.5, 0.42), (150, 2.0, 0.22)], "floor_thump": 0.18},
    "indoor": {"ball": "indoor",    # Club Court: acrylic on a sprung maple floor, big hall
               "floor": [(560, 4.0, 0.34), (120, 2.5, 0.14)], "floor_thump": 0.12},
}


def contact_time(speed, base, ref, lo, hi):
    """Hertzian contact: duration falls as speed^-1/5."""
    return float(np.clip(base * (max(speed, 0.3) / ref) ** -0.2, lo, hi))


def force_pulse(duration, spike, n):
    """Ball against a surface: a broad squash hump plus a sharp first contact of the shell."""
    t = np.arange(n) / SR
    hump = np.where(t < duration, np.sin(np.pi * np.clip(t / duration, 0, 1)) ** 1.5, 0.0)
    rise = 0.00012
    snap = np.where(t < rise, t / rise, np.exp(-(t - rise) / 0.00032))
    return hump + spike * snap * 3.0


def modal(modes, n, rng, jitter, gains=None):
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k, (f, q, a) in enumerate(modes):
        f *= 1.0 + rng.uniform(-jitter, jitter)
        g = a * (gains[k] if gains is not None else 1.0)
        phase = rng.uniform(-0.25, 0.25)
        out += g * np.exp(-np.pi * f * t / q) * np.sin(2 * np.pi * f * t + phase)
    return out


def radiate(velocity):
    """A small vibrating surface radiates pressure in proportion to its acceleration."""
    return np.diff(velocity, prepend=0.0) * SR / 1000.0


def lowpass(x, cut):
    a = np.exp(-2 * np.pi * cut / SR)
    return lfilter([1 - a], [1, -a], x)


def _tail(n, rng, onset, ramp, rt_bands):
    """Diffuse reverberation: noise in three bands, each dying at its own RT60."""
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    low = lowpass(noise, 500.0)
    high = noise - lowpass(noise, 2000.0)
    mid = noise - low - high
    rt_low, rt_mid, rt_high = rt_bands
    tail = (low * np.exp(-6.91 * t / rt_low) + mid * np.exp(-6.91 * t / rt_mid)
            + 0.8 * high * np.exp(-6.91 * t / rt_high))
    return tail * np.clip((t - onset) / ramp, 0.0, 1.0)


# Rooms: smooth and diffuse only. No discrete echoes or flutter: a sharp hit's single echoes read
# as extra "ghost" hits. EARLY = the dense first 2-25 ms (ground, net, fences, bodies) that
# keeps a real hit full for ~15 ms; LATE = the venue's tail from 18 ms. Their levels are fitted
# to the real decay (fit_room).
ROOMS = {"outdoor": {"rt": (0.6, 0.5, 0.3), "late_len": 0.8},      # open air, houses around
         "indoor": {"rt": (1.3, 1.1, 0.7), "late_len": 1.7}}        # the club hall
# Player choice (2026-11-30): drier than the real recording's fit, closer and less echoey.
ROOM_DRY = {"outdoor": (0.7, 0.5), "indoor": (0.6, 0.4)}          # x fitted (early, late)
# Levels from the fit to the real decay of "Audio of pickleball noise from 4 courts" (Zenodo
# 10.5281/zenodo.15566001; see tools/ball_sound_audit.py), times ROOM_DRY.
ROOM_GAINS = {"outdoor": (0.35, 0.35), "indoor": (0.30, 0.35)}


def room_parts(venue, rng):
    """(early, late) impulse responses of the venue, before fit_room's gains."""
    n_early = int(SR * 0.03)
    t = np.arange(n_early) / SR
    # a random early pattern ripples the spectrum; of 60 tries keep the one flattest over the
    # pop's octave (700-1500 Hz), so the room never moves a paddle's pitch
    best = None
    f = np.fft.rfftfreq(16384, 1 / SR)
    band = (f > 700) & (f < 1500)
    for k in range(60):
        e = rng.standard_normal(n_early) * np.clip((t - 0.0015) / 0.002, 0, 1) * np.exp(-t / 0.009)
        e = lowpass(lowpass(e, 5000.0), 5000.0)
        e /= np.sqrt(np.sum(e ** 2))
        h = np.zeros(n_early); h[0] = 1.0
        ripple = np.std(20 * np.log10(np.abs(np.fft.rfft(h + 0.5 * e, 16384))[band]))
        if best is None or ripple < best[0]:
            best = (ripple, e)
    early = best[1]
    r = ROOMS[venue]
    late = _tail(int(SR * r["late_len"]), rng, 0.018, 0.012, r["rt"])
    late /= np.sqrt(np.sum(late ** 2))
    return early, late


def venue_irs(venue, rng):
    early, late = room_parts(venue, rng)
    ge, gl = ROOM_GAINS.get(venue, (0.3, 0.3))
    ge, gl = ge * ROOM_DRY[venue][0], gl * ROOM_DRY[venue][1]
    head_ir = np.zeros(len(early)); head_ir[0] = 1.0
    head_ir += early * ge
    return head_ir, late * gl


CAL_DB = {}   # per core: the gain that brings its measured dBA to its level_db (see calibrate)


def a_weighted_db(x):
    """Energy of the first 125 ms (a sound meter's fast window) through the A-weighting curve."""
    seg = x[: int(SR * 0.125)]
    f = np.fft.rfftfreq(len(seg) * 2, 1 / SR)
    f2 = f ** 2
    ra = (12194.0 ** 2 * f2 ** 2) / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194.0 ** 2))
    spec = np.abs(np.fft.rfft(seg, len(seg) * 2)) ** 2 * ra ** 2
    return 10 * np.log10(spec.sum() + 1e-30)


CAL_DB = {}   # per core: the gain that brings its measured dBA to its level_db (see calibrate)


def a_weighted_db(x):
    """Energy of the first 125 ms (a sound meter's fast window) through the A-weighting curve."""
    seg = x[: int(SR * 0.125)]
    f = np.fft.rfftfreq(len(seg) * 2, 1 / SR)
    f2 = f ** 2
    ra = (12194.0 ** 2 * f2 ** 2) / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194.0 ** 2))
    spec = np.abs(np.fft.rfft(seg, len(seg) * 2)) ** 2 * ra ** 2
    return 10 * np.log10(spec.sum() + 1e-30)


def calibrate():
    """Measures a sweet-spot 8 m/s drive of each core with each ball and sets its gain so its
    dBA sits at level_db against the polymer13 reference with that ball."""
    for ball in BALLS:
        raw = {}
        for core in CORES:
            CAL_DB[(core, ball)] = 0.0
            raw[core] = a_weighted_db(paddle_dry(core, ball, 8.0, 0, np.random.default_rng([SEED, 5])))
        for core in CORES:
            CAL_DB[(core, ball)] = CORES[core]["level_db"] - (raw[core] - raw["polymer13"])


def paddle_dry(core, ball, speed, variant, rng):
    c, b = CORES[core], BALLS[ball]
    n = int(SR * 0.12)
    hardness = np.clip(speed / 19.0, 0.0, 1.0)
    duration = contact_time(speed, 3.6e-3, 3.0, 2.3e-3, 4.0e-3) * c["contact"] * b["contact"]
    force = force_pulse(duration, (0.12 + 0.88 * hardness ** 0.8) * c["snap"] * b["snap"], n)
    # where the ball meets the face: off centre = more body bending, less face pop
    off = [0.0, 0.35, 0.75][variant]
    gains = [1.0 + 0.9 * off if f < 600 else (1.0 - 0.3 * off if f < 1500 else 1.0) for f, _, _ in c["modes"]]
    plate = modal(c["modes"], n, rng, 0.012, gains)
    shell = modal(b["modes"], n, rng, 0.02)
    dry = radiate(fftconvolve(force, plate)[:n] + b["mix"] * fftconvolve(force, shell)[:n])
    click = np.diff(force, prepend=0.0)   # air pushed out by the snapping face
    dry += click * np.max(np.abs(dry)) / max(np.max(np.abs(click)), 1e-9) * 0.05 * hardness
    return dry * 10 ** ((CAL_DB.get((core, ball), 0.0) + b["level_db"]) / 20.0)


def bounce_dry(venue, speed, variant, rng):
    v = VENUES[venue]
    b = BALLS[v["ball"]]
    n = int(SR * 0.08)
    hardness = np.clip(speed / 14.0, 0.0, 1.0)
    duration = contact_time(speed, 2.6e-3, 5.0, 1.8e-3, 3.2e-3) * b["contact"]
    force = force_pulse(duration, (0.35 + 0.65 * hardness) * b["snap"], n)
    shell = modal(b["modes"], n, rng, 0.025)
    floor = [(f, q, a + (v["floor_thump"] * hardness if f < 300 else 0.0)) for f, q, a in v["floor"]]
    body = modal(floor, n, rng, 0.03)
    dry = radiate(fftconvolve(force, shell)[:n] + fftconvolve(force, body)[:n])
    return dry * (1.0 + 0.04 * variant) * 10 ** (b["level_db"] / 20.0)


# Hit loudness in the game (must match impact_volume_db in scripts/ball_audio_synth.gd):
# build 236's curve made louder (player choice, 2026-11-30): +6 dB on a dink rising to +10 dB
# from a drive up. Hard hits already reached full scale in 236, so their extra comes from the
# bake limiter (denser at the same peak), which keeps every speed louder than the one below.
PEAK_CEILING_DB = -0.3    # where a hit's peak may sit in the game's output


def louder_db(speed):
    t = min(max((speed - 2.0) / 6.0, 0.0), 1.0)
    return 6.0 + 4.0 * t * t * (3.0 - 2.0 * t)


def game_volume_db(speed):
    return -7.0 + 12.0 * min(speed / 18.0, 1.0) ** 0.62 + louder_db(speed)


def bake_limiter(x, ceiling, release=0.025):
    """A clean look-ahead limiter: holds the hit's peak at `ceiling` (file scale) with a 1 ms
    look-ahead and a 25 ms release, so the game's own limiter has little left to do and a loud
    hit keeps its tone instead of being torn apart."""
    if np.max(np.abs(x)) <= ceiling:
        return x
    look = int(SR * 0.001)
    env = maximum_filter1d(np.abs(x), size=2 * look + 1, origin=-look)
    target = np.minimum(1.0, ceiling / np.maximum(env, 1e-12))
    rel = 1.0 - np.exp(-1.0 / (SR * release))
    g = np.empty_like(target)
    level = 1.0
    for i, t in enumerate(target):
        level = t if t < level else level + (1.0 - level) * rel
        g[i] = level
    return np.clip(x * g, -ceiling, ceiling)


def trim(x, below_db, fade_s, sr):
    peak = np.max(np.abs(x))
    above = np.nonzero(np.abs(x) > peak * 10 ** (-below_db / 20))[0]
    x = x[: above[-1] + 1].copy()
    fade = min(len(x), int(sr * fade_s))
    x[-fade:] *= np.linspace(1.0, 0.0, fade)
    return x


def room_part(dry, ir):
    wet = resample_poly(fftconvolve(dry, ir), 80, 147)          # 44.1 kHz -> 24 kHz
    # trim where the tail falls 62 dB under the direct hit's peak
    floor = np.max(np.abs(dry)) * 10 ** (-62 / 20)
    above = np.nonzero(np.abs(wet) > floor)[0]
    wet = wet[: above[-1] + 1].copy()
    fade = min(len(wet), int(ROOM_SR * 0.04))
    wet[-fade:] *= np.linspace(1.0, 0.0, fade)
    return wet


# ---- court sounds: paddle taps, shoes, net, body hits -------------------------------------
# Baked with the venue's room folded in (they play on the court's own 3D voices), at FX_SR.
FX_SR = 32000             # squeak overtones reach ~10 kHz


def bandnoise(n, rng, lo, hi):
    """Noise between lo and hi: 12 dB/octave above hi, 6 dB/octave below lo."""
    x = lowpass(lowpass(rng.standard_normal(n), hi), hi)
    return (x - lowpass(x, lo)) * 2.0


def env_adsr(n, attack, release, sustain_shape=None):
    t = np.arange(n) / SR
    dur = n / SR
    e = np.clip(t / attack, 0, 1) * np.clip((dur - t) / release, 0, 1)
    return e if sustain_shape is None else e * sustain_shape


def paddle_tap(rng, venue):
    """Partners' paddles meeting face to face at walking speed: a hard, light double knock
    (the faces touch, part and kiss again a few ms later), the two faces ringing at slightly
    different pitches, and the plastic edge guards clicking."""
    n = int(SR * 0.12)
    a, b = CORES["thermo16"]["modes"], CORES["polymer13"]["modes"]
    out = np.zeros(n)
    for delay, weight in ((0.0, 1.0), (rng.uniform(0.006, 0.011), rng.uniform(0.25, 0.45))):
        force = force_pulse(0.0011, 0.6, n) * weight
        hit = radiate(fftconvolve(force, modal(a, n, rng, 0.02))[:n] + 0.9 * fftconvolve(force, modal(b, n, rng, 0.02))[:n])
        edge = radiate(fftconvolve(force, modal([(3200, 7, 1.0), (4700, 6, 0.5)], n, rng, 0.04))[:n]) * 0.25
        k = int(delay * SR)
        out[k:] += (hit + edge)[: n - k]
    return out


def shoe_squeak(rng, venue, dur):
    """A sole sliding on the court. Indoors (clean maple / acrylic) the sole's ridges lock its
    slip pulses into a steady train: a clear tone with overtones that glides as the foot brakes.
    Outdoors (gritty textured acrylic on cement) the pulses come unevenly: a short, rough chirp."""
    n = int(SR * dur)
    t = np.arange(n) / SR
    indoor = venue == "indoor"
    f_start = rng.uniform(2300, 3400) if indoor else rng.uniform(1500, 2400)
    f_peak = f_start * rng.uniform(1.15, 1.45)
    f_end = f_start * rng.uniform(0.75, 0.95)
    u = t / dur
    f0 = np.where(u < 0.35, f_start + (f_peak - f_start) * (u / 0.35),
                  f_peak + (f_end - f_peak) * ((u - 0.35) / 0.65))
    jitter = 0.012 if indoor else 0.09
    pulses = np.zeros(n)
    phase = 0.0
    k = 0
    while True:
        period = 1.0 / np.interp(phase, t, f0) * (1.0 + rng.normal(0, jitter))
        phase += period
        k = int(phase * SR)
        if k >= n: break
        if indoor or rng.random() > 0.25:   # outdoors grit makes some pulses miss
            pulses[k] += rng.uniform(0.8, 1.0)
    # each slip pulse rings the rubber ridge and the sole briefly
    ridge = modal([(4300, 3.5, 1.0), (7000, 4, 0.4), (2400, 3, 0.5)], int(SR * 0.004), rng, 0.05)
    tone = np.convolve(pulses, ridge)[:n]
    tremble = 1.0 + 0.25 * np.sin(2 * np.pi * rng.uniform(18, 32) * t + rng.uniform(0, 6))
    swell = np.sin(np.pi * np.clip(u, 0, 1)) ** 0.6
    breath = bandnoise(n, rng, 1500, 7000) * (0.12 if indoor else 0.45)
    return (tone * tremble + breath * tremble) * swell * env_adsr(n, 0.008, 0.03)


def shoe_step(rng, venue, weight):
    """A court shoe landing: heel strike through a soft rubber sole into the floor (a sprung
    maple floor booms a little; a cement slab barely moves), the sole's rubber slap, and on the
    outdoor court a crunch of grit, then the softer toe roll."""
    n = int(SR * 0.16)
    indoor = venue == "indoor"
    floor = [(98, 3.5, 1.0), (185, 4.0, 0.6), (430, 3.0, 0.35)] if indoor else [(140, 1.8, 0.5), (520, 2.5, 0.4)]
    out = np.zeros(n)
    for delay, w in ((0.0, 1.0), (rng.uniform(0.035, 0.06), 0.45)):
        force = force_pulse(rng.uniform(0.008, 0.014), 0.0, n) * w * weight
        body = radiate(fftconvolve(force, modal(floor, n, rng, 0.05))[:n])
        slap = bandnoise(n, rng, 500, 3500) * np.exp(-np.arange(n) / SR / 0.004) * 0.5 * w * weight
        k = int(delay * SR)
        out[k:] += (body / max(np.max(np.abs(body)), 1e-9) * (1.4 if indoor else 0.8) + slap * 6)[: n - k] * w
    if not indoor:   # sparse grains under the sole
        grains = (rng.random(n) > 0.985) * rng.uniform(-1, 1, n)
        out += lowpass(grains - lowpass(grains, 2000), 7000) * np.exp(-np.arange(n) / SR / 0.03) * 1.1
    return out


def shoe_scuff(rng, venue):
    """A hard push-off: the sole drags across the court for a moment."""
    dur = rng.uniform(0.11, 0.18)
    n = int(SR * dur)
    indoor = venue == "indoor"
    u = np.arange(n) / n
    drag = bandnoise(n, rng, 700 if indoor else 450, 4200)
    grit = (rng.random(n) > (0.99 if indoor else 0.95)) * rng.uniform(-1, 1, n)
    grit = lowpass(grit - lowpass(grit, 1500), 6000) * (0.5 if indoor else 1.6)
    shape = np.sin(np.pi * u) ** 0.8 * (1 + 0.4 * np.sin(2 * np.pi * rng.uniform(25, 45) * u * dur))
    out = (drag + grit) * shape
    if indoor:   # a clean floor half-squeaks under the drag
        out += shoe_squeak(rng, venue, dur)[:n] * 0.35
    return out


def net_mesh(rng, venue, speed):
    """The ball driven into the net's mesh: the mesh catches it (a soft, long push, no hard
    contact), the panel bellies out with a dull low push, the strands rustle against each other,
    the ball's shell ticks, and the posts and the top cable rattle a little."""
    n = int(SR * 0.35)
    t = np.arange(n) / SR
    hard = np.clip(speed / 14.0, 0.15, 1.0)
    catch = force_pulse(0.022 - 0.008 * hard, 0.0, n)
    belly = radiate(fftconvolve(catch, modal([(150, 2.2, 1.0), (330, 2.8, 0.6), (620, 3.0, 0.3)], n, rng, 0.05))[:n])
    belly /= max(np.max(np.abs(belly)), 1e-9)
    rustle = bandnoise(n, rng, 1400, 5000) * np.exp(-t / (0.05 + 0.04 * hard)) * np.clip(t / 0.006, 0, 1)
    rustle *= 1 + 0.6 * np.sin(2 * np.pi * 34 * t)          # strands swinging back
    shell = radiate(fftconvolve(force_pulse(0.004, 0.2, n), modal(BALLS[VENUES[venue]["ball"]]["modes"], n, rng, 0.03))[:n])
    shell /= max(np.max(np.abs(shell)), 1e-9)
    post = modal([(780, 35, 1.0), (2150, 40, 0.5), (3900, 30, 0.25)], n, rng, 0.03) * np.clip((t - 0.012) / 0.002, 0, 1)
    return belly * (0.8 + 0.6 * hard) + rustle * (0.1 + 0.1 * hard) + shell * 0.2 + post * 0.05 * hard


def net_tape(rng, venue, speed):
    """The ball clips the white tape over the net's top cable: a hard knock of the shell on the
    tensioned cable, the cable's short twang (the tape damps it), and the whole net shivering."""
    n = int(SR * 0.4)
    t = np.arange(n) / SR
    hard = np.clip(speed / 14.0, 0.15, 1.0)
    force = force_pulse(0.0016, 0.6 + 0.4 * hard, n)
    shell = radiate(fftconvolve(force, modal(BALLS[VENUES[venue]["ball"]]["modes"], n, rng, 0.03))[:n])
    shell /= max(np.max(np.abs(shell)), 1e-9)
    thud = radiate(fftconvolve(force, modal([(230, 3, 1.0), (460, 3.5, 0.5)], n, rng, 0.04))[:n])
    thud /= max(np.max(np.abs(thud)), 1e-9)
    f_cable = rng.uniform(88, 104)
    twang = sum(np.sin(2 * np.pi * f_cable * h * t) * np.exp(-t * (14 + 9 * h)) / h for h in range(1, 7))
    shiver = bandnoise(n, rng, 2000, 7500) * np.exp(-t / 0.07) * np.clip(t / 0.01, 0, 1)
    post = modal([(780, 35, 1.0), (2150, 40, 0.5)], n, rng, 0.03)
    return shell * 1.3 + thud * 0.3 + twang * 0.14 * hard + shiver * 0.14 + post * 0.06 * hard


def body_hit(rng, venue, speed):
    """The ball strikes a player: a dull thud through shirt and skin, the shell's small tick."""
    n = int(SR * 0.12)
    hard = np.clip(speed / 14.0, 0.2, 1.0)
    force = force_pulse(0.007, 0.15 * hard, n)
    flesh = radiate(fftconvolve(force, modal([(140, 2.0, 1.0), (260, 2.5, 0.7), (520, 3.0, 0.3)], n, rng, 0.05))[:n])
    flesh /= max(np.max(np.abs(flesh)), 1e-9)
    shell = radiate(fftconvolve(force_pulse(0.003, 0.4, n), modal(BALLS[VENUES[venue]["ball"]]["modes"], n, rng, 0.03))[:n])
    shell /= max(np.max(np.abs(shell)), 1e-9)
    cloth = bandnoise(n, rng, 900, 5000) * np.exp(-np.arange(n) / SR / 0.012) * 0.25
    return flesh + shell * 0.3 * hard + cloth


FX = {   # family -> [(name, builder(rng, venue))]; level of each family is set by the game
    "tap": [(f"tap_{v}", lambda r, ven: paddle_tap(r, ven)) for v in range(3)],
    # (shoe squeaks are real recordings now: tools/make_squeak_sounds.py, assets/audio/court_real/)
    "step": [(f"step_{v}", lambda r, ven, w=w: shoe_step(r, ven, w)) for v, w in enumerate([0.8, 0.9, 1.0, 1.1])],
    "scuff": [(f"scuff_{v}", lambda r, ven: shoe_scuff(r, ven)) for v in range(3)],
    "net_mesh": [(f"net_mesh_{i}", lambda r, ven, sp=sp: net_mesh(r, ven, sp)) for i, sp in enumerate([2.0, 7.0, 14.0])],
    "net_tape": [(f"net_tape_{i}", lambda r, ven, sp=sp: net_tape(r, ven, sp)) for i, sp in enumerate([2.0, 7.0, 14.0])],
    "body": [(f"body_{v}", lambda r, ven, sp=sp: body_hit(r, ven, sp)) for v, sp in enumerate([5.0, 12.0])],
}


def bake_fx(venue, vi, head_ir, late):
    """Each court sound with the venue's room on it, one peak gain per family."""
    ir = np.zeros(max(len(head_ir), len(late)))
    ir[: len(head_ir)] += head_ir
    ir[: len(late)] += late
    out = {}
    for fi, (family, builders) in enumerate(FX.items()):
        wets = {}
        for bi, (name, build) in enumerate(builders):
            dry = build(np.random.default_rng([SEED, vi, 50 + fi, bi]), venue)
            wet = fftconvolve(dry, ir)
            wets[name] = resample_poly(wet, 320, 441)      # 44.1 -> 32 kHz
        gain = 0.89 / max(np.max(np.abs(w)) for w in wets.values())
        for name, w in wets.items():
            w = w * gain
            above = np.nonzero(np.abs(w) > 0.89 * 10 ** (-58 / 20))[0]
            w = w[: above[-1] + 1].copy()
            fade = min(len(w), int(FX_SR * 0.03))
            w[-fade:] *= np.linspace(1.0, 0.0, fade)
            out[name] = w
    return out


# ---- checks ---------------------------------------------------------------------------

def report(dry):
    seg = dry[: int(SR * 0.03)]
    s = np.abs(np.fft.rfft(seg, 8192)) ** 2
    f = np.fft.rfftfreq(8192, 1 / SR)
    band = f > 80
    peak = f[band][np.argmax(s[band])]
    face = (f > 600) & (f < 2000)
    main = f[face][np.argmax(s[face])]
    centroid = float((f[band] * s[band]).sum() / s[band].sum())
    e = dry ** 2
    first5 = e[: int(SR * 0.005)].sum() / e.sum()
    env = np.abs(dry)
    rise = np.argmax(env > 0.9 * env.max()) / SR * 1000.0
    t40 = np.nonzero(env > env.max() * 0.01)[0][-1] / SR * 1000.0
    # main (face) mode alone: band around it, time from its peak to 10 % of it
    padded = np.concatenate([np.zeros(len(dry)), dry, np.zeros(len(dry))])   # no wrap-around
    spec = np.fft.rfft(padded)
    ff = np.fft.rfftfreq(len(padded), 1 / SR)
    banded = np.fft.irfft(spec * np.exp(-0.5 * ((ff - main) / (main * 0.12)) ** 2), len(padded))
    benv = np.abs(banded[len(dry): 2 * len(dry)])
    # smooth the band's envelope over one period so a zero crossing doesn't count as decay
    k = max(int(SR / main), 1)
    benv = np.convolve(benv, np.ones(k) / k, mode="same")
    t10 = np.argmax(benv < benv.max() * 0.1 * (np.arange(len(benv)) > np.argmax(benv))) / SR * 1000.0
    return peak, main, centroid, first5, rise, t10, t40, a_weighted_db(dry)


def write_wav(path, data, sr):
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())


def main():
    report_only = "--report" in sys.argv
    calibrate()
    files = {}          # relative path -> (data, sample rate)
    for vi, venue in enumerate(VENUES):
        ball = VENUES[venue]["ball"]
        head_ir, late = venue_irs(venue, np.random.default_rng([SEED, 77, len(venue)]))
        heads, rooms = {}, {}
        print(f"\n== {venue} ({ball} ball)    peak  main centroid first5ms rise_ms main_to10%_ms to-40dB_ms  dBA")
        for ci, core in enumerate(CORES):
            for si, speed in enumerate(HIT_SPEEDS):
                for v in range(HIT_VARIANTS):
                    dry = paddle_dry(core, ball, speed, v, np.random.default_rng([SEED, vi, ci, si, v, 1]))
                    heads[f"hit_{core}_{int(speed * 10):03d}_{v}"] = fftconvolve(dry, head_ir)
                    if v == 0 and speed in (2.0, 8.0, 19.0):
                        p, m, c, f5, r, t10, t40, rms = report(dry)
                        print(f"  {core:9s} {speed:4.1f} m/s  {p:5.0f} {m:5.0f} {c:8.0f} {f5:8.0%} {r:7.2f} {t10:8.1f} {t40:10.1f} {rms:7.1f}")
            for gi, gs in enumerate(GROUP_SPEEDS["hit"]):
                ref = paddle_dry(core, ball, gs, 1, np.random.default_rng([SEED, vi, ci, 99, gi]))
                rooms[f"room_{core}_{gi}"] = room_part(ref, late)
        bheads, brooms = {}, {}
        for si, speed in enumerate(BOUNCE_SPEEDS):
            for v in range(BOUNCE_VARIANTS):
                dry = bounce_dry(venue, speed, v, np.random.default_rng([SEED, vi, si, v, 2]))
                bheads[f"bounce_{int(speed * 10):03d}_{v}"] = fftconvolve(dry, head_ir)
                if v == 0 and speed in (3.0, 10.0):
                    p, m, c, f5, r, t10, t40, rms = report(dry)
                    print(f"  bounce    {speed:4.1f} m/s  {p:5.0f} {m:5.0f} {c:8.0f} {f5:8.0%} {r:7.2f} {t10:8.1f} {t40:10.1f} {rms:7.1f}")
        for gi, gs in enumerate(GROUP_SPEEDS["bounce"]):
            ref = bounce_dry(venue, gs, 0, np.random.default_rng([SEED, vi, 98, gi]))
            brooms[f"bounce_room_{gi}"] = room_part(ref, late)
        # One gain per venue for hits (and one for bounces): the files keep their real level
        # differences (paddle core, ball, brightness); the game adds loudness by speed.
        for direct, room in ((heads, rooms), (bheads, brooms)):
            gain = 0.89 / max(np.max(np.abs(x)) for x in direct.values())
            for name, x in direct.items():
                x = x * gain
                if name.startswith("hit_"):   # hold each hit under the ceiling at its game volume
                    speed = int(name.split("_")[-2]) / 10.0
                    # hard hits: a quicker release keeps their body up under the held peak
                    x = bake_limiter(x, min(0.89, 10 ** ((PEAK_CEILING_DB - game_volume_db(speed)) / 20.0)),
                                     0.025 if speed < 10.0 else 0.010)
                files[f"{venue}/{name}.wav"] = (trim(x, 60.0, 0.004, SR), SR)
            for name, x in room.items():
                files[f"{venue}/{name}.wav"] = (x * gain, ROOM_SR)
        for name, w in bake_fx(venue, vi, head_ir, late).items():
            files[f"{venue}/{name}.wav"] = (w, FX_SR)
        rp = max(np.max(np.abs(files[f"{venue}/{k}.wav"][0])) for k in list(rooms) + list(brooms))
        rlen = max(len(files[f"{venue}/{k}.wav"][0]) / ROOM_SR for k in rooms)
        print(f"  room parts: peak {rp:.2f}, longest {rlen:.2f} s")
    total = sum(len(d) * 2 for d, _ in files.values())
    print(f"\n{len(files)} files, {total / 1e6:.1f} MB")
    if report_only:
        return
    for old in OUT.rglob("*.wav"):
        old.unlink()
        imp = Path(str(old) + ".import")
        if imp.exists():
            imp.unlink()
    for rel, (data, sr) in files.items():
        path = OUT / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        write_wav(path, data, sr)
    manifest = {"sample_rate": SR, "room_sample_rate": ROOM_SR, "channels": 1, "seed": SEED,
                "origin": "Original deterministic modal synthesis (tools/make_ball_sounds.py); no recordings",
                "venues": {v: VENUES[v]["ball"] + " ball" for v in VENUES}, "cores": list(CORES),
                "files": sorted(files)}
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=1) + "\n")
    print(f"wrote {len(files)} sounds to {OUT}")


if __name__ == "__main__":
    main()
