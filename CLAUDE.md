# Project: Settlement and battles game (working title)
Top-down 3D settlement builder with squad battles and a 4-player PvP "Blitz" mode. Engine: Godot 4, GDScript. I am a complete beginner, so explain changes in plain language.

## Architecture rules
- Game logic (rules, economy, combat) is separate from visuals and UI.
- Player actions are command objects applied to the game state.
- Units, buildings and resources are defined as data (Godot Resources), not hard-coded.

## Conventions
- Typed GDScript, one class per file, small functions.
- Folders: /logic, /data, /scenes, /scripts, /ui, /tests
  - /logic: game rules only (economy, combat, commands), no nodes or input.
  - /scripts: scene and input scripts attached to nodes (e.g. camera_controller.gd).
- Ask before adding plugins or changing the folder layout.
- Keys and mouse buttons are Input Map actions, never hard-coded keys.
- Avoid GDScript warnings: don't name a parameter like a built-in property (e.g. `position` in a Node3D), and write whole-number division explicitly with `int()`.

## What exists so far
- **/data** (definitions, all editable in the Inspector):
  - `ResourceDef` (files in data/resources/), `BuildingDef` (data/buildings/), `UnitDef` (data/units/).
  - `resource_catalog.tres` lists every resource. To add one, make a `ResourceDef` file and add it to the catalog. No code change needed.
  - `start_settings.tres` (starting amounts), `default_map_settings.tres` (map seed and size).
  - Costs, storage and production are lists of resource -> amount. Build time, production, storage and units are data only so far (no rule uses them yet).
- **/logic** (rules, no nodes):
  - `GameState` owns the map, placed buildings and the `ResourceStock`.
  - `Command` is the base for player actions: `PlaceBuildingCommand` (type, grid position, rotation, and it pays the cost) and `AddResourcesCommand` (debug).
  - `GameState.execute(command)` checks the command and applies it only if valid.
  - `Footprint` (rotated tiles), `MapData` and `MapGenerator` (seeded noise map), `ResourceStock` (amounts, with a `changed` signal).
- **/scripts** (scene and input scripts): camera controller, map view, building placer (preview, rotate, place), buildings view, building model, main.
- **/ui**: build panel, resource bar, fading message label.
- **/scenes**: `Main.tscn` and `MapView.tscn`.

## Controls (Input Map actions)
- Camera: WASD pans (`camera_pan_*`), middle mouse drag pans, scroll wheel zooms.
- Building: pick from the panel, left-click places, right-click or Esc cancels (`build_cancel`), R rotates clockwise (`build_rotate_cw`), Shift+R counter-clockwise (`build_rotate_ccw`).
- Debug: B adds 100 of each resource (`debug_add_resources`). It was F9, which clashes with a Godot editor shortcut.

## Testing
- Tests are scripts in /tests. Run one from the project folder with the console exe in the parent folder:
  `..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_game_state.gd`
- Current tests: `test_map_generator`, `test_game_state`, `test_building_rotation`, `test_resource_stock`, `test_definitions`, and `test_debug_resources_input` (this one needs a window, so run it without `--headless`).
- Headless runs don't print GDScript warnings. Those only show in the editor, so ask me to check the warning list there.

## Workflow
- Propose a plan first and wait for my approval.
- Make one small change at a time, then explain what changed.
- Run the project or tests after changes and report the result.
- Never edit files outside this project.
