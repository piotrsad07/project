extends SceneTree
## Choosing which goods each storehouse accepts: a switched-off good is not brought there, what
## is inside stays usable and is moved to another storehouse after all other hauling, goods no
## storehouse accepts wait where they are, the choice is saved, and ruin loot is not lost.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_storehouse_filter.gd

const STEP := 0.05

var _failures: int = 0
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _large: BuildingDef = load("res://data/buildings/large_storehouse.tres")
var _pile: BuildingDef = load("res://data/buildings/pile.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _needs: VillageNeedsDef = load("res://data/village_needs.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_command()
	_test_deposits_skip_a_switched_off_good()
	_test_goods_move_out()
	_test_goods_stay_with_nowhere_to_go()
	_test_move_out_comes_last_and_hides_nothing()
	_test_unclaimed_and_claimed_trips_are_dropped()
	_test_warning()
	_test_ruin_loot_falls_on_a_pile()
	_test_save_round_trip()
	_test_upgrade_keeps_the_choice()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var a: PlacedBuilding
	var b: PlacedBuilding


## Two empty storehouses, a and b.
func _make_world(with_b: bool = true) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.a = world.state.add_building(_storehouse, Vector2i(2, 2))
	if with_b:
		world.b = world.state.add_building(_storehouse, Vector2i(14, 2))
	return world


func _switch(world: World, building: PlacedBuilding, resource: ResourceDef, accept: bool) -> bool:
	var goods: Array[ResourceDef] = [resource]
	return world.state.execute(SetStorehouseGoodsCommand.new(building.grid_position, goods, accept))


func _run(world: World, seconds: float) -> void:
	var passed := 0.0
	while passed < seconds:
		world.system.tick(STEP)
		world.system.move_workers(STEP)
		passed += STEP


func _test_command() -> void:
	var world := _make_world()
	_check(world.a.storage.accepts(_wood), "a new storehouse accepts everything")
	_check(not _switch(world, world.a, _wood, true), "accepting an accepted good is refused")
	_check(_switch(world, world.a, _wood, false), "wood can be switched off")
	_check(not world.a.storage.accepts(_wood) and world.a.storage.free_space(_wood) == 0, "no room for a switched-off good")
	_check(not _switch(world, world.a, _wood, false), "switching it off twice is refused")
	_check(_switch(world, world.a, _wood, true) and world.a.storage.free_space(_wood) == 200, "and on again")
	var pile := world.state.add_pile(_pile, Vector2i(10, 10), 0, {_wood: 5} as Dictionary[ResourceDef, int])
	_check(not _switch(world, pile, _wood, false), "a pile has no tick boxes")


func _test_deposits_skip_a_switched_off_good() -> void:
	var world := _make_world()
	_switch(world, world.a, _wood, false)
	var left := world.state.stockpile.add({_wood: 30, _stone: 10} as Dictionary[ResourceDef, int])
	_check(left.is_empty(), "everything found room")
	_check(world.a.storage.get_amount(_wood) == 0 and world.b.storage.get_amount(_wood) == 30, "wood went to b")
	_check(world.a.storage.get_amount(_stone) == 10, "stone still goes into a")


func _test_goods_move_out() -> void:
	var world := _make_world()
	world.a.storage.deposit(_wood, 30)
	world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	_switch(world, world.a, _wood, false)
	_check(world.state.stockpile.total(_wood) == 30, "wood inside still counts")
	_run(world, 60.0)
	_check(world.a.storage.get_amount(_wood) == 0 and world.b.storage.get_amount(_wood) == 30,
			"the wood was carried to b (%d, %d)" % [world.a.storage.get_amount(_wood), world.b.storage.get_amount(_wood)])
	_check(world.system.board.open_jobs().is_empty(), "no jobs left over")


func _test_goods_stay_with_nowhere_to_go() -> void:
	var world := _make_world(false)
	world.a.storage.deposit(_wood, 30)
	world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	_switch(world, world.a, _wood, false)
	_run(world, 10.0)
	_check(world.a.storage.get_amount(_wood) == 30 and world.system.board.open_jobs().is_empty(), "the wood stays")
	var cost: Dictionary[ResourceDef, int] = {_wood: 30}
	_check(world.state.stockpile.spend(cost), "and can still be spent")


func _test_move_out_comes_last_and_hides_nothing() -> void:
	var world := _make_world()
	world.a.storage.deposit(_wood, 10)
	var pile := world.state.add_pile(_pile, Vector2i(24, 14), 0, {_stone: 10} as Dictionary[ResourceDef, int])
	_switch(world, world.a, _wood, false)
	var board := world.system.board
	_check(board.open_jobs().any(func(open_job: Job) -> bool: return open_job.moves_out), "a moving-out trip was posted")
	_check(board.unrequested_goods(world.a, _wood) == 10, "it does not keep the wood away from other jobs")
	var job := board.claim_nearest(RefCounted.new(), world.a.entrance_cell(), world.service, 10)
	_check(job != null and job.source == pile, "a far pile is hauled before a near moving-out trip")


func _test_unclaimed_and_claimed_trips_are_dropped() -> void:
	var world := _make_world()
	var pile := world.state.add_pile(_pile, Vector2i(20, 14), 0, {_wood: 10} as Dictionary[ResourceDef, int])
	var worker := world.system.spawn_worker_at(_unit, Vector2i(8, 10))
	var passed := 0.0
	while world.system.board.claimed_jobs().is_empty() and passed < 10.0:
		_run(world, STEP)
		passed += STEP
	var target: PlacedBuilding = world.system.board.claimed_jobs()[0].target
	var other := world.b if target == world.a else world.a
	_switch(world, target, _wood, false)
	_run(world, 60.0)
	_check(target.storage.get_amount(_wood) == 0 and other.storage.get_amount(_wood) == 10,
			"a trip that had not picked up goes to the other storehouse")
	_check(worker.carried_amount == 0 and pile.storage.is_empty(), "nothing is left on the way")
	_switch(world, other, _wood, false)
	_switch(world, target, _wood, true)
	_check(world.system.board.open_jobs().any(func(open_job: Job) -> bool: return open_job.moves_out), "a new moving-out trip")
	_switch(world, other, _wood, true)
	_check(world.system.board.open_jobs().is_empty(), "accepting it again drops the trip")


func _test_warning() -> void:
	var world := _make_world()
	var needs := VillageNeeds.new()
	needs.setup(world.state, world.system, _needs, load("res://data/hunger.tres"), _catalog)
	_switch(world, world.a, _wood, false)
	_switch(world, world.b, _wood, false)
	_check(not _warns(needs), "no warning while no wood is waiting")
	world.state.add_pile(_pile, Vector2i(20, 14), 0, {_wood: 10} as Dictionary[ResourceDef, int])
	_check(_warns(needs), "waiting wood that no storehouse takes is warned about")
	_switch(world, world.b, _wood, true)
	_check(not _warns(needs), "gone once a storehouse takes it")


func _warns(needs: VillageNeeds) -> bool:
	needs.tick(10.0)
	return needs.lines().any(func(line: VillageNeeds.Line) -> bool: return line.text == "No storehouse takes wood")


func _test_ruin_loot_falls_on_a_pile() -> void:
	var world := _make_world(false)
	world.state.rules = load("res://data/game_rules.tres")
	var goods: Array[ResourceDef] = []
	goods.assign(world.a.type.storage.keys())
	world.state.execute(SetStorehouseGoodsCommand.new(world.a.grid_position, goods, false))
	var cell := Vector2i(20, 10)
	world.state.set_tile(cell, MapData.Tile.RUIN)
	var expeditions := ExpeditionSystem.new(world.state, world.system)
	var loot: Dictionary[ResourceDef, int] = expeditions.fate(cell).loot
	expeditions.search({"cell": cell, "place": 0, "members": [] as Array[Worker]})
	var piles := world.state.stockpile.piles()
	_check(piles.size() == 1 and loot.keys().all(func(resource: ResourceDef) -> bool:
			return piles[0].storage.get_amount(resource) == loot[resource]), "all the loot lies in a pile")


func _test_save_round_trip() -> void:
	var world := _make_world()
	_switch(world, world.a, _wood, false)
	world.a.storage.put_back(_wood, 7)
	var data := SaveBuildingSerializer.write(world.state, world.system)
	_check(data[0].get("refused") == ["wood"] and not data[1].has("refused"), "only the choice is written")
	var context := SaveContext.new()
	context.resource_catalog = _catalog
	context.building_catalog = load("res://data/building_catalog.tres")
	var fresh := GameState.new(MapData.new(30, 20))
	var restored := SaveBuildingSerializer.apply(data, fresh, context)
	_check(not restored[0].storage.accepts(_wood) and restored[1].storage.accepts(_wood), "the choice is loaded")
	_check(restored[0].storage.get_amount(_wood) == 7, "with the goods inside")


func _test_upgrade_keeps_the_choice() -> void:
	var world := _make_world(false)
	_switch(world, world.a, _wood, false)
	world.a.storage.set_capacity(_large.storage)
	_check(not world.a.storage.accepts(_wood), "an upgraded storehouse keeps the choice")


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAILED: " + text)
