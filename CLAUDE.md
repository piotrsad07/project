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
The details live in the Obsidian vault, one note per feature (see "Code map" below). Read the feature note before touching that feature. This list is only the overview.
- World: Map, Terrain and trees, Tile growth, Seasons.
- Movement: Pathfinding (AStarGrid2D, never NavigationAgent), Walking (RouteWalker in the rules, views only draw), Roads, Path wear.
- Buildings: Building placement, Entrances, Construction (sites, materials reserved, builders), Demolish, Stockpile and piles (`StockpileService` is the single source of truth for resources), Building names.
- Workers: Workers (one `WorkerTask` at a time; a new kind of work = a new task file), Job board, Professions (assigning, `WorkBehaviour` per building), Hunger and eating.
- Work: Woodcutting, Forester, Work areas, Foraging, Farming.
- Time: Game clock (the simulation runs on game time in slices of at most `max_step_seconds`; camera, input and view smoothing stay on real time).
- Saving: Saving and loading (`SaveLoadService.SAVE_VERSION` 3), Esc menu and save slots.
- UI: Thornvale theme (no scripts in the theme; named styles via `theme_type_variation`; `UiPalette` for drawn colours), Banner menu, Rope tags, Clock panel, Resources panel and pins, Parchment scroll (Jobs and Resources are scrolls; an open scroll pauses through `ClockHold` and dims the world), Build panel (tabs and cards from `BuildCategoryCatalog` + `BuildingDef.build_category`/`description`), Jobs tab, Main and camera, Building selection.
- Code: Commands, Debug tools, Definitions and catalogs (new content = a .tres file plus a catalog entry).
- Must-know wiring: create `PathfindingService` before `WorkerSystem`; `Main._process` = `clock.advance(delta)` then `simulate(step)` per slice.

## Controls (Input Map actions)
- Camera: WASD pans (`camera_pan_*`), middle mouse drag pans, scroll wheel zooms.
- Building: pick from the panel, left-click places, right-click or Esc cancels (`build_cancel`), R rotates clockwise (`build_rotate_cw`), Shift+R counter-clockwise (`build_rotate_ccw`).
- Save and load: K (`quick_save`) saves, L (`quick_load`) loads the slot `quicksave` (the scene reloads); the message label says "Saved" or "Loaded".
- Esc menu: Esc (`pause_menu`) opens it only when no tool is active and no building is selected (those keep Esc to cancel, as before); Esc closes it, or goes back from the file list. Buttons: Resume, Save game, Load game, Quit to desktop. The game stands still while it is open.
- Debug: B (`debug_add_resources`) puts 100 of each resource into the warehouses, as much as fits (it was F9, which clashes with a Godot editor shortcut).
- Demolish: click the Demolish tab in the build panel (one click turns demolish mode on, another click on the tab or its card turns it off), click a building (it shows a red highlight), right-click or Esc (`demolish_cancel`) leaves the mode. Left click is `demolish_confirm`.
- Roads: pick a road in the build panel, click or hold and drag the left mouse button to lay tiles, right-click or Esc cancels.
- Game clock: Space (`game_pause`) pauses and resumes; `=` or numpad + (`game_speed_up`) and `-` or numpad - (`game_speed_down`) go one speed step up or down (1x to 5x); the number keys 1 to 5 (`game_speed_1` ... `game_speed_5`) jump straight to that speed. The ClockPanel buttons do the same.
- Debug: O (`debug_wear`) toggles the footstep counts shown above worn tiles.
- Debug: E (`debug_entrances`) shows or hides the gold entrance markers.
- Jobs: J (`toggle_jobs`) or the Jobs banner opens and closes the Jobs scroll. Hover a workplace or worker name to highlight it in the world (gold box or ring); left-click the name to roll the scroll up and glide the camera there.
- Parchment scrolls (Jobs J, Resources I): the mouse wheel (`scroll_sheet_up`/`scroll_sheet_down`) moves the whole scroll; the wax seal, "Roll up the scroll" or Esc (`scroll_close`) closes it. While one is open the game is paused, the world dimmed, Space/speed keys and the sundial buttons do nothing, and only the banner keys work; closing gives back the player's own pause and speed.
- Build menu: tabs Housing, Production, Food, Storage, Roads, Demolish; click a card to see its size, workers and description and (if you can afford it) start placing, laying roads or demolishing.
- Selecting: left-click a finished building (no tool active) to select it; a woodcutter shows its work radius. Right-click or Esc (`select_cancel`) deselects.
- Work area: with a woodcutter or forester selected, press the "Set work area (G)" button or G (`set_work_area`), then hold the left mouse button (`work_area_confirm`) and drag a rectangle; let go to apply. Right-click or Esc (`work_area_cancel`) leaves the tool. (A is the camera pan, so G is used.)
- Fields: with a farmhouse selected, press "Add field (F)" or F (`add_field`), or "Remove field (Shift+F)" or Shift+F (`remove_field`), then hold the left mouse button (`field_confirm`) and drag a rectangle; let go to apply. Right-click or Esc (`field_cancel`) leaves the tool.
- Debug: P (`debug_path`) toggles the path tool: click a start tile, then an end tile. Yellow markers = tile route, white line = smoothed route, and a worker (`debug_unit`, UnitDef `move_speed` is tiles per second) walks the smoothed route. Esc or P turns it off.

## Testing
- Tests are scripts in /tests. Run one from the project folder with the console exe in the parent folder:
  `..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_game_state.gd`
- Tests of timed production use `StateFactory.timed_producer(woodcutter)` (a copy that makes 5 wood per 10 s), because the real woodcutter chops trees.
- Tests live in /tests, one file per system (each Obsidian feature note lists the tests that cover it). Two window tests (`test_debug_resources_input`, `test_debug_path_input`) run without `--headless`.
- New tests: `test_hunger` (hunger, food claims, eating), `test_save_load` (round trips through a dictionary, a file and JSON), `test_checkpoint` (600 s of game time with a staffed settlement, saving and loading halfway; takes about 2 minutes). After adding a new `class_name`, run `..\..\Godot_v4.8-stable_win64_console.exe --headless --path . --import` once, or headless runs don't see it.
- `test_debug_resources_input` (window test) pauses the game clock before counting `stockpile.changed`, because hauling workers also fire it (that was why it failed before; the game code was fine).
- `test_checkpoint` also checks that a worker reached EATING and the lowest hunger stays above 0. `test_idle_workers`: no free worker stays IDLE over 20 s while an open job it could take exists (real walking, 120 s).
- `test_year` (about 2 to 3 minutes): one whole game year with a 2.5 s game hour (hunger loss scaled to match, because tasks still take real seconds); seasons in order, plowed before planted, planted in spring/summer only, harvested before winter, no bush regrowth in winter, nobody starves while food is stored.
- UI tests of step 2: `test_clock_hold` (logic: pause/speed restore), `test_parchment_scroll`, `test_scrolls_in_main` (pause, dim, Esc, one scroll at a time), `test_build_panel`. `test_camera_focus` and `test_resources_panel` print their own PASS line instead of "ALL TESTS PASSED"; judge every test by its exit code.
- Headless runs don't print GDScript warnings. Those only show in the editor, so ask me to check the warning list there.

## Claude skills
- Project skills in `.claude/skills/`:
  - `add-game-definition`: add or change a building, resource, unit, terrain or road as a `.tres` in /data.
  - `add-player-command`: add a player action as a `Command` applied through `GameState.execute`.
  - `write-logic-tests`: write or update a test in /tests for logic or data changes and run it headless.
  - `fix-godot-warnings`: fix errors and warnings pasted from the editor's Błędy tab or Output panel.
  - `finish-step`: wrap up a step: run all tests, update this file, explain the change, commit and push.
  - `cache-saver`: keep cache-read tokens low (fewer steps, small outputs, no re-reads, early /clear). Use in every session.
- The `godot-claude-skills` plugin is installed for general GDScript and shader tips.
- If the plugin's advice clashes with this file (for example NavigationAgent for movement, or autoload singletons holding game rules), this file wins: pathfinding uses AStarGrid2D (`PathfindingService`), rules live in /logic, and player actions are Commands.

## Code map
- Before searching code, read the Obsidian note Settlement Game/Code map (obsidian MCP) to find the right files; update the relevant note when you add or move files.
- Vault layout: one note per feature in `Settlement Game/Features/` (sections: What it does, Files, Tests, What's next; frontmatter `area` and `status`). `Code map` links every feature note, grouped by area (World, Movement, Buildings, Workers, Work, Time, Saving, UI, Code), and `Mind map.canvas` has one file card per feature inside its area's group box.
- A new feature gets its own new note, a link in `Code map` and a card on the Mind map. Never add a feature as a section inside another feature's note; shared code is described once, in the note that owns it, and other notes link to it with [[wikilinks]].
- Use the Obsidian vault instead of reading the whole code whenever possible: read the relevant notes first and open only the source files the notes point to.
- Keep the vault up to date automatically, without being asked: after every change (new, moved, renamed or deleted files, new or changed classes, rules, tests or controls) update the matching Obsidian notes in the same step, and add a note for anything new that has none.

## Workflow
- Propose a plan first and wait for my approval.
- Each step is planned first and approved by me. After approval, the work is split across an agent team working in parallel: the lead fixes shared interfaces in the plan, each teammate owns separate files (no file edited by two teammates), teammates message each other directly when they need something, and the lead reviews every diff, runs all tests, updates CLAUDE.md and the Obsidian notes, and commits. Hard cross-cutting changes to the shared Worker/WorkerSystem core may still be done by the lead.
- Run the project or tests after changes and report the result.
- Never edit files outside this project, with one exception: the sibling folder `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale` (added with `--add-dir`) may be read and edited when I ask for it. Everything else outside the project stays off limits.
- Subagents: see "Subagents" below (read-only helpers plus `code-writer` for approved steps).
- If you work in a separate copy (a git worktree under `.claude/worktrees/`), copy every finished change into the main project folder (`C:\Users\48667\Desktop\projekt\settlement-game\settlement-game`, the one opened in Godot) before saying the step is done, and run the tests there. Commit only from the main project folder, never from a worktree.
- Git: at the end of every finished step (tests passing), the main session commits it and pushes to `origin main` (via `finish-step`). One commit per step, short English message, files staged by name (never `git add -A`, never local settings or secrets). No force-push, no history rewriting, no other branches unless I ask. If tests fail, don't commit; report instead.

## Subagents (Opus coordinator, Sonnet helpers)
- Agents live in `.claude/agents/`, all on Sonnet. The main session (Opus) plans, coordinates and reviews.
- Investigation goes to `code-explorer` (read-only), several in parallel for independent questions. Test runs go to `test-runner` (reports failures only). Godot 4 API and warning questions go to `godot-docs-checker` (read-only + web). These three never edit files.
- Each step is planned first and approved by me. After approval, the work is split across an agent team working in parallel: the lead fixes shared interfaces in the plan, each teammate owns separate files (no file edited by two teammates), teammates message each other directly when they need something, and the lead reviews every diff, runs all tests, updates CLAUDE.md and the Obsidian notes, and commits. Hard cross-cutting changes to the shared Worker/WorkerSystem core may still be done by the lead.
- Teammates run Godot through the lock scripts the lead gives them, so only one Godot instance runs at a time (parallel instances can hang).
- No subagent commits or pushes; only the main session does, after reviewing the diff. Updating CLAUDE.md and the Obsidian notes stays with the main session.
