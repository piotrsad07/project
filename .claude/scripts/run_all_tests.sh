#!/usr/bin/env bash
# Runs every headless test one after another through godot_locked.sh and writes a summary.
# Usage (from the project folder): bash .claude/scripts/run_all_tests.sh [summary_file] [name_filter] [skip_filter]
#   summary_file  default: .claude/test_summary.txt (one line per test: "name exit_code")
#   name_filter   optional grep pattern, e.g. "worker|skill" runs only matching tests
#   skip_filter   optional grep pattern of tests to leave out, e.g. "test_year"
# The two window tests (test_debug_*_input) are skipped: run them by hand without --headless.
# A full run takes roughly 30 to 60 minutes, so start it in the background and read the summary later.
summary="${1:-.claude/test_summary.txt}"
filter="${2:-.}"
skip="${3:-}"
: > "$summary"
for file in tests/test_*.gd; do
	name="$(basename "$file" .gd)"
	case "$name" in test_debug_resources_input|test_debug_path_input) continue ;; esac
	echo "$name" | grep -E -q "$filter" || continue
	if [ -n "$skip" ] && echo "$name" | grep -E -q "$skip"; then continue; fi
	log="${TMPDIR:-/tmp}/out_$name.txt"
	bash .claude/scripts/godot_locked.sh --headless -s "res://tests/$name.gd" > "$log" 2>&1
	echo "$name $?" >> "$summary"
done
echo "--- failures ---" >> "$summary"
grep -v " 0$" "$summary" | grep -v -e "^---" >> "$summary" || true
echo "DONE" >> "$summary"
