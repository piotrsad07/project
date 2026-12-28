---
name: write-logic-tests
description: Write or update a test script in /tests for any change in /logic or /data, following this project's SceneTree test pattern, and run it headless. Use whenever logic changes, a bug is fixed, or I ask for tests.
---

# Write logic tests

Every logic change gets a test. Tests are plain scripts, no test plugin.

## Pattern (copy from an existing test such as `tests/test_roads.gd`)
To give a test GameState some goods (costs are paid from warehouses), use `StateFactory.with_goods(map, {wood: 100})` from `tests/state_factory.gd`: a virtual warehouse that covers no tile, so maps stay as drawn.
- `extends SceneTree`, a `##` comment saying what it checks and the run command.
- `var _failures: int = 0`; load defs with `load("res://data/...tres")`.
- `_initialize()` calls each `_test_*()` function, then prints `ALL TESTS PASSED` or `N TEST(S) FAILED` and calls `quit(1 if _failures > 0 else 0)`.
- Helper `_check(condition: bool, label: String)` prints `PASS: ` / `FAIL: ` + label and counts failures. The label is a plain-English sentence of the rule, e.g. "no road on a tree".
- Workers get random traits and passions that change speed, carry and experience. Tests that check exact numbers start `_initialize()` with `WorkerProfiles.neutral_stats = true`, or clear `worker.traits` and `worker.skills.passions` by hand. Never rely on a random worker being average.
- Build small hand-made maps (`MapData.new(10, 10)` + `set_tile`) instead of the generator, so tests do not depend on a seed.
- Test the rule through commands and `GameState.execute(...)`, the same way the player does it.
- One `_test_*` function per rule. Test the blocked cases too, not only the happy path.

## Running
From the project folder, through the lock script (it waits for other Godot runs and returns Godot's exit code):
`bash .claude/scripts/godot_locked.sh --headless -s res://tests/<file>.gd`
After adding a `class_name`, run `bash .claude/scripts/godot_locked.sh --headless --import` once.
- Window tests (`test_debug_*_input`) run without `--headless`.
- Headless runs hide GDScript warnings; ask me to check the "Błędy" tab in the editor.
- When a run fails, re-run only the failing file while fixing it. At the end of the step run the set the `run-all-tests` skill names.

## After
- Add the new test file to the Tests section of the feature's vault note, with a few words on what it covers (a stage part leaves this to the merge).
- Report the PASS/FAIL result in plain language. Wider sets are run by the `run-all-tests` skill.
