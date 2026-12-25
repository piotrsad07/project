#!/usr/bin/env bash
# Cloud sessions (Linux) only: downloads Godot once, imports the project, and prints Godot's path.
# Usage, from anywhere:
#   export GODOT="$(bash .claude/scripts/get_godot.sh)"
set -euo pipefail

version=4.8
release="$version-stable"
downloads="https://github.com/godotengine/godot-builds/releases/download/$release"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/thornvale-build"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
godot="$cache/Godot_v${release}_linux.x86_64"

if [ ! -x "$godot" ]; then
	mkdir -p "$cache"
	echo "Downloading Godot $release..." >&2
	curl -sSfL -o "$cache/godot.zip" "$downloads/Godot_v${release}_linux.x86_64.zip"
	unzip -qo "$cache/godot.zip" -d "$cache"
	rm "$cache/godot.zip"
fi

echo "Importing the project..." >&2
log="$(mktemp)"
if ! "$godot" --headless --path "$root" --import >"$log" 2>&1; then
	tail -20 "$log" >&2
	echo "Import failed." >&2
	exit 1
fi
rm "$log"
command -v xvfb-run >/dev/null || echo "Note: xvfb-run is missing, so the two window tests will fail." >&2
echo "$godot"
