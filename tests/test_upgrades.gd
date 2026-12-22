extends SceneTree
## Building upgrades: the command, the building working meanwhile, delivery and build work,
## the swap to the next tier, demolishing and saving half-way through.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_upgrades.gd

const STEP := 0.1

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _plank: ResourceDef = load("res://data/resources/plank.tres")
var _cut_stone: ResourceDef = load("res://data/resources/cut_stone.tres")
var _brick: ResourceDef = load("res://data/resources/brick.tres")
var _glass: ResourceDef = load("res://data/resources/glass.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _worker: UnitDef = load("res://data/units/worker.tres")


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var store: PlacedBuilding
	var house: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_data()
	_test_refusals()
	_test_house_upgrade()
	_test_storehouse_upgrade_from_itself()
	_test_demolish_during_upgrade()
	_test_save_load()
	_test_workplace_upgrades()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + message)


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 14))
	world.state.rules = (load("res://data/game_rules.tres") as GameRulesDef).duplicate()
	world.state.rules.homeless_work_multiplier = 1.0
	world.service = PathfindingService.new(world.state, load("res://data/terrain_catalog.tres"))
	world.system = WorkerSystem.new(world.state, world.service)
	world.store = world.state.add_building(_storehouse, Vector2i(2, 2))
	world.house = world.state.add_building(_house, Vector2i(12, 5))
	return world


func _stock(world: World) -> void:
	for resource in [_plank, _cut_stone, _brick, _glass]:
		world.store.storage.deposit(resource, 60)


func _upgrade(world: World, building: PlacedBuilding) -> PlacedBuilding:
	var command := UpgradeBuildingCommand.new(building.grid_position)
	return command.site if world.state.execute(command) else null


## Workers walk instantly, like in test_construction.
func _run_until(world: World, condition: Callable, max_seconds: float = 200.0) -> bool:
	var seconds := 0.0
	while seconds < max_seconds:
		if condition.call():
			return true
		world.system.tick(STEP)
		for worker in world.system.workers:
			if worker.state != Worker.State.IDLE and worker.state != Worker.State.WORKING and not worker.route.is_empty():
				worker.tile = worker.route[-1]
				worker.on_route_finished(world.system.board, world.service)
		seconds += STEP
	return false


func _test_data() -> void:
	var used: Array[ResourceDef] = []
	var tiers := 0
	for type: BuildingDef in (load("res://data/building_catalog.tres") as BuildingCatalog).buildings:
		var next := type.upgrade_to
		if next == null:
			continue
		tiers += 1
		_check(next.footprint == type.footprint and next.entrance_offset == type.entrance_offset, "%s keeps the footprint and door" % next.id)
		_check(next.build_category == null, "%s is not in the build menu" % next.id)
		for resource in type.storage:
			_check(next.storage.get(resource, 0) >= type.storage[resource], "%s can hold what %s held" % [next.id, type.id])
		for resource in next.cost:
			used.append(resource)
	_check(tiers == 7, "seven upgrades (%d)" % tiers)
	_check(_plank in used and _cut_stone in used and _brick in used and _glass in used, "planks, cut stone, bricks and glass are all spent")


func _test_refusals() -> void:
	var world := _make_world()
	_check(_upgrade(world, world.house) == null, "refused without the materials")
	_stock(world)
	var site := _upgrade(world, world.house)
	_check(site != null and site.upgrade_of == world.house and world.house.upgrade_site == site, "the upgrade site is linked to the house")
	_check(world.state.building_at(world.house.grid_position) == world.house, "the house keeps its tile")
	_check(_upgrade(world, world.house) == null, "refused while one is running")
	_check(world.state.stockpile.total(_plank) == 40, "the planks are reserved")
	var other := world.state.add_building(load("res://data/buildings/mill.tres"), Vector2i(20, 5))
	_check(_upgrade(world, other) == null, "refused without a next tier")


func _test_house_upgrade() -> void:
	var world := _make_world()
	_stock(world)
	var resident := world.system.spawn_worker_at(_worker, Vector2i(8, 8))
	world.system.spawn_worker_at(_worker, Vector2i(9, 8))
	world.system.settle_homeless()
	_check(resident.home == world.house, "(setup) lives in the house")
	_upgrade(world, world.house)
	_check(not world.house.is_under_construction() and resident.home == world.house, "still lived in during the upgrade")
	_check(_run_until(world, func() -> bool: return world.house.type.id == &"timber_house"), "it becomes a timber house")
	_check(world.house.upgrade_site == null and world.state.buildings.size() == 2, "the site is gone")
	_check(world.house.type.beds() == 5 and resident.home == world.house, "more beds, same residents")
	_check(world.house.display_name == "Timber house 1", "new name (%s)" % world.house.display_name)
	_check(world.state.stockpile.total(_plank) == 40 and world.state.stockpile.total(_cut_stone) == 50, "paid exactly once")


## The goods come out of the very warehouse that is being upgraded (nowhere to walk).
func _test_storehouse_upgrade_from_itself() -> void:
	var world := _make_world()
	_stock(world)
	world.store.storage.deposit(_wood, 50)
	world.system.spawn_worker_at(_worker, Vector2i(8, 8))
	var keeper := world.system.spawn_worker_at(_worker, Vector2i(9, 8))
	world.state.execute(AssignWorkerCommand.new(keeper, world.store))
	_upgrade(world, world.store)
	_check(world.store.is_warehouse() and world.state.stockpile.total(_wood) == 50, "still a warehouse during the upgrade")
	_check(_run_until(world, func() -> bool: return world.store.type.id == &"large_storehouse"), "it becomes a large storehouse")
	_check(world.state.stockpile.total(_wood) == 50, "its stock is counted once")
	_check(world.state.stockpile.warehouses().size() == 1, "listed once")
	_check(world.store.storage.capacity_of(_wood) == 400 and world.store.type.worker_slots == 3, "double room, 3 slots")
	_check(world.state.workplace_of(keeper) == world.store, "the hauler stays")


func _test_demolish_during_upgrade() -> void:
	var world := _make_world()
	_stock(world)
	world.system.spawn_worker_at(_worker, Vector2i(8, 8))
	var site := _upgrade(world, world.house)
	_check(_run_until(world, func() -> bool: return not site.storage.is_empty()), "(setup) something was delivered")
	var command := DemolishBuildingCommand.new(world.house.grid_position)
	_check(world.state.execute(command), "the house can be demolished mid-upgrade")
	_check(world.state.buildings.size() == 1, "house and site are both gone")
	_check(world.state.stockpile.total(_plank) == 60 and world.state.stockpile.total(_cut_stone) == 60, "all materials are back")
	_check(command.refund.get(_wood, 0) == 15, "plus half the house's wood")


func _test_save_load() -> void:
	var world := _make_world()
	_stock(world)
	world.system.spawn_worker_at(_worker, Vector2i(8, 8))
	var site := _upgrade(world, world.house)
	_run_until(world, func() -> bool: return not site.storage.is_empty())
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	var data := SaveBuildingSerializer.write(world.state, world.system)
	var loaded := GameState.new(MapData.new(30, 14))
	var buildings := SaveBuildingSerializer.apply(JSON.parse_string(JSON.stringify(data)), loaded, ctx)
	_check(buildings.size() == 3, "three entries load")
	var house := loaded.building_at(Vector2i(12, 5))
	_check(house.type.id == &"house" and house.upgrade_site != null, "the upgrade is still running")
	if house.upgrade_site == null:
		return
	_check(house.upgrade_site.storage.get_amount(_plank) == site.storage.get_amount(_plank), "with its delivered materials")
	loaded.finish_construction(house.upgrade_site)
	_check(house.type.id == &"timber_house", "and it can finish")


## Every workplace tier: one more worker, same crew and work area after the swap.
func _test_workplace_upgrades() -> void:
	for id in ["woodcutter", "quarry", "sawmill", "farmhouse"]:
		var type: BuildingDef = load("res://data/buildings/%s.tres" % id)
		var next := type.upgrade_to
		_check(next.worker_slots == type.worker_slots + 1 and next.required_profession == type.required_profession
			and next.output == type.output and next.work == type.work, "%s: one more worker, same job" % next.id)
		var world := _make_world()
		_stock(world)
		var building := world.state.add_building(type, Vector2i(20, 5))
		var worker := world.system.spawn_worker_at(_worker, Vector2i(8, 8))
		world.state.execute(AssignWorkerCommand.new(worker, building))
		var area := Rect2i(17, 3, 3, 3)
		if type.max_work_distance > 0:
			building.set_work_area(area)
		world.state.research.catalog = load("res://data/research_catalog.tres")
		var lock := world.state.research.lock_for(next)
		_check(lock != null and lock.id == &"timber_framing", "%s needs Timber framing" % next.id)
		_check(_upgrade(world, building) == null, "%s: refused before the research" % next.id)
		world.state.research.done.append(lock.id)
		var site := _upgrade(world, building)
		_check(site != null, "%s: starts after the research" % next.id)
		if site == null:
			continue
		world.state.finish_construction(site)
		_check(building.type == next and world.state.workplace_of(worker) == building, "%s: the worker stays" % next.id)
		_check(not building.has_custom_work_area or building.work_area == area, "%s: keeps its work area" % next.id)
		var ctx := SaveContext.new()
		ctx.building_catalog = load("res://data/building_catalog.tres")
		_check(ctx.building_catalog.find(next.id) == next, "%s can be loaded from a save" % next.id)
