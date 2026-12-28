---
name: add-player-command
description: Add a new player action as a Command object in /logic (like PlaceBuildingCommand or PlaceRoadCommand) applied through GameState.execute. Use when a new player action is needed, such as demolishing, upgrading or assigning something.
---

# Add a player command

Every player action is a `Command` (`logic/command.gd`). The UI or input script builds the command; `GameState.execute(command)` checks `is_valid` and only then calls `apply`.

## Steps
1. New file `logic/<verb>_<thing>_command.gd`: `class_name <Verb><Thing>Command`, `extends Command`, a `##` line in quotes saying what the player means (e.g. "Put one tile of this road here.") and when it is valid.
2. Store what the player chose in typed fields set in `_init(...)`. Use defs from `/data`, never hard-coded names.
3. `is_valid(state)` must not change anything. Put reusable checks in `GameState` (like `can_place_road`) so the UI preview can ask the same question.
4. `apply(state)` pays costs with `state.stockpile.spend(...)` and changes state only through `GameState` methods, which send signals (e.g. `building_placed`) so pathfinding and workers update themselves.
5. If the change affects walking, make sure `PathfindingService` hears about it through a signal.
6. Input: a new key or mouse action goes in the Input Map, never hard-coded keys. The input script in `/scripts` only builds and executes the command.
7. Tests (use `write-logic-tests`): valid case, each blocked case, cost paid, signal sent, and what happens to workers or routes if relevant.
8. Update the feature's section in the Claude notes, including any new key (skill `update-vault-notes`; a stage part leaves this to the merge).
9. Finish with the `finish-step` skill, which tests, commits and pushes.
