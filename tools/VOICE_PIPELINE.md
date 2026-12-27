# Local Emotional Voice Pipeline (`tools/generate_voices.py`)

**Requiem to Die For** already ships with 44 working offline neural `.ogg` voice lines (generated via Rhasspy Piper) and Web Speech API fallback. To upgrade any or all lines locally with **Chatterbox TTS** (zero-shot voice reference + emotional `exaggeration`) or **Orpheus-3B** (paralinguistic tags), run:

## Option A — Chatterbox TTS (Recommended for RTX GPU)
```powershell
python -m venv .venv-voice
.\.venv-voice\Scripts\Activate.ps1
pip install --upgrade pip
pip install torch torchaudio --index-url https://download.pytorch.org/whl/cu124
pip install chatterbox-tts

# Optional: place 5–10s clean original reference WAVs in tools/voice_refs/<character_id>.wav
python tools/generate_voices.py --engine chatterbox --device cuda
```

## Option B — Orpheus-3B
```powershell
pip install orpheus-speech
python tools/generate_voices.py --engine orpheus
```

All generated files are automatically peak-limited to `-1.5 dBFS` and exported directly to `assets/audio/voice/mission_01/*.ogg` and `assets/audio/voice/mission_02/*.ogg` matching `VOICES_PLAN.json` and `DialogueManager`.
