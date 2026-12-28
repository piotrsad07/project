---
name: "fix-game-bug"
description: "Find and fix a gameplay bug in the Godot settlement builder (stuck workers, wrong targets, UI not updating) by first writing a failing test. Use when a bug seen in the game is reported."
---

# Fix a game bug

Explain in plain language and keep it short.

## 1. Investigate (read-only)
- Read the feature's section in the Claude notes first (in a cloud thread without my PC, skip it), then grep for the functions involved: the rule in /logic, the signal that should carry the change, and the view or UI script in /scripts or /ui. Give the reading and searching to `quick-search` or `code-explorer` (Haiku); no other helpers unless I ask.
- Common causes in this project:
  - A rule changes data but no signal is sent, or nothing listens to it, so the UI or pathfinding never updates (e.g. building storage changes but the resource bar only listens to ResourceStock).
  - A target is the building's tile or edge instead of its entrance or a free tile beside it (see PathfindingService.find_path_to_building).
  - A job, reservation or route is not released or re-planned when a building, road or pile appears or disappears.
  - State is not saved or not restored, so the bug only appears after loading (see the save serializers in /logic).
- If you cannot tell how to reproduce it, ask what was on screen just before, the game speed, the season, and whether a save had been loaded.
- Report the cause in 2-3 plain sentences and get approval before changing code.

## 2. Prove it
- Write a test in /tests (write-logic-tests skill) that FAILS because of the bug. Run it and show it fails.

## 3. Fix
- Fix the cause in /logic first; keep views dumb. Respect the architecture: defs in /data, rules in /logic, actions as Commands, AStarGrid2D weights.
- Run the new test until it passes, then run all related tests once.
- If the fix adds or changes stored state, check that it survives save and load.

## 4. Wrap up
- Use the finish-step skill (tests, notes, what to test in the game, commit and push).