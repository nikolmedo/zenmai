#!/usr/bin/env bash
# Runs the project-local Godot. Override with GODOT=/path/to/godot.
# On Windows it runs on an invisible desktop; use SHOW=1 to play or watch.
here="$(cd "$(dirname "$0")/.." && pwd)"
bin="${GODOT:-$here/.tools/godot/Godot_v4.8-stable_windows_arm64_console.exe}"
case " $* " in *" --headless "*) SHOW=1 ;; esac
if [ -z "$SHOW" ] && [ "$OS" = "Windows_NT" ]; then
  exec "${PYTHON:-/c/Python315/python}" "$(cygpath -w "$here/tools/hidden_run.py")" "$(cygpath -w "$bin")" "$@"
fi
exec "$bin" "$@"
