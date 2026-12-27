extends SceneTree
## Blight, dry summers with ditches, manure and grazing meadows (stage 8, fields).

const HOUR_SECONDS := 10.0

var _failures := 0
var _wheat: CropDef = load("res://data/crops/wheat.tres")
var _turnip: CropDef = load("res://data/crops/turnip.tres")
var _state: GameState
var _system: WorkerSystem
var _farm: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_blight()
	_test_farmer_cuts_blight()
	_test_dry_summer()
	_test_manure()
	_test_meadow()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> void:
	_state = GameState.new(MapData.new(30, 20))
	_state.clock = GameClock.new(load("res://data/game_clock.tres"))
	_system = WorkerSystem.new(_state, PathfindingService.new(_state, load("res://data/terrain_catalog.tres")))
	_farm = _state.add_building(load("res://data/buildings/farmhouse.tres"), Vector2i(2, 2))
	_state.execute(PlaceFieldCommand.new(_farm, Rect2i(6, 2, 5, 2)))


func _sow(cell: Vector2i, crop: CropDef) -> void:
	_state.fields.plow(cell)
	_state.fields.plant(cell, crop)


## Jumps to the first day of a season in a year (1 = the first), at its first hour.
func _go_to(season: StringName, year: int) -> void:
	var seasons := _state.clock.seasons
	for day in range(1, seasons.catalog.days_per_year() * year + 1):
		var hours := (day - 1) * 24.0 + 1.0
		if seasons.year_at(hours) == year and seasons.season_at(hours).id == season:
			_state.clock.total_hours = hours
			return
	_check(false, "found %s of year %d" % [season, year])


func _next_day() -> void:
	_state.clock.total_hours += 24.0
	_state.fields.tick(0.001)


func _test_blight() -> void:
	_make_world()
	var fields := _state.fields
	fields.blight = fields.blight.duplicate()
	fields.blight.chance_per_day = 1.0
	fields.blight.spread_chance = 1.0
	for x in range(6, 11):
		_sow(Vector2i(x, 2), _wheat)
		_sow(Vector2i(x, 3), _turnip)
	_go_to(&"spring", 1)
	fields.tick(0.001)
	_next_day()
	_check(fields.blighted_count() == 0, "no blight in the first year")
	_go_to(&"spring", 2)
	_next_day()
	_check(fields.blighted_count() >= 1, "blight starts in year two")
	var sick: Vector2i
	for x in range(6, 11):
		for y in [2, 3]:
			if fields.crop_state(Vector2i(x, y)) == FieldService.CropState.BLIGHTED:
				sick = Vector2i(x, y)
	var crop := fields.crop_of(sick)
	var row := sick.y
	var other_row := 3 if row == 2 else 2
	fields.blight.chance_per_day = 0.0
	_next_day()
	_check(fields.crop_state(sick) == FieldService.CropState.UNPLOWED, "the sick tile is lost")
	_check(fields.blighted_count() >= 1, "it spread to the same crop (%s)" % crop.id)
	for x in range(6, 11):
		_check(fields.crop_state(Vector2i(x, other_row)) != FieldService.CropState.BLIGHTED, "not to the other crop")


func _test_farmer_cuts_blight() -> void:
	_make_world()
	var cell := Vector2i(6, 2)
	_sow(cell, _wheat)
	_check(_state.fields.infect(cell), "a growing tile can be sick")
	var worker := _system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(5, 8))
	_state.execute(AssignWorkerCommand.new(worker, _farm))
	TestHelpers.run_until(_system, func() -> bool:
		return _state.fields.crop_state(cell) != FieldService.CropState.BLIGHTED, 60.0)
	_check(_state.fields.crop_state(cell) != FieldService.CropState.BLIGHTED, "the farmer cuts it out")


func _test_dry_summer() -> void:
	_make_world()
	var fields := _state.fields
	fields.drought.def = fields.drought.def.duplicate()
	fields.drought.def.chance = 1.0
	_state.rules.weather = null
	var cell := Vector2i(10, 2)
	_go_to(&"summer", 1)
	_check(not fields.drought.is_dry_now(), "the first summer is never dry")
	_go_to(&"summer", 2)
	_check(fields.drought.is_thirsty(cell), "a field away from water is thirsty")
	_check(fields.drought.growth_factor(cell) < 1.0, "and grows slowly")
	for y in range(2, 12):
		_state.map.set_tile(20, y, MapData.Tile.WATER)
	var ditch: RoadDef = load("res://data/roads/ditch.tres")
	for x in range(12, 19):
		_state.add_road(ditch, Vector2i(x, 4))
	_check(fields.drought.is_thirsty(cell), "a ditch not joined to water is empty")
	_state.add_road(ditch, Vector2i(19, 4))
	_check(not fields.drought.is_thirsty(cell), "joined to water, it waters the field")
	_state.remove_road(Vector2i(19, 4))
	_check(fields.drought.is_thirsty(cell), "and cutting it dries the field again")


func _test_manure() -> void:
	_make_world()
	var fields := _state.fields
	var manure := fields.soil.manure
	var cell := Vector2i(6, 2)
	var store := _state.add_building(load("res://data/buildings/storehouse.tres"), Vector2i(12, 8))
	for i in 3:
		_sow(cell, _wheat)
		fields.tick(_wheat.grow_game_hours * HOUR_SECONDS + 1.0)
		fields.harvest(cell)
	_check(fields.is_tired(cell), "the tile is tired")
	var steps := fields.tiredness(cell)
	store.storage.deposit(manure, 1)
	fields.plow(cell)
	_check(fields.tiredness(cell) == steps - fields.soil.manure_recovery, "plowing spreads manure")
	_check(store.storage.get_amount(manure) == 0, "and uses one load")


func _test_meadow() -> void:
	_make_world()
	var wheat: ResourceDef = load("res://data/resources/wheat.tres")
	var pen := _state.add_building(load("res://data/buildings/sheep_pen.tres"), Vector2i(4, 10))
	_go_to(&"spring", 1)
	pen.storage.deposit(wheat, 10)
	_state.add_building(load("res://data/buildings/meadow.tres"), Vector2i(8, 10))
	_system.herds.new_day()
	_check(pen.storage.available_to_take(wheat) == 10, "sheep graze instead of eating wheat")
	_check(pen.storage.available_to_take(_state.fields.soil.manure) >= 1, "and leave manure")
	_go_to(&"winter", 1)
	_system.herds.new_day()
	_check(pen.storage.available_to_take(wheat) < 10, "in winter they eat wheat")


func _test_save() -> void:
	_make_world()
	var cell := Vector2i(6, 2)
	_sow(cell, _wheat)
	_state.fields.infect(cell)
	var saved: Variant = JSON.parse_string(JSON.stringify(SaveFieldSerializer.write(_state)))
	var fields := FieldService.new(_state)
	fields.import_entries(saved, _state.buildings, func(_id: StringName) -> CropDef: return _wheat)
	_check(fields.crop_state(cell) == FieldService.CropState.BLIGHTED, "a sick tile survives saving")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)
