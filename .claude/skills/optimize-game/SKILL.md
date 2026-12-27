---
name: optimize-game
description: Find out why the game is slow or stutters and fix it - measure first, change one thing, measure again. Use when I say the game lags, stutters, freezes, loads slowly or should run faster, or ask to optimize it.
---

# Optimize the game

Never change code for speed before a number shows where the time goes.

## 1. Find out what is slow
Ask me for what is missing: what I was doing, how many settlers and buildings, whether it is a steady low frame rate or short freezes, and whether it happens when paused. To see numbers on my PC, I tick **Show frame rate** in the Esc menu (frames per second and the slowest frame).

| What I see | Likely part | How to measure |
| --- | --- | --- |
| Slow only when time runs, worse with more settlers or faster speed | Game rules in `/logic` | `tests/test_speed.gd`, then timers |
| Slow even when paused, or when looking at many things | Drawing (`/scripts` views) | Profiler and Monitors on my PC (draw calls, objects) |
| Freeze when a panel is open | `/ui` refresh | time `refresh()` with `tests/crowded_village.gd` |
| Freeze on an action (place, demolish, save, load) | that one command | time that call alone |

## 2. Measure
- Logic: `bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_speed.gd` prints the average step, the slowest step and how many are over 30 ms. It runs 100 settlers and does **not** measure drawing.
- To narrow it down, write a throwaway script outside `/tests` that fills the village with `crowded_village.gd` and times single systems with `Time.get_ticks_usec()`. Delete it afterwards.
- Cloud machines have no graphics card and uneven speed: run before and after three times each, one at a time, and compare. Frame rate and draw calls only count from my PC.
- Write down the "before" number.

## 3. Plan, then wait for my yes
Tell me in plain words what is slow, the number, the one fix you propose and what it could break.

## 4. Fix one thing
Look for these first:
- Work done every frame or every step that only needs doing when something changes (use signals), or a few times a second (`refresh_interval` style).
- A loop over all buildings or tiles inside a loop over all settlers: keep a lookup that is updated on change.
- Route searches that repeat or cannot succeed (`PathfindingService`).
- Controls, meshes or materials made again on every refresh: reuse them.
- Many separate `MeshInstance3D` with the same mesh: `MultiMeshInstance3D` (see `scripts/route_view.gd`).

The game is 3D: skip advice written for 2D drawing. Check the Godot 4 docs before using a drawing or threading feature. No plugins or threads without asking. Game rules must give the same results as before.

## 5. Measure again
Give me before and after. If it did not clearly improve, undo the change and say so. Then run the tests for what changed and use `finish-step`.
