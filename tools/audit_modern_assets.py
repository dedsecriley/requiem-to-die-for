#!/usr/bin/env python3
"""Conservative, reproducible migration triage. NOT visual or license approval."""
import argparse
import collections
import csv
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "docs/modern/asset_migration.csv"

def disposition(path):
    p = path.lower()
    if p.startswith("assets/audio/voice/"):
        return "review_dialogue", "Retain unchanged lines/approved voice; rewrite and re-record era-specific lines; synchronize subtitles/lip-sync."
    if p.startswith("assets/audio/music/"):
        return "review_audio", "Retain only authorized original or appropriately licensed music; check scene intent and era."
    if p.startswith("assets/audio/"):
        return "reuse_candidate", "Audition spatial mix, event timing, source and contemporary appropriateness."
    if p.startswith("assets/weapons/") or p.startswith("assets/memory/"):
        return "narrative_review", "Keep archived, approve only story-relevant fictional reference and interactions; do not automatically modernize weapons."
    if p.startswith(("assets/vehicles/", "assets/kits/vehicles/")) or "panel_truck" in p:
        return "adapt_or_replace", "Review silhouette and role; older roadworthy models may remain; modern fleets need socket-validated model and collision."
    if p.startswith(("assets/characters/", "assets/kits/cast/")):
        return "adapt_or_reuse", "Preserve identity/rig/animations; verify wardrobe, uniforms, accessories, memory-era context, blend and voice."
    if any(s in p for s in ("1976", "1974", "1972", "rotary_phone", "transistor_radio", "solis_phone", "solis_radio", "fuel_pump")):
        return "adapt_or_replace", "Evaluate as surviving legacy furnishing/heritage prop; replace modern service fixtures when needed."
    if p.startswith(("assets/architecture/", "assets/kits/downtown/", "assets/kits/garage/", "assets/village/")):
        return "adapt_or_reuse", "Keep plausible older buildings/kit; revise function, facade, access, signage and hardware where modern."
    if p.startswith("assets/ui/"):
        return "adapt_or_reuse", "Preserve original branding/font when permitted; revise era-specific background, HUD and interface."
    if p.startswith("assets/source_meshes/"):
        return "source_only", "Preserve rig/modeling source; do not instantiate in game by default."
    return "reuse_candidate", "Verify appearance, scale, collision, materials, license, performance and scene fit before approval."

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true", help="Verify registry bytes and existing ledger is up to date.")
    args = ap.parse_args()
    registry = json.loads((ROOT / "ASSET_REGISTRY.json").read_text())
    entries = sorted(registry["assets"], key=lambda e: e["path"])
    assert len({e["path"] for e in entries}) == len(entries), "duplicate asset path"
    if registry.get("total_assets") != len(entries):
        raise SystemExit("Registry count mismatch")
    rows, errors = [], []
    for e in entries:
        path = e["path"]
        asset = ROOT / path
        observed = ""
        if not asset.is_file():
            errors.append(f"missing: {path}")
        else:
            observed = hashlib.sha256(asset.read_bytes()).hexdigest()
            if e.get("sha256") and observed != e["sha256"]:
                errors.append(f"checksum mismatch: {path}")
        action, note = disposition(path)
        rows.append({"path": path, "classification": action, "registry_status": e.get("status", "unspecified"),
                     "license": e.get("license", ""), "registry_sha256": e.get("sha256", ""), "observed_sha256": observed, "review": note})
    if errors:
        raise SystemExit("\n".join(errors))
    import io
    b = io.StringIO(newline="")
    writer = csv.DictWriter(b, fieldnames=list(rows[0]), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    expected = b.getvalue()
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_text() != expected:
            raise SystemExit("Migration ledger missing/stale; rerun generator and review diff")
    else:
        OUTPUT.parent.mkdir(parents=True, exist_ok=True)
        OUTPUT.write_text(expected)
    print(f"Found {len(rows)} registered assets; matching recorded hashes: {sum(bool(r['registry_sha256']) for r in rows)}; missing recorded hashes: {sum(not r['registry_sha256'] for r in rows)}. Classifications (not approval):")
    for key, count in sorted(collections.Counter(r["classification"] for r in rows).items()):
        print(f"  {key}: {count}")

if __name__ == "__main__":
    main()
