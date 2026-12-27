#!/usr/bin/env python3
"""
Requiem to Die For — Local Emotional Character Voice Pipeline
Reads VOICES_PLAN.json and batch-generates normalized OGG dialogue lines using
Chatterbox TTS (default, with per-character reference_audio_path & exaggeration)
or Orpheus-3B (with paralinguistic emotion cues).
"""

import argparse
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PLAN_PATH = ROOT / "VOICES_PLAN.json"

ORPHEUS_TAG_MAP = {
    "fearful": "<sigh> ",
    "sad": "<sigh> ",
    "excited": "<chuckle> ",
    "whisper": "",
    "calm": "",
}


def normalize_to_ogg(in_wav: Path, out_ogg: Path) -> None:
    out_ogg.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        [
            "ffmpeg", "-y", "-i", str(in_wav),
            "-ac", "1", "-ar", "24000",
            "-af", "alimiter=limit=0.82",
            "-c:a", "libvorbis", "-q:a", "4",
            str(out_ogg),
        ],
        check=True,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def run_chatterbox(plan: dict, device: str, only_char: str | None) -> int:
    try:
        import torchaudio
        from chatterbox.tts import ChatterboxTTS
    except ImportError:
        print(
            "Chatterbox TTS is not installed. Run:\n"
            "  pip install chatterbox-tts torchaudio\n"
            "See tools/VOICE_PIPELINE.md for full setup.",
            file=sys.stderr,
        )
        return 1

    model = ChatterboxTTS.from_pretrained(device=device)
    tmp_wav = ROOT / ".tools_cache" / "chatterbox_tmp.wav"
    tmp_wav.parent.mkdir(parents=True, exist_ok=True)

    count = 0
    for char in plan.get("characters", []):
        cid = char["character_id"]
        if only_char and cid != only_char:
            continue
        ref_path = ROOT / char["reference_audio_path"]
        audio_prompt = str(ref_path) if ref_path.exists() else None
        if not audio_prompt:
            print(f"[WARN] Missing reference audio {ref_path}; using default Chatterbox voice for {cid}.")

        for line in char.get("lines", []):
            out_ogg = ROOT / line["output_path"]
            exag = float(line.get("exaggeration", 0.5))
            wav = model.generate(
                line["text"],
                audio_prompt_path=audio_prompt,
                exaggeration=exag,
                cfg_weight=0.5,
            )
            torchaudio.save(str(tmp_wav), wav, model.sr)
            normalize_to_ogg(tmp_wav, out_ogg)
            count += 1
            print(f"[Chatterbox] {line['id']} ({line['emotion']}, exag={exag}) -> {line['output_path']}")

    if tmp_wav.exists():
        tmp_wav.unlink()
    print(f"Done: generated {count} emotional voice lines via Chatterbox TTS.")
    return 0


def run_orpheus(plan: dict, only_char: str | None) -> int:
    try:
        from orpheus_tts import OrpheusModel
        import wave
    except ImportError:
        print(
            "Orpheus-3B TTS is not installed. Run:\n"
            "  pip install orpheus-speech\n"
            "See tools/VOICE_PIPELINE.md for full setup.",
            file=sys.stderr,
        )
        return 1

    model = OrpheusModel(model_name="canopylabs/orpheus-tts-0.1-finetune-prod")
    voice_map = {
        "char_wilhelm": "leo",
        "char_mateo": "dan",
        "char_elena": "tara",
        "char_taxi_driver": "zac",
        "char_memory_01": "leo",
    }
    tmp_wav = ROOT / ".tools_cache" / "orpheus_tmp.wav"
    tmp_wav.parent.mkdir(parents=True, exist_ok=True)

    count = 0
    for char in plan.get("characters", []):
        cid = char["character_id"]
        if only_char and cid != only_char:
            continue
        voice = voice_map.get(cid, "leo")
        for line in char.get("lines", []):
            tag = ORPHEUS_TAG_MAP.get(line.get("emotion", "calm"), "")
            prompt = f"{tag}{line['text']}"
            syn_tokens = model.generate_speech(prompt=prompt, voice=voice)
            with wave.open(str(tmp_wav), "wb") as wf:
                wf.setnchannels(1)
                wf.setsampwidth(2)
                wf.setframerate(24000)
                for chunk in syn_tokens:
                    wf.writeframes(chunk)
            out_ogg = ROOT / line["output_path"]
            normalize_to_ogg(tmp_wav, out_ogg)
            count += 1
            print(f"[Orpheus-3B] {line['id']} ({voice}, {line['emotion']}) -> {line['output_path']}")

    if tmp_wav.exists():
        tmp_wav.unlink()
    print(f"Done: generated {count} emotional voice lines via Orpheus-3B.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate emotional character voice lines from VOICES_PLAN.json")
    parser.add_argument("--engine", choices=["chatterbox", "orpheus"], default="chatterbox")
    parser.add_argument("--device", default="cuda", help="cuda or cpu (Chatterbox)")
    parser.add_argument("--character", default=None, help="Optional single character_id filter")
    args = parser.parse_args()

    if not PLAN_PATH.exists():
        print(f"Missing {PLAN_PATH}", file=sys.stderr)
        return 1

    plan = json.loads(PLAN_PATH.read_text(encoding="utf-8"))
    if args.engine == "orpheus":
        return run_orpheus(plan, args.character)
    return run_chatterbox(plan, args.device, args.character)


if __name__ == "__main__":
    raise SystemExit(main())
