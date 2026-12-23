extends SceneTree
## Pausing workplaces and "stop at N" limits: commands, timed producers, deliveries, carrying
## while stopped, gatherers, farms, builders, pens, saving and the building panel.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_production_limits.gd

const STEP := 0.05

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _plank: ResourceDef = load("res://data/resources/plank.tres")
var _sawmill: BuildingDef = load("res://data/buildings/sawmill.tres")
var _pit: BuildingDef = load("res://data/buildings/pit.tres")
var _farm: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _workshop: BuildingDef = load("res://data/buildings/workshop.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var store: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_commands()
	_test_goods_made()
	_test_limit_stops_and_resumes()
	_test_pause_stops_production_and_deliveries()
	_test_stopped_workers_carry()
	_test_stopped_workers_build()
	_test_large_farmhouse_keeps_orders()
	_test_woodcutter_brings_in_cut_logs()
	_test_builders_stop()
	_test_farm_at_its_limit_only_harvests()
	_test_pen_collects_nothing()
	_test_save_and_load()
	_test_panel()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(40, 24))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.store = world.state.add_building(_storehouse, Vector2i(2, 2))
	return world


func _worker_at(world: World, building: PlacedBuilding) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, building.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, building))
	return worker


func _run(world: World, seconds: float) -> void:
	var passed := 0.0
	while passed < seconds:
		world.system.tick(STEP)
		world.system.move_workers(STEP)
		passed += STEP


func _test_commands() -> void:
	var world := _make_world()
	var mill := world.state.add_building(_sawmill, Vector2i(12, 5))
	var house := world.state.add_building(_house, Vector2i(20, 5))
	_check(not world.state.execute(PauseWorkplaceCommand.new(house.grid_position, true)), "a house can't be paused")
	_check(not world.state.execute(PauseWorkplaceCommand.new(mill.grid_position, false)), "not paused: nothing to resume")
	_check(world.state.execute(PauseWorkplaceCommand.new(mill.grid_position, true)), "a sawmill can be paused")
	_check(world.state.orders.is_stopped(mill) and mill.status == "Paused", "it is stopped and says so")
	world.state.execute(PauseWorkplaceCommand.new(mill.grid_position, false))
	_check(not world.state.orders.is_stopped(mill) and mill.status != "Paused", "resumed")
	_check(not world.state.execute(SetProductionLimitCommand.new(_plank, -1)), "no negative limit")
	_check(world.state.execute(SetProductionLimitCommand.new(_plank, 40)), "limit set")
	_check(world.state.execute(SetProductionLimitCommand.new(_plank, 0)) and world.state.orders.limits.is_empty(), "0 removes it")


func _test_goods_made() -> void:
	var world := _make_world()
	var pit := world.state.add_building(_pit, Vector2i(12, 5))
	_check(WorkOrders.goods_made(pit).size() == 2, "the pit makes two goods")
	_check(WorkOrders.goods_made(world.store).is_empty(), "a storehouse makes none")
	var clay: ResourceDef = _pit.output
	world.store.storage.deposit(clay, 10)
	world.state.execute(SetProductionLimitCommand.new(clay, 10))
	_check(not world.state.orders.is_stopped(pit), "one good at its limit doesn't stop the pit")


func _test_limit_stops_and_resumes() -> void:
	var world := _make_world()
	var mill := world.state.add_building(_sawmill, Vector2i(12, 5))
	world.store.storage.deposit(_wood, 100)
	world.store.storage.deposit(_plank, 40)
	world.state.execute(SetProductionLimitCommand.new(_plank, 40))
	_worker_at(world, mill)
	world.system.spawn_worker_at(_unit, world.store.entrance_cell())   # brings the wood
	_run(world, 20.0)
	_check(mill.status == "Limit reached", "shows the limit: '%s'" % mill.status)
	_check(mill.storage.get_amount(_plank) == 0 and mill.storage.get_amount(_wood) == 0, "makes nothing, asks for nothing")
	world.state.execute(SetProductionLimitCommand.new(_plank, 100))
	_run(world, 60.0)
	_check(mill.storage.get_amount(_plank) + world.store.storage.get_amount(_plank) > 40, "works again under the limit")


func _test_pause_stops_production_and_deliveries() -> void:
	var world := _make_world()
	var mill := world.state.add_building(_sawmill, Vector2i(30, 15))
	world.store.storage.deposit(_wood, 100)
	_worker_at(world, mill)
	var porter := world.system.spawn_worker_at(_unit, world.store.entrance_cell())
	world.system.plan_jobs()
	_run(world, 0.6)
	world.state.execute(PauseWorkplaceCommand.new(mill.grid_position, true))
	_run(world, 40.0)
	_check(mill.storage.get_amount(_plank) == 0, "paused: nothing made")
	var jobs := world.system.board.open_jobs().filter(func(job: Job) -> bool: return job.target == mill)
	_check(jobs.is_empty(), "no delivery asked for")


func _test_stopped_workers_carry() -> void:
	var world := _make_world()
	var mill := world.state.add_building(_sawmill, Vector2i(12, 5))
	var other := world.state.add_building(_sawmill, Vector2i(20, 12))
	other.storage.add_produced(_plank, 10)
	var worker := _worker_at(world, mill)
	_run(world, 1.0)
	world.state.execute(PauseWorkplaceCommand.new(mill.grid_position, true))
	_run(world, 40.0)
	_check(world.store.storage.get_amount(_plank) == 10, "a paused workshop's worker carries goods")
	_check(world.state.workplace_of(worker) == mill, "and keeps the job")


func _test_stopped_workers_build() -> void:
	var world := _make_world()
	var mill := world.state.add_building(_sawmill, Vector2i(12, 5))
	var worker := _worker_at(world, mill)
	_run(world, 10.0)
	world.state.execute(PauseWorkplaceCommand.new(mill.grid_position, true))
	_check(not worker.has_own_work() and world.state.workplace_of(worker) == mill, "paused: free to help, job kept")
	world.store.storage.deposit(_wood, 100)
	var cell := Vector2i(20, 12)
	_check(world.state.execute(PlaceBuildingCommand.new(_house, cell, 0)), "a house site is placed")
	var skill := worker.current_skill()
	var level := worker.skills.level(skill)
	var xp := worker.skills.xp_of(skill)
	_run(world, 120.0)
	_check(not world.state.building_at(cell).is_under_construction(), "the paused workshop's worker builds it")
	_check(worker.skills.level(skill) == level and worker.skills.xp_of(skill) == xp, "helping trains no job skill")
	world.state.execute(PauseWorkplaceCommand.new(mill.grid_position, false))
	_run(world, 40.0)
	_check(worker.has_own_work() and worker.is_at_work(), "resumed: back at its own work")


func _test_large_farmhouse_keeps_orders() -> void:
	var large: BuildingDef = _farm.upgrade_to
	_check(large.extra_outputs == _farm.extra_outputs, "the large farmhouse grows the same crops")
	for resource in _farm.storage:
		_check(large.storage.get(resource, 0) == 2 * _farm.storage[resource], "and holds twice as much %s" % resource.id)


func _test_woodcutter_brings_in_cut_logs() -> void:
	var world := _make_world()
	var hut := world.state.add_building(_woodcutter, Vector2i(12, 5))
	var worker := _worker_at(world, hut)
	_run(world, 1.0)
	var goods: Dictionary[ResourceDef, int] = {_wood: 4}
	var pile := world.state.add_pile(world.state.rules.pile_type if world.state.rules.pile_type != null
			else load("res://data/buildings/log_pile.tres"), Vector2i(18, 9), 0, goods)
	pile.owner_worker = worker
	worker.log_pile = pile
	world.state.execute(PauseWorkplaceCommand.new(hut.grid_position, true))
	_run(world, 40.0)
	_check(worker.log_pile == null and not world.state.buildings.has(pile), "the pile was emptied while paused")


func _test_builders_stop() -> void:
	var world := _make_world()
	var shop := world.state.add_building(_workshop, Vector2i(10, 5))
	var site := world.state.add_construction_site(_house, Vector2i(22, 10))
	for resource in _house.cost:
		site.storage.deposit(resource, _house.cost[resource])
	var builder := _worker_at(world, shop)
	var waited := 0.0
	while not builder.is_building() and waited < 40.0:
		_run(world, STEP)
		waited += STEP
	_check(builder.is_building(), "the builder reached the site")
	world.state.execute(PauseWorkplaceCommand.new(shop.grid_position, true))
	var progress := site.construction.progress
	_run(world, 10.0)
	_check(not builder.is_building() and site.construction.progress == progress, "paused builders leave the site")
	world.state.execute(PauseWorkplaceCommand.new(shop.grid_position, false))
	_run(world, 40.0)
	_check(site.construction == null or site.construction.progress > progress, "and come back")


func _test_farm_at_its_limit_only_harvests() -> void:
	var world := _make_world()
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var farm := world.state.add_building(_farm, Vector2i(10, 5))
	var crop: CropDef = load("res://data/crops/wheat.tres")
	world.state.execute(PlaceFieldCommand.new(farm, Rect2i(16, 6, 2, 1)))
	var ripe := Vector2i(16, 6)
	var bare := Vector2i(17, 6)
	world.state.fields.plow(ripe)
	world.state.fields.plant(ripe, crop)
	world.state.fields.tick(crop.grow_game_hours * world.state.clock.def.seconds_per_game_hour + 1.0)
	world.store.storage.deposit(crop.yields, 5)
	world.state.execute(SetProductionLimitCommand.new(crop.yields, 5))
	_worker_at(world, farm)
	_run(world, 40.0)
	_check(world.state.fields.crop_state(ripe) == FieldService.CropState.UNPLOWED, "the ripe field was harvested")
	_check(world.state.fields.crop_state(bare) == FieldService.CropState.UNPLOWED, "nothing was plowed")


func _test_pen_collects_nothing() -> void:
	var world := _make_world()
	var coop := world.state.add_building(load("res://data/buildings/chicken_coop.tres"), Vector2i(12, 5))
	var product := coop.herd.type.product
	coop.storage.deposit(coop.herd.type.feed, 10)
	coop.work_paused = true
	coop.herd.care = coop.herd.type.care_seconds
	world.system.herds.new_day()
	_check(coop.storage.get_amount(product) == 0, "a paused pen collects nothing")
	coop.work_paused = false
	coop.herd.care = coop.herd.type.care_seconds
	world.system.herds.new_day()
	_check(coop.storage.get_amount(product) > 0, "and the same pen collects once unpaused")


func _test_save_and_load() -> void:
	var ctx := SaveContext.new()
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	var world := _make_world()
	world.state.orders.set_limit(_plank, 30)
	var written := SaveLoadService._write_limits(world.state.orders)
	var fresh := WorkOrders.new(StockpileService.new())
	SaveLoadService._read_limits(JSON.parse_string(JSON.stringify(written)), fresh, ctx)
	_check(fresh.limit_of(_plank) == 30, "limits round trip")
	var mill := world.state.add_building(_sawmill, Vector2i(12, 5))
	mill.work_paused = true
	var entries := SaveBuildingSerializer.write(world.state, world.system)
	_check(bool(entries[1]["work_paused"]), "pause is written")
	_check(SaveValidator.is_well_formed({"buildings": entries, "production_limits": written}), "shape accepted")


func _test_panel() -> void:
	var world := _make_world()
	var mill := world.state.add_building(_sawmill, Vector2i(12, 5))
	var panel: BuildingPanel = (load("res://ui/BuildingPanel.tscn") as PackedScene).instantiate()
	root.add_child(panel)
	panel.setup(world.state, world.system)
	panel.show_building(mill)
	var up := "LimitUp_" + String(_plank.id)
	_check(panel.button("PauseWork") != null and panel.button(up) != null, "buttons shown")
	panel.button(up).pressed.emit()
	_check(world.state.orders.limit_of(_plank) == world.state.rules.production_limit_step, "+ adds a step")
	panel.button("PauseWork").pressed.emit()
	_check(mill.work_paused, "the button pauses")
	panel.free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)
