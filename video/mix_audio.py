#!/opt/homebrew/bin/python3.11
"""Mix CountLens Google-TTS narration with the existing UI whoosh/pop SFX."""
import json
import wave
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
AUDIO = HERE / "audio"
SR = 48000
SFX_SRC = HERE.parent.parent / "flow-google-mcp" / "intro30" / "motion-sfx.wav"


def read_mono(path: Path):
    with wave.open(str(path), "rb") as f:
        assert f.getsampwidth() == 2
        a = np.frombuffer(f.readframes(f.getnframes()), dtype="<i2").astype(np.float64) / 32768.0
        if f.getnchannels() > 1:
            a = a.reshape(-1, f.getnchannels()).mean(axis=1)
        return a, f.getframerate()


def retime(a, fr, to):
    return np.interp(np.arange(round(len(a) * to / fr)) * fr / to, np.arange(len(a)), a)


def fade(clip, ms):
    n = max(2, round(ms / 1000 * SR))
    n = min(n, len(clip) // 2)
    clip[:n] *= np.linspace(0, 1, n)
    clip[-n:] *= np.linspace(1, 0, n)
    return clip


def main():
    tl = json.loads((HERE / "timeline.json").read_text())
    D = tl["duration"]
    mix = np.zeros(round(D * SR), dtype=np.float64)
    # Voice scenes.
    for s in tl["scenes"]:
        v, sr = read_mono(AUDIO / s["audio_file"])
        v = fade(retime(v, sr, SR).copy(), 12)
        i = round(s["audio_start"] * SR)
        end = min(len(mix), i + len(v))
        mix[i:end] += v[: end - i] * 0.9

    # Existing non-musical whoosh/pop/click/impact clips from the user's prior project.
    sfx, ssr = read_mono(SFX_SRC)
    spec = [(5.98, .39, .12), (7.44, .16, .15), (13.79, .10, .12), (18.13, .42, .15)]
    clips = []
    for start, length, amp in spec:
        c = retime(sfx[round(start * ssr): round((start + length) * ssr)], ssr, SR)
        c = c * (amp / max(np.max(np.abs(c)), 1e-6))
        clips.append(fade(c.copy(), 8))

    def cue(t, k, gain=1.0):
        c = clips[k] * gain
        i = round(t * SR)
        if i < 0 or i >= len(mix):
            return
        end = min(len(mix), i + len(c))
        mix[i:end] += c[: end - i]

    scenes = tl["scenes"]
    # Scene transition whooshes (skip the very first cut).
    for s in scenes[1:]:
        cue(s["start"] - 0.02, 0)
    # Light internal accent pops aligned to card/badge reveals.
    pops = [
        (scenes[0]["start"] + 0.62, 1), (scenes[0]["start"] + 0.98, 1),
        (scenes[1]["start"] + 1.10, 2), (scenes[1]["start"] + 1.42, 2),
        (scenes[2]["start"] + 0.72, 1), (scenes[2]["start"] + 1.10, 2),
        (scenes[3]["start"] + 0.55, 2), (scenes[3]["start"] + 1.05, 2), (scenes[3]["start"] + 1.55, 2),
        (scenes[4]["start"] + 0.66, 1), (scenes[4]["start"] + 1.15, 2),
        (scenes[5]["start"] + 0.30, 2), (scenes[5]["start"] + 0.62, 1),
        (scenes[5]["start"] + max(1.6, scenes[5]["audio_duration"] * 0.68), 1),
        (scenes[6]["start"] + 0.76, 2), (scenes[6]["start"] + 1.48, 2),
        (scenes[7]["start"] + 0.45, 2), (scenes[7]["start"] + 0.95, 2),
        (scenes[7]["start"] + max(1.7, scenes[7]["audio_duration"] * 0.40), 1),
        (scenes[8]["start"] + 0.42, 2), (scenes[8]["start"] + 0.85, 2), (scenes[8]["start"] + 1.28, 2),
        (scenes[9]["start"] + 0.40, 3), (scenes[9]["start"] + 0.78, 1), (scenes[9]["start"] + 1.22, 1),
    ]
    for at, k in pops:
        cue(at, k, 0.75)

    # Gentle 0.4 s tail fade and peak normalisation.
    n = min(len(mix), round(0.4 * SR))
    mix[-n:] *= np.linspace(1, 0, n)
    peak = float(np.max(np.abs(mix)))
    mix = np.clip(mix * min(1.0, 0.95 / max(peak, 1e-6)), -0.98, 0.98)
    out = AUDIO / "countlens-mixed.wav"
    with wave.open(str(out), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes((mix * 32767).astype("<i2").tobytes())
    print(f"voice mix: {D:.2f}s, peak before normalise {peak:.3f}, saved {out}")


if __name__ == "__main__":
    main()
