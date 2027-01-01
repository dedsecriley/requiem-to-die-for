"""Bake Rhubarb 1.14 mouth cues from installed Chapter I performances."""
import json
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from generate_elevenlabs_voices import recordings

ROOT = Path(__file__).resolve().parents[1]


def bake(row):
    name, text = row
    with tempfile.TemporaryDirectory() as folder:
        script = Path(folder) / "line.txt"
        script.write_text(text)
        wav = Path(folder) / "voice.wav"
        subprocess.run(["ffmpeg", "-v", "error", "-i", ROOT / name, "-ac", "1",
                        "-ar", "16000", wav], check=True)
        result = subprocess.check_output([sys.argv[1], "-r", "phonetic", "-q", "-f", "json", "--threads", "1",
                                          "-d", script, wav])
        cues = json.loads(result)["mouthCues"]
        if not any(c["value"] != "X" for c in cues):
            raise ValueError(name)
        return Path(name).stem, [[round(c["start"] * 1000), c["value"]] for c in cues]


if __name__ == "__main__":
    registry = json.loads((ROOT / "ASSET_REGISTRY.json").read_text())
    takes = {item["path"] for item in registry["assets"] if item["source"].startswith("ElevenLabs ")}
    rows = [(path, text) for actor, text, cue, path in recordings().values() if path in takes]
    with ThreadPoolExecutor(4) as pool:
        tracks = dict(pool.map(bake, rows))
    output = ROOT / "data/chapter_lipsync.json"
    output.write_text(json.dumps(tracks, sort_keys=True).replace(']], "', ']],\n "') + "\n")
