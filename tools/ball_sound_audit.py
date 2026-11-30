"""Scores the baked paddle hits against real hits (the sound audit for tools/make_ball_sounds.py).

Reference: "Audio of pickleball noise from 4 courts", K. Romito (Quiet Communities), Zenodo
10.5281/zenodo.15566001, CC BY 4.0. It is not in the repo: download "Audio File 1. PB Courts.mp3"
and convert it:  ffmpeg -i "Audio File 1. PB Courts.mp3" -ac 1 -ar 44100 pb_courts.wav

Run:  python3 tools/ball_sound_audit.py pb_courts.wav assets/audio/ball outdoor \
          selkirk_boomstik,selkirk_vanguard,joola_pro4,joola_gen3 [--detail] [--aligned]

It finds the clean paddle pops in the recording (sharp onset, energy up front, 600-1600 Hz led)
and scores each game hit (direct + room part, as the game plays them) on three parts, each
1 - error / scale:
  spectrum  1/12-octave shape of the first 30 ms, each hit lined up on its own main pitch,
            against the median of the real hits (mean |dB| error / 20 dB)
  decay     energy every 2 ms for 80 ms after the peak, against the real median (/ 20 dB)
  pitch     1 inside the real hits' middle half (907-1100 Hz), falling outside their 10-90 %
match % = 100 * mean of the three. A real hit scored against the real median gets ~78 (real
hits differ from each other); "vs-real-hit" = our match / that."""
import sys, wave, numpy as np
from scipy.signal import find_peaks, butter, sosfiltfilt, resample_poly
REF, ASSETS = sys.argv[1], sys.argv[2]
def load(p):
    with wave.open(p) as w:
        sr = w.getframerate(); x = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32767.0
    if sr == 24000: x = resample_poly(x, 147, 80)
    if sr == 32000: x = resample_poly(x, 441, 320)
    return x
CENT = 200 * 2 ** (np.arange(0, 30) / 6); CENT = CENT[CENT < 6000]
def profile(hit, sr=44100):
    sp = np.abs(np.fft.rfft(hit[:int(sr*0.03)], 8192))**2; f = np.fft.rfftfreq(8192, 1/sr)
    out = np.array([10*np.log10(sp[(f >= c/2**(1/12)) & (f < c*2**(1/12))].mean()+1e-15) for c in CENT])
    return out - out.max()
def decay(hit, sr=44100):
    he = np.convolve(hit**2, np.ones(88)/88, 'same'); he = 10*np.log10(he/he.max()+1e-12)
    i0 = np.argmax(he); d = he[i0:i0+int(sr*0.08):88]
    return np.maximum(d, -40)
def main_pitch(hit, sr=44100):
    sp = np.abs(np.fft.rfft(hit[:int(sr*0.03)], 8192))**2; f = np.fft.rfftfreq(8192, 1/sr)
    b = (f > 600) & (f < 1600); return f[b][np.argmax(sp[b])]
FINE = 200 * 2 ** (np.arange(0, 60) / 12); FINE = FINE[FINE < 6000]
def aligned(hit, sr=44100):
    """1/12-octave spectrum of the first 30 ms on a frequency axis scaled so the hit's own main
    pitch sits at 1004 Hz: the shape of one hit, whatever its pitch."""
    k = 1004.0 / main_pitch(hit)
    sp = np.abs(np.fft.rfft(hit[:int(sr*0.03)], 8192))**2; f = np.fft.rfftfreq(8192, 1/sr) * k
    out = np.array([10*np.log10(sp[(f >= c/2**(1/24)) & (f < c*2**(1/24))].mean()+1e-15) if np.any((f >= c/2**(1/24)) & (f < c*2**(1/24))) else -60 for c in FINE])
    return out - out[np.argmin(np.abs(FINE - 1004))]
def pitch_score(hz):
    """1 inside the real hits' middle half; falls to 0 at twice that distance outside the 10-90 % range."""
    if Q25 <= hz <= Q75: return 1.0
    if hz < Q25: return max(0.0, 1 - (Q25 - hz) / (2 * (Q25 - Q10)))
    return max(0.0, 1 - (hz - Q75) / (2 * (Q90 - Q75)))
def score(hit, P, D, F):
    s = 1 - np.mean(np.abs(aligned(hit) - A)) / 20
    d = 1 - np.mean(np.abs(decay(hit) - D)) / 20
    p = pitch_score(main_pitch(hit))
    return 100 * np.mean([max(s, 0), max(d, 0), max(p, 0)]), s, d, p
# real pops
with wave.open(REF) as w: x = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32767.0
sr = 44100
env = np.convolve(np.abs(sosfiltfilt(butter(4, [500, 4000], 'bandpass', fs=sr, output='sos'), x)), np.ones(44)/44, 'same')
floor = np.median(env); pk, _ = find_peaks(env, height=floor*8, distance=int(sr*0.25))
real = []
for p in pk:
    s0 = p - int(sr*0.01)
    if s0 < 0 or p + int(sr*0.3) > len(x): continue
    seg = x[s0: p + int(sr*0.3)]; e = np.abs(seg); i0 = np.argmax(e)
    on = np.nonzero(e[:i0+1] > e[i0]*0.1)[0][0]; hit = seg[on:]
    first5 = (hit[:220]**2).sum()/(hit[:6615]**2).sum()
    he = np.convolve(hit**2, np.ones(44)/44, 'same'); pdb = 10*np.log10(he/he.max()+1e-12)
    if not ((i0-on)/sr*1000 < 3 and first5 > 0.4 and np.nonzero(pdb > -10)[0][-1]/sr*1000 < 40 and 20*np.log10(e[i0]/floor) > 35): continue
    f = np.fft.rfftfreq(8192, 1/sr); sp = np.abs(np.fft.rfft(hit[:1323], 8192))**2
    if sp[(f > 600) & (f < 1600)].sum() > sp[(f > 150) & (f < 600)].sum(): real.append(hit)
P = np.median([profile(h) for h in real], axis=0); D = np.median([decay(h) for h in real], axis=0)
F = np.median([main_pitch(h) for h in real])
Q10, Q25, Q75, Q90 = np.percentile([main_pitch(h) for h in real], [10, 25, 75, 90])
A = np.median([aligned(h) for h in real], axis=0)
if "--aligned" in sys.argv:
    print("A_CENTRES = 200*2**(arange(%d)/12)" % len(FINE)); print("A =", [round(float(v), 1) for v in A])
rs = np.array([score(h, P, D, F) for h in real])
ceiling = np.median(rs[:, 0])
print("real hits vs real median: match %.1f, spectrum %.2f, decay %.2f, pitch %.2f (medians)" % tuple(np.median(rs, axis=0)))
print(f"real pops: {len(real)}; a real hit matches the real median at {ceiling:.1f} (median)")
# ours: direct + room as the game plays them (same volume on both), outdoor court, a near and a 12 m hit
venue = sys.argv[3] if len(sys.argv) > 3 else "outdoor"
cores = sys.argv[4].split(",")
rows = []
for core in cores:
    for spd, grp in (("045", 0), ("080", 1), ("130", 2)):
        for v in range(3):
            head = load(f"{ASSETS}/{venue}/hit_{core}_{spd}_{v}.wav"); room = load(f"{ASSETS}/{venue}/room_{core}_{grp}.wav")
            for far_db in (0.0,):   # far hits now drop direct and room together: same shape
                n = max(len(head), len(room)); mix = np.zeros(n)
                mix[:len(head)] += head; mix[:len(room)] += room
                rows.append((core, spd, v, far_db) + score(mix, P, D, F) + (main_pitch(mix),))
import collections
by = collections.defaultdict(list)
for r in rows: by[r[0]].append(r)
print(f"{'core':16s} match%  vs-real-hit  spectrum decay pitch  mainHz")
allsc = []
for core, rs in by.items():
    a = np.array([r[4:9] for r in rs]); allsc += list(a[:, 0])
    print(f"{core:16s} {a[:,0].mean():5.1f}  {a[:,0].mean()/ceiling*100:6.1f}%   {a[:,1].mean():.2f}    {a[:,2].mean():.2f}  {a[:,3].mean():.2f}  {a[:,4].mean():6.0f}")
print(f"ALL              {np.mean(allsc):5.1f}  {np.mean(allsc)/ceiling*100:6.1f}%")
if "--detail" in sys.argv:
    r = rows[[i for i, r in enumerate(rows) if r[0] == cores[0] and r[1] == "080" and r[2] == 0 and r[3] == 0][0]]
    head = load(f"{ASSETS}/{venue}/hit_{cores[0]}_080_0.wav")
    print("ref spec :", " ".join(f"{v:4.0f}" for v in P))
    print("our spec :", " ".join(f"{v:4.0f}" for v in profile(head)))
    print("ref decay:", " ".join(f"{v:4.0f}" for v in D[::2]))
    room = load(f"{ASSETS}/{venue}/room_{cores[0]}_1.wav"); mix = np.zeros(max(len(head), len(room))); mix[:len(head)] += head; mix[:len(room)] += room
    print("our decay:", " ".join(f"{v:4.0f}" for v in decay(mix)[::2]))
