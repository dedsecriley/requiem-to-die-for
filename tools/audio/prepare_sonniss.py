"""Build game cues from the local Sonniss archive. Requires numpy and ffmpeg."""
import hashlib
import json
from pathlib import Path
import subprocess
import wave

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art/inbox/sonniss_gdc"
CATALOG = ROOT / "docs/asset-review/sonniss_gdc.json"
RATE = 24000
records = json.loads(CATALOG.read_text())["files"]


def excerpt(key, start, duration):
    record, = [entry for entry in records if key in entry["file"]]
    path = SOURCE / record["file"]
    data = subprocess.check_output([
        "ffmpeg", "-v", "error", "-ss", str(start), "-t", str(duration), "-i", str(path),
        "-af", "highpass=f=65", "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-",
    ])
    samples = np.frombuffer(data, dtype="<f4").reshape(-1, 2).copy()
    if len(samples) != round(duration * RATE):
        raise ValueError(f"Short source excerpt {path}")
    return samples, {**record, "start_seconds": start, "duration_seconds": duration}


def gain(samples, db):
    return samples * (10 ** (db / 20) / np.sqrt(np.mean(samples ** 2)))


def write(name, samples, sources, loop=False):
    path = ROOT / "assets/audio" / ("ambience" if loop else "sfx") / (name + ".wav")
    if loop:
        # Blend the end into the start, keeping the waveform continuous at the loop boundary.
        overlap = 2 * RATE
        fade = np.linspace(0, 1, overlap)[:, None]
        samples[:overlap] = samples[-overlap:] * (1 - fade) + samples[:overlap] * fade
        samples = samples[:-overlap]
    else:
        samples[:120] *= np.linspace(0, 1, 120)[:, None]
        samples[-2400:] *= np.linspace(1, 0, 2400)[:, None]
    peak = np.max(np.abs(samples))
    samples *= min(1, 0.85 / peak)
    with wave.open(str(path), "wb") as output:
        output.setparams((2, 2, RATE, 0, "NONE", ""))
        output.writeframes(np.round(samples * 32767).astype("<i2").tobytes())
    raw = path.read_bytes()
    entry = dict(id=name, path=path.relative_to(ROOT).as_posix(), type="audio_wav",
                 source="Sonniss Game Audio GDC Bundle 2024 Part 8", license="Sonniss Game Audio GDC Bundle EULA",
                 author=", ".join(s["supplier"] for s in sources), sources=sources,
                 status="integrated", bytes=len(raw), sha256=hashlib.sha256(raw).hexdigest())
    print(name, round(len(samples)/RATE, 2), "s", round(20*np.log10(np.sqrt(np.mean(samples**2))), 1), "dB RMS")
    return entry


def field_recordings():
    rain, leaves = excerpt("RAINVege_Rain Mixed", 8, 32)
    insects, outside = excerpt("AMBBird_Cicadas", 30, 32)
    helicopter, flight = excerpt("Helicopter - Military - FLY", 0, 35)
    breathing, breath = excerpt("Male, Breathe, Mouth, Slow", 0, 22)
    gasp, inhale = excerpt("Male, Breath, Surprise, Gasp", 0, 0.9)
    mortar, blast = excerpt("Tank Mine - EXPLOSION", 0, 4.5)
    debris, wood = excerpt("WOODCrsh_Designed Wood Crash", 0, 1.7)
    impact, metal = excerpt("METLImpt_Metal Impact-03", 0, 1.4)
    shop, room = excerpt("AMBInd_WorkShop04", 3, 32)
    clamp, tool = excerpt("TOOLHand_Bar Clamp", 1.4, 2.5)
    drill, machine = excerpt("TOOLPowr_Drill Press", 0, 4.4)
    engine, motor = excerpt("Morris Oxford - t1 -", 15, 9)
    return [
        write("valley_rain", gain(rain, -28) + gain(insects, -33), [leaves, outside], True),
        write("military_flyover", gain(helicopter, -23), [flight]),
        write("field_breathing", gain(breathing, -24), [breath]),
        write("startled_gasp", gain(gasp, -20), [inhale]),
        write("distant_blast", gain(mortar, -19), [blast]),
        write("wood_debris", gain(debris, -21), [wood]),
        write("metal_drop", gain(impact, -18), [metal]),
        write("workshop_room", gain(shop, -29), [room], True),
        write("workshop_clamp", gain(clamp, -23), [tool]),
        write("workshop_drill", gain(drill, -24), [machine]),
        write("period_engine", gain(engine, -24), [motor], True),
    ]


def build():
    crowd, voices = excerpt("INT WALLA_05", 5, 32)
    insects, outside = excerpt("AMBBird_Cicadas", 30, 32)
    square, market = excerpt("AMBTown_Town Square", 1, 14)
    plane, aircraft = excerpt("Baron 58 - t4", 18, 10)
    plane[:RATE] *= np.linspace(0, 1, RATE)[:, None]
    plane[-2*RATE:] *= np.linspace(1, 0, 2*RATE)[:, None]
    door, car = excerpt("1967 Corvette EXT-Drivers", 3.23, 0.95)
    opening, wood_open = excerpt("Wooden Door, Opening", 0.12, 1.5)
    closing, wood_close = excerpt("Wooden Door, Opening", 3.05, 2.65)
    return [
        write("airport_arrivals", gain(crowd, -25) + gain(insects, -29), [voices, outside], True),
        write("market_square", gain(square, -24), [market], True),
        write("aircraft_pass", gain(plane, -22), [aircraft]),
        write("sedan_close", gain(door, -17), [car]),
        write("wood_door_open", gain(opening, -21), [wood_open]),
        write("wood_door_close", gain(closing, -21), [wood_close]),
    ]


if __name__ == "__main__":
    registry = ROOT / "ASSET_REGISTRY.json"
    document = json.loads(registry.read_text())
    cues = build() + field_recordings()
    paths = {cue["path"] for cue in cues}
    document["assets"] = [a for a in document["assets"] if a["path"] not in paths] + cues
    registry.write_text(json.dumps(document, indent=2, ensure_ascii=False) + "\n")
