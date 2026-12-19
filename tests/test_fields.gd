extends SceneTree
## Farm fields: placement rules, the FIELD tile (walkable, 0.9 speed), the crop cycle
## (plow, plant, grow, ripe, harvest), season growth and winter death, removing fields,
## demolishing the farmhouse, claims, find_nearest and the export/import round trip.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_fields.gd

var _failures: int = 0
var _farm: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _wheat: CropDef = load("res://data/crops/wheat.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	_test_tile_definition()
	_test_placement_rules()
	_test_limits_and_commands()
	_test_cycle()
	_test_seasons()
	_test_remove_command()
	_test_demolish_farm()
	_test_claims()
	_test_find_nearest()
	_test_export_import()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## 40x30 grass map, farmhouse at (10, 10): tiles x 10-11, y 10-11, door tile (10, 12).
func _make() -> Array:
	var state := GameState.new(MapData.new(40, 30))
	state.clock = GameClock.new(_clock_def)
	var service := PathfindingService.new(state, _terrain)
	var farm := state.add_building(_farm, Vector2i(10, 10))
	return [state, service, farm]


func _test_tile_definition() -> void:
	var def := _terrain.find(MapData.Tile.FIELD)
	_check(def != null and def.walkable, "FIELD terrain exists and is walkable")
	_check(def != null and is_equal_approx(def.speed_multiplier, 0.9), "FIELD speed is 0.9")
	var made := _make()
	var state: GameState = made[0]
	var service: PathfindingService = made[1]
	state.set_tile(Vector2i(15, 15), MapData.Tile.FIELD)
	_check(service.is_walkable(Vector2i(15, 15)), "pathfinding walks over a field tile")
	_check(is_equal_approx(service.speed_factor(Vector2i(15, 15)), 0.9), "speed_factor of a field is 0.9")


func _test_placement_rules() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	var fields := state.fields
	state.set_tile(Vector2i(14, 10), MapData.Tile.TREE)
	state.set_tile(Vector2i(15, 10), MapData.Tile.STUMP)
	state.add_road(_road, Vector2i(16, 10))
	state.add_building(_woodcutter, Vector2i(18, 10))
	_check(fields.can_add_cell(farm, Vector2i(13, 10)), "grass can become a field")
	_check(fields.can_add_cell(farm, Vector2i(15, 10)), "a stump can become a field")
	_check(not fields.can_add_cell(farm, Vector2i(14, 10)), "a tree tile cannot")
	_check(not fields.can_add_cell(farm, Vector2i(16, 10)), "a road tile cannot")
	_check(not fields.can_add_cell(farm, Vector2i(18, 10)), "a building tile cannot")
	_check(not fields.can_add_cell(farm, Vector2i(10, 12)), "an entrance tile cannot")
	_check(not fields.can_add_cell(farm, Vector2i(10, 10)), "the farmhouse's own tile cannot")
	_check(not fields.can_add_cell(farm, Vector2i(30, 25)), "a tile out of reach cannot")
	_check(not fields.can_add_cell(farm, Vector2i(-1, 5)), "a tile off the map cannot")
	var rect := Rect2i(13, 13, 3, 2)
	var cells := fields.cells_to_add(farm, rect)
	_check(cells.size() == 6, "cells_to_add lists the 6 free tiles (%d)" % cells.size())
	fields.add_cells(farm, cells)
	_check(fields.is_field(Vector2i(13, 13)) and fields.owner_of(Vector2i(13, 13)) == farm, "tiles are fields of the farm")
	_check(state.map.get_tile(13, 13) == MapData.Tile.FIELD, "the map tile became FIELD")
	_check(fields.crop_state(Vector2i(13, 13)) == FieldService.CropState.UNPLOWED, "a new field is unplowed")
	_check(not fields.can_add_cell(farm, Vector2i(13, 13)), "a field tile cannot be added twice")
	var other := state.add_building(_farm, Vector2i(20, 20))
	_check(not fields.can_add_cell(other, Vector2i(13, 13)), "another farm's field is skipped")
	_check(fields.cells_of(other).is_empty(), "the other farm owns nothing")


func _test_limits_and_commands() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	var command := PlaceFieldCommand.new(farm, Rect2i(13, 13, 3, 2))
	_check(state.execute(command), "PlaceFieldCommand works")
	_check(command.added.size() == 6, "added holds the 6 tiles")
	_check(not state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 3, 2))), "a rectangle with no free tile is refused")
	_check(not state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 0, 0))), "an empty rectangle is refused")
	_check(not state.execute(PlaceFieldCommand.new(farm, Rect2i(5, 5, 20, 20))), "a rectangle out of reach is refused")
	# 24 tiles max: 6 owned, 18 more fit, 19 do not.
	_check(not state.execute(PlaceFieldCommand.new(farm, Rect2i(12, 15, 6, 4))), "more than max_field_tiles (in reach) is refused")
	_check(state.fields.cells_of(farm).size() == 6, "a refused command changes nothing")
	_check(state.execute(PlaceFieldCommand.new(farm, Rect2i(12, 15, 6, 3))), "18 more tiles fit exactly")
	_check(state.fields.cells_of(farm).size() == 24, "the farm owns 24 tiles")
	var wood := state.add_building(_woodcutter, Vector2i(2, 2))
	_check(not state.execute(PlaceFieldCommand.new(wood, Rect2i(5, 5, 2, 2))), "a building that is not a farm is refused")
	var site := state.add_construction_site(_farm, Vector2i(25, 5))
	_check(not state.execute(PlaceFieldCommand.new(site, Rect2i(27, 8, 2, 2))), "a construction site is refused")
	var fresh := _make()
	var counter := [0]
	fresh[0].fields.field_changed.connect(func(_b: PlacedBuilding) -> void: counter[0] += 1)
	fresh[0].execute(PlaceFieldCommand.new(fresh[2], Rect2i(13, 13, 2, 2)))
	_check(counter[0] == 1, "field_changed is sent once")


func _test_cycle() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	var fields := state.fields
	var cell := Vector2i(13, 13)
	state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 1, 1)))
	var seen := [0]
	fields.crop_changed.connect(func(_c: Vector2i) -> void: seen[0] += 1)
	_check(not fields.plant(cell, _wheat), "an unplowed tile cannot be planted")
	_check(fields.harvest(cell) == 0, "an unplowed tile gives no harvest")
	_check(fields.plow(cell) and fields.crop_state(cell) == FieldService.CropState.PLOWED, "plow -> PLOWED")
	_check(not fields.plow(cell), "a plowed tile cannot be plowed again")
	_check(fields.plant(cell, _wheat) and fields.crop_state(cell) == FieldService.CropState.GROWING, "plant -> GROWING")
	_check(fields.crop_of(cell) == _wheat and fields.growth(cell) == 0.0, "crop set, growth 0")
	var per_hour := _clock_def.seconds_per_game_hour
	fields.tick(_wheat.grow_game_hours * per_hour * 0.5)   # spring: multiplier 1.0
	_check(is_equal_approx(fields.growth(cell), 0.5), "half the time = growth 0.5 (%.2f)" % fields.growth(cell))
	_check(seen[0] >= 3, "crop_changed was sent while growing (%d)" % seen[0])
	_check(fields.harvest(cell) == 0, "a growing crop cannot be harvested")
	fields.tick(_wheat.grow_game_hours * per_hour * 0.6)
	_check(fields.crop_state(cell) == FieldService.CropState.RIPE and fields.growth(cell) == 1.0, "growth reaches 1 -> RIPE")
	var amount := fields.harvest(cell)
	_check(amount == _wheat.yield_per_tile, "harvest gives yield_per_tile (%d)" % amount)
	_check(fields.crop_state(cell) == FieldService.CropState.UNPLOWED and fields.crop_of(cell) == null, "after harvest: UNPLOWED, no crop")
	_check(state.map.get_tile(13, 13) == MapData.Tile.FIELD, "the tile stays a field")


func _test_seasons() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	var fields := state.fields
	var hours_per_day := _clock_def.hours_per_day
	state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 2, 1)))
	var a := Vector2i(13, 13)
	var b := Vector2i(14, 13)
	for cell in [a, b]:
		fields.plow(cell)
		fields.plant(cell, _wheat)
	# Day 1 starts at hour 6 in spring; hour 0 + 3 days = summer.
	state.clock.total_hours = 3 * hours_per_day
	var summer := state.clock.growth_multiplier()
	_check(summer > 1.0, "summer grows faster (%.2f)" % summer)
	fields.tick(10.0)
	var expected := 10.0 / (_wheat.grow_game_hours * _clock_def.seconds_per_game_hour) * summer
	_check(is_equal_approx(fields.growth(a), expected), "growth = time x season multiplier (%.4f vs %.4f)" % [fields.growth(a), expected])
	# Winter: no growth, then crops die.
	var winter_hours := 9 * hours_per_day
	state.clock.total_hours = winter_hours
	_check(is_equal_approx(state.clock.growth_multiplier(), 0.0), "winter multiplier is 0")
	_check(_wheat.dies_in_season(state.clock.season()), "wheat dies in winter")
	fields.tick(10.0)
	_check(fields.crop_state(a) == FieldService.CropState.UNPLOWED and fields.crop_of(a) == null, "a growing crop dies in winter")
	# A ripe crop dies too.
	state.clock.total_hours = 0
	fields.plow(a)
	fields.plant(a, _wheat)
	fields.tick(_wheat.grow_game_hours * _clock_def.seconds_per_game_hour * 1.1)
	_check(fields.crop_state(a) == FieldService.CropState.RIPE, "ripe in spring")
	state.clock.total_hours = winter_hours
	fields.tick(0.1)
	_check(fields.crop_state(a) == FieldService.CropState.UNPLOWED, "a ripe crop dies in winter too")


func _test_remove_command() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 3, 3)))
	var cell := Vector2i(13, 13)
	state.fields.plow(cell)
	var worker := Worker.new(_unit, null, cell)
	state.fields.reserve(cell, worker)
	_check(not state.execute(RemoveFieldCommand.new(farm, Rect2i(20, 20, 2, 2))), "removing where there are no fields is refused")
	var command := RemoveFieldCommand.new(farm, Rect2i(13, 13, 2, 2))
	_check(state.execute(command), "RemoveFieldCommand works")
	_check(command.removed.size() == 4, "removed holds 4 tiles (%d)" % command.removed.size())
	_check(not state.fields.is_field(cell) and state.map.get_tile(13, 13) == MapData.Tile.GRASS, "the tile is grass again")
	_check(state.fields.reserved_by(cell) == null, "the claim is gone")
	_check(state.fields.cells_of(farm).size() == 5, "5 tiles are left")


func _test_demolish_farm() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 3, 2)))
	state.fields.plow(Vector2i(13, 13))
	state.remove_building(farm)
	_check(state.fields.cells_of(farm).is_empty() and not state.fields.is_field(Vector2i(13, 13)), "demolishing the farmhouse removes its fields")
	_check(state.map.get_tile(13, 13) == MapData.Tile.GRASS and state.map.get_tile(15, 14) == MapData.Tile.GRASS, "the tiles are grass again")


func _test_claims() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 2, 1)))
	var cell := Vector2i(13, 13)
	var worker := Worker.new(_unit, null, cell)
	state.fields.reserve(cell, worker)
	_check(state.fields.reserved_by(cell) == worker, "reserved_by names the worker")
	state.fields.release_stale()
	_check(state.fields.reserved_by(cell) == null, "a claim by a worker with no workplace is stale")
	state.fields.reserve(cell, worker)
	state.execute(AssignWorkerCommand.new(worker, farm))
	state.fields.release_stale()
	_check(state.fields.reserved_by(cell) == worker, "a claim by an assigned worker stays")
	state.execute(UnassignWorkerCommand.new(worker))
	state.fields.release_stale()
	_check(state.fields.reserved_by(cell) == null, "unassigning makes the claim stale")
	state.fields.reserve(cell, worker)
	state.fields.release(cell)
	_check(state.fields.reserved_by(cell) == null, "release drops the claim")


func _test_find_nearest() -> void:
	var made := _make()
	var state: GameState = made[0]
	var service: PathfindingService = made[1]
	var farm: PlacedBuilding = made[2]
	var fields := state.fields
	state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 4, 1)))
	var near := Vector2i(13, 13)
	var far := Vector2i(16, 13)
	var from := Vector2i(10, 13)
	var found := fields.find_nearest(farm, from, FieldService.CropState.UNPLOWED, service)
	_check(found.get("cell") == near, "the nearest unplowed tile is found")
	var path: Array[Vector2i] = found.get("path", [])
	_check(not path.is_empty() and path[-1] == near and path[0] == from, "the path runs from the start to the tile")
	fields.reserve(near, Worker.new(_unit, null, from))
	found = fields.find_nearest(farm, from, FieldService.CropState.UNPLOWED, service)
	_check(found.get("cell") == Vector2i(14, 13), "a claimed tile is skipped")
	_check(fields.find_nearest(farm, from, FieldService.CropState.RIPE, service).is_empty(), "no ripe tile = {}")
	fields.plow(far)
	found = fields.find_nearest(farm, from, FieldService.CropState.PLOWED, service)
	_check(found.get("cell") == far, "finds a plowed tile")
	found = fields.find_nearest(farm, far, FieldService.CropState.PLOWED, service)
	_check(found.get("path", []).size() == 1, "standing on the tile gives a path of one")
	var other := state.add_building(_farm, Vector2i(20, 20))
	_check(fields.find_nearest(other, from, FieldService.CropState.PLOWED, service).is_empty(), "another farm's fields are not used")


func _test_export_import() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	var fields := state.fields
	state.execute(PlaceFieldCommand.new(farm, Rect2i(13, 13, 4, 1)))
	fields.plow(Vector2i(14, 13))
	fields.plow(Vector2i(15, 13))
	fields.plant(Vector2i(15, 13), _wheat)
	fields.tick(_wheat.grow_game_hours * _clock_def.seconds_per_game_hour * 0.3)
	fields.plow(Vector2i(16, 13))
	fields.plant(Vector2i(16, 13), _wheat)
	fields.tick(_wheat.grow_game_hours * _clock_def.seconds_per_game_hour * 0.8)
	var entries := fields.export_entries(state.buildings)
	_check(entries.size() == 4, "4 entries exported")
	var text := JSON.stringify(entries)
	var parsed: Array = JSON.parse_string(text)
	var copy := _make()
	var state2: GameState = copy[0]
	var finder := func(id: StringName) -> CropDef: return _wheat if id == &"wheat" else null
	state2.fields.import_entries(parsed, state2.buildings, finder)
	_check(state2.fields.cells_of(copy[2]).size() == 4, "4 tiles imported")
	_check(state2.map.get_tile(13, 13) == MapData.Tile.FIELD, "imported tiles are FIELD")
	_check(state2.fields.crop_state(Vector2i(14, 13)) == FieldService.CropState.PLOWED, "PLOWED restored")
	_check(state2.fields.crop_state(Vector2i(15, 13)) == FieldService.CropState.RIPE, "RIPE restored")
	_check(state2.fields.crop_of(Vector2i(15, 13)) == _wheat, "crop restored")
	_check(is_equal_approx(state2.fields.growth(Vector2i(15, 13)), fields.growth(Vector2i(15, 13))), "growth restored")
	_check(state2.fields.crop_state(Vector2i(13, 13)) == FieldService.CropState.UNPLOWED, "UNPLOWED restored")
	var bad := [[1, 1, 99, 0, "", 0.0]]
	state2.fields.import_entries(bad, state2.buildings, finder)
	_check(not state2.fields.is_field(Vector2i(1, 1)), "an entry with a bad building index is skipped")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
