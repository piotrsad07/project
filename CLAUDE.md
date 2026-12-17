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
  - `ResourceDef` (files in data/resources/), `BuildingDef` (data/buildings/), `UnitDef` (data/units/, with `move_speed` in tiles per second, `carry_capacity`, `turn_speed` (1/s, 8) and `corner_radius` (tiles, 0.35)). `BuildingDef` also has `spawns_unit` and `spawn_limit` (houses spawn a worker).
  - `TerrainDef` (data/terrain/, one per map tile kind: `walkable` and `speed_multiplier`), listed in `terrain_catalog.tres`. `RoadDef` (data/roads/): `speed_multiplier` (dirt road 1.12 = 12% faster than grass), `cost`, `color`. The pathfinding weight is always `weight()` = 1 / speed_multiplier (grass 1.0, road about 0.893, trees 2.0), so travel time and pathfinding agree.
  - `PathWearDef` (data/path_wear.tres) with `PathWearStage`s (name, footstep `threshold`, `speed_multiplier`, `tint`; grass 0 / 1.0, trampled 15 / 1.04, dirt path 40 / 1.08) and `decay_per_second` (0.02). Stage speeds must stay below the best road's.
  - `GameRulesDef` (data/game_rules.tres): `refund_ratio` 0.5. `GameState.rules` holds the active set (Main exports it); a later difficulty setting will choose which file is used.
  - `resource_catalog.tres` lists every resource. To add one, make a `ResourceDef` file and add it to the catalog. No code change needed.
  - `start_settings.tres` (starting amounts), `default_map_settings.tres` (map seed and size).
  - Costs, storage and production are lists of resource -> amount. Build time, production, storage and units are data only so far (no rule uses them yet).
- **/logic** (rules, no nodes):
  - `GameState` owns the map, placed buildings, roads (a layer on top of grass) and the `ResourceStock`. Signals: `building_placed`, `building_removed`, `road_placed`. `remove_building` frees the tiles.
  - `Command` is the base for player actions: `PlaceBuildingCommand` (type, grid position, rotation, and it pays the cost), `PlaceRoadCommand` (one road tile on free grass, pays the cost) and `AddResourcesCommand` (debug) and `DemolishBuildingCommand` (a tile with a building; refunds floor(cost x `rules.refund_ratio`) of each resource into the stock, stored goods are lost; roads, trees and empty tiles do nothing).
  - `GameState.execute(command)` checks the command and applies it only if valid.
  - `Footprint` (rotated tiles), `MapData` and `MapGenerator` (seeded noise map), `ResourceStock` (amounts, with a `changed` signal).
  - `PathfindingService` wraps `WeightedGrid` (an `AStarGrid2D` whose distance guess is scaled by the lowest tile weight, because weights below 1 would otherwise give slightly dearer routes). 8 directions; a diagonal step needs both side tiles free, so no corner cutting. `speed_factor(cell)` = the tile's speed_multiplier (grass 1.0, road 1.12, trees 0.5, 0 if solid). Buildings, stone and water are solid. It updates itself on `building_placed` and `road_placed`. `find_path(from, to)` returns tiles (empty if blocked). The map has a WATER tile but the generator makes no lakes yet.
  - `PathSmoother` (also `is_line_clear(from, to, service)`: the same straight-line check for any two points in tile units) removes waypoints that have a clear straight line between their neighbours, but only if the line costs no more than the route it replaces (so roads are kept). Returns tiles.
  - On `building_removed`: `PathfindingService` re-reads the tiles (walkable again), and `WorkerSystem` cancels every job that picks up from or delivers to the building (releasing its worker and both reservations; carried goods go back to the pickup), sets `home = null` for its workers (they stay, idle and able to work), forgets its production timer, and makes busy workers re-plan.
  - `PathWearSystem` keeps a footstep count per tile: `record_step(cell)` adds 1 (open grass only: no road, building, tree, water or stone), `tick(delta)` decays counts. When a tile crosses a stage threshold up or down it calls `PathfindingService.set_wear_speed(cell, multiplier)` (weight = 1 / multiplier, and `speed_factor` agrees) and emits `stage_changed(cell, old, new)`. A road or building placed on a tile clears its wear. `Worker.tile_entered` is forwarded by `WorkerSystem.wear`.
  - Jobs and workers: `BuildingStorage` (one per building, capacity from `BuildingDef.storage`; goods and room can be reserved by jobs). `Job` (HAUL: source building -> target building, resource, amount, OPEN/CLAIMED/DONE/CANCELLED) and `JobBoard` (`post_haul` reserves goods and room, `claim_nearest` picks the open job with the cheapest walk to its pickup, `release`, `complete`, `cancel` which gives both promises back). `Worker` (IDLE -> TO_PICKUP -> TO_TARGET -> IDLE; decides only, never moves) and `WorkerSystem` (production ticks, posts haul jobs from producers to the non-producing store with room that is cheapest to WALK to (`building_route_cost`, unreachable stores skipped), spawns a worker for each house via `BuildingDef.spawns_unit`, and on every new building or road makes busy workers re-plan or release a blocked job, and cancels jobs whose target can no longer be reached). `GameState.unit_tile_check` (set by `WorkerSystem`) stops buildings being placed on a worker's tile. Releasing a job sends `route_changed` with an empty route so the visible worker stops. Create `PathfindingService` before `WorkerSystem`. Delivery fills the target building's storage only; the top resource bar is not connected to it yet. `PathfindingService.find_path_to_building` ends on a free tile beside a building.
- **/scripts** (scene and input scripts): camera controller, map view, building placer (preview, rotate, place), buildings view, building model, road placer, roads view, `UnitMover` (smooth movement along world-space waypoints at `base_speed` x a speed factor you give it; knows nothing about the grid. With `corner_radius` and a `corner_check` function it cuts corners along a curve (`CornerCurve`) only where the straight cut passes the check (`CornerCheck` builds it from `PathSmoother.is_line_clear`); the last waypoint is never cut. Its optional `model` turns toward the heading with `Facing.turn_toward` (lerp_angle, `turn_speed`), and `UnitModel` is the capsule with a nose box on the front (-Z)), debug path tool, `DemolishTool` (demolish mode: red highlight on the hovered building, click demolishes, right-click or Esc leaves; `BuildingsView` removes the model), `PathWearView` (tinted tiles per stage; the debug toggle shows footstep counts), `WorkerAgent` (the visible worker, extends UnitMover, with a state label above it; keeps `route[0]` when re-planning so it first returns to its tile centre; `check_stuck()` is a safety net that snaps it to `PathfindingService.nearest_walkable` and re-plans) and `WorkersView`, main (ticks the `WorkerSystem` every frame).
- **/ui**: build panel, resource bar, fading message label.
- **/scenes**: `Main.tscn` and `MapView.tscn`.

## Controls (Input Map actions)
- Camera: WASD pans (`camera_pan_*`), middle mouse drag pans, scroll wheel zooms.
- Building: pick from the panel, left-click places, right-click or Esc cancels (`build_cancel`), R rotates clockwise (`build_rotate_cw`), Shift+R counter-clockwise (`build_rotate_ccw`).
- Debug: B adds 100 of each resource (`debug_add_resources`). It was F9, which clashes with a Godot editor shortcut.
- Demolish: press Demolish in the build panel, click a building (it shows a red highlight), right-click or Esc (`demolish_cancel`) leaves the mode. Left click is `demolish_confirm`.
- Roads: pick a road in the build panel, click or hold and drag the left mouse button to lay tiles, right-click or Esc cancels.
- Debug: O (`debug_wear`) toggles the footstep counts shown above worn tiles.
- Debug: P (`debug_path`) toggles the path tool: click a start tile, then an end tile. Yellow markers = tile route, white line = smoothed route, and a worker (`debug_unit`, UnitDef `move_speed` is tiles per second) walks the smoothed route. Esc or P turns it off.

## Testing
- Tests are scripts in /tests. Run one from the project folder with the console exe in the parent folder:
  `..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_game_state.gd`
- Current tests: `test_map_generator`, `test_game_state`, `test_building_rotation`, `test_resource_stock`, `test_definitions`, `test_roads`, `test_pathfinding`, `test_pathfinding_optimal` (compares routes with an exhaustive search), `test_path_smoother`, `test_unit_mover`, `test_unit_mover_corners` (rounded corners), `test_corner_walkability` (rounded corners stay on walkable tiles; a corner next to stone is not rounded), `test_facing` (turning never snaps), `test_demolish` (refunds, rounding, ratio from the rules, jobs and reservations, walkable tiles, homeless workers), `test_demolish_tool` (button, highlight, click, cancel, mode switching), `test_debug_path_lines` (no line for routes under 2 points, old line cleared), `test_path_wear` (footstep counting, decay, stages, weights, only grass wears), `test_path_wear_view` (tints, the O toggle, real workers wearing tiles), `test_road_speed` (a unit is about 12% faster on a road), `test_building_storage`, `test_job_board`, `test_workers` (rules for the whole work loop), `test_worker_agent` (the loop in the real scene, no window needed), `test_worker_agent_fixes` (stopping, re-planning and the safety net in the real scene), and the window tests `test_debug_resources_input` and `test_debug_path_input` (run these without `--headless`).
- Headless runs don't print GDScript warnings. Those only show in the editor, so ask me to check the warning list there.

## Claude skills
- Project skills in `.claude/skills/`:
  - `add-game-definition`: add or change a building, resource, unit, terrain or road as a `.tres` in /data.
  - `add-player-command`: add a player action as a `Command` applied through `GameState.execute`.
  - `write-logic-tests`: write or update a test in /tests for logic or data changes and run it headless.
  - `fix-godot-warnings`: fix errors and warnings pasted from the editor's Błędy tab or Output panel.
  - `finish-step`: wrap up a step: run all tests, update this file, explain the change, list git commands (no commit).
- The `godot-claude-skills` plugin is installed for general GDScript and shader tips.
- If the plugin's advice clashes with this file (for example NavigationAgent for movement, or autoload singletons holding game rules), this file wins: pathfinding uses AStarGrid2D (`PathfindingService`), rules live in /logic, and player actions are Commands.

## Workflow
- Propose a plan first and wait for my approval.
- Make one small change at a time, then explain what changed.
- Run the project or tests after changes and report the result.
- Never edit files outside this project.
