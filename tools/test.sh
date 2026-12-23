#!/usr/bin/env bash
# Runs every suite in parallel. Pass suite names to run only those.
here="$(cd "$(dirname "$0")" && pwd)"; root="$here/.."
logs="$root/artifacts/tests"; mkdir -p "$logs"
suites=("$@"); [ ${#suites[@]} -eq 0 ] && for f in "$root"/tests/{unit,integration}/*_test.gd; do suites+=("$(basename "$f" _test.gd)"); done
pids=(); for s in "${suites[@]}"; do timeout 100 "$here/godot.sh" --headless --path "$root" --script res://tests/run.gd -- "${s}_test" > "$logs/$s.log" 2>&1 & pids+=($!); done
status=0; for i in "${!suites[@]}"; do
  wait "${pids[$i]}" || status=1
  grep -aE "FALLA|SCRIPT ERROR|Parse Error|tests=|^  | at: " "$logs/${suites[$i]}.log" | head -40
  grep -aqE "SCRIPT ERROR|Parse Error" "$logs/${suites[$i]}.log" && status=1
done; exit $status
