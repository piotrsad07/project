extends SceneTree
## Days until harvest and the fruit autumns an orchard has left (FieldForecast).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_field_forecast.gd

const DAY := 24.0
const YEAR := 12 * DAY
const SPRING := 2.0
const AUTUMN := 6 * DAY + 2.0

var _failures: int = 0
var _wheat: CropDef = load("res://data/crops/wheat.tres")
var _apple: CropDef = load("res://data/crops/apple.tres")
var _farm: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _orchard: BuildingDef = load("res://data/buildings/orchard.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	_test_days_until_harvest()
	_test_winter()
	_test_bees_after_winter()
	_test_orchard()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A grass map with one building at (2, 2) and two field tiles at (6, 2) and (7, 2).
func _make(type: BuildingDef) -> Array:
	var state := GameState.new(MapData.new(30, 20))
	state.clock = GameClock.new(_clock_def)
	var building := state.add_building(type, Vector2i(2, 2))
	state.execute(PlaceFieldCommand.new(building, Rect2i(6, 2, 2, 1)))
	return [state, building]


func _plant(state: GameState, cell: Vector2i, crop: CropDef) -> void:
	state.fields.plow(cell)
	state.fields.plant(cell, crop)


func _text(state: GameState, building: PlacedBuilding) -> String:
	return "\n".join(FieldForecast.lines(state, building))


func _test_days_until_harvest() -> void:
	var made := _make(_farm)
	var state: GameState = made[0]
	var building: PlacedBuilding = made[1]
	var cell := Vector2i(6, 2)
	state.clock.total_hours = SPRING
	_check(_text(state, building) == "Nothing is growing yet.", "bare fields")
	_plant(state, cell, _wheat)
	var hours := FieldForecast.hours_until_ripe(state, cell)
	_check(is_equal_approx(hours, 48.0), "wheat takes 48 hours in spring, got %f" % hours)
	_check(_text(state, building) == "Next harvest in about 2 days.", "two days: " + _text(state, building))
	# One day of spring left (speed 1.0), the rest at summer speed (1.2).
	state.clock.total_hours = 2 * DAY
	hours = FieldForecast.hours_until_ripe(state, cell)
	_check(is_equal_approx(hours, DAY + DAY / 1.2), "summer is faster, got %f" % hours)
	# The forecast matches what the fields really do.
	var seconds := hours * _clock_def.seconds_per_game_hour
	var step := 1.0
	while state.fields.crop_state(cell) != FieldService.CropState.RIPE and step < seconds * 2:
		state.clock.total_hours += 1.0 / _clock_def.seconds_per_game_hour
		state.fields.tick(1.0)
		step += 1.0
	_check(absf(step - seconds) < 3.0, "ripe when foretold: %f against %f" % [step, seconds])
	_check(_text(state, building) == "1 tile ripe now.", "ripe: " + _text(state, building))


func _test_winter() -> void:
	var made := _make(_farm)
	var state: GameState = made[0]
	state.clock.total_hours = 9 * DAY - 2.0
	_plant(state, Vector2i(6, 2), _wheat)
	_check(_text(state, made[1]) == "1 tile will not ripen in time.", "winter: " + _text(state, made[1]))


## Turnips live through winter, and the bees that rest then help again in spring.
func _test_bees_after_winter() -> void:
	var made := _make(_farm)
	var state: GameState = made[0]
	var cell := Vector2i(6, 2)
	state.clock.total_hours = 9 * DAY + 12.0
	_plant(state, cell, load("res://data/crops/turnip.tres"))
	var alone := FieldForecast.hours_until_ripe(state, cell)
	var apiary := state.add_building(load("res://data/buildings/apiary.tres"), Vector2i(7, 4))
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	var worker := system.spawn_worker_at(load("res://data/units/worker.tres"), apiary.entrance_cell())
	state.execute(AssignWorkerCommand.new(worker, apiary))
	_check(not state.assigned_workers(apiary).is_empty(), "the apiary has a keeper")
	var helped := FieldForecast.hours_until_ripe(state, cell)
	_check(helped < alone, "bees shorten a winter forecast: %f against %f" % [helped, alone])


func _test_orchard() -> void:
	var made := _make(_orchard)
	var state: GameState = made[0]
	var building: PlacedBuilding = made[1]
	var fields := state.fields
	var cell := Vector2i(6, 2)
	state.clock.total_hours = SPRING
	fields.tick(0.1)
	_check(_text(state, building) == "No trees planted yet.", "empty orchard")
	_plant(state, cell, _apple)
	_check(_text(state, building) == "1 tree still young, first fruit in 3 autumns.\nFruit autumns left: 10.",
			"new tree: " + _text(state, building))
	for year in 3:
		state.clock.total_hours = year * YEAR + AUTUMN
		fields.tick(0.1)
		if year < 2:
			state.clock.total_hours += 3 * DAY
			fields.tick(0.1)
	_check(_text(state, building) == "Fruit ripe on 1 tree.\nFruit autumns left after this: 9.",
			"first fruit: " + _text(state, building))
	fields.import_ages([[6, 2, 12]])
	_check(_text(state, building).ends_with("This is the last fruit of these trees."),
			"old tree: " + _text(state, building))


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failures += 1
		print("FAILED: ", what)
