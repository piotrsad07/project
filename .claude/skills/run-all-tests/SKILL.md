---
name: run-all-tests
description: Run the whole headless test suite in the background and report only the failures. Use at the end of a step (before finish-step), after a change in /logic or /data, or when I ask "run all tests".
---

# Run all tests

The suite is well over 100 files and takes roughly 30 to 60 minutes, because each file starts Godot once. Never run it in the foreground and never run two suites at once (parallel Godot instances hang).

## Steps
1. Start it in the background from the project folder:
   `bash .claude/scripts/run_all_tests.sh .claude/test_summary.txt`
   Use `run_in_background`. For a quick check of one area pass a filter as the second argument, e.g. `"skill|worker"`. A third argument skips matching tests, e.g. `. test_year`.
2. Do other work that does not touch Godot (notes, docs) while it runs. Do not edit game files during the run: later tests would load the edited files.
3. When it ends, read the last lines of `.claude/test_summary.txt`: the "--- failures ---" block lists `name exit_code`. Open `$TMPDIR/out_<name>.txt` (or `/tmp/out_<name>.txt`) only for those and grep `FAIL|ERROR|SCRIPT`.
4. A test that fails once but passes alone is flaky: look for random traits or passions (see `write-logic-tests`, `WorkerProfiles.neutral_stats`).
5. Report PASS/FAIL counts and the failing names only.
