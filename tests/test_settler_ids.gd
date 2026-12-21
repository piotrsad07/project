extends SceneTree
## Permanent settler numbers and parents: given in order, kept by save and load (old saves get
## fresh ones), and names from a save are not handed out again.
## Run: godot --headless --path . -s res://tests/test_settler_ids.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_numbers()
	_test_save_round_trip()
	_test_reserved_names()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _system(state: GameState) -> WorkerSystem:
	return WorkerSystem.new(state, PathfindingService.new(state, _terrain))


func _test_numbers() -> void:
	var system := _system(GameState.new(MapData.new(20, 20)))
	var first := system.spawn_worker_at(_unit, Vector2i(2, 2))
	var second := system.spawn_worker_at(_unit, Vector2i(5, 5))
	_check(first.settler_id == 1 and second.settler_id == 2, "settlers are numbered in order")
	_check(system.worker_by_id(2) == second and system.worker_by_id(9) == null, "found by number")


func _test_save_round_trip() -> void:
	var state := GameState.new(MapData.new(20, 20))
	var system := _system(state)
	system.spawn_worker_at(_unit, Vector2i(2, 2))
	var child := system.spawn_worker_at(_unit, Vector2i(5, 5))
	child.settler_id = 7
	child.mother_id = 1
	child.father_id = 3
	var data: Array = JSON.parse_string(JSON.stringify(SaveWorkerSerializer.write_workers(system, state)))
	var ctx := SaveContext.new()
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	var loaded := _system(GameState.new(MapData.new(20, 20)))
	var workers := SaveWorkerSerializer.apply_workers(data, loaded, GameState.new(MapData.new(20, 20)), [], ctx)
	_check(workers[1].settler_id == 7 and workers[1].mother_id == 1 and workers[1].father_id == 3, "number and parents are loaded")
	_check(loaded.next_settler_id == 8, "new settlers get numbers above the loaded ones")
	for entry: Dictionary in data:
		entry.erase("id")
	var old := _system(GameState.new(MapData.new(20, 20)))
	var old_workers := SaveWorkerSerializer.apply_workers(data, old, GameState.new(MapData.new(20, 20)), [], ctx)
	_check(old_workers[0].settler_id == 1 and old_workers[1].settler_id == 2, "an old save gets fresh numbers")


func _test_reserved_names() -> void:
	var list := NameListDef.new()
	list.names = PackedStringArray(["Aldric", "Bertram"])
	var pool := NamePool.new()
	pool.reserve("Aldric")
	_check(pool.next(list) == "Bertram", "a loaded name is not given out again")
	pool.reserve("Bertram III")
	var next := pool.next(list)
	_check(next == "Aldric II" or next == "Bertram IV", "numbering carries on after a load")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
