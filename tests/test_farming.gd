extends SceneTree
## Farm work: the FarmWork behaviour (harvest, then plant, then plow; statuses), PlowFieldTask,
## PlantCropTask and HarvestCropTask (labels, chaining to the next tile, giving up when the
## field goes away, going home when the farmhouse is full), seasons deciding what the farmer does,
## demolishing the farmhouse, and the whole loop with real walking.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_farming.gd

const SPRING_HOURS := 30.0   # day 2
const AUTUMN_HOURS := 150.0   # day 7
const WINTER_HOURS := 222.0   # day 10

var _failures: int = 0
var _wheat: ResourceDef = load("res://data/resources/wheat.tres")
var _crop: CropDef = load("res://data/crops/wheat.tres")
var _farm_work: FarmWork = load("res://data/work/farm.tres")
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres").duplicate()
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _clock_def: GameClockDef = load("res://data/game_clock.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_farmhouse.work = _farm_work   # (the test does not depend on the farmhouse file's work field)
	_test_definitions()
	_test_plowing_and_chaining()
	_test_planting()
	_test_harvesting_and_carrying_home()
	_test_priority()
	_test_waits_when_farmhouse_is_full()
	_test_full_farmhouse_with_a_load()
	_test_statuses()
	_test_autumn_plows_but_does_not_plant()
	_test_winter()
	_test_field_removed_mid_task()
	_test_demolishing_farmhouse()
	_test_full_loop_by_walking()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x20 grass map with a farmhouse at (2, 2) (door tile (2, 4)) and a row of field tiles
## (6..8, 2) when `field_count` is 3.
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var farm: PlacedBuilding


func _make_world(field_count: int = 3) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.state.clock = GameClock.new(_clock_def)   # with the seasons
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.farm = world.state.add_building(_farmhouse, Vector2i(2, 2))
	if field_count > 0:
		world.state.execute(PlaceFieldCommand.new(world.farm, Rect2i(6, 2, field_count, 1)))
	return world


func _farmer(world: World) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, world.farm.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, world.farm))
	return worker


func _cell(index: int) -> Vector2i:
	return Vector2i(6 + index, 2)


func _state_of(world: World, index: int) -> FieldService.CropState:
	return world.state.fields.crop_state(_cell(index))


## Pretends the worker walked its whole route.
func _walk(worker: Worker, world: World) -> void:
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)


func _tick_until(world: World, worker: Worker, state: Worker.State, seconds: float = 20.0) -> bool:
	var passed := 0.0
	while worker.state != state and passed < seconds:
		world.system.tick(0.25)
		passed += 0.25
	return worker.state == state


func _run(system: WorkerSystem, done: Callable, seconds: float) -> float:
	var passed := 0.0
	while not done.call() and passed < seconds:
		system.tick(0.05)
		system.move_workers(0.05)
		passed += 0.05
	return passed


## Plows every tile and plants it.
func _plant_all(world: World) -> void:
	for cell in world.state.fields.cells_of(world.farm):
		world.state.fields.plow(cell)
		world.state.fields.plant(cell, _crop)


## Makes everything planted ripe (growth takes game time).
func _ripen(world: World) -> void:
	world.state.fields.tick(_crop.grow_game_hours * world.state.clock.def.seconds_per_game_hour + 1.0)


func _test_definitions() -> void:
	_check(_farm_work.crop == _crop, "the farm grows wheat")
	var ids: Array[StringName] = []
	for season in _farm_work.plow_seasons:
		ids.append(season.id)
	_check(ids == [&"spring", &"summer", &"autumn"], "plowing is allowed in spring, summer and autumn")
	_check(_farm_work.plow_time_seconds > 0.0, "plow time comes from the file")
	_check(_farm_work.out_of_season_status == "Waiting for spring" and _farm_work.no_fields_status == "No fields", "the status texts are in the data")


func _test_plowing_and_chaining() -> void:
	var world := _make_world()
	var worker := _farmer(world)
	_check(_tick_until(world, worker, Worker.State.TO_FIELD), "the farmer sets off for a field")
	_check(worker.task is PlowFieldTask, "with only unplowed tiles it plows")
	_check(worker.state_text() == "Going to field", "the label says Going to field")
	var first := (worker.task as PlowFieldTask).cell
	_check(world.state.fields.reserved_by(first) == worker, "the tile is claimed")
	_walk(worker, world)
	_check(worker.state == Worker.State.PLOWING and worker.state_text() == "Plowing", "on the tile it plows")
	world.system.tick(_farm_work.plow_time_seconds - 0.5)
	_check(world.state.fields.crop_state(first) == FieldService.CropState.UNPLOWED, "the tile is not plowed before the time is up")
	world.system.tick(0.6)
	_check(world.state.fields.crop_state(first) == FieldService.CropState.PLOWED, "after plow_time it is plowed")
	_check(not world.state.fields.reserved_by(first) == worker, "the claim ends")
	_check(worker.task is PlowFieldTask and worker.state == Worker.State.TO_FIELD, "it chains to the next unplowed tile")
	var second := (worker.task as PlowFieldTask).cell
	_check(second != first and world.state.fields.reserved_by(second) == worker, "a different tile, claimed at once")
	_walk(worker, world)
	world.system.tick(_farm_work.plow_time_seconds + 0.1)
	_walk(worker, world)
	world.system.tick(_farm_work.plow_time_seconds + 0.1)
	var plowed := 0
	for index in 3:
		if _state_of(world, index) == FieldService.CropState.PLOWED:
			plowed += 1
	_check(plowed == 3, "all three tiles got plowed")
	_check(worker.state == Worker.State.TO_WORKPLACE, "with nothing left to plow it goes home")


func _test_planting() -> void:
	var world := _make_world(2)
	for cell in world.state.fields.cells_of(world.farm):
		world.state.fields.plow(cell)
	world.state.clock.total_hours = SPRING_HOURS
	var worker := _farmer(world)
	_check(_tick_until(world, worker, Worker.State.TO_FIELD) and worker.task is PlantCropTask, "plowed tiles in spring: it plants")
	_walk(worker, world)
	_check(worker.state == Worker.State.SOWING and worker.state_text() == "Planting wheat", "the label says Planting wheat")
	world.system.tick(_crop.plant_time_seconds + 0.1)
	var growing := 0
	for index in 2:
		if _state_of(world, index) == FieldService.CropState.GROWING:
			growing += 1
	_check(growing == 1, "one tile is growing")
	_check(worker.task is PlantCropTask and worker.state == Worker.State.TO_FIELD, "it chains to the next plowed tile")
	_walk(worker, world)
	world.system.tick(_crop.plant_time_seconds + 0.1)
	_check(_state_of(world, 0) == FieldService.CropState.GROWING and _state_of(world, 1) == FieldService.CropState.GROWING, "both tiles are planted")
	_check(world.state.fields.crop_of(_cell(0)) == _crop, "with the farm's crop")


func _test_harvesting_and_carrying_home() -> void:
	var world := _make_world(3)
	_plant_all(world)
	_ripen(world)
	var worker := _farmer(world)
	_check(_tick_until(world, worker, Worker.State.TO_FIELD) and worker.task is HarvestCropTask, "ripe tiles: it harvests")
	_walk(worker, world)
	_check(worker.state == Worker.State.HARVESTING and worker.state_text() == "Harvesting", "the label says Harvesting")
	world.system.tick(_crop.harvest_time_seconds + 0.1)
	_check(worker.carried_amount == _crop.yield_per_tile and worker.carried_resource == _wheat, "it carries one tile's wheat")
	_check(world.farm.storage.free_space(_wheat) == _farmhouse.storage[_wheat] - _crop.yield_per_tile, "room for it is promised at the farmhouse")
	_check(worker.task is HarvestCropTask and worker.state == Worker.State.TO_FIELD, "it chains to the next ripe tile")
	_walk(worker, world)
	world.system.tick(_crop.harvest_time_seconds + 0.1)
	_walk(worker, world)
	world.system.tick(_crop.harvest_time_seconds + 0.1)
	_check(worker.carried_amount == 3 * _crop.yield_per_tile, "after three tiles it carries three harvests")
	_check(worker.state == Worker.State.TO_WORKPLACE and worker.state_text() == "Carrying %d wheat" % (3 * _crop.yield_per_tile), "then it carries them home")
	for index in 3:
		_check(_state_of(world, index) == FieldService.CropState.UNPLOWED, "harvested tile %d is unplowed again" % index)
	_walk(worker, world)
	_check(world.farm.storage.get_amount(_wheat) == 3 * _crop.yield_per_tile and worker.carried_amount == 0, "the wheat is in the farmhouse")
	_check(worker.state == Worker.State.AT_WORKPLACE, "the farmer is inside again")


func _test_priority() -> void:
	var world := _make_world(3)
	world.state.fields.plow(_cell(0))
	world.state.fields.plant(_cell(0), _crop)
	_ripen(world)   # tile 0 ripe
	world.state.fields.plow(_cell(1))   # tile 1 plowed, tile 2 unplowed
	var worker := _farmer(world)
	world.system.tick(1.0)
	_check(worker.task is HarvestCropTask, "ripe beats plowed and unplowed")
	world.state.fields.harvest(_cell(0))   # nothing ripe now; tile 1 plowed, tiles 0 and 2 unplowed
	_send_home(worker, world)
	world.system.tick(1.0)
	_check(worker.task is PlantCropTask, "plowed beats unplowed")
	world.state.fields.plant(_cell(1), _crop)   # nothing plowed now
	_send_home(worker, world)
	world.system.tick(1.0)
	_check(worker.task is PlowFieldTask, "with only unplowed tiles left it plows")


## Drops the worker's task and puts it back inside (it has not left the door tile).
func _send_home(worker: Worker, world: World) -> void:
	worker.drop_task()
	worker.begin(GoToWorkTask.new(world.service))


func _test_waits_when_farmhouse_is_full() -> void:
	var world := _make_world(1)
	_plant_all(world)
	_ripen(world)
	world.farm.storage.add_produced(_wheat, _farmhouse.storage[_wheat] - 1)   # room for 1, a harvest is 2
	var worker := _farmer(world)
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE, "with no room for a harvest it stays inside")
	_check(_state_of(world, 0) == FieldService.CropState.RIPE, "the crop stays ripe")
	world.farm.storage.remove_available(_wheat, 5)
	world.system.tick(1.0)
	_check(worker.task is HarvestCropTask, "with room it goes")
	# Room disappears while it works: it goes back inside instead of standing on the tile.
	_walk(worker, world)
	world.farm.storage.add_produced(_wheat, world.farm.storage.free_space(_wheat))
	world.system.tick(_crop.harvest_time_seconds + 1.0)
	_check(worker.task is GoToWorkTask and _state_of(world, 0) == FieldService.CropState.RIPE, "full farmhouse: it goes home and the crop stays ripe")
	_check(world.state.fields.reserved_by(_cell(0)) != worker, "the tile is free again")
	_walk(worker, world)
	world.farm.storage.remove_available(_wheat, 5)
	world.system.tick(1.0)
	_check(worker.task is HarvestCropTask, "once there is room it sets off again")


## A farmer already carrying wheat must not stand on a tile for good: it cannot eat while it
## carries, so it would starve there.
func _test_full_farmhouse_with_a_load() -> void:
	var world := _make_world(3)
	_plant_all(world)
	_ripen(world)
	var worker := _farmer(world)
	_tick_until(world, worker, Worker.State.TO_FIELD)
	_walk(worker, world)
	world.system.tick(_crop.harvest_time_seconds + 0.1)
	_walk(worker, world)   # on the second tile, carrying the first harvest
	world.farm.storage.add_produced(_wheat, world.farm.storage.free_space(_wheat))
	world.system.tick(_crop.harvest_time_seconds + 1.0)
	_check(worker.state == Worker.State.TO_WORKPLACE, "with a load and no room it takes the load home")
	_walk(worker, world)
	_check(worker.carried_amount == 0, "the load is in the farmhouse, so it can eat again")


func _test_statuses() -> void:
	var world := _make_world(0)
	var worker := _farmer(world)
	world.system.tick(1.0)
	_check(world.farm.status == "No fields", "no fields: No fields")
	_check(worker.state_text() == "Idle: no fields", "the worker's label says it is idle")
	world.state.execute(PlaceFieldCommand.new(world.farm, Rect2i(6, 2, 2, 1)))
	world.system.tick(1.0)
	_check(world.farm.status == "" and worker.task is PlowFieldTask, "fields appear: the status goes and it sets off")


func _test_autumn_plows_but_does_not_plant() -> void:
	var world := _make_world(2)
	world.state.clock.total_hours = AUTUMN_HOURS
	_check(world.state.clock.season().id == &"autumn", "(setup) it is autumn")
	var worker := _farmer(world)
	world.system.tick(1.0)
	_check(worker.task is PlowFieldTask, "in autumn it plows")
	_walk(worker, world)
	world.system.tick(_farm_work.plow_time_seconds + 0.1)
	_walk(worker, world)
	world.system.tick(_farm_work.plow_time_seconds + 0.1)
	_check(_state_of(world, 0) == FieldService.CropState.PLOWED and _state_of(world, 1) == FieldService.CropState.PLOWED, "both tiles are plowed")
	_walk(worker, world)   # home
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE, "but it does not plant in autumn")
	_check(_state_of(world, 0) == FieldService.CropState.PLOWED, "the tiles stay plowed")
	_check(world.farm.status == "Waiting for spring", "the status says Waiting for spring")
	world.state.clock.total_hours = SPRING_HOURS
	world.system.tick(1.0)
	_check(worker.task is PlantCropTask and world.farm.status == "", "in spring it plants and the status is gone")


func _test_winter() -> void:
	var world := _make_world(2)
	world.state.clock.total_hours = WINTER_HOURS
	_check(world.state.clock.season().id == &"winter", "(setup) it is winter")
	var worker := _farmer(world)
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE, "in winter it stays inside")
	_check(world.farm.status == "Waiting for spring", "winter, nothing to do: Waiting for spring")
	_check(worker.state_text() == "Idle: waiting for spring", "the label says so too")


func _test_field_removed_mid_task() -> void:
	var world := _make_world(2)
	var worker := _farmer(world)
	_tick_until(world, worker, Worker.State.TO_FIELD)
	var target := (worker.task as PlowFieldTask).cell
	world.state.execute(RemoveFieldCommand.new(world.farm, Rect2i(target.x, target.y, 1, 1)))
	_check(not world.state.fields.is_field(target), "(setup) the tile is no field any more")
	if not worker.route.is_empty():
		_walk(worker, world)
	world.system.tick(0.1)
	_check(not worker.task is PlowFieldTask or (worker.task as PlowFieldTask).cell != target, "the farmer gives the removed tile up")
	_check(world.state.fields.reserved_by(target) == null, "no claim is left")
	_check(world.state.map.get_tile(target.x, target.y) == MapData.Tile.GRASS, "the tile is grass again")
	world.system.tick(1.0)
	_check(worker.task != null, "and it carries on (to the other tile or home)")


func _test_demolishing_farmhouse() -> void:
	var world := _make_world(2)
	var worker := _farmer(world)
	_tick_until(world, worker, Worker.State.TO_FIELD)
	var target := (worker.task as PlowFieldTask).cell
	world.state.execute(DemolishBuildingCommand.new(world.farm.grid_position))
	_check(worker.workplace == null and not worker.task is PlowFieldTask, "demolishing the farmhouse ends the farmer's task")
	_check(world.state.fields.reserved_by(target) == null, "its claim is gone")
	_check(not world.state.fields.is_field(target), "the fields are grass again")


func _test_full_loop_by_walking() -> void:
	var world := _make_world(5)
	world.state.add_building(_storehouse, Vector2i(14, 2))
	var farmer := world.system.spawn_worker_at(_unit, Vector2i(14, 10))
	world.state.execute(AssignWorkerCommand.new(farmer, world.farm))
	world.system.spawn_worker_at(_unit, Vector2i(15, 10))   # a hauler
	# (haulers only take loads of 10, so five tiles of 2)
	var done := func() -> bool: return world.state.stockpile.total(_wheat) >= 10
	var seconds := _run(world.system, done, 900.0)
	_check(world.state.stockpile.total(_wheat) >= 10, "the farmer plowed, planted and harvested, and haulers brought wheat to the storehouse (%.0f s)" % seconds)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
