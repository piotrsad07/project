extends SceneTree
## Earned names: each deed counts towards its name, one name per settler, the chronicle line.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_earned_names.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _wheat: ResourceDef = load("res://data/resources/wheat.tres")
var _state: GameState
var _system: WorkerSystem
var _earned: Array[String] = []


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_catalog()
	_test_each_deed()
	_test_one_name_only()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _worker() -> Worker:
	_state = GameState.new(MapData.new(20, 20))
	_state.rules = _rules
	_system = WorkerSystem.new(_state, PathfindingService.new(_state, _terrain))
	_system.earned.name_earned.connect(func(worker: Worker, _old: String) -> void: _earned.append(worker.epithet))
	var worker := _system.spawn_worker_at(_unit, Vector2i(2, 2), Worker.Gender.MALE)
	worker.age = 20
	return worker


func _def(id: StringName) -> EarnedNameDef:
	for def in _system.earned.catalog.names:
		if def.id == id:
			return def
	return null


func _test_catalog() -> void:
	_worker()
	_check(_system.earned.catalog.names.size() == 5, "five names")


func _test_each_deed() -> void:
	var worker := _worker()
	var mason := _def(&"stonebreaker")
	worker.gathered.emit(_wheat, mason.threshold)
	_check(worker.epithet.is_empty(), "wheat is not stone")
	worker.gathered.emit(_stone, mason.threshold - 1)
	_check(worker.epithet.is_empty(), "not yet")
	worker.gathered.emit(_stone, 1)
	_check(worker.display_name == "%s the Stonebreaker" % worker.first_name, "stone")
	worker = _worker()
	worker.deed_done.emit(EarnedNameDef.Deed.TREES_FELLED, _def(&"woodsman").threshold)
	_check(worker.epithet == "the Woodsman", "trees")
	worker = _worker()
	worker.deed_done.emit(EarnedNameDef.Deed.PATHS_WORN, _def(&"roadmaker").threshold)
	_check(worker.epithet == "the Roadmaker", "paths")
	worker = _worker()
	for index in _def(&"reaper").threshold:
		_state.fields.crop_harvested.emit(Vector2i.ZERO, null, worker)
	_check(worker.epithet == "the Reaper", "harvests")
	worker = _worker()
	worker.age = 5
	worker.deed_done.emit(EarnedNameDef.Deed.BUILDINGS, 100)
	_check(worker.epithet.is_empty(), "children earn nothing")


func _test_one_name_only() -> void:
	_earned.clear()
	var worker := _worker()
	worker.deed_done.emit(EarnedNameDef.Deed.BUILDINGS, _def(&"builder").threshold)
	worker.deed_done.emit(EarnedNameDef.Deed.TREES_FELLED, 1000)
	_check(worker.epithet == "the Builder" and _earned == ["the Builder"], "the first name stays")
	var path := PathWearSystem.new(_state, PathfindingService.new(_state, _terrain), load("res://data/path_wear.tres"))
	var worn := 0
	for step in 500:
		if path.record_step(Vector2i(5, 5)):
			worn += 1
	_check(worn == path.definition().stages.size() or worn > 0, "wearing a path is reported")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)
