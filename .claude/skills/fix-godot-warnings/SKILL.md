---
name: fix-godot-warnings
description: Fix errors and warnings I paste from the Godot editor's Błędy (Errors) tab or Output panel. Use when I paste Godot errors or warnings, or say the Błędy tab shows something.
---

# Fix Godot errors and warnings

My Godot editor is in Polish: the Errors tab is "Błędy" and the Output panel may show Polish text. Headless test runs do not print GDScript warnings, so what I paste is the only source.

## Steps
1. For each line, find the file and line number and say in plain English what Godot is complaining about and why it matters (or why it is harmless).
2. Post a short plan of the fixes and wait for my yes (skip if this is part of an approved job). Fix the cause, not the symptom. Do not silence a warning with `@warning_ignore` unless there is no clean fix, and say why if you do.
3. Common causes in this project:
   - A parameter or variable named like a built-in property (`position`, `rotation`, `scale`, `name`) shadows it. Rename it (e.g. `world_pos`).
   - Integer division: write `int(a / b)` or use floats on purpose.
   - Unused parameter: prefix it with `_`.
   - Untyped values: add types (`var x: int`, `-> void`).
   - `.uid` or missing resource errors after a move or rename: check the path in the `.tscn` / `.tres`; do not delete `.uid` files.
4. Keep the architecture: no node code in `/logic`, no hard-coded keys.
5. Run the tests that touch the changed files.
6. Tell me to reopen the project or press "Reload" and check that Błędy is empty. Then finish with the `finish-step` skill, which commits and pushes.
