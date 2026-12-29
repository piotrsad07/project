extends SceneTree
## Turnips, the second crop, picked per farmhouse: the data, SetCropCommand, the panel button,
## farmers sowing and harvesting both crops without mixing a load, winter, hauling and saving.
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_second_crop.gd

var _failures: int = 0
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _wheat: CropDef = load("res://data/crops/wheat.tres")
var _turnip: CropDef = load("res://data/crops/turnip.tres")
var _winter: SeasonDef = load("res://data/seasons/winter.tres")
var _autumn: SeasonDef = load("res://data/seasons/autumn.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_data()
	_test_command()
	_test_farming()
	_test_save()
	await _test_panel()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + message)


## 40x40 grass, a farmhouse at (10, 10).
func _make() -> Array:
	var state := GameState.new(MapData.new(40, 40))
	state.clock = GameClock.new(_clock_def)
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var farm := state.add_building(_farmhouse, Vector2i(10, 10))
	return [state, system, farm]


func _test_data() -> void:
	var catalog: CropCatalog = load("res://data/crop_catalog.tres")
	var resources: ResourceCatalog = load("res://data/resource_catalog.tres")
	_check(catalog.find(&"turnip") == _turnip, "turnips are in the crop catalog")
	_check(resources.resources.has(_turnip.yields), "turnips are in the resource catalog")
	_check(_turnip.yields.food_value > 0.0, "turnips can be eaten raw")
	_check(_turnip.yield_per_tile > _wheat.yield_per_tile, "more per tile than wheat")
	_check(_turnip.grow_game_hours > _wheat.grow_game_hours, "slower than wheat")
	_check(not _turnip.dies_in_season(_winter) and _turnip.can_plant_in(_autumn), "hardy, sown in autumn too")
	for store: BuildingDef in [_storehouse, load("res://data/buildings/large_storehouse.tres")]:
		_check(store.storage.get(_turnip.yields, 0) > 0, "%s takes turnips" % store.display_name)


func _test_command() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	var work := _farmhouse.work as FarmWork
	_check(work.crop_for(farm) == _wheat, "a new farm grows wheat")
	_check(not state.execute(SetCropCommand.new(farm, _wheat)), "picking the same crop is refused")
	_check(state.execute(SetCropCommand.new(farm, _turnip)), "turnips can be picked")
	_check(work.crop_for(farm) == _turnip, "the farm grows turnips")
	var other := state.add_building(_farmhouse, Vector2i(20, 20))
	_check(work.crop_for(other) == _wheat, "the pick is per farmhouse")
	var store := state.add_building(_storehouse, Vector2i(30, 30))
	_check(not state.execute(SetCropCommand.new(store, _turnip)), "only farms take a crop")


func _test_farming() -> void:
	var made := _make()
	var state: GameState = made[0]
	var system: WorkerSystem = made[1]
	var farm: PlacedBuilding = made[2]
	var fields := state.fields
	var wheat_cell := Vector2i(13, 10)
	var turnip_cell := Vector2i(14, 10)
	var cells: Array[Vector2i] = [wheat_cell, turnip_cell]
	fields.add_cells(farm, cells)
	for cell in cells:
		fields.plow(cell)
	fields.plant(wheat_cell, _wheat)
	fields.plant(turnip_cell, _turnip)
	state.execute(SetCropCommand.new(farm, _turnip))
	var farmer := system.spawn_worker_at(_unit, farm.entrance_cell())
	state.assign_worker(farmer, farm)
	fields.tick(1000.0 * _clock_def.seconds_per_game_hour)
	var wheat := _wheat.yields
	var turnip := _turnip.yields
	var mixed := false
	for i in 1200:
		system.tick(0.05)
		system.move_workers(0.05)
		var held := farmer.carried_amount
		if held > 0 and held % (_wheat.yield_per_tile if farmer.carried_resource == wheat else _turnip.yield_per_tile) != 0:
			mixed = true
	_check(not mixed, "a load is never two crops")
	_check(farm.storage.get_amount(wheat) == _wheat.yield_per_tile, "the planted wheat was still harvested (%d)" % farm.storage.get_amount(wheat))
	_check(farm.storage.get_amount(turnip) == _turnip.yield_per_tile, "the turnips were harvested (%d)" % farm.storage.get_amount(turnip))
	_check(fields.crop_of(wheat_cell) == _turnip or fields.crop_of(turnip_cell) == _turnip, "new sowing is turnips")
	# Hauling: the storehouse gets the turnips as well as the wheat.
	var store := state.add_building(_storehouse, Vector2i(18, 10))
	var hauler := system.spawn_worker_at(_unit, Vector2i(20, 14))
	farm.storage.add_produced(turnip, 10)   # haulers only take full loads of 10
	for i in 1200:
		system.tick(0.05)
		system.move_workers(0.05)
	_check(store.storage.get_amount(turnip) > 0, "turnips are hauled to the storehouse (%s)" % WorkerText.state_text(hauler))


func _test_save() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	state.execute(SetCropCommand.new(farm, _turnip))
	state.add_building(_farmhouse, Vector2i(20, 20))
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	var data := SaveBuildingSerializer.write(state, made[1])
	_check(data[0].get("crop") == "turnip" and not data[1].has("crop"), "only a picked crop is saved")
	var loaded := GameState.new(MapData.new(40, 40))
	var buildings := SaveBuildingSerializer.apply(data, loaded, ctx)
	_check(buildings[0].crop == _turnip, "the pick survives a load")
	_check(buildings[1].crop == null, "a farm without one (and an old save) grows the default")


func _test_panel() -> void:
	var made := _make()
	var state: GameState = made[0]
	var farm: PlacedBuilding = made[2]
	var panel := BuildingPanel.new()
	root.add_child(panel)
	await process_frame
	panel.setup(state, made[1])
	panel.show_building(farm)
	_check(panel.button("Crop").text == "Crop: Wheat", "the button shows the crop")
	panel.button("Crop").pressed.emit()
	_check(farm.crop == _turnip and panel.button("Crop").text == "Crop: Turnips", "a press switches to turnips")
	panel.button("Crop").pressed.emit()
	_check(panel.button("Crop").text == "Crop: Flax", "then flax")
	panel.button("Crop").pressed.emit()
	_check(panel.button("Crop").text == "Crop: Rest" and farm.fields_resting, "then the fields rest")
	panel.button("Crop").pressed.emit()
	_check(panel.button("Crop").text == "Crop: Rotate" and farm.rotation.size() == 3, "then all three rotate")
	panel.button("Crop").pressed.emit()
	_check(panel.button("Crop").text == "Crop: Wheat" and farm.rotation.is_empty(), "and back to wheat")
	panel.queue_free()
