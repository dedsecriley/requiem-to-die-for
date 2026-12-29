"""Bake Rhubarb 1.14 mouth cues from installed Chapter I performances."""
import json
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from generate_elevenlabs_voices import dialogue

ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / "assets/audio/voice/chapter_01"


def bake(row):
    name, text = row
    with tempfile.TemporaryDirectory() as folder:
        script = Path(folder) / "line.txt"
        script.write_text(text)
        wav = Path(folder) / "voice.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-i", AUDIO / name, "-ac", "1",
                        "-ar", "16000", wav], check=True)
        result = subprocess.check_output([sys.argv[1], "-q", "-f", "json", "--threads", "1",
                                          "-d", script, wav])
        cues = json.loads(result)["mouthCues"]
        if not any(c["value"] != "X" for c in cues):
            raise ValueError(name)
        return Path(name).stem, [[round(c["start"] * 1000), c["value"]] for c in cues]


if __name__ == "__main__":
    cast = json.loads((ROOT / "tools/elevenlabs_cast.json").read_text())
    rows = [(name + ".ogg", text) for name, (actor, text, _) in dialogue().items()
            if name.startswith(("amb_rosa_", "ch01_")) and actor in cast]
    with ThreadPoolExecutor(4) as pool:
        tracks = dict(pool.map(bake, rows))
    output = ROOT / "data/chapter_lipsync.json"
    output.write_text(json.dumps(tracks, sort_keys=True).replace(']], "', ']],\n "') + "\n")
