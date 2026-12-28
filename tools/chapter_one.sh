#!/bin/sh
# Run from any working directory. The editor binary is also able to run local PCKs.
set -eu
cd "$(dirname "$0")/.."
engine=${GODOT:-.tools_cache/godot}
scene=res://scenes/main/chapter_one.tscn
case "${1:-}" in
  build)
    mkdir -p build
    "$engine" --headless --export-pack Web build/chapter01.pck
    ;;
  play|resume)
    mode=$1
    shift
    if [ "$mode" = resume ]; then set -- --resume "$@"; fi
    exec "$engine" --main-pack build/chapter01.pck "$scene" -- "$@"
    ;;
  *) exec "$engine" "$scene" -- "$@" ;;
esac
