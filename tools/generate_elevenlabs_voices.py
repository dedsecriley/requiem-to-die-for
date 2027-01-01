"""Generate Chapter I dialogue auditions using explicitly assigned ElevenLabs voices."""

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parents[1]


# Chapter dialogue currently shares one generic emotion. Direct each beat separately.
DIRECTION = {
    "m01": ["quietly, relieved"],
    "m02": ["gently", "weary", "softly", "hesitant", "reassuring", "hurt",
            "warmly", "thoughtful", "encouraging"],
    "m03": ["astonished", "deadpan", "teasing", "dryly", "delighted", "nostalgic",
            "playful", "amused", "curious", "uncertain", "reassuring", "hopeful",
            "curious", "excited", "hesitant", "joking", "warmly", "quietly", "sincere"],
    "m04": ["modest", "dryly", "deadpan", "amused", "playful", "calmly", "guarded",
            "curious", "firmly", "ominous", "suspicious", "evasive", "skeptical",
            "serious", "warning", "concerned", "firmly"],
    "m05": ["casually", "confident", "impatient", "evenly", "insistent", "strained",
            "coldly", "questioning", "worried", "alarmed", "confused", "weakly",
            "softly", "hesitant", "somber", "shaken", "grave", "quietly", "weary", "resolute"],
}


def recordings():
    """Use the same scripts and recording paths loaded by DialogueManager."""
    rows = {}
    for path in sorted((ROOT / "data/dialogue").rglob("*.json")):
        for line in json.loads(path.read_text())["lines"]:
            name = line["dialogue_id"]
            cue = line["emotion"].replace("_", " ")
            if name.startswith("ch01_"):
                _, scene, number = name.split("_")
                if scene in DIRECTION:
                    cue = DIRECTION[scene][0 if scene == "m01" else int(number) - 1]
            audio = line["audio_resource"].removeprefix("res://")
            rows[name] = (line["character_id"], line["spoken_text"], cue, audio)
    ambient = json.loads((ROOT / "data/ambient_dialogue/puerto_solis_ambient.json").read_text())
    city = json.loads((ROOT / "data/ambient_dialogue/city_voices.json").read_text())
    for pool in ambient["pools"] + city["pools"]:
        if pool["pool_id"] == "market_dona_rosa" or pool["pool_id"].startswith("city_"):
            for line in pool["lines"]:
                name = line["dialogue_id"]
                base = "assets/audio/voice/chapter_01/" + name
                rows[name] = (pool["character_id"], line["npc_line"], line.get("direction", "cheerfully"), base + ".ogg")
                rows[name + "_reply"] = ("char_wilhelm", line["wilhelm_reply"], "warmly", base + "_reply.ogg")
    return rows


def dialogue():
    return {name: row[:3] for name, row in recordings().items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lines", nargs="+", help="Dialogue IDs, chapter, or all for every assigned script")
    parser.add_argument("--voice", action="append", default=[], metavar="CHARACTER=VOICE_ID")
    parser.add_argument("--output", type=Path, default=ROOT / ".tools_cache/elevenlabs-recast")
    parser.add_argument("--model", default="eleven_v3")
    parser.add_argument("--generate", action="store_true", help="Send paid synthesis requests")
    parser.add_argument("--resume", action="store_true", help="Skip existing takes in this output folder")
    args = parser.parse_args()

    voices = {}
    for assignment in args.voice:
        character, _, voice_id = assignment.partition("=")
        if not character or not re.fullmatch(r"[A-Za-z0-9_-]+", voice_id) or character in voices:
            parser.error("Supply one CHARACTER=VOICE_ID per character")
        voices[character] = voice_id

    voices = {**json.loads((ROOT / "tools/elevenlabs_cast.json").read_text()), **voices}
    lines = dialogue()
    selected = args.lines
    if selected == ["all"]:
        selected = [name for name, (actor, _, _) in lines.items() if actor in voices]
    elif selected == ["chapter"]:
        selected = [name for name, (actor, _, _) in lines.items()
                    if name.startswith(("ch01_", "amb_rosa_")) and actor in voices]
    jobs = []
    for line_id in dict.fromkeys(selected):
        if line_id not in lines or not re.fullmatch(r"[a-zA-Z0-9_-]+", line_id):
            parser.error(f"Unknown dialogue ID: {line_id}")
        character, text, cue = lines[line_id]
        if args.model == "eleven_v3":
            text = f"[{cue}] {text}"
        if character not in voices:
            parser.error(f"Missing --voice assignment for {character}")
        destination = args.output / f"{line_id}.ogg"
        if args.resume and destination.is_file() and destination.stat().st_size:
            continue
        if destination.exists():
            parser.error(f"Output already exists: {destination}. Choose another --output directory.")
        jobs.append((voices[character], text, destination))
        print(f"{line_id} | {character} | {voices[character]} | {text}")

    if not args.generate:
        print("Dry run. No requests sent.")
        return

    key = os.environ.get("ELEVENLABS_API_KEY")
    if not key or not shutil.which("ffmpeg"):
        parser.error("Generation requires ELEVENLABS_API_KEY and ffmpeg")
    args.output.mkdir(parents=True, exist_ok=True)
    for voice_id, text, destination in jobs:
        request = Request(
            f"https://api.elevenlabs.io/v1/text-to-speech/{voice_id}?output_format=mp3_44100_128",
            data=json.dumps({"text": text, "model_id": args.model}).encode(),
            headers={"xi-api-key": key, "Content-Type": "application/json"},
            method="POST",
        )
        try:
            with tempfile.TemporaryDirectory(dir=args.output) as temporary:
                draft = Path(temporary) / destination.name
                with urlopen(request, timeout=90) as response:
                    audio = response.read()
                subprocess.run(
                    ["ffmpeg", "-v", "error", "-i", "pipe:0", "-af",
                     "highpass=f=65,loudnorm=I=-17:TP=-2:LRA=9", "-ar", "44100",
                     "-ac", "1", "-c:a", "libvorbis", "-q:a", "6", str(draft)],
                    input=audio,
                    check=True,
                )
                os.link(draft, destination)
        except HTTPError as error:
            parser.exit(1, f"ElevenLabs returned HTTP {error.code} for {destination.stem}.\n")
        except (URLError, OSError, subprocess.CalledProcessError) as error:
            parser.exit(1, f"Could not finish {destination.stem}: {error}\n")
        print(f"Saved {destination}")


if __name__ == "__main__":
    main()
