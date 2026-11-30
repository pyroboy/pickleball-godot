#!/usr/bin/env python3
"""Cuts the game's shoe squeaks from a real recording into assets/audio/court_real/<venue>/.

Source: tools/source_audio/bigsoundbank_0938_gnashing_basketball.mp3 ("Gnashing basketball",
ThibaudVaerman, BigSoundBank 938, CC0): court shoes squeaking in an indoor hall. It holds 12
clean squeaks (2.2-2.4 kHz, 200-420 ms, tone 44-58 dB over a -65 dBFS noise floor).

indoor/   squeak_*: the real takes as recorded (the hall's own air on them): the Club Court
          step_*:   the recording's real foot contacts between the squeaks (court shoes planting:
                    light, bright rubber touches, no thud), noise-gated
          chirp_*:  the first 80-120 ms of each squeak, softer: a shoe biting on a push-off
          squeak_short_*: the first 150-260 ms of each squeak with its natural ring-out: a firm
                    stop (the full takes are for hard stops and sharp reversals)
outdoor/  the same takes made rough, as rubber on gritty textured cement squeaks: shorter,
          the grab uneven (pulses drop out), a little duller, grit under it, the hall tail cut
          (the Barangay court is open air)

Run:  python3 tools/make_squeak_sounds.py   (needs ffmpeg to decode the mp3)
"""
import subprocess
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfiltfilt

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "tools" / "source_audio" / "bigsoundbank_0938_gnashing_basketball.mp3"
OUT = ROOT / "assets" / "audio" / "court_real"
SR = 48000
OUT_SR = 32000
TAKES = 10          # must match SQUEAK_TAKES in scripts/court_audio.gd
STEP_TAKES = 12     # must match REAL_STEP_TAKES in scripts/court_audio.gd


def decode():
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(SOURCE), "-f", "s16le", "-ac", "1", "-ar", str(SR), "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, "<i2") / 32767.0


def find_squeaks(x):
    """Tonal events: 800-9000 Hz energy 15 dB over the floor, gaps under 40 ms merged."""
    hop = int(SR * 0.005)
    band = sosfiltfilt(butter(4, [800, 9000], "bandpass", fs=SR, output="sos"), x)
    e = np.array([np.sqrt(np.mean(band[i:i + hop] ** 2)) for i in range(0, len(band) - hop, hop)])
    edb = 20 * np.log10(e + 1e-9)
    on = edb > np.percentile(edb, 10) + 15
    events, i = [], 0
    while i < len(on):
        if on[i]:
            j = i
            while j < len(on) and (on[j] or np.any(on[j:j + 8])):
                j += 1
            events.append((i * hop, j * hop, edb[i:j].max()))
            i = j
        else:
            i += 1
    good = []
    for a, b, peak in events:
        seg = x[a:b]
        if len(seg) < SR * 0.15:
            continue
        sp = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), 1 << 15)) ** 2
        f = np.fft.rfftfreq(1 << 15, 1 / SR)
        m = (f > 500) & (f < 9000)
        if 10 * np.log10(sp[m].max() / np.median(sp[m])) > 35:      # a squeak is a tone
            good.append((a, b, peak))
    return sorted(good, key=lambda g: -g[2])[:TAKES], events


def find_steps(x):
    """Foot contacts: broadband events 12 dB over the floor, 25-150 ms, no clear tone, at least
    26 dB over the noise; the cleanest STEP_TAKES."""
    hop = int(SR * 0.005)
    e = np.array([np.sqrt(np.mean(x[i:i + hop] ** 2)) for i in range(0, len(x) - hop, hop)])
    edb = 20 * np.log10(e + 1e-9)
    floor = np.percentile(edb, 10)
    on = edb > floor + 12
    found, i = [], 0
    while i < len(on):
        if on[i]:
            j = i
            while j < len(on) and (on[j] or np.any(on[j:j + 6])):
                j += 1
            a, b = i * hop, j * hop
            seg = x[a:b]
            if SR * 0.025 <= len(seg) <= SR * 0.16:
                sp = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), 1 << 14)) ** 2
                f = np.fft.rfftfreq(1 << 14, 1 / SR)
                m = (f > 80) & (f < 12000)
                tonal = 10 * np.log10(sp[m].max() / np.median(sp[m]))
                snr = 20 * np.log10(np.abs(seg).max() + 1e-9) - floor
                if tonal < 30 and snr > 26:
                    found.append((a, b, snr))
            i = j
        else:
            i += 1
    return sorted(sorted(found, key=lambda g: -g[2])[:STEP_TAKES]), floor


def cut_step(x, a, b, floor_db):
    """A foot contact with 5 ms before and 40 ms after, the recording's hiss gated off around it."""
    s0, s1 = max(0, a - int(SR * 0.005)), min(len(x), b + int(SR * 0.04))
    y = sosfiltfilt(butter(2, 120, "highpass", fs=SR, output="sos"), x[s0:s1].copy())
    env = np.convolve(np.abs(y), np.ones(int(SR * 0.004)) / int(SR * 0.004), "same")
    gate = np.clip((20 * np.log10(env + 1e-9) - (floor_db + 6)) / 10, 0, 1)
    y *= np.convolve(gate, np.ones(int(SR * 0.006)) / int(SR * 0.006), "same")
    fade = int(SR * 0.02)
    y[:int(SR * 0.002)] *= np.linspace(0, 1, int(SR * 0.002))
    y[-fade:] *= np.linspace(1, 0, fade)
    return y


def chirp_of(y, rng):
    """The squeak's first bite: 80-120 ms, fast fade."""
    n = min(len(y), int(SR * (0.015 + rng.uniform(0.08, 0.12))))
    c = y[:n].copy()
    fade = int(SR * 0.035)
    c[-fade:] *= np.linspace(1, 0, fade) ** 2
    return c


def short_of(y, rng):
    """A firm stop: the squeak's first 150-260 ms, faded over its last 50 ms."""
    n = min(len(y), int(SR * (0.015 + rng.uniform(0.15, 0.26))))
    c = y[:n].copy()
    fade = int(SR * 0.05)
    c[-fade:] *= np.linspace(1, 0, fade) ** 1.5
    return c


def cut(x, a, b, starts):
    """The take with 15 ms before and up to 120 ms of its own ring after (never into the next)."""
    nxt = min([s for s in starts if s > b] + [len(x)])
    s0, s1 = max(0, a - int(SR * 0.015)), min(nxt - int(SR * 0.01), b + int(SR * 0.12))
    y = x[s0:s1].copy()
    y = sosfiltfilt(butter(2, 250, "highpass", fs=SR, output="sos"), y)   # handling rumble off
    fade_in, fade_out = int(SR * 0.008), int(SR * 0.06)
    y[:fade_in] *= np.linspace(0, 1, fade_in)
    y[-fade_out:] *= np.linspace(1, 0, fade_out) ** 2
    return y


def roughen(y, rng):
    """Rubber on gritty cement: the same squeak, shorter, the grab uneven, duller, gritty."""
    n = len(y)
    keep = int(n * rng.uniform(0.4, 0.6))
    y = y[:keep].copy()
    t = np.arange(keep) / SR
    # uneven grab: the tone keeps catching and slipping (10-25 ms dropouts, 30-60 Hz flutter)
    grab = 1.0 + 0.35 * np.sin(2 * np.pi * rng.uniform(30, 60) * t + rng.uniform(0, 6))
    k = 0
    while k < keep:
        k += int(SR * rng.uniform(0.02, 0.06))
        w = int(SR * rng.uniform(0.01, 0.025))
        if k + w < keep:
            grab[k:k + w] *= np.hanning(w) * -0.75 + 1.0
    y *= grab
    y = sosfiltfilt(butter(2, 5500, "lowpass", fs=SR, output="sos"), y)
    grit = (rng.random(keep) > 0.93) * rng.uniform(-1, 1, keep)
    grit = sosfiltfilt(butter(2, [1500, 7000], "bandpass", fs=SR, output="sos"), grit)
    y += grit * np.max(np.abs(y)) * 0.6 * np.sin(np.pi * np.clip(t / t[-1], 0, 1)) ** 0.5
    fade = int(SR * 0.025)
    y[-fade:] *= np.linspace(1, 0, fade) ** 2     # open air: no hall tail
    return y


def write(path, y):
    from scipy.signal import resample_poly
    y = resample_poly(y, OUT_SR // 1000, SR // 1000)
    y = y / np.max(np.abs(y)) * 0.89
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(OUT_SR)
        w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())


def main():
    x = decode()
    takes, events = find_squeaks(x)
    starts = [a for a, _, _ in events]
    rng = np.random.default_rng(9380)
    print(f"{len(takes)} squeaks from {SOURCE.name}")
    for i, (a, b, peak) in enumerate(sorted(takes)):
        y = cut(x, a, b, starts)
        write(OUT / "indoor" / f"squeak_{i}.wav", y)
        write(OUT / "indoor" / f"chirp_{i}.wav", chirp_of(y, rng))
        write(OUT / "indoor" / f"squeak_short_{i}.wav", short_of(y, np.random.default_rng(938 + i)))
        r = roughen(y, rng)
        write(OUT / "outdoor" / f"squeak_{i}.wav", r)
        print(f"  take {i}: {a / SR:5.2f} s, {len(y) / SR * 1000:4.0f} ms indoor / {len(r) / SR * 1000:4.0f} ms outdoor, peak {peak:5.1f} dBFS")
    steps, floor_db = find_steps(x)
    print(f"{len(steps)} foot contacts (noise floor {floor_db:.1f} dBFS)")
    for i, (a, b, snr) in enumerate(steps):
        y = cut_step(x, a, b, floor_db)
        write(OUT / "indoor" / f"step_{i}.wav", y)
        print(f"  step {i}: {a / SR:5.2f} s, {len(y) / SR * 1000:4.0f} ms, {snr:4.1f} dB over the noise")


if __name__ == "__main__":
    main()
