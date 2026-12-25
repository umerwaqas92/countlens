#!/opt/homebrew/bin/python3.11
"""Generate per-scene narration with the Google AI Studio TTS extension script."""
import json
import subprocess
import wave
from pathlib import Path

HERE = Path(__file__).resolve().parent
AUDIO = HERE / "audio"
AUDIO.mkdir(exist_ok=True)
TTS_DIR = HERE.parent.parent / "google_tts_aistudio-tts-extension"
TTS = TTS_DIR / "google_tts.sh"


def duration(path: Path) -> float:
    with wave.open(str(path), "rb") as w:
        return w.getnframes() / w.getframerate()


def main():
    scenes = json.loads((HERE / "narration.json").read_text())
    for s in scenes:
        out = AUDIO / f"scene{s['id']:02d}.wav"
        if not out.exists() or out.stat().st_size < 1000:
            cmd = [str(TTS), "-o", str(out), "-t", "150", "-v", "Zeno", "-s", "Promote", s["text"]]
            print(f"[{s['id']:02d}] generating: {s['text']}", flush=True)
            res = subprocess.run(cmd, cwd=str(TTS_DIR), capture_output=True, text=True)
            tail = (res.stdout + res.stderr).strip().splitlines()[-3:]
            print("    " + " | ".join(tail), flush=True)
            if res.returncode != 0 or not out.exists():
                raise SystemExit(f"TTS failed for scene {s['id']}")
        print(f"scene{s['id']:02d}.wav  {duration(out):.2f}s", flush=True)


if __name__ == "__main__":
    main()
