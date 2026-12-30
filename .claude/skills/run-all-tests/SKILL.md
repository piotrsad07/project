---
name: run-all-tests
description: Run many headless tests at once (the changed files' tests, the full set or everything) and report only the failures. Use before finish-step, at a stage merge, or when I ask "run all tests".
---

# Run all tests

## Which set
| When | Command (from the project folder) |
|---|---|
| After any change outside a stage, and in a bug check | `SUITE=changed bash .claude/scripts/run_all_tests.sh` |
| A stage part | its new tests and the key ones (skill `build-stage-part`) |
| Full set: at a round's merge | GitHub runs it on the push to `main`, not my PC |
| I ask for everything, or a night run failed | `SUITE=all bash .claude/scripts/run_all_tests.sh` |

The full set leaves out the slow tests; they run every night on GitHub.
`SUITE=changed` compares with `origin/main` (fetch first) and prints any changed file that no test names.

## Where
My PC: leave `GODOT` unset. Tests run one after another through the lock script and take a while, so start them with `run_in_background`. Never run two suites at once.

## Steps
1. Start the command. Do not edit game files during the run: later tests would load the edited files.
2. Read the "--- failures ---" block at the end of `.claude/test_summary.txt`. Open `$TMPDIR/out_<name>.txt` (or `/tmp/out_<name>.txt`) only for those and grep `FAIL|ERROR|SCRIPT`.
3. Re-run only the failed ones while fixing (the second argument is a name filter, e.g. `. "skill|worker"`, or run the file alone).
4. A test that fails once but passes alone is flaky: look for random traits or passions (see `write-logic-tests`, `WorkerProfiles.neutral_stats`).
5. Report PASS/FAIL counts and the failing names only.
