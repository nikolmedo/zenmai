#!/usr/bin/env bash
# Runs the project-local Godot. Override with GODOT=/path/to/godot.
here="$(cd "$(dirname "$0")/.." && pwd)"
exec "${GODOT:-$here/.tools/godot/Godot_v4.8-stable_windows_arm64_console.exe}" "$@"
