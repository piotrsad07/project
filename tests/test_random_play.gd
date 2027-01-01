extends SceneTree
## Random playing: the scripted village of year_village.gd while someone else clicks around at
## random (builds, demolishes, moves, pauses, lays roads, marks land, undoes) and every so often
## saves and loads. After every step the goods must add up, there must be no script errors, and
## a load must bring back what was saved. Slow, so it runs with the night tests.
## The number it starts from is the date, so each night plays differently. To play a failed
## night again:  SEED=20270131 bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_random_play.gd

const Village = preload("res://tests/checked_village.gd")
const ErrorCatcher = preload("res://tests/sweep_base.gd").ErrorCatcher
const VILLAGES := 3
const TURNS := 150               ## random clicks per village
const HOURS_PER_TURN := 3.0
const TURNS_PER_LOAD := 25

var _catcher := ErrorCatcher.new()
var _rng := RandomNumberGenerator.new()
var _village: Village
var _failures: int = 0
## What was done, newest last, to print when something goes wrong.
var _log: Array[String] = []


func _initialize() -> void:
	OS.add_logger(_catcher)
	var date := Time.get_date_dict_from_system()
	var first: int = int(OS.get_environment("SEED")) if OS.has_environment("SEED") \
			else date["year"] * 10000 + date["month"] * 100 + date["day"]
	print("SEED=%d" % first)
	for i in VILLAGES:
		await _play_village(first + i)
		if _failures > 0:
			break
	OS.remove_logger(_catcher)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED (SEED=%d)" % [_failures, first])
	quit(1 if _failures > 0 else 0)


func _play_village(number: int) -> void:
	_rng.seed = number
	_log.clear()
	_village = Village.new()
	await _village.start(self, number, _rng.randf() < 0.5, true)
	for turn in TURNS:
		_village.play(HOURS_PER_TURN)
		_click()
		_village.check_goods("after " + (_log[-1] if not _log.is_empty() else "nothing"))
		if turn % TURNS_PER_LOAD == TURNS_PER_LOAD - 1:
			await _save_and_load()
		if _report(number, turn):
			break
	print("village %d: day %d, %d settlers, %d buildings, %d clicks done" % [number,
			_village.state.clock.day(), _village.system.workers.size(), _village.state.buildings.size(), _log.size()])
	var tally := {}
	for line in _log:
		var verb := line.get_slice(" ", 0)
		tally[verb] = tally.get(verb, 0) + 1
	print("village done: ", tally)
	_village.close()


## True (and a FAIL line) if anything went wrong so far.
func _report(number: int, turn: int) -> bool:
	if _village.goods_reports.is_empty() and _catcher.errors.is_empty():
		return false
	_failures += 1
	print("FAIL: village %d, turn %d: %s %s" % [number, turn, _village.goods_reports.slice(0, 3),
			_catcher.errors.slice(0, 3)])
	print("  last clicks: ", _log.slice(-10))
	return true


func _save_and_load() -> void:
	var text := _village.save_text()
	var before := _village.snapshot(false)
	await _village.load_text(text)
	var after := _village.snapshot(false)
	_log.append("save and load")
	if after != before:
		_village.goods_reports.append("a load changed the village: saved %s, loaded %s" % [before, after])


## One random thing a player might do. A command the game refuses is simply nothing.
func _click() -> void:
	var state := _village.state
	var built: Array[PlacedBuilding] = state.buildings.filter(
			func(b: PlacedBuilding) -> bool: return not b.type.is_pile)
	var building: PlacedBuilding = _pick(built)
	var cell := _near(_village._pile_door(), 14)
	var roads: Array = (load("res://data/road_catalog.tres") as RoadCatalog).roads
	match _rng.randi_range(0, 11):
		0, 1:
			var type: BuildingDef = _pick(_village.main.building_catalog.buildings)
			# The nearest room for it, or nearly every try lands on a tree.
			var spot: Variant = state.find_building_spot(type, cell, 6)
			if spot != null:
				_run("place %s at %s" % [type.id, spot], PlaceBuildingCommand.new(type, spot as Vector2i,
						0, _rng.randf() < 0.1))
		2:
			# Rarer than building, or the village is soon gone.
			if building != null and _rng.randf() < 0.5:
				_demolish(building)
		3:
			if building != null:
				_run("move %s to %s" % [building.type.id, cell], MoveBuildingCommand.new(building.grid_position, cell))
		4:
			if building != null:
				var pause := _rng.randf() < 0.5
				_run("pause %s %s" % [building.type.id, pause], PauseSiteCommand.new(building.grid_position, pause) as Command
						if building.is_under_construction() else PauseWorkplaceCommand.new(building.grid_position, pause) as Command)
		5:
			_run("road at %s" % cell, PlaceRoadCommand.new(_pick(roads), cell))
		6:
			var road_cell := _near(_village._pile_door(), 6)
			var remove := RemoveRoadCommand.new(road_cell)
			if _run("remove road at %s" % road_cell, remove):
				_village.goods.allow(remove.refund)
		7:
			_run("mark land at %s" % cell, MarkClearingCommand.new(Rect2i(cell, Vector2i(3, 3))))
		8:
			_run("undo", UndoPlacementCommand.new())
		9:
			if building != null:
				_run("field by %s at %s" % [building.type.id, cell], PlaceFieldCommand.new(building, Rect2i(cell, Vector2i(3, 3))) as Command
						if _rng.randf() < 0.6 else RemoveFieldCommand.new(building, Rect2i(building.grid_position - Vector2i(4, 4), Vector2i(6, 6))) as Command)
		10:
			var worker: Worker = _pick(_village.system.workers)
			if worker != null and building != null:
				_run("assign %s to %s" % [worker.display_name, building.type.id], UnassignWorkerCommand.new(worker) as Command
						if state.workplace_of(worker) != null else AssignWorkerCommand.new(worker, building) as Command)
		11:
			_run("resources", AddResourcesCommand.new(_village.main._each_resource(20)), true)


func _demolish(building: PlacedBuilding) -> void:
	var finished := not building.is_under_construction()
	var command := DemolishBuildingCommand.new(building.grid_position)
	if not _run("demolish %s at %s" % [building.type.id, building.grid_position], command) or not finished:
		return
	# Half the price comes back; what a workplace (not a store) holds is lost, as the game warns.
	_village.goods.allow(DemolishBuildingCommand.refund_for(building.type.cost, _village.state.rules.refund_ratio))
	if not building.type.is_warehouse:
		for resource in building.storage.resources_inside():
			_village.goods.allow({resource: building.storage.get_amount(resource)}, -1)


## Runs a command and notes it down. `gives` = it hands out goods by itself (the debug key).
func _run(what: String, command: Command, gives: bool = false) -> bool:
	if not _village.state.execute(command):
		return false
	if gives:
		_village.goods.allow((command as AddResourcesCommand).stored)
	_log.append(what)
	return true


func _near(middle: Vector2i, reach: int) -> Vector2i:
	return middle + Vector2i(_rng.randi_range(-reach, reach), _rng.randi_range(-reach, reach))


func _pick(list: Array) -> Variant:
	return null if list.is_empty() else list[_rng.randi() % list.size()]
