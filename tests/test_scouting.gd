extends SceneTree
## Scouting a world cell: a party goes (longer the farther it is), comes back, the cell is known
## and the report counts what the map generator put there.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_scouting.gd

var _failures: int = 0


func _initialize() -> void:
	var food: ResourceDef = load("res://data/resources/food.tres")
	var settings := load("res://data/default_map_settings.tres") as MapSettings
	var state := StateFactory.with_goods(MapGenerator.generate(settings), {food: 100})
	state.rules = load("res://data/game_rules.tres")
	state.map_settings = settings
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var paths := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, paths)
	var unit: UnitDef = load("res://data/units/worker.tres")
	var spot := state.map.rect().get_center()
	var first := system.spawn_worker_at(unit, spot)
	system.spawn_worker_at(unit, spot)
	var expeditions := ExpeditionSystem.new(state, system)
	expeditions.def = expeditions.def.duplicate()
	expeditions.def.risk_base = 0.0
	expeditions.def.risk_per_day = 0.0

	var far := Vector2i(3, 1)
	var scout := ExpeditionSystem.SCOUT
	_check(expeditions.days(scout, Vector2i(1, 1)) == 1 and expeditions.days(scout, far) == 3, "a day for each cell of distance")
	_check(not expeditions.is_target(Vector2i.ZERO, scout), "own land needs no scouting")
	var ids := [first.settler_id]
	_check(expeditions.blocked_reason(ids, far, scout).is_empty(), "scouts may set off")
	expeditions.send(ids, far, scout)
	_check(not expeditions.is_target(far, scout), "only one party to a cell")
	_check(expeditions.is_target(Vector2i(1, 0), scout), "another cell may still be scouted")
	for hour in 100:
		state.clock.advance(state.clock.def.seconds_per_game_hour)
	_check(expeditions.parties.is_empty() and system.workers.size() == 2, "the party came home")
	_check(state.world.is_scouted(far), "the cell is known")

	var cell_settings := settings.duplicate() as MapSettings
	cell_settings.world_cell = far
	var report := ScoutReport.of(state, far)
	_check(report.get("trees", 0) == MapGenerator.generate(cell_settings).count(MapData.Tile.TREE), "the report counts the trees")
	_check(not report.has("coal"), "coal is not reported before prospecting")
	state.underground.reveal(&"coal")
	_check(ScoutReport.of(state, far).size() >= report.size(), "prospected deposits may be listed")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
