#!/usr/bin/env bash
# Runs the tests and writes a summary (one line per test: "name exit_code"). Exits 1 if any failed.
# A test that exits 0 but printed a script error also fails, with code 99.
# Usage (from the project folder): bash .claude/scripts/run_all_tests.sh [summary_file] [name_filter] [skip_filter]
#   summary_file  default: .claude/test_summary.txt
#   name_filter   optional grep pattern, e.g. "worker|skill" runs only matching tests
#   skip_filter   optional grep pattern of tests to leave out, e.g. "test_year"
# Settings (environment variables):
#   SUITE    fast (default): every test except the slow nightly ones. all: everything.
#            nightly: only the slow ones. changed: the tests for the files changed since BASE.
#   BASE     what "changed" compares with (default origin/main).
#   GODOT    path to a Linux Godot (cloud and GitHub). Tests then run side by side, JOBS at a
#            time, window tests included (needs xvfb-run). Without it (Sir's PC) they run one
#            after another through godot_locked.sh and the window tests are skipped.
#   SHARD    "2/3" runs the second of three equal parts.
summary="${1:-.claude/test_summary.txt}"
filter="${2:-.}"
skip="${3:-}"
suite="${SUITE:-fast}"
base="${BASE:-origin/main}"
logs="${LOG_DIR:-${TMPDIR:-/tmp}}"

nightly="test_town|test_full_year|test_random_play|test_many_seeds|test_save_mid_activity"
# These start first, so the long ones don't pile up at the end.
slow_first="test_random_play test_save_mid_activity test_action_replay test_full_year test_town test_many_seeds test_sweep_procgen"
# These measure time, so nothing else may run beside them.
alone="test_speed"
window="test_debug_resources_input|test_debug_path_input"

is_one_of() { echo "$1" | grep -E -q "^($2)$"; }

all_tests=()
for name in $slow_first; do
	[ -f "tests/$name.gd" ] && all_tests+=("$name")
done
for file in tests/test_*.gd; do
	name="$(basename "$file" .gd)"
	case " $slow_first " in *" $name "*) continue ;; esac
	all_tests+=("$name")
done

if [ "$suite" = changed ]; then
	changed_list="$(bash .claude/scripts/changed_tests.sh "$base")" || exit 2
fi

picked=()
for name in "${all_tests[@]}"; do
	case "$suite" in
		fast) is_one_of "$name" "$nightly" && continue ;;
		nightly) is_one_of "$name" "$nightly" || continue ;;
		changed) echo "$changed_list" | grep -q -x "$name" || continue ;;
		all) ;;
		*) echo "Unknown SUITE: $suite" >&2; exit 2 ;;
	esac
	echo "$name" | grep -E -q "$filter" || continue
	if [ -n "$skip" ] && echo "$name" | grep -E -q "$skip"; then continue; fi
	if [ -z "${GODOT:-}" ] && is_one_of "$name" "$window"; then continue; fi
	picked+=("$name")
done

if [ -n "${SHARD:-}" ]; then
	part=()
	for i in "${!picked[@]}"; do
		[ $((i % ${SHARD#*/})) -eq $((${SHARD%/*} - 1)) ] && part+=("${picked[$i]}")
	done
	picked=("${part[@]}")
fi

run_one() {
	local name="$1" log="$logs/out_$1.txt" code=0
	if [ -z "${GODOT:-}" ]; then
		bash .claude/scripts/godot_locked.sh --headless -s "res://tests/$name.gd" > "$log" 2>&1 || code=$?
	else
		# Each test gets its own user:// folder, so tests running side by side can't share saves.
		local data run
		data="$(mktemp -d)"
		run=("$GODOT" --headless --path .)
		if echo "$name" | grep -E -q "^($window)$"; then
			run=(xvfb-run -a "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --path .)
		fi
		XDG_DATA_HOME="$data" timeout 1800 "${run[@]}" -s "res://tests/$name.gd" > "$log" 2>&1 || code=$?
		rm -rf "$data"
	fi
	# Godot carries on after a script error and can still exit 0, so read the log too.
	if [ "$code" -eq 0 ] && grep -q -E 'SCRIPT ERROR|Parse Error' "$log"; then code=99; fi
	# One short line, so lines from tests running side by side don't mix.
	echo "$name $code" >> "$summary"
}

: > "$summary"
mkdir -p "$logs"
echo "Running ${#picked[@]} tests (suite: $suite)"
if [ -z "${GODOT:-}" ]; then
	for name in "${picked[@]}"; do run_one "$name"; done
else
	export -f run_one
	export GODOT summary logs window
	side_by_side=()
	by_itself=()
	for name in "${picked[@]}"; do
		if is_one_of "$name" "$alone"; then by_itself+=("$name"); else side_by_side+=("$name"); fi
	done
	if [ "${#side_by_side[@]}" -gt 0 ]; then
		printf '%s\n' "${side_by_side[@]}" | xargs -P "${JOBS:-$(nproc)}" -I {} bash -c 'run_one {}'
	fi
	for name in "${by_itself[@]}"; do run_one "$name"; done
fi

failed="$(grep -v " 0$" "$summary")"
echo "--- failures ---" >> "$summary"
[ -n "$failed" ] && echo "$failed" >> "$summary"
echo "DONE" >> "$summary"
echo "Failures: ${failed:-none}"
[ -z "$failed" ]
