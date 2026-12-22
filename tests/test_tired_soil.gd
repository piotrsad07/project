extends SceneTree
## Tired soil: the same crop again and again tires a field tile so it gives less; another crop,
## rest days and winter take the tiredness away. A farm told to rest its fields only harvests.
## Also the save and the panel line (the paler tile is in test_fields_view).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_tired_soil.gd

const HOUR_SECONDS := 10.0
const DAY_HOURS := 24.0

var _failures: int = 0
var _wheat: CropDef = load("res://data/crops/wheat.tres")
var _turnip: CropDef = load("res://data/crops/turnip.tres")
var _farm_work: FarmWork = load("res://data/work/farm.tres")
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")

var _state: GameState
var _service: PathfindingService
var _system: WorkerSystem
var _farm: PlacedBuilding
var _cell := Vector2i(6, 2)
var _other := Vector2i(7, 2)


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_tiring_and_yield()
	_test_other_crop_eases()
	_test_rest_and_winter()
	_test_removed_field_remembers()
	_test_resting_farm()
	_test_panel_line()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> void:
	_state = GameState.new(MapData.new(30, 20))
	_state.clock = GameClock.new(_clock_def)
	_service = PathfindingService.new(_state, _terrain)
	_system = WorkerSystem.new(_state, _service)
	_farm = _state.add_building(_farmhouse, Vector2i(2, 2))
	_state.execute(PlaceFieldCommand.new(_farm, Rect2i(6, 2, 2, 1)))


## Grows and harvests one crop on the tile; returns what it gave.
func _harvest(cell: Vector2i, crop: CropDef) -> int:
	var fields := _state.fields
	fields.plow(cell)
	fields.plant(cell, crop)
	fields.tick(crop.grow_game_hours * HOUR_SECONDS + 1.0)
	return fields.harvest(cell)


## Moves the clock to a day (1 = first day of spring) and lets the fields catch up.
func _go_to_day(day: int) -> void:
	_state.clock.total_hours = (day - 1) * DAY_HOURS + 1.0
	_state.fields.tick(0.001)


func _test_tiring_and_yield() -> void:
	_make_world()
	var full := _wheat.yield_per_tile
	_check(_harvest(_cell, _wheat) == full and not _state.fields.is_tired(_cell), "the first harvest is full")
	_check(_harvest(_cell, _wheat) == full and _state.fields.is_tired(_cell), "the second is full and tires the soil")
	_check(_harvest(_cell, _wheat) == full - 1, "the third gives 1 less")
	_harvest(_cell, _wheat)
	_check(_state.fields.tiredness(_cell) == _state.fields.soil.max_tiredness, "tiredness stops at the most")
	_check(_state.fields.yield_for(_cell, _turnip) == _turnip.yield_per_tile, "another crop gives full at once")


func _test_other_crop_eases() -> void:
	_make_world()
	for i in 3:
		_harvest(_cell, _wheat)
	for i in 3:
		_check(_harvest(_cell, _turnip) == _turnip.yield_per_tile, "turnip harvest %d is full" % (i + 1))
	_check(_state.fields.tiredness(_cell) == 0, "three other harvests make it fresh")
	for i in 2:
		_harvest(_cell, _turnip)
	_check(_harvest(_cell, _turnip) == _turnip.yield_per_tile - 1, "turnips tire it in turn")


func _test_rest_and_winter() -> void:
	_make_world()
	_go_to_day(1)
	for i in 3:
		_harvest(_cell, _wheat)
	_go_to_day(2)
	_check(_state.fields.tiredness(_cell) == 3, "a sown farm's soil gets no rest")
	_check(_state.execute(SetCropCommand.new(_farm, null)) and _farm.fields_resting, "the farm can rest")
	_check(not _state.execute(SetCropCommand.new(_farm, null)), "resting twice is refused")
	_go_to_day(3)
	_check(_state.fields.tiredness(_cell) == 2, "a rest day takes one step")
	_state.execute(SetCropCommand.new(_farm, _wheat))
	_check(not _farm.fields_resting, "picking a crop ends the rest")
	_go_to_day(9)
	_check(_state.fields.tiredness(_cell) == 2, "days with a crop picked change nothing")
	_go_to_day(12)
	_check(_state.fields.tiredness(_cell) == 1, "winter takes one step, once")


func _test_removed_field_remembers() -> void:
	_make_world()
	_go_to_day(1)
	for i in 2:
		_harvest(_cell, _wheat)
	var cells: Array[Vector2i] = [_cell]
	_state.fields.remove_cells(cells)
	_state.execute(PlaceFieldCommand.new(_farm, Rect2i(6, 2, 1, 1)))
	_check(_state.fields.tiredness(_cell) == 2, "drawing the field again does not refresh it")
	_state.fields.remove_cells(cells)
	_go_to_day(2)
	_check(_state.fields.tiredness(_cell) == 1, "bare ground recovers")
	var saved := _state.fields.export_soil()
	_make_world()
	_state.fields.import_soil(saved)
	_check(_state.fields.tiredness(_cell) == 1 and _state.fields.tired_crop(_cell) == &"wheat", "soil is saved and restored")


func _test_resting_farm() -> void:
	_make_world()
	_state.execute(SetCropCommand.new(_farm, null))
	var worker := _system.spawn_worker_at(_unit, _farm.entrance_cell())
	_state.execute(AssignWorkerCommand.new(worker, _farm))
	TestHelpers.run_until(_system, func() -> bool: return _farm.status != "", 10.0)
	_check(_farm.status == _farm_work.resting_status, "the farm says it is resting (%s)" % _farm.status)
	_check(_state.fields.crop_state(_cell) == FieldService.CropState.UNPLOWED, "nothing is plowed")
	_state.fields.plow(_cell)
	_state.fields.plant(_cell, _wheat)
	_state.fields.tick(_wheat.grow_game_hours * HOUR_SECONDS + 1.0)
	TestHelpers.run_until(_system, func() -> bool: return _state.fields.crop_state(_cell) != FieldService.CropState.RIPE, 30.0)
	_check(_state.fields.crop_state(_cell) == FieldService.CropState.UNPLOWED, "ripe crops are still harvested")
	_state.execute(SetCropCommand.new(_farm, _wheat))
	TestHelpers.run_until(_system, func() -> bool: return _state.fields.crop_state(_other) != FieldService.CropState.UNPLOWED, 30.0)
	_check(_state.fields.crop_state(_other) != FieldService.CropState.UNPLOWED, "sowing again, the farmer goes back to the fields")


func _test_panel_line() -> void:
	_make_world()
	_check(WorkAreaCount.for_building(_farm, _system.workplaces) == "", "no line on fresh soil")
	for i in 2:
		_harvest(_cell, _wheat)
	_check(WorkAreaCount.for_building(_farm, _system.workplaces) == "Tired soil: 1 of 2 tiles (wheat)", "the panel counts tired tiles")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
