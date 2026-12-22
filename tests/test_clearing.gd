extends SceneTree
## Checks marking trees and stumps, who clears them, what comes out, and saving the marks.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_clearing.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _settler: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_command()
	_test_idle_settler_clears_tree_and_stump()
	_test_unmark_stops_the_work()
	_test_claims()
	_test_builder_with_no_site_clears()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## An all-grass map with a tree at (6,2) and a stump at (8,2).
func _make_state() -> GameState:
	var map := MapData.new(14, 10)
	map.set_tile(6, 2, MapData.Tile.TREE)
	map.set_tile(8, 2, MapData.Tile.STUMP)
	return GameState.new(map)


func _make_system(state: GameState) -> WorkerSystem:
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	return WorkerSystem.new(state, service)


func _add_settler(system: WorkerSystem, tile: Vector2i) -> Worker:
	return system.add_restored_worker(_settler, "Tess %d" % system.workers.size(), tile, null)


func _run(system: WorkerSystem, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		system.tick(0.1)
		system.move_workers(0.1)
		left -= 0.1


func _test_command() -> void:
	var state := _make_state()
	_check(not state.execute(MarkClearingCommand.new(Rect2i(0, 0, 3, 3))), "nothing to mark is refused")
	var command := MarkClearingCommand.new(Rect2i(-5, -5, 40, 40))
	_check(state.execute(command) and command.count == 2 and not command.unmarked, "marks the tree and the stump")
	var again := MarkClearingCommand.new(Rect2i(6, 2, 1, 1))
	_check(state.execute(again) and again.unmarked and not state.clearing.has(Vector2i(6, 2)), "a second drag unmarks")
	var mixed := MarkClearingCommand.new(Rect2i(0, 0, 14, 10))
	_check(state.execute(mixed) and not mixed.unmarked and state.clearing.size() == 2, "a half-marked area gets marked")


func _test_idle_settler_clears_tree_and_stump() -> void:
	var state := _make_state()
	var system := _make_system(state)
	var worker := _add_settler(system, Vector2i(2, 2))
	state.execute(MarkClearingCommand.new(Rect2i(0, 0, 14, 10)))
	_run(system, 1.0)
	_check(worker.task is ClearTileTask, "an idle settler takes a mark")
	_run(system, 60.0)
	_check(state.map.get_tile(6, 2) == MapData.Tile.GRASS, "the tree tile is grass")
	_check(state.map.get_tile(8, 2) == MapData.Tile.GRASS, "the stump tile is grass")
	_check(state.clearing.size() == 0, "no marks are left")
	var pile := state.building_at(Vector2i(6, 2))
	_check(pile != null and pile.type.is_pile and not pile.is_owned_pile(), "the logs lie in a pile anyone may take")
	_check(state.stockpile.total(_wood) == 15, "one tree gives 15 wood, the stump nothing (%d)" % state.stockpile.total(_wood))
	_check(state.building_at(Vector2i(8, 2)) == null, "no pile where the stump was")


func _test_unmark_stops_the_work() -> void:
	var state := _make_state()
	var system := _make_system(state)
	var worker := _add_settler(system, Vector2i(5, 2))
	state.execute(MarkClearingCommand.new(Rect2i(6, 2, 1, 1)))
	_run(system, 2.0)
	_check(worker.state == Worker.State.CLEARING, "works on the tree")
	state.execute(MarkClearingCommand.new(Rect2i(6, 2, 1, 1)))
	_run(system, 1.0)
	_check(worker.state == Worker.State.IDLE, "stops when unmarked")
	_run(system, 20.0)
	_check(state.map.get_tile(6, 2) == MapData.Tile.TREE, "the tree still stands")


func _test_claims() -> void:
	var state := _make_state()
	var system := _make_system(state)
	var first := _add_settler(system, Vector2i(5, 2))
	var second := _add_settler(system, Vector2i(5, 3))
	state.execute(MarkClearingCommand.new(Rect2i(6, 2, 1, 1)))
	_run(system, 1.0)
	var busy := int(first.task is ClearTileTask) + int(second.task is ClearTileTask)
	_check(busy == 1, "only one worker per mark (%d)" % busy)
	_check(not system.workplaces.trees.is_node(Vector2i(6, 2)), "woodcutters leave a claimed tree alone")


func _test_builder_with_no_site_clears() -> void:
	var state := _make_state()
	var system := _make_system(state)
	var workshop: BuildingDef = load("res://data/buildings/workshop.tres")
	var building := state.add_building(workshop, Vector2i(1, 4), 0)
	var builder := _add_settler(system, Vector2i(3, 2))
	_check(state.execute(AssignWorkerCommand.new(builder, building)), "the builder is assigned")
	state.execute(MarkClearingCommand.new(Rect2i(0, 0, 14, 10)))
	_run(system, 60.0)
	_check(state.clearing.size() == 0, "the builder cleared both (%d left)" % state.clearing.size())


func _test_save() -> void:
	var state := _make_state()
	state.execute(MarkClearingCommand.new(Rect2i(0, 0, 14, 10)))
	var loaded := _make_state()
	var written: Array = []
	for cell in state.clearing.cells():
		written.append([float(cell.x), float(cell.y)])
	written.append([0.0, 0.0])   # plain grass: a mark there is dropped on loading
	SaveWorldSerializer._apply_clearing(written, loaded)
	_check(loaded.clearing.size() == 2 and loaded.clearing.has(Vector2i(6, 2)), "marks come back from a save")


func _check(condition: bool, label: String) -> void:
	print(("  ok: " if condition else "  FAIL: ") + label)
	if not condition:
		_failures += 1
