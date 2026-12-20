#!/usr/bin/env bash
# Runs the Godot console exe for this project, one instance at a time (parallel instances can hang).
# Usage (do NOT pass --path, it is added for you):
#   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_game_state.gd
#   bash .claude/scripts/godot_locked.sh --headless --import
# Waits for any other run to finish first, then returns Godot's exit code.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
exe="$root/../../Godot_v4.8-stable_win64_console.exe"
lock="$root/.claude/godot.lock"

# mkdir is atomic: only one caller creates the folder. A lock older than 15 min is a crashed run.
until mkdir "$lock" 2>/dev/null; do
	if [ -n "$(find "$lock" -maxdepth 0 -mmin +15 2>/dev/null)" ]; then
		rmdir "$lock" 2>/dev/null
	fi
	sleep 1
done
trap 'rmdir "$lock" 2>/dev/null' EXIT

"$exe" --path "$root" "$@"
