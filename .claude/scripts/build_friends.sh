#!/usr/bin/env bash
# Makes the Windows zip for friends from one commit, and refuses if a scroll is broken in it.
# Linux only (used in Claude's cloud sessions). Uncommitted changes are NOT packed.
# Usage, from anywhere:
#   bash .claude/scripts/build_friends.sh [commit] [output_zip]
#     commit      default: HEAD
#     output_zip  default: /mnt/project-files/release/BannersOverThornvale-windows.zip
# Godot and its Windows export files are downloaded if missing (about 1.3 GB the first time).
# Set GODOT=/path/to/godot to use your own Godot 4.8.
set -euo pipefail

version=4.8
release="$version-stable"
downloads="https://github.com/godotengine/godot-builds/releases/download/$release"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/thornvale-build"
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version.stable"
scripts="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$scripts/../.." && pwd)"
commit="${1:-HEAD}"
zip_out="$(realpath -m "${2:-/mnt/project-files/release/BannersOverThornvale-windows.zip}")"

fail() { echo "BUILD FAILED: $*" >&2; exit 1; }

for tool in git curl unzip zip python3; do
	command -v "$tool" >/dev/null || fail "'$tool' is not installed"
done
sha="$(git -C "$root" rev-parse --verify "$commit^{commit}")" || fail "unknown commit $commit"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$cache"

get_godot() {
	G="${GODOT:-$cache/Godot_v${release}_linux.x86_64}"
	[ -x "$G" ] && return
	echo "Downloading Godot $release..."
	curl -sSfL -o "$work/godot.zip" "$downloads/Godot_v${release}_linux.x86_64.zip"
	unzip -qo "$work/godot.zip" -d "$cache"
}

get_templates() {
	[ -f "$templates/windows_release_x86_64.exe" ] && return
	echo "Downloading the export files (about 1.3 GB)..."
	curl -sSfL -o "$work/templates.tpz" "$downloads/Godot_v${release}_export_templates.tpz"
	mkdir -p "$templates"
	unzip -qoj "$work/templates.tpz" 'templates/windows_*x86_64*' templates/version.txt -d "$templates"
	rm "$work/templates.tpz"
}

# A clean copy of the commit, with changes that are only for the build.
prepare_source() {
	git clone -q "$root" "$work/src"
	git -C "$work/src" checkout -q "$sha"
	# Drop the editor add-on, give the game its real name, make a one-file exe.
	(cd "$work/src" && python3 -I - "$(git -C "$work/src" rev-parse --short HEAD)" <<'PY'
import re
import sys
p = open('project.godot', encoding='utf-8').read()
p = re.sub(r'\[autoload\]\n\n_mcp_game_helper=[^\n]*\n\n', '', p)
p = re.sub(r'\[editor_plugins\]\n\n[^\n]*\n\n', '', p)
p = p.replace('config/name="Nowy projekt gry"', 'config/name="Banners over Thornvale"')
# The commit, shown after the version number in the Esc menu and in problem reports.
p = p.replace('[application]\n\n', '[application]\n\nconfig/build="%s"\n' % sys.argv[1])
assert 'config/build=' in p, 'the build code was not set'
assert 'godot_ai' not in p, 'the editor add-on is still in project.godot'
assert 'config/name="Banners over Thornvale"' in p, 'the game name was not set'
open('project.godot', 'w', encoding='utf-8').write(p)
e = open('export_presets.cfg', encoding='utf-8').read()
e = e.replace('binary_format/embed_pck=false', 'binary_format/embed_pck=true')
open('export_presets.cfg', 'w', encoding='utf-8').write(e)
PY
	)
	rm -rf "$work/src/addons"
}

export_game() {
	game="$work/out/BannersOverThornvale"
	mkdir -p "$game/licenses"
	echo "Exporting $(git -C "$work/src" rev-parse --short HEAD)..."
	"$G" --headless --path "$work/src" --import >"$work/import.log" 2>&1 \
		|| { tail -20 "$work/import.log"; fail "import"; }
	"$G" --headless --path "$work/src" --export-release "Windows Desktop" \
		"$game/BannersOverThornvale.exe" >"$work/export.log" 2>&1 \
		|| { tail -20 "$work/export.log"; fail "export"; }
	[ -s "$game/BannersOverThornvale.exe" ] || { tail -20 "$work/export.log"; fail "no exe was made"; }
}

# Runs the packed game itself, from an empty folder so no project files can stand in for it.
check_scrolls() {
	echo "Opening every scroll in the packed game..."
	mkdir "$work/empty"
	local log="$work/scrolls.log" status=0
	(cd "$work/empty" && timeout 300 "$G" --headless --main-pack "$game/BannersOverThornvale.exe" \
		-s "$scripts/check_packed_scrolls.gd") >"$log" 2>&1 || status=$?
	grep -E '^(SCROLL|  ok|  FAILED)' "$log" || true
	# Only errors up to the verdict count; Godot may report leftovers while quitting.
	local errors
	errors="$(sed '/^SCROLL CHECK/q' "$log" | grep -E -A3 '^(SCRIPT )?ERROR|Parse Error' || true)"
	if [ -n "$errors" ]; then
		echo "$errors"
		fail "the packed game threw an error while the scrolls were open"
	fi
	if [ "$status" -ne 0 ] || ! grep -q '^SCROLL CHECK PASSED' "$log"; then
		grep -q "^SCROLL CHECK" "$log" || tail -20 "$log"
		fail "the scroll check did not pass, so no zip was made"
	fi
}

write_extras() {
	cat >"$game/READ ME FIRST.txt" <<TXT
Banners over Thornvale - test build ($(git -C "$work/src" rev-parse --short HEAD))

1. Unzip the whole folder somewhere (for example the Desktop).
2. Double-click BannersOverThornvale.exe. Nothing needs to be installed.
3. If Windows shows "Windows protected your PC", click "More info", then
   "Run anyway". The game is not signed, so Windows warns about it.

Needs 64-bit Windows 10 or 11 and a reasonably recent graphics card.
Quick save: F2. Quick load: F4. Saves are kept between test builds only if
the new build can still read them.

Found a problem? Press Esc, then Help, then "Report a problem", and send the
zip file it makes. Say what you were doing.

When you have played a while, please answer QUESTIONS.txt.
TXT
	cat >"$game/QUESTIONS.txt" <<TXT
Banners over Thornvale - a few questions
Write your answers under each one and send the file back.

1. How long did you play, and how far did your village get?
2. What was the most fun?
3. What confused you, or what did you not know how to do?
4. What was too hard, too easy or too slow?
5. Did anything break or look wrong? (Send a problem report too, see READ ME.)
6. Did you ever run out of something? What, and when?
7. Did you fight a battle? How did it feel?
8. What would you like to see next?
TXT
	sed -i 's/$/\r/' "$game/READ ME FIRST.txt" "$game/QUESTIONS.txt"
	cp "$work"/src/ui/fonts/OFL-*.txt "$game/licenses/"
	"$G" --headless --path "$work/src" -s "$scripts/license.gd" \
		-- "$game/licenses/Godot Engine.txt" >/dev/null 2>&1 || fail "licence file"
	[ -s "$game/licenses/Godot Engine.txt" ] || fail "licence file is empty"
}

# The old zip is replaced only once the new one is complete.
pack_zip() {
	(cd "$work/out" && zip -qr "$work/game.zip" BannersOverThornvale)
	mkdir -p "$(dirname "$zip_out")"
	cp "$work/game.zip" "$zip_out"
	echo "BUILD OK: $zip_out ($(du -h "$zip_out" | cut -f1))"
}

get_godot
get_templates
prepare_source
export_game
check_scrolls
write_extras
pack_zip
