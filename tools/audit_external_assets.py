#!/usr/bin/env python3
"""Inventory an authorized local asset checkout; never modifies or imports it."""
import argparse
import hashlib
import json
import subprocess
from pathlib import Path

FORMATS = {
    **dict.fromkeys((".glb", ".gltf", ".fbx", ".obj", ".blend", ".dae", ".usd", ".usdz"), "model"),
    **dict.fromkeys((".png", ".jpg", ".jpeg", ".webp", ".tga", ".exr", ".hdr", ".dds", ".ktx2"), "texture"),
    **dict.fromkeys((".wav", ".ogg", ".mp3", ".flac"), "audio"),
    **dict.fromkeys((".tscn", ".tres", ".gdshader", ".anim", ".bvh"), "engine_or_animation"),
    **dict.fromkeys((".zip", ".7z", ".rar", ".tar", ".gz"), "archive"),
}

def digest(path):
    sha = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            sha.update(block)
    return sha.hexdigest()

def inventory(root):
    entries = []
    license_candidates = []
    for file in sorted(root.rglob("*")):
        relative = file.relative_to(root)
        if any(part in {".git", ".godot", "node_modules", "__pycache__"} for part in relative.parts):
            continue
        if file.is_symlink() or not file.is_file():
            continue
        if file.name.lower().startswith(("license", "licence", "copying", "credits", "attribution")):
            license_candidates.append(relative.as_posix())
        kind = FORMATS.get(file.suffix.lower())
        if not kind:
            continue
        with file.open("rb") as handle:
            pointer = handle.read(128).startswith(b"version https://git-lfs.github.com/spec/v1")
        entries.append({"path": relative.as_posix(), "type": kind, "bytes": file.stat().st_size,
                        "sha256": digest(file), "lfs_pointer": pointer, "rights_status": "unreviewed"})
    commit = subprocess.run(["git", "-C", str(root), "rev-parse", "HEAD"], text=True,
                            capture_output=True, check=False)
    return {"revision": commit.stdout.strip() if commit.returncode == 0 else None,
            "license_candidates": license_candidates, "asset_count": len(entries),
            "lfs_pointer_count": sum(asset["lfs_pointer"] for asset in entries), "assets": entries}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    source = args.source.resolve()
    output = args.output.resolve()
    if not source.is_dir():
        parser.error("Source must be an existing checkout or extracted archive")
    if output.is_relative_to(source):
        parser.error("Write the inventory outside the source directory")
    report = inventory(source)
    output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f'{report["asset_count"]} candidates, {report["lfs_pointer_count"]} unresolved LFS pointers; all rights unreviewed')

if __name__ == "__main__":
    main()
