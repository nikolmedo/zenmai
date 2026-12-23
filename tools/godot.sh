#!/usr/bin/env bash
# Runs the project-local Godot. Override with GODOT=/path/to/godot.
# HIDE=1 runs it on an invisible Windows desktop, to work while someone else uses the screen.
here="$(cd "$(dirname "$0")/.." && pwd)"
bin="${GODOT:-$here/.tools/godot/Godot_v4.8-stable_windows_arm64_console.exe}"
case " $* " in *" --headless "*) HIDE= ;; esac
if [ -n "$HIDE" ] && [ "$OS" = "Windows_NT" ]; then
  exec "${PYTHON:-/c/Python315/python}" "$(cygpath -w "$here/tools/hidden_run.py")" "$(cygpath -w "$bin")" "$@"
fi
exec "$bin" "$@"
