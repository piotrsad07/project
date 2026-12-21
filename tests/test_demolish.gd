extends SceneTree
## Checks demolishing buildings (rules only, no scene): the refund, where the ratio comes
## from, jobs and reservations, walkable tiles again, workers, and clicks that do nothing.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_demolish.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


## A 30x14 grass map with a woodcutter (x 2-3, y 2-3) holding 20 wood and a storehouse
## (x 20-21, y 8-9). The pathfinding service is made first, then the worker system.
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var cutter: PlacedBuilding
	var store: PlacedBuilding
	var removed: Array[PlacedBuilding] = []


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_refund_amounts_and_rounding()
	_test_rounding_of_floating_point_products()
	_test_refund_is_paid_into_the_stock()
	_test_ratio_comes_from_the_rules()
	_test_nothing_happens_on_empty_tiles_roads_and_trees()
	_test_building_is_removed_from_any_of_its_tiles()
	_test_tiles_are_walkable_again()
	_test_a_blocked_route_opens_up()
	_test_jobs_of_a_demolished_store_are_cancelled()
	_test_jobs_of_a_demolished_source_are_cancelled()
	_test_carried_goods_go_back_when_the_target_is_demolished()
	_test_other_jobs_are_untouched()
	_test_workers_of_a_demolished_house_are_homeless()
	_test_busy_workers_plan_again()
	_test_production_stops_with_the_building()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 14))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.cutter = world.state.add_building(_cutter, Vector2i(2, 2))
	world.store = world.state.add_building(_storehouse, Vector2i(20, 8))
	world.cutter.storage.add_produced(_wood, 20)
	world.state.building_removed.connect(func(building: PlacedBuilding) -> void: world.removed.append(building))
	return world


## A house with one resident already living in it (houses no longer spawn anyone).
func _add_house(world: World, cell: Vector2i) -> PlacedBuilding:
	var house := world.state.add_building(_house, cell)
	world.system.spawn_worker(_unit, house)
	return house


## A building type with this cost (nothing else matters for refunds).
func _type_with_cost(cost: Dictionary[ResourceDef, int]) -> BuildingDef:
	var type := BuildingDef.new()
	type.id = &"test_building"
	type.display_name = "Test building"
	type.cost = cost
	return type


func _demolish(state: GameState, cell: Vector2i) -> bool:
	return state.execute(DemolishBuildingCommand.new(cell))


func _test_refund_amounts_and_rounding() -> void:
	var cost: Dictionary[ResourceDef, int] = {_wood: 5, _stone: 3, _food: 1}
	var refund := DemolishBuildingCommand.refund_for(cost, 0.5)
	_check(refund.get(_wood, 0) == 2, "5 wood at 0.5 refunds 2 (2.5 rounded down)")
	_check(refund.get(_stone, 0) == 1, "3 stone at 0.5 refunds 1 (1.5 rounded down)")
	_check(not refund.has(_food), "1 food at 0.5 refunds nothing (0.5 rounded down)")
	var even: Dictionary[ResourceDef, int] = {_wood: 40, _stone: 10}
	var even_refund := DemolishBuildingCommand.refund_for(even, 0.5)
	_check(even_refund[_wood] == 20 and even_refund[_stone] == 5, "even costs split exactly: 40 -> 20, 10 -> 5")
	_check(DemolishBuildingCommand.refund_for({}, 0.5).is_empty(), "a free building refunds nothing")


## 0.29 x 100 is 28.999999999999996 in floating point, but it is 29 for a player.
func _test_rounding_of_floating_point_products() -> void:
	var hundred: Dictionary[ResourceDef, int] = {_wood: 100}
	_check(DemolishBuildingCommand.refund_for(hundred, 0.29)[_wood] == 29, "100 at 0.29 refunds 29, not 28")
	var ten: Dictionary[ResourceDef, int] = {_wood: 10}
	_check(DemolishBuildingCommand.refund_for(ten, 0.7)[_wood] == 7, "10 at 0.7 refunds 7")
	_check(DemolishBuildingCommand.refund_for(ten, 0.99)[_wood] == 9, "10 at 0.99 refunds 9 (rounded down, not up)")
	_check(DemolishBuildingCommand.refund_for(ten, 1.0)[_wood] == 10, "ratio 1.0 refunds everything")
	_check(DemolishBuildingCommand.refund_for(ten, 0.0).is_empty(), "ratio 0 refunds nothing")


func _test_refund_is_paid_into_the_stock() -> void:
	var state := StateFactory.with_goods(MapData.new(10, 10))
	var type := _type_with_cost({_wood: 5, _stone: 3, _food: 1})
	state.add_building(type, Vector2i(2, 2))
	var changes: Array[int] = []
	state.stockpile.changed.connect(func() -> void: changes.append(1))
	_check(_demolish(state, Vector2i(2, 2)), "demolishing a building works")
	_check(state.stockpile.total(_wood) == 2 and state.stockpile.total(_stone) == 1 and state.stockpile.total(_food) == 0, "the refund lands in the same stock the cost is paid from (2 wood, 1 stone)")
	_check(not changes.is_empty(), "so the resource bar is told")
	# Paying for a finished house and then demolishing it never gives back more than half.
	var rich := StateFactory.with_goods(MapData.new(10, 10), {_wood: 100})
	var house_cost: Dictionary[ResourceDef, int] = {_wood: 30}
	rich.stockpile.spend(house_cost)
	rich.add_building(_house, Vector2i(1, 1))
	_check(rich.stockpile.total(_wood) == 70, "(setup) a house costs 30 wood")
	_demolish(rich, Vector2i(1, 1))
	_check(rich.stockpile.total(_wood) == 85, "demolishing the house gives 15 back")


func _test_ratio_comes_from_the_rules() -> void:
	_check(GameRulesDef.new().refund_ratio == 0.5, "the default ratio is 0.5")
	var shipped: GameRulesDef = load("res://data/game_rules.tres")
	_check(shipped != null and shipped.refund_ratio == 0.5, "data/game_rules.tres has refund_ratio 0.5")
	var cases := {0.0: 0, 0.25: 10, 0.5: 20, 1.0: 40}
	for ratio in cases:
		var state := StateFactory.with_goods(MapData.new(10, 10))
		state.rules = GameRulesDef.new()
		state.rules.refund_ratio = ratio
		state.add_building(_cutter, Vector2i(2, 2))   # costs 40 wood
		_demolish(state, Vector2i(2, 2))
		_check(state.stockpile.total(_wood) == cases[ratio], "ratio %.2f on a 40 wood building refunds %d" % [ratio, cases[ratio]])


func _test_nothing_happens_on_empty_tiles_roads_and_trees() -> void:
	var map := MapData.new(10, 10)
	map.set_tile(5, 5, MapData.Tile.TREE)
	var state := StateFactory.with_goods(map, {_wood: 7})
	state.add_road(_road, Vector2i(3, 3))
	var events: Array[PlacedBuilding] = []
	state.building_removed.connect(func(building: PlacedBuilding) -> void: events.append(building))
	for cell in [Vector2i(1, 1), Vector2i(3, 3), Vector2i(5, 5), Vector2i(-1, -1), Vector2i(50, 50)]:
		_check(not _demolish(state, cell), "demolishing tile %s does nothing" % cell)
	_check(events.is_empty() and state.stockpile.total(_wood) == 7, "no signal and no refund")
	_check(state.road_at(Vector2i(3, 3)) == _road, "a road is untouched")


func _test_building_is_removed_from_any_of_its_tiles() -> void:
	var world := _make_world()
	_check(world.state.building_at(Vector2i(3, 3)) == world.cutter, "(setup) the 2x2 woodcutter covers (3,3)")
	_check(_demolish(world.state, Vector2i(3, 3)), "clicking any tile of a building demolishes it, not just its corner")
	_check(world.removed == [world.cutter] and not world.state.buildings.has(world.cutter), "it is gone from the building list and the signal was sent once")
	for cell in world.cutter.cells():
		_check(world.state.building_at(cell) == null, "tile %s is free" % cell)
	_check(not _demolish(world.state, Vector2i(3, 3)), "a second click on the same spot does nothing")


func _test_tiles_are_walkable_again() -> void:
	var world := _make_world()
	var cells := world.store.cells()
	for cell in cells:
		_check(not world.service.is_walkable(cell), "(setup) tile %s is solid while the building stands" % cell)
	_demolish(world.state, cells[0])
	for cell in cells:
		_check(world.service.is_walkable(cell), "tile %s is walkable again" % cell)
		_check(is_equal_approx(world.service.get_cost(cell), 1.0) and world.service.speed_factor(cell) == 1.0, "and has plain grass weight and speed")
	var can_build := world.state.can_place(_storehouse, Vector2i(20, 8))
	_check(can_build, "a new building can be placed there")


## A full wall of 1x1 buildings splits the map; demolishing one piece opens a route.
func _test_a_blocked_route_opens_up() -> void:
	var state := GameState.new(MapData.new(20, 10))
	var service := PathfindingService.new(state, _terrain)
	var wall := _type_with_cost({})
	for y in 10:
		state.add_building(wall, Vector2i(10, y))
	_check(service.find_path(Vector2i(5, 5), Vector2i(15, 5)).is_empty(), "(setup) the wall blocks every route")
	_demolish(state, Vector2i(10, 5))
	var path := service.find_path(Vector2i(5, 5), Vector2i(15, 5))
	_check(not path.is_empty() and path.has(Vector2i(10, 5)), "after demolishing one piece there is a route, through the gap")


func _test_jobs_of_a_demolished_store_are_cancelled() -> void:
	var world := _make_world()
	var house := _add_house(world, Vector2i(8, 8))
	world.system.plan_jobs()
	var worker := world.system.workers[0]
	_check(world.system.board.open_jobs().size() == 2, "(setup) two jobs of 10 wood are posted")
	_check(world.cutter.storage.available_to_take(_wood) == 20 and world.store.storage.free_space(_wood) == 200, "(setup) posting promises nothing: the wood and the room are still free")
	# One open and one claimed (worker still walking to the pickup).
	worker.try_claim(world.system.board, world.service)
	_check(worker.state == Worker.State.TO_PICKUP, "(setup) the worker is on its way to the pickup")
	_demolish(world.state, world.store.grid_position)
	_check(world.system.board.open_jobs().is_empty() and world.system.board.claimed_jobs().is_empty(), "every job that delivers to the demolished store is cancelled")
	_check(worker.state == Worker.State.IDLE and worker.job == null and worker.route.is_empty(), "the worker on such a job goes idle")
	_check(world.cutter.storage.available_to_take(_wood) == 20, "and the promised wood at the source is free again")
	_check(house != null and world.state.buildings.has(house), "(the house is still there)")


func _test_jobs_of_a_demolished_source_are_cancelled() -> void:
	var world := _make_world()
	_add_house_and_claim(world)
	var worker := world.system.workers[0]
	_demolish(world.state, world.cutter.grid_position)
	_check(world.system.board.open_jobs().is_empty() and world.system.board.claimed_jobs().is_empty(), "every job that picks up from the demolished building is cancelled")
	_check(worker.state == Worker.State.IDLE and worker.job == null, "the worker on such a job goes idle")
	_check(world.store.storage.free_space(_wood) == 200 - world.store.storage.get_amount(_wood), "and the room promised at the store is free again (only the 20 wood refund is inside)")


func _add_house_and_claim(world: World) -> void:
	_add_house(world, Vector2i(8, 8))
	world.system.plan_jobs()
	world.system.workers[0].try_claim(world.system.board, world.service)


## The worker already holds the wood; its target disappears. The wood goes back to the source.
func _test_carried_goods_go_back_when_the_target_is_demolished() -> void:
	var world := _make_world()
	_add_house_and_claim(world)
	var worker := world.system.workers[0]
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)   # arrives at the pickup, takes the wood
	_check(worker.state == Worker.State.TO_TARGET and worker.carried_amount == 10, "(setup) the worker carries 10 wood")
	_check(world.cutter.storage.get_amount(_wood) == 10, "(setup) the source has 10 left")
	_demolish(world.state, world.store.grid_position)
	_check(worker.state == Worker.State.IDLE and worker.carried_amount == 0 and worker.carried_resource == null, "the worker stops carrying")
	_check(world.cutter.storage.get_amount(_wood) == 20 and world.cutter.storage.available_to_take(_wood) == 20, "the 10 wood is back at the source and not promised to anyone")
	_check(world.system.board.claimed_jobs().is_empty() and world.system.board.open_jobs().is_empty(), "no jobs are left")


func _test_other_jobs_are_untouched() -> void:
	var world := _make_world()
	var house := _add_house(world, Vector2i(8, 8))
	var spare := _add_house(world, Vector2i(14, 4))
	world.system.plan_jobs()
	var before := world.system.board.open_jobs().size()
	_demolish(world.state, spare.grid_position)
	_check(world.system.board.open_jobs().size() == before and before == 2, "demolishing a building with no jobs leaves the jobs alone")
	_check(world.cutter.storage.available_to_take(_wood) == 20, "and nothing is promised (no worker has claimed a job)")
	_check(house != null, "(setup done)")


func _test_workers_of_a_demolished_house_are_homeless() -> void:
	var world := _make_world()
	var house := _add_house(world, Vector2i(8, 8))
	var other := _add_house(world, Vector2i(14, 4))
	_check(world.system.workers.size() == 2, "(setup) two houses, two workers")
	var worker := world.system.workers_of(house)[0]
	_demolish(world.state, house.grid_position)
	_check(world.system.workers.size() == 2 and world.system.workers.has(worker), "the worker is not deleted")
	_check(worker.home == null and worker.state == Worker.State.IDLE, "it has no home and is idle")
	_check(world.system.workers_of(other).size() == 1 and world.system.workers_of(other)[0].home == other, "the other house's worker is untouched")
	world.system.plan_jobs()
	_check(worker.try_claim(world.system.board, world.service), "a homeless worker can still take work")
	_check(world.system.workers.size() == 2, "and no replacement worker was spawned")


## A worker on its way plans its route again, because the freed tiles can give a shorter way.
func _test_busy_workers_plan_again() -> void:
	var state := GameState.new(MapData.new(30, 14))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_cutter, Vector2i(2, 6))
	var store := state.add_building(_storehouse, Vector2i(24, 6))
	cutter.storage.add_produced(_wood, 20)
	var wall := _type_with_cost({})
	for y in range(3, 11):   # a wall with gaps only at the top and bottom
		state.add_building(wall, Vector2i(12, y))
	system.spawn_worker(_unit, state.add_building(_house, Vector2i(6, 6)))
	system.plan_jobs()
	var worker := system.workers[0]
	worker.try_claim(system.board, service)
	var route_before := worker.route.duplicate()
	var changes: Array[int] = []
	worker.route_changed.connect(func() -> void: changes.append(1))
	_demolish(state, Vector2i(12, 6))
	_check(not changes.is_empty(), "the busy worker was told to plan its route again")
	_check(worker.state == Worker.State.TO_PICKUP and not worker.route.is_empty(), "and it still has a route to its pickup")
	_check(worker.route.size() <= route_before.size(), "which is not longer than before (%d <= %d tiles)" % [worker.route.size(), route_before.size()])
	_check(store != null, "(setup done)")


func _test_production_stops_with_the_building() -> void:
	var world := _make_world()
	world.system.tick(5.0)
	_demolish(world.state, world.cutter.grid_position)
	var store_before := world.store.storage.get_amount(_wood)
	world.system.tick(60.0)
	_check(world.store.storage.get_amount(_wood) == store_before and world.system.board.open_jobs().is_empty(), "a demolished woodcutter makes nothing and posts no jobs")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
