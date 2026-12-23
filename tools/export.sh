#!/usr/bin/env bash
# Exports the Windows builds, or the presets given, one after another: they share the .godot import cache.
here="$(cd "$(dirname "$0")" && pwd)"; cd "$here/.." || exit 1
mkdir -p build/windows build/windows-arm64 build/macos artifacts; touch build/.gdignore
status=0
[ $# -eq 0 ] && set -- "Windows x64" "Windows ARM64"
for preset in "$@"; do
  "$here/godot.sh" --headless --path . --export-release "$preset" > "artifacts/export.log" 2>&1 || status=1
  grep -aE "ERROR|WARNING" artifacts/export.log | head -10
done
ls -la build/*/; exit $status
