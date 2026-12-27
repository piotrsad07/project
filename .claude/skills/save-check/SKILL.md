---
name: save-check
description: Make sure new or changed game state survives save and load, and old saves still load. Use whenever a change adds or alters something a settler, building, the map or GameState remembers, or when something is lost or different after loading.
---

# Save check

Anything the game remembers must either be saved or be rebuilt on load. Loading code is easy to forget, and nothing fails until a save is loaded.

## 1. List the new state
Every new or changed `var` in `/logic` that changes during play. For each, say: saved, rebuilt from saved data, or deliberately lost (tell me which and why).

Watch for things half done at the moment of saving (goods already taken for a meal or a haul), labels only set while time runs, and counters such as used names or next ids.

## 2. Wire it up
- Find the matching `logic/save_*_serializer.gd`; keys for whole-village things are in `SaveLoadService.to_dictionary` and `from_dictionary`.
- Write and read in both places. Read with a default (`data.get("key", ...)`), so saves without the key still load.
- Add the key's shape to `SHAPE` in `logic/save_validator.gd`, so a damaged save is refused.
- Store ids, numbers and text only, never node or object references.
- Order matters in `from_dictionary`: apply it after what it points to (buildings before workers).
- A renamed or removed id must still load (see `RENAMED_BUILDINGS` in `logic/save_context.gd`). Raise `SAVE_VERSION` only if the old meaning of a key changes, and tell me.

## 3. Test it
- Add a test that sets the new state to something other than its default, saves with `to_dictionary`, passes it through `JSON.stringify` and `JSON.parse_string`, loads with `from_dictionary` and compares (pattern: `tests/test_world_save.gd`). Then let the loaded game run a little and check it carries on.
- Run it, plus `tests/test_save_load.gd` and `tests/test_old_saves.gd`, through the lock script, one at a time.
- Never remake a file in `tests/saves/`.

## 4. Report
Tell me in plain language what is now saved, and anything that is still lost on load.
