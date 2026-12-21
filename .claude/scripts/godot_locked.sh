#!/usr/bin/env bash
# Runs the Godot console exe for this project, one instance at a time (parallel instances can hang).
# Usage (do NOT pass --path, it is added for you):
#   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_game_state.gd
#   bash .claude/scripts/godot_locked.sh --headless --import
# Waits for any other run to finish first, then returns Godot's exit code.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# In a git worktree the exe and the lock belong to the main project folder, so all copies share them.
main="$(dirname "$(git -C "$root" rev-parse --path-format=absolute --git-common-dir)")"
exe="$main/../../Godot_v4.8-stable_win64_console.exe"
lock="$main/.claude/godot.lock"

# A lock is stale when the run that made it is gone (killed runs skip the EXIT trap).
# Checked every second, so a dead lock is cleared at once, not after a timeout.
lock_is_stale() {
	local pid
	pid="$(cat "$lock/pid" 2>/dev/null)"
	if [ -z "$pid" ]; then
		# Just created (pid not written yet) or half-dead: give it 10 s.
		[ -n "$(find "$lock" -maxdepth 0 -mmin +0.17 2>/dev/null)" ]
	else
		! kill -0 "$pid" 2>/dev/null
	fi
}

# mkdir is atomic: only one caller creates the folder.
until mkdir "$lock" 2>/dev/null; do
	if lock_is_stale; then
		rm -rf "$lock"
	fi
	sleep 1
done
echo $$ > "$lock/pid"
trap 'rm -rf "$lock"' EXIT

"$exe" --path "$root" "$@"
