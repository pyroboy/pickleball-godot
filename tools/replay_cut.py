#!/usr/bin/env python3
"""Replay cut (video tools, step 3): joins replay shots (tools/replay_film.gd) and gameplay takes
(tools/replay_record.gd with --write-movie) into one video, with the game's own sound, captions
and the wordmark.

    python3 tools/replay_cut.py edit.json

edit.json (paths are relative to the file's folder unless absolute):
{
  "out": "trailer",                      -> trailer.mp4 (+ trailer_1080.mp4 when "also_1080" is true)
  "fps": 30, "size": [2160, 3840], "crf": 18, "also_1080": true,
  "film": {"movie": "film/film.avi", "log": "film/film.jsonl"},
  "takes": {"center": {"movie": "take0/take.avi", "track": "take0/track.jsonl"}, ...},
  "sound": "center",                     the take whose sound plays under replay shots
  "segments": [
    {"shot": "smash_orbit"},             a whole replay shot; "from_k" / "to_k" trim it by frame;
                                         with several films ("films": {"A": {...}, "C": {...}}) add
                                         "film": "C", and "sound": take name for that rally's sound
    {"take": "center", "from": 1203, "to": 1296},   match ticks, real speed, HUD as recorded
    {"black": 6}
  ],
  "captions": [{"text": "SPLIT STEP", "sub": "every opponent hit", "seg": 2, "from": 0.2, "dur": 1.8,
                "y": 0.70, "size": 0.05}],          seg: segment number (0-based); from / dur in seconds
  "logo": {"file": "assets/branding/title-logo.png", "seg": 9, "from": 0.6, "y": 0.16, "width": 0.86}
}
Sound under a replay shot is the sound take's own audio for the same match ticks, stretched with
the picture (slow motion lowers the pitch); nothing is added. A segment can set "gain" (0 = silent).
Prints the segment table (start second of each) as the beat sheet and writes <out>.json.
"""
import json, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

RATE = 48000
FONT = "/System/Library/Fonts/Supplemental/Arial Black.ttf"
NAVY = (15, 34, 48, 255)


def run(cmd):
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error"] + cmd, check=True)


def rows(path):
    return [json.loads(line) for line in open(path) if line.strip()]


def load_audio(movie):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", movie, "-vn", "-f", "s16le", "-ac", "2", "-ar", str(RATE), "pipe:1"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.int16).reshape(-1, 2).astype(np.float32)


def stretch(audio, t0, t1, n):
    """n samples covering source seconds t0..t1 (linear resampling)."""
    if audio is None or t1 <= t0:
        return np.zeros((n, 2), np.float32)
    x = np.linspace(t0 * RATE, t1 * RATE, n, endpoint=False)
    x = np.clip(x, 0, len(audio) - 2)
    i = x.astype(np.int64)
    f = (x - i)[:, None]
    return audio[i] * (1 - f) + audio[i + 1] * f


class Take:
    def __init__(self, base, spec, fps):
        self.movie = os.path.join(base, spec["movie"])
        frames = [r for r in rows(os.path.join(base, spec["track"])) if "pf" in r]
        self.pf_of_tick = {}
        for r in frames:
            self.pf_of_tick.setdefault(r["t"], r["pf"])   # movie frame number = logged process frame
        self.ticks = sorted(self.pf_of_tick)
        self.fps = fps
        self._audio = None

    def frame(self, tick):
        tick = min(max(int(round(tick)), self.ticks[0]), self.ticks[-1])
        while tick not in self.pf_of_tick:
            tick += 1
        return self.pf_of_tick[tick]

    def seconds(self, tick):
        """Movie time of a (fractional) match tick."""
        lo = int(np.floor(tick))
        a, b = self.frame(lo), self.frame(lo + 1)
        return (a + (b - a) * (tick - lo)) / self.fps

    def audio(self):
        if self._audio is None:
            self._audio = load_audio(self.movie)
        return self._audio


def video_part(movie, first, count, fps, size, path):
    """Frames first..first+count-1 of an all-intra movie, to an intermediate file (video only)."""
    run(["-ss", f"{(first - 0.5) / fps:.5f}", "-i", movie, "-frames:v", str(count), "-an",
         "-vf", f"scale={size[0]}:{size[1]}:flags=neighbor,setsar=1,fps={fps}",
         "-c:v", "libx264", "-crf", "12", "-preset", "veryfast", "-pix_fmt", "yuv420p", path])


def caption_png(path, size, text, sub, y, scale):
    w, h = size
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(FONT, int(h * scale))
    x = int(w * 0.075)
    top = int(h * y)
    d.multiline_text((x, top), text, font=f, fill=(255, 255, 255, 255), stroke_width=max(2, int(h * scale * 0.09)), stroke_fill=NAVY, spacing=int(h * 0.005))
    if sub:
        bb = d.multiline_textbbox((x, top), text, font=f, spacing=int(h * 0.005))
        fs = ImageFont.truetype(FONT, int(h * scale * 0.42))
        d.text((x + 4, bb[3] + int(h * 0.012)), sub, font=fs, fill=(255, 255, 255, 240), stroke_width=max(2, int(h * scale * 0.05)), stroke_fill=NAVY)
    im.save(path)


def main():
    edit_path = os.path.abspath(sys.argv[1])
    base = os.path.dirname(edit_path)
    edit = json.load(open(edit_path))
    fps = int(edit.get("fps", 30))
    size = edit.get("size", [1080, 1920])
    out = os.path.join(base, edit.get("out", "video"))
    tmp = out + "_parts"
    os.makedirs(tmp, exist_ok=True)
    takes = {k: Take(base, v, fps) for k, v in edit.get("takes", {}).items()}
    sound = takes.get(edit.get("sound", ""))
    # One film ("film") or several by name ("films"): each is a replay_film.gd movie and its log.
    films = dict(edit.get("films", {}))
    if "film" in edit:
        films[""] = edit["film"]
    film_movies, film_shots = {}, {}
    for key, spec in films.items():
        film_movies[key] = os.path.join(base, spec["movie"])
        film_shots[key] = {}
        for r in rows(os.path.join(base, spec["log"])):
            if "shot" in r:
                film_shots[key].setdefault(r["shot"], []).append(r)
    per = RATE // fps
    parts, audio, starts, table, t = [], [], [], [], 0
    for n, seg in enumerate(edit["segments"]):
        path = f"{tmp}/seg{n:02d}.mkv"
        gain = float(seg.get("gain", 1.0))
        if "black" in seg:
            count = int(seg["black"])
            run(["-f", "lavfi", "-i", f"color=c=black:s={size[0]}x{size[1]}:r={fps}:d={count / fps:.4f}", "-frames:v", str(count),
                 "-c:v", "libx264", "-crf", "12", "-preset", "veryfast", "-pix_fmt", "yuv420p", path])
            a = np.zeros((count * per, 2), np.float32)
            what = "black"
        elif "take" in seg:
            take = takes[seg["take"]]
            first = take.frame(seg["from"])
            count = take.frame(seg["to"]) - first
            video_part(take.movie, first, count, fps, size, path)
            a = stretch(take.audio(), first / fps, (first + count) / fps, count * per) * gain
            what = f"take {seg['take']} ticks {seg['from']}-{seg['to']}"
        else:
            key = seg.get("film", "" if "" in films else next(iter(films)))
            fr = film_shots[key][seg["shot"]]
            film_movie = film_movies[key]
            sound = takes.get(seg.get("sound", edit.get("sound", "")))
            fr = fr[int(seg.get("from_k", 0)): int(seg["to_k"]) + 1 if "to_k" in seg else None]
            count = len(fr)
            video_part(film_movie, fr[0]["pf"], count, fps, size, path)
            chunks = []
            for k, r in enumerate(fr):
                nxt = fr[k + 1]["tick"] if k + 1 < count else r["tick"] + r["sp"] * 30.0 / fps
                if sound is None or nxt <= r["tick"]:
                    chunks.append(np.zeros((per, 2), np.float32))
                else:
                    chunks.append(stretch(sound.audio(), sound.seconds(r["tick"]), sound.seconds(nxt), per))
            a = np.concatenate(chunks) * gain
            slow = min(r["sp"] for r in fr)
            what = f"shot {seg['shot']} ticks {fr[0]['tick']:.0f}-{fr[-1]['tick']:.0f}" + (f" slowest {slow:.2f}x" if slow < 0.95 else "")
        # A few milliseconds of fade at each join, so a cut never clicks.
        edge = min(240, len(a) // 2)
        if edge > 0:
            ramp = np.linspace(0.0, 1.0, edge, dtype=np.float32)[:, None]
            a[:edge] *= ramp
            a[-edge:] *= ramp[::-1]
        parts.append(path); audio.append(a); starts.append(t)
        table.append({"seg": n, "start_s": round(t / fps, 2), "frames": count, "what": what})
        t += count
    total = t
    wav = f"{tmp}/sound.raw"
    mix = np.concatenate(audio)
    tail = min(int(0.25 * RATE), len(mix))
    mix[-tail:] *= np.linspace(1.0, 0.0, tail, dtype=np.float32)[:, None]
    np.clip(mix, -32768, 32767).astype(np.int16).tofile(wav)

    inputs, overlays = [], []
    for p in parts:
        inputs += ["-i", p]
    k = len(parts)
    for c in edit.get("captions", []):
        png = f"{tmp}/cap{len(overlays):02d}.png"
        caption_png(png, size, c["text"], c.get("sub", ""), float(c.get("y", 0.16)), float(c.get("size", 0.05)))
        a = starts[c["seg"]] + int(round(float(c.get("from", 0.0)) * fps))
        b = a + int(round(float(c.get("dur", 2.0)) * fps)) - 1
        inputs += ["-loop", "1", "-i", png]
        overlays.append((k, "0", "0", a, b, None))
        k += 1
    logo = edit.get("logo")
    if logo:
        path = logo["file"] if os.path.isabs(logo["file"]) else os.path.join(os.getcwd(), logo["file"])
        a = starts[logo["seg"] % len(parts)] + int(round(float(logo.get("from", 0.0)) * fps))
        inputs += ["-loop", "1", "-i", path]
        overlays.append((k, "(W-w)/2", str(int(size[1] * float(logo.get("y", 0.16)))), a, total, int(size[0] * float(logo.get("width", 0.86)))))
        k += 1
    inputs += ["-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", wav]
    graph = ["".join(f"[{i}:v]" for i in range(len(parts))) + f"concat=n={len(parts)}:v=1:a=0[v0]"]
    cur = "v0"
    for j, (idx, x, y, a, b, width) in enumerate(overlays):
        src = f"{idx}:v"
        if width:
            graph.append(f"[{idx}:v]scale={width}:-1:flags=neighbor,format=rgba[lg{j}]")
            src = f"lg{j}"
        graph.append(f"[{cur}][{src}]overlay=x={x}:y={y}:enable='between(n,{a},{b})'[v{j + 1}]")
        cur = f"v{j + 1}"
    enc = ["-r", str(fps), "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", str(edit.get("crf", 18)), "-preset", "slow",
           "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-t", f"{total / fps:.3f}"]
    run(inputs + ["-filter_complex", ";".join(graph), "-map", f"[{cur}]", "-map", f"{k}:a"] + enc + [out + ".mp4"])
    if edit.get("also_1080") and size[0] > 1080:
        run(["-i", out + ".mp4", "-vf", "scale=1080:1920:flags=area", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", str(edit.get("crf", 18)),
             "-preset", "slow", "-c:a", "copy", "-movflags", "+faststart", out + "_1080.mp4"])
    json.dump({"frames": total, "seconds": round(total / fps, 2), "segments": table}, open(out + ".json", "w"), indent=1)
    for row in table:
        print(f"{row['start_s']:6.2f}s  seg {row['seg']:2d}  {row['frames']:4d} f  {row['what']}")
    print(f"{total / fps:.2f} s -> {out}.mp4")


if __name__ == "__main__":
    main()
