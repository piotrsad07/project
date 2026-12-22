extends SceneTree
## Orchards: apple trees are planted once, wait two autumns, fruit every autumn from the third one
## for ten seasons and then die. Picking, losing fruit in winter, the farmer's work, saving ages,
## and the Orchard building's definitions.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_orchard.gd

const DAY := 24.0
const YEAR := 12 * DAY
const SUMMER := 3 * DAY + 2.0
const AUTUMN := 6 * DAY + 2.0
const WINTER := 9 * DAY + 2.0

var _failures: int = 0
var _apple: CropDef = load("res://data/crops/apple.tres")
var _orchard: BuildingDef = load("res://data/buildings/orchard.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_definitions()
	_test_waits_then_fruits()
	_test_picking_and_winter()
	_test_dies_of_old_age()
	_test_farmer()
	_test_saving()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A grass map with an orchard at (2, 2) and two field tiles at (6, 2) and (7, 2).
func _make() -> Array:
	var state := GameState.new(MapData.new(30, 20))
	state.clock = GameClock.new(_clock_def)
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var building := state.add_building(_orchard, Vector2i(2, 2))
	state.execute(PlaceFieldCommand.new(building, Rect2i(6, 2, 2, 1)))
	return [state, system, building]


func _plant(state: GameState, cell: Vector2i) -> void:
	state.fields.plow(cell)
	state.fields.plant(cell, _apple)


## Moves the clock to this hour of this year (year 0 = the first) and lets the fields notice.
func _go_to(state: GameState, year: int, hour: float) -> void:
	state.clock.total_hours = year * YEAR + hour
	state.fields.tick(0.1)


func _test_definitions() -> void:
	var buildings: BuildingCatalog = load("res://data/building_catalog.tres")
	var resources: ResourceCatalog = load("res://data/resource_catalog.tres")
	var crops: CropCatalog = load("res://data/crop_catalog.tres")
	_check(buildings.buildings.has(_orchard), "the orchard can be built")
	_check(crops.find(&"apple") == _apple, "apple trees are in the crop catalog")
	_check(resources.resources.has(_apple.yields), "apples are in the resource catalog")
	_check(_apple.yields.food_value > 0.0, "apples can be eaten raw")
	_check(_apple.is_tree() and _apple.barren_seasons == 2 and _apple.bearing_seasons == 10, "two barren, ten bearing autumns")
	for path in ["res://data/buildings/storehouse.tres", "res://data/buildings/large_storehouse.tres"]:
		var store: BuildingDef = load(path)
		_check(store.storage.get(_apple.yields, 0) > 0, "%s takes apples" % store.display_name)


func _test_waits_then_fruits() -> void:
	var state: GameState = _make()[0]
	var cell := Vector2i(6, 2)
	var fields := state.fields
	fields.tick(0.1)
	_plant(state, cell)
	for year in 2:
		_go_to(state, year, AUTUMN)
		_check(fields.crop_state(cell) == FieldService.CropState.GROWING, "autumn %d: no fruit yet" % (year + 1))
		fields.tick(1000.0)
		_check(fields.crop_state(cell) == FieldService.CropState.GROWING, "hours alone ripen nothing")
		_go_to(state, year, WINTER)
		_check(fields.crop_of(cell) == _apple, "the young tree survives winter %d" % (year + 1))
		_go_to(state, year + 1, SUMMER)
	_go_to(state, 2, AUTUMN)
	_check(fields.crop_state(cell) == FieldService.CropState.RIPE, "the third autumn gives fruit")
	_check(fields.tree_age(cell) == 3, "the tree has seen three autumns (%d)" % fields.tree_age(cell))


func _test_picking_and_winter() -> void:
	var state: GameState = _make()[0]
	var picked := Vector2i(6, 2)
	var left := Vector2i(7, 2)
	var fields := state.fields
	fields.tick(0.1)
	_plant(state, picked)
	_plant(state, left)
	for year in 3:
		_go_to(state, year, SUMMER)
		_go_to(state, year, AUTUMN)
	_check(fields.harvest(picked) == _apple.yield_per_tile, "picking gives the yield")
	_check(fields.crop_of(picked) == _apple and fields.crop_state(picked) == FieldService.CropState.GROWING, "the tree stays after picking")
	_go_to(state, 2, WINTER)
	_check(fields.crop_of(left) == _apple and fields.crop_state(left) == FieldService.CropState.GROWING, "unpicked fruit is lost, the tree stays")
	_go_to(state, 3, AUTUMN)
	_check(fields.crop_state(picked) == FieldService.CropState.RIPE, "it fruits again next autumn")


func _test_dies_of_old_age() -> void:
	var state: GameState = _make()[0]
	var picked := Vector2i(6, 2)
	var left := Vector2i(7, 2)
	var fields := state.fields
	fields.tick(0.1)
	_plant(state, picked)
	_plant(state, left)
	var harvests := 0
	for year in 12:
		_go_to(state, year, SUMMER)
		_go_to(state, year, AUTUMN)
		if fields.harvest(picked) > 0:
			harvests += 1
		if year < 11:
			_go_to(state, year, WINTER)
	_check(harvests == 10, "ten harvests in a tree's life (%d)" % harvests)
	_check(fields.crop_of(picked) == null and fields.crop_state(picked) == FieldService.CropState.UNPLOWED, "the old tree dies when picked for the last time")
	_go_to(state, 11, WINTER)
	_check(fields.crop_of(left) == null, "and the unpicked one dies after its last autumn")
	_plant(state, picked)
	_check(fields.tree_age(picked) == 0, "a replanted tree starts young")


func _test_farmer() -> void:
	var made := _make()
	var state: GameState = made[0]
	var system: WorkerSystem = made[1]
	var building: PlacedBuilding = made[2]
	var farmer := system.spawn_worker_at(_unit, building.entrance_cell())
	state.execute(AssignWorkerCommand.new(farmer, building))
	var cell := Vector2i(6, 2)
	var all_planted := func() -> bool:
		return state.fields.crop_of(cell) != null and state.fields.crop_of(Vector2i(7, 2)) != null \
				and building.status != ""
	TestHelpers.run_until(system, all_planted, 60.0)
	_check(state.fields.crop_of(cell) == _apple, "the farmer plows and plants apple trees")
	_check(building.status == "Trees are growing", "then says the trees are growing (%s)" % building.status)
	for year in 3:
		_go_to(state, year, SUMMER)
		_go_to(state, year, AUTUMN)
	var apples := _apple.yields
	TestHelpers.run_until(system, func() -> bool: return building.storage.get_amount(apples) >= _apple.yield_per_tile, 60.0)
	_check(building.storage.get_amount(apples) >= _apple.yield_per_tile, "the farmer picks the apples (%d)" % building.storage.get_amount(apples))


func _test_saving() -> void:
	var made := _make()
	var state: GameState = made[0]
	var cell := Vector2i(6, 2)
	state.fields.tick(0.1)
	_plant(state, cell)
	for year in 2:
		_go_to(state, year, SUMMER)
		_go_to(state, year, AUTUMN)
	var entries := SaveFieldSerializer.write(state)
	var ages := SaveFieldSerializer.write_ages(state)
	_check(SaveValidator.is_well_formed({"fields": entries, "orchards": ages}), "the save is well formed")
	var loaded := GameState.new(MapData.new(30, 20))
	loaded.clock = GameClock.new(_clock_def)
	loaded.clock.total_hours = state.clock.total_hours
	loaded.add_building(_orchard, Vector2i(2, 2))
	var ctx := SaveContext.new()
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	SaveFieldSerializer.apply(JSON.parse_string(JSON.stringify(entries)), JSON.parse_string(JSON.stringify(ages)), loaded, ctx)
	_check(loaded.fields.tree_age(cell) == 2, "the tree keeps its age (%d)" % loaded.fields.tree_age(cell))
	_go_to(loaded, 1, AUTUMN)
	_check(loaded.fields.tree_age(cell) == 2, "loading does not count the autumn twice")
	_go_to(loaded, 2, SUMMER)
	_go_to(loaded, 2, AUTUMN)
	_check(loaded.fields.crop_state(cell) == FieldService.CropState.RIPE, "and fruits in its third autumn")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
