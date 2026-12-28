#!/usr/bin/env bash
# Prints the names of the tests for the files changed since a base (default origin/main),
# including uncommitted and new files. Used by: SUITE=changed bash .claude/scripts/run_all_tests.sh
# A test counts for a file when it (or a test helper it loads) names the file's path or class.
# A file no test names is looked for one step further: in the tests of the files that use it.
# This is a good guess, not a proof. The full run at the stage merge catches the rest.
base="${1:-origin/main}"
from="$(git merge-base "$base" HEAD)" || { echo "Can't compare with $base" >&2; exit 2; }

# A few quick tests that start the whole game, run whatever changed.
always="test_definitions test_game_state test_save_load test_new_game test_scrolls_in_main test_ui_fits"

# The words another file would use to refer to this one.
keys_of() {
	echo "res://$1"
	case "$1" in
		*.gd) sed -n 's/^class_name \([A-Za-z0-9_]*\).*/\1/p' "$1" ;;
		# Data is loaded by id or by whole folder.
		data/*/*.tres) echo "res://$(dirname "$1")"; echo "\"$(basename "$1" .tres)\"" ;;
	esac
}

files_naming() {
	local key="$1"
	shift
	grep -r -l -w -F --include='*.gd' --include='*.tscn' --include='*.tres' -e "$key" "$@" 2>/dev/null
}

# Tests that name the file, directly or through a helper in /tests.
tests_for() {
	local key user
	keys_of "$1" | while read -r key; do
		for user in $(files_naming "$key" tests); do
			case "$user" in
				tests/test_*) echo "$user" ;;
				*) files_naming "res://$user" tests | grep '^tests/test_' ;;
			esac
		done
	done
}

changed="$( { git diff --name-only "$from"; git ls-files --others --exclude-standard; } | sort -u)"
found=""
while read -r file; do
	[ -f "$file" ] || continue
	case "$file" in
		tests/test_*.gd) found+="$file"$'\n'; continue ;;
		logic/*|scripts/*|ui/*|data/*|scenes/*|tests/*.gd|project.godot) ;;
		*) continue ;;
	esac
	case "$file" in *.uid|*.import) continue ;; esac
	hits="$(tests_for "$file")"
	if [ -z "$hits" ]; then
		for user in $(keys_of "$file" | while read -r key; do files_naming "$key" logic scripts ui scenes data; done | sort -u); do
			[ "$user" != "$file" ] && hits+="$(tests_for "$user")"$'\n'
		done
	fi
	if [ -z "${hits//[$'\n']/}" ]; then
		echo "No test names $file (only the always-run tests cover it here)." >&2
	fi
	found+="$hits"$'\n'
done <<< "$changed"

{
	echo "$found" | sed -n 's|^tests/\(test_.*\)\.gd$|\1|p' | grep -v -E '^(test_town|test_full_year|test_random_play|test_many_seeds|test_save_mid_activity)$'
	# A changed slow test still runs.
	echo "$changed" | sed -n 's|^tests/\(test_town\|test_full_year\|test_random_play\|test_many_seeds\|test_save_mid_activity\)\.gd$|\1|p'
	printf '%s\n' $always
} | sort -u
