---
name: run-all-tests
description: Run many headless tests at once (the changed files' tests, the merge set or everything) and report only the failures. Use before finish-step, at a stage merge, or when I ask "run all tests".
---

# Run all tests

## Which set
| When | Command (from the project folder) |
|---|---|
| A part of a stage, on its branch | `SUITE=changed bash .claude/scripts/run_all_tests.sh` |
| Stage merge, or a step made straight on main | `bash .claude/scripts/run_all_tests.sh` |
| I ask for everything, or a night run failed | `SUITE=all bash .claude/scripts/run_all_tests.sh` |

The default set leaves out `test_town` and `test_full_year`; they run every night on GitHub.
`SUITE=changed` compares with `origin/main` (fetch first) and prints any changed file that no test names.

## Where
- Cloud session: `export GODOT="$(bash .claude/scripts/get_godot.sh)"` (downloads Godot once and imports the project), in the same command as the tests, because shell variables do not carry over. Tests run side by side (about 3 minutes for the default set on 4 cores, 10 with everything).
- My PC: leave `GODOT` unset. Tests run one after another through the lock script and take much longer, so start them with `run_in_background`. Never run two suites at once there.

## Steps
1. Start the command. Do not edit game files during the run: later tests would load the edited files.
2. Read the "--- failures ---" block at the end of `.claude/test_summary.txt`. Open `$TMPDIR/out_<name>.txt` (or `/tmp/out_<name>.txt`) only for those and grep `FAIL|ERROR|SCRIPT`.
3. Re-run only the failed ones while fixing (the second argument is a name filter, e.g. `. "skill|worker"`, or run the file alone).
4. A test that fails once but passes alone is flaky: look for random traits or passions (see `write-logic-tests`, `WorkerProfiles.neutral_stats`).
5. Report PASS/FAIL counts and the failing names only.
