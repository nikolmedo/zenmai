#!/usr/bin/env bash
# Usage: tools/shot.sh res://tools/some_scene_script.gd  (script saves its own PNG in artifacts/)
here="$(cd "$(dirname "$0")" && pwd)"
timeout "${LIMIT:-60}" "$here/godot.sh" --audio-driver Dummy --path "$here/.." --script "$1" "${@:2}" 2>&1 | grep -avE "Global Value|fullLiteral|constant|^\s*$|align" | grep -avE "leaked|_free_rids|Leaked instance|~Dependency" | tail -60
