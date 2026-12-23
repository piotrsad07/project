extends SceneTree
## Closing worker places, choosing how many builders a site gets and copying a workplace's
## open places and pause to the others of its type. Also that saves keep all of it.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_workplace_controls.gd

const STEP := 0.05

var _failures: int = 0
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _workshop: BuildingDef = load("res://data/buildings/workshop.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _farm: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _large_farm: BuildingDef = load("res://data/buildings/large_farmhouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_closing_places()
	_test_fill_respects_closed()
	_test_copy()
	_test_builder_limit()
	_test_joining_order_restored()
	_test_shut_stays_shut()
	_test_save_and_load()
	_test_commands_recorded()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(40, 30))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	return world


func _worker(world: World, cell: Vector2i) -> Worker:
	return world.system.spawn_worker_at(_unit, cell)


func _test_closing_places() -> void:
	var world := _make_world()
	var farm := world.state.add_building(_farm, Vector2i(5, 5))
	var slots := _farm.worker_slots
	_check(slots >= 2, "(setup) a farm has two places or more")
	var crew: Array[Worker] = []
	for i in slots:
		crew.append(_worker(world, Vector2i(10 + i, 15)))
		world.state.execute(AssignWorkerCommand.new(crew[i], farm))
	_check(world.state.execute(SetWorkerPlacesCommand.new(farm.grid_position, slots - 1)), "a place can be closed")
	_check(world.state.workplace_of(crew[slots - 1]) == null, "the one who joined last leaves")
	_check(world.state.workplace_of(crew[0]) == farm, "the first one stays")
	_check(world.state.free_slots(farm) == 0, "no free place is left")
	_check(not world.state.execute(AssignWorkerCommand.new(crew[slots - 1], farm)), "a closed place takes nobody")
	_check(not world.state.execute(SetWorkerPlacesCommand.new(farm.grid_position, slots + 1)), "not more than the slots")
	_check(world.state.execute(SetWorkerPlacesCommand.new(farm.grid_position, slots)), "it can be opened again")
	_check(world.state.free_slots(farm) == 1, "and is free")


func _test_fill_respects_closed() -> void:
	var world := _make_world()
	var cutter := world.state.add_building(_woodcutter, Vector2i(5, 5))
	for i in 5:
		_worker(world, Vector2i(10 + i, 15))
	world.state.execute(SetWorkerPlacesCommand.new(cutter.grid_position, 0))
	_check(AutoAssign.plan(world.state, world.system).is_empty(), "Fill all workplaces skips closed places")
	var members: Array[Worker] = []
	members.assign(world.system.workers)
	_check(GroupWork.put_to_work(world.state, members, cutter) == 0, "Put to work at skips closed places")


func _test_copy() -> void:
	var world := _make_world()
	var first := world.state.add_building(_farm, Vector2i(5, 5))
	var second := world.state.add_building(_farm, Vector2i(15, 5))
	var large := world.state.add_building(_large_farm, Vector2i(25, 5))
	var cutter := world.state.add_building(_woodcutter, Vector2i(5, 20))
	for i in _farm.worker_slots:
		world.state.execute(AssignWorkerCommand.new(_worker(world, Vector2i(10 + i, 15)), second))
	_check(not world.state.execute(CopyWorkplaceSettingsCommand.new(first.grid_position)), "nothing to copy at first")
	world.state.execute(SetWorkerPlacesCommand.new(first.grid_position, 1))
	world.state.execute(PauseWorkplaceCommand.new(first.grid_position, true))
	var command := CopyWorkplaceSettingsCommand.new(first.grid_position)
	_check(world.state.execute(command), "settings are copied")
	_check(second.worker_places() == 1 and second.work_paused, "the other farm has one place and is paused")
	_check(large.worker_places() == 1 and large.work_paused, "so does the upgraded tier")
	_check(command.left == _farm.worker_slots - 1, "it says how many left (%d)" % command.left)
	_check(cutter.closed_places == 0 and not cutter.work_paused, "other types are untouched")
	world.state.execute(SetWorkerPlacesCommand.new(first.grid_position, _farm.worker_slots))
	world.state.execute(CopyWorkplaceSettingsCommand.new(first.grid_position))
	_check(large.closed_places == 0, "a fully open source opens a larger one fully")


func _test_builder_limit() -> void:
	var world := _make_world()
	var workshop := world.state.add_building(_workshop, Vector2i(2, 2))
	var builders: Array[Worker] = []
	for i in _workshop.worker_slots:
		builders.append(_worker(world, workshop.entrance_cell()))
		world.state.execute(AssignWorkerCommand.new(builders[i], workshop))
	var site := world.state.add_construction_site(_house, Vector2i(20, 10))
	for resource in _house.cost:
		site.storage.deposit(resource, _house.cost[resource])
	for i in 600:
		if WorkerSystem.builders_at(world.system.workers, site) >= 2:
			break
		_run(world, STEP)
	_check(WorkerSystem.builders_at(world.system.workers, site) == 2, "(setup) both builders go")
	_check(world.state.execute(SetSiteBuildersCommand.new(site.grid_position, 1)), "the number can be set")
	_check(WorkerSystem.builders_at(world.system.workers, site) == 1, "the extra builder leaves")
	_worker(world, Vector2i(18, 15))   # a free helper
	_run(world, 1.0)
	_check(WorkerSystem.builders_at(world.system.workers, site) <= 1, "a helper keeps to the limit too")
	_check(not world.state.execute(SetSiteBuildersCommand.new(site.grid_position, 0)), "at least one")
	_check(not world.state.execute(SetSiteBuildersCommand.new(site.grid_position, 7)), "at most six")


func _run(world: World, seconds: float) -> void:
	for i in int(seconds / STEP):
		world.system.tick(STEP)
		world.system.move_workers(STEP)


func _test_joining_order_restored() -> void:
	var world := _make_world()
	var farm := world.state.add_building(_farm, Vector2i(5, 5))
	var early := _worker(world, Vector2i(10, 15))
	var late := _worker(world, Vector2i(11, 15))
	world.state.execute(AssignWorkerCommand.new(late, farm))
	world.state.execute(AssignWorkerCommand.new(early, farm))
	world.state.restore_joining_order([early, late] as Array[Worker])
	_check(world.state.assigned_workers(farm) == ([early, late] as Array[Worker]), "the crew order is put back")


func _test_shut_stays_shut() -> void:
	var world := _make_world()
	var farm := world.state.add_building(_farm, Vector2i(5, 5))
	world.state.execute(SetWorkerPlacesCommand.new(farm.grid_position, 0))
	var site := world.state.add_upgrade_site(farm)
	world.state.finish_construction(site)
	_check(farm.type == _large_farm and farm.worker_places() == 0, "a shut workplace stays shut after an upgrade")


func _make_save_context() -> SaveContext:
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.road_catalog = load("res://data/road_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.terrain_catalog = _terrain
	ctx.path_wear_def = load("res://data/path_wear.tres")
	ctx.game_rules = load("res://data/game_rules.tres")
	ctx.clock_def = load("res://data/game_clock.tres")
	ctx.hunger_def = load("res://data/hunger.tres")
	ctx.social_def = load("res://data/social.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	return ctx


## An all-grass game that can be saved.
func _make_session(ctx: SaveContext) -> GameSession:
	var settings: MapSettings = (load("res://data/default_map_settings.tres") as MapSettings).duplicate()
	settings.map_seed = 4242
	settings.width = 40
	settings.height = 40
	var map := MapGenerator.generate(settings)
	for x in settings.width:
		for y in settings.height:
			map.set_tile(x, y, MapData.Tile.GRASS)
	var session := GameSession.new()
	session.settings = settings
	session.state = GameState.new(map)
	session.state.rules = ctx.game_rules
	session.state.clock = GameClock.new(ctx.clock_def)
	session.pathfinding = PathfindingService.new(session.state, ctx.terrain_catalog)
	session.worker_system = WorkerSystem.new(session.state, session.pathfinding)
	session.path_wear = PathWearSystem.new(session.state, session.pathfinding, ctx.path_wear_def)
	session.worker_system.wear = session.path_wear
	return session


func _load_data(data: Dictionary, ctx: SaveContext) -> GameSession:
	return SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)


## The settlers' places in the settler list, in the order they joined the crew.
func _crew_order(session: GameSession, cell: Vector2i) -> Array[int]:
	var result: Array[int] = []
	for worker in session.state.assigned_workers(session.state.building_at(cell)):
		result.append(session.worker_system.workers.find(worker))
	return result


func _test_save_and_load() -> void:
	var ctx := _make_save_context()
	var session := _make_session(ctx)
	var state := session.state
	var farm_cell := Vector2i(4, 4)
	var site_cell := Vector2i(24, 4)
	var upgrade_cell := Vector2i(4, 20)
	var move_cell := Vector2i(24, 20)
	var farm := state.add_building(_large_farm, farm_cell)
	state.add_construction_site(_house, site_cell)
	var upgraded := state.add_building(_farm, upgrade_cell)
	state.add_upgrade_site(upgraded)
	var moved := state.add_building(_house, move_cell)
	state.add_move_site(moved, Vector2i(32, 28))
	var slots := _large_farm.worker_slots
	_check(slots >= 3, "(setup) a large farm has three places or more")
	var settlers: Array[Worker] = []
	for i in slots - 1:
		settlers.append(session.worker_system.spawn_worker_at(_unit, Vector2i(14 + i, 15)))
	for i in range(settlers.size() - 1, -1, -1):
		state.execute(AssignWorkerCommand.new(settlers[i], farm))
	_check(state.execute(SetWorkerPlacesCommand.new(farm_cell, slots - 1)), "(setup) one place closed")
	var order := _crew_order(session, farm_cell)
	var list_order := order.duplicate()
	list_order.sort()
	_check(order.size() == slots - 1 and order != list_order, "(setup) crew order differs from the settler list")
	var wanted: Dictionary[Vector2i, int] = {}
	for cell: Vector2i in [site_cell, upgrade_cell, move_cell]:
		var site := state.site_at(cell)
		wanted[cell] = 1 if site.builder_limit() != 1 else 2
		_check(state.execute(SetSiteBuildersCommand.new(cell, wanted[cell])), "(setup) builders set at %s" % cell)

	var data := SaveLoadService.to_dictionary(session, ctx)
	var loaded := _load_data(data, ctx)
	_check(loaded != null, "the save loads")
	if loaded == null:
		return
	_check(loaded.state.building_at(farm_cell).closed_places == 1, "closed places are saved")
	_check(_crew_order(loaded, farm_cell) == order, "crew order is saved")
	_check(loaded.state.site_at(site_cell).is_under_construction(), "the construction site is back")
	_check(loaded.state.building_at(upgrade_cell).upgrade_site != null, "the upgrade site is back")
	_check(loaded.state.building_at(move_cell).move_site != null, "the move site is back")
	for cell in wanted:
		var site := loaded.state.site_at(cell)
		_check(site != null and site.builder_limit() == wanted[cell], "builders are saved at %s" % cell)

	for entry: Dictionary in data["buildings"]:
		entry.erase("closed_places")
		entry.erase("builders")
	for entry: Dictionary in data["workers"]:
		entry.erase("joined")
	var older := _load_data(data, ctx)
	_check(older != null, "an older save loads")
	if older == null:
		return
	for building in older.state.buildings:
		_check(building.closed_places == 0, "older save: all places open at %s" % building.grid_position)
	for cell in wanted:
		var site := older.state.site_at(cell)
		_check(site != null and site.construction.builder_choice == 0, "older save: default builders at %s" % cell)
	_check(_crew_order(older, farm_cell) == list_order, "older save: crew in settler list order")


## Records the command, sends it through JSON text and rebuilds it.
func _replayed(command: Command, session: GameSession) -> Command:
	var entry := CommandCodec.encode(command, session.state, session.worker_system)
	_check(not entry.is_empty(), "the command is written down")
	if entry.is_empty():
		return null
	return CommandCodec.decode(JSON.parse_string(JSON.stringify(entry)), session.state,
			session.worker_system, {})


func _test_commands_recorded() -> void:
	var session := _make_session(_make_save_context())
	var cell := Vector2i(4, 4)
	var site_cell := Vector2i(24, 4)

	var places := _replayed(SetWorkerPlacesCommand.new(cell, 1), session) as SetWorkerPlacesCommand
	_check(places != null and places.cell == cell and places.places == 1, "worker places survive the codec")
	var builders := _replayed(SetSiteBuildersCommand.new(site_cell, 3), session) as SetSiteBuildersCommand
	_check(builders != null and builders.cell == site_cell and builders.builders == 3,
			"site builders survive the codec")
	var copy := _replayed(CopyWorkplaceSettingsCommand.new(cell), session) as CopyWorkplaceSettingsCommand
	_check(copy != null and copy.cell == cell, "copying settings survives the codec")


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS  ", label)
	else:
		_failures += 1
		print("FAIL  ", label)
