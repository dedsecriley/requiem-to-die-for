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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("lines", nargs="+", help="Dialogue IDs to generate")
    parser.add_argument("--voice", action="append", required=True, metavar="CHARACTER=VOICE_ID")
    parser.add_argument("--output", type=Path, default=ROOT / ".tools_cache/elevenlabs-auditions")
    parser.add_argument("--model", default="eleven_multilingual_v2")
    parser.add_argument("--generate", action="store_true", help="Send paid synthesis requests")
    args = parser.parse_args()

    voices = {}
    for assignment in args.voice:
        character, _, voice_id = assignment.partition("=")
        if not character or not re.fullmatch(r"[A-Za-z0-9_-]+", voice_id) or character in voices:
            parser.error("Supply one CHARACTER=VOICE_ID per character")
        voices[character] = voice_id

    plan = json.loads((ROOT / "VOICES_PLAN.json").read_text())
    lines = {
        line["id"]: (character["character_id"], line["text"])
        for character in plan["characters"]
        for line in character["lines"]
    }
    chapter = json.loads((ROOT / "data/dialogue/chapter_one.json").read_text())
    lines.update({
        line["dialogue_id"]: (line["character_id"], line["spoken_text"])
        for line in chapter["lines"]
    })
    jobs = []
    for line_id in dict.fromkeys(args.lines):
        if line_id not in lines or not re.fullmatch(r"[a-zA-Z0-9_-]+", line_id):
            parser.error(f"Unknown dialogue ID: {line_id}")
        character, text = lines[line_id]
        if character not in voices:
            parser.error(f"Missing --voice assignment for {character}")
        destination = args.output / f"{line_id}.ogg"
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
                    ["ffmpeg", "-v", "error", "-i", "pipe:0", "-c:a", "libvorbis", str(draft)],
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
