"""Index original packs outside Godot and verify the copies in the studio."""
from collections import Counter
import hashlib
import json
from pathlib import Path
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
INBOX = ROOT / "art/inbox/puerto_solis_packs"
CATALOG = ROOT / "docs/asset-review/puerto_solis_packs.json"


def inventory(folder):
    packs = []
    for pack in sorted(folder.iterdir()):
        if not pack.is_dir():
            continue
        files = sorted(f for f in pack.rglob("*") if f.is_file())
        checksum = hashlib.sha256()
        for f in files:
            checksum.update(f.relative_to(pack).as_posix().encode() + b"\0")
            checksum.update(hashlib.sha256(f.read_bytes()).digest())
        license_path = pack / "License.txt"
        license_text = license_path.read_text() if license_path.exists() else ""
        verified = "CC0 1.0" in license_text and "@Quaternius" in license_text
        models = sorted(f.relative_to(pack).as_posix() for f in files if f.suffix == ".blend")
        clips = {}
        for f in sorted(pack.glob("Unreal-Godot/*.glb")):
            data = f.read_bytes()
            length = struct.unpack_from("<I", data, 12)[0]
            doc = json.loads(data[20:20+length])
            clips[f.name] = [a["name"] for a in doc["animations"]]
        packs.append(dict(name=pack.name, files=len(files), bytes=sum(f.stat().st_size for f in files),
                          sha256=checksum.hexdigest(), license="CC0 1.0" if verified else "Unverified",
                          formats=dict(Counter(f.suffix.lower() for f in files)), models=models, clips=clips))
    return packs


if __name__ == "__main__":
    packs = inventory(INBOX)
    if len(sys.argv) > 1 and inventory(Path(sys.argv[1])) != packs:
        raise SystemExit("Studio copy differs from source")
    CATALOG.write_text(json.dumps(packs, indent=2) + "\n")
    print(len(packs), "packs,", sum(p["files"] for p in packs), "files")
    print("Unverified:", [p["name"] for p in packs if p["license"] == "Unverified"])
