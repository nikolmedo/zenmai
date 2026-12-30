#!/usr/bin/env bash
# Parse errors of every script, with where they are.
cd "$(dirname "$0")/.."
tools/godot.sh --headless --path . --import 2>&1 | grep -A3 "Parse Error\|Compile Error: [^F]" | grep -v "^--$" | cut -c1-260 | head -${1:-24}
