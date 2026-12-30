#!/bin/sh
# Run from any working directory. The editor binary is also able to run local PCKs.
set -eu
cd "$(dirname "$0")/.."
engine=${GODOT:-.tools_cache/godot}
scene=res://scenes/main/opening_gate.tscn
case "${1:-}" in
  build)
    mkdir -p build
    work=$(mktemp -d build/export.XXXXXXXX)
    trap 'rm -f "$work/chapter01.pck"; rmdir "$work"' EXIT
    "$engine" --headless --export-pack Web "$work/chapter01.pck"
    test -s "$work/chapter01.pck"
    mv -f "$work/chapter01.pck" build/chapter01.pck
    ;;
  play|resume)
    mode=$1
    shift
    if [ "$mode" = resume ]; then set -- --resume "$@"; fi
    # Godot reopens the pack by name for late loads. Keep the original inode
    # reachable for this session even when a new export replaces the main pack.
    work=$(mktemp -d build/play.XXXXXXXX)
    trap 'rm -f "$work/chapter01.pck"; rmdir "$work"' EXIT
    ln build/chapter01.pck "$work/chapter01.pck" || cp build/chapter01.pck "$work/chapter01.pck"
    "$engine" --main-pack "$work/chapter01.pck" "$scene" -- "$@"
    ;;
  *) exec "$engine" "$scene" -- "$@" ;;
esac
