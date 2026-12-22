extends SceneTree
## Where the stage 9 parts meet: bees give apple trees more fruit, and orchard land never tires.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_stage9_mix.gd

const DAY := 24.0
const YEAR := 12 * DAY
const SUMMER := 3 * DAY + 2.0
const AUTUMN := 6 * DAY + 2.0

var _failures: int = 0
var _apple: CropDef = load("res://data/crops/apple.tres")
var _wheat: CropDef = load("res://data/crops/wheat.tres")
var _orchard: BuildingDef = load("res://data/buildings/orchard.tres")
var _apiary: BuildingDef = load("res://data/buildings/apiary.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_bees_give_more_fruit()
	_test_orchard_land_never_tires()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A grass map with an orchard at (2, 2) and two field tiles: one by (6, 2), one far from it.
func _make() -> Array:
	var state := GameState.new(MapData.new(40, 20))
	state.clock = GameClock.new(_clock_def)
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var orchard := state.add_building(_orchard, Vector2i(2, 2))
	state.execute(PlaceFieldCommand.new(orchard, Rect2i(6, 2, 2, 1)))
	return [state, system, orchard]


func _go_to(state: GameState, year: int, hour: float) -> void:
	state.clock.total_hours = year * YEAR + hour
	state.fields.tick(0.1)


func _grow_to_fruit(state: GameState, cell: Vector2i) -> void:
	state.fields.tick(0.1)
	state.fields.plow(cell)
	state.fields.plant(cell, _apple)
	for year in 3:
		_go_to(state, year, SUMMER)
		_go_to(state, year, AUTUMN)


func _test_bees_give_more_fruit() -> void:
	var made := _make()
	var state: GameState = made[0]
	var system: WorkerSystem = made[1]
	var cell := Vector2i(6, 2)
	_grow_to_fruit(state, cell)
	_check(state.fields.yield_for(cell, _apple) == _apple.yield_per_tile, "no bees, the usual fruit")
	var hives := state.add_building(_apiary, Vector2i(8, 4))
	_check(state.fields.yield_for(cell, _apple) == _apple.yield_per_tile, "an empty apiary helps nothing")
	var keeper := system.spawn_worker_at(_unit, hives.entrance_cell())
	_check(state.execute(AssignWorkerCommand.new(keeper, hives)), "a beekeeper is assigned")
	var more := roundi(_apple.yield_per_tile * (1.0 + _apiary.field_fruit_bonus))
	_check(more > _apple.yield_per_tile, "the bonus adds at least one apple")
	_check(state.fields.harvest(cell) == more, "bees give %d apples" % more)


func _test_orchard_land_never_tires() -> void:
	var made := _make()
	var state: GameState = made[0]
	var orchard: PlacedBuilding = made[2]
	var cell := Vector2i(6, 2)
	_grow_to_fruit(state, cell)
	for year in range(3, 9):
		state.fields.harvest(cell)
		_go_to(state, year, SUMMER)
		_go_to(state, year, AUTUMN)
	_check(state.fields.tiredness(cell) == 0, "picking apples does not tire the ground")
	_check(not state.execute(SetCropCommand.new(orchard, null)), "an orchard has no fields to rest")
	# Ground already tired by wheat recovers under an orchard.
	var other := Vector2i(7, 2)
	state.fields.import_soil([[other.x, other.y, String(_wheat.id), 3]])
	state.fields.plow(other)
	state.fields.plant(other, _apple)
	_go_to(state, 10, AUTUMN)
	_check(state.fields.tiredness(other) == 0, "tired ground recovers under fruit trees")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
