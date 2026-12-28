extends SceneTree
## Berry bushes and foragers: bushes generated with the seed (near forests, trees untouched),
## the berries / bush definitions (food_value, numbers in data), the nearest free full bush in
## the work area, one picker per bush, picking (the bush empties, the berries are carried home),
## regrowth after game hours (stopped by pause, faster at 5x), "No berries", the worker labels,
## a work area change, hauling to the storehouse, and the whole loop with real walking.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_foraging.gd

var _failures: int = 0
var _berries: ResourceDef = load("res://data/resources/berries.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _bush_def: BushDef = load("res://data/bushes/berry_bush.tres")
var _hut: BuildingDef = load("res://data/buildings/forager_hut.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _resource_catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _pick_work: GatherBerriesWork = load("res://data/work/gather_berries.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_definitions()
	_test_generation()
	_test_nearest_bush()
	_test_reservation()
	_test_picking_and_carrying_home()
	_test_labels()
	_test_no_berries_status()
	_test_waits_when_hut_is_full()
	_test_regrowth_by_game_time()
	_test_regrowth_pause_and_speed()
	_test_walkers_not_replanned()
	_test_work_area_change()
	_test_hauled_to_storehouse()
	_test_full_loop_by_walking()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x20 grass map with a forager hut at (2, 2) (tiles x 2-3, y 2-3, door tile (2, 4), work
## radius 8 from the footprint's middle (3, 3)).
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var bushes: BushService
	var hut: PlacedBuilding


func _make_world(map: MapData = null) -> World:
	var world := World.new()
	world.state = GameState.new(map if map != null else MapData.new(30, 20))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.bushes = world.system.workplaces.bushes
	world.hut = world.state.add_building(_hut, Vector2i(2, 2))
	return world


func _worker_inside(world: World, building: PlacedBuilding) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, building.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, building))
	return worker


## Pretends the worker walked its whole route.
func _walk(worker: Worker, world: World) -> void:
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)


func _tile(world: World, cell: Vector2i) -> MapData.Tile:
	return world.state.map.get_tile(cell.x, cell.y)


func _bush_of(worker: Worker) -> Vector2i:
	var task := worker.task as PickBerriesTask
	return task.bush_cell if task != null else Vector2i(-1, -1)


## Real time passes with the game clock in charge (pause and speed matter), like Main does.
func _advance_clock(world: World, real_seconds: float) -> void:
	var game_delta := world.state.clock.advance(real_seconds)
	for step in world.state.clock.sim_steps(game_delta):
		world.system.tick(step)


func _test_definitions() -> void:
	_check(_berries.food_value > 0.0, "berries have a food value (%.1f)" % _berries.food_value)
	_check(_wood.food_value == 0.0 and _stone.food_value == 0.0, "wood and stone are not food")
	_check(_food.food_value > 0.0, "the old food resource is food too")
	_check(_berries in _resource_catalog.resources, "berries are in the resource catalog")
	_check(_bush_def.berries_per_harvest == 4 and _bush_def.pick_time_seconds == 3.0 and _bush_def.regrow_game_hours == 12.0, "the berry bush numbers come from its file")
	_check(_bush_def.yields == _berries, "the bush yields berries")
	_check(_terrain.find(_bush_def.full_tile).bush == _bush_def, "the full tile holds the bush")
	_check(_terrain.find(_bush_def.empty_tile).regrows_of == _bush_def and _terrain.find(_bush_def.empty_tile).bush == null, "the empty tile regrows it and can't be picked")
	_check(_hut.output == _berries and _hut.worker_slots == 2 and _hut.work == _pick_work, "the forager hut outputs berries and picks them")
	_check(_hut.storage.get(_berries, 0) >= 10, "the hut can hold a full haul of berries")
	_check(_storehouse.storage.get(_berries, 0) > 0, "the storehouse can store berries")
	_check(_hut.required_profession != null and _hut.required_profession.id == &"forager", "the hut needs foragers")
	_check(_pick_work.no_bushes_status == "No berries", "the status text is in the data")


func _test_generation() -> void:
	var settings: MapSettings = load("res://data/default_map_settings.tres")
	var map := MapGenerator.generate(settings)
	var bushes := map.count(MapData.Tile.BERRY_BUSH)
	print("  default map: %d bushes" % bushes)
	_check(bushes > 0, "the default map has bushes")
	_check(map.count(MapData.Tile.BERRY_BUSH_EMPTY) == 0, "a new map has no empty bushes")
	_check(MapGenerator.generate(settings).equals(map), "the same seed gives the same bushes")
	var other := settings.duplicate() as MapSettings
	other.map_seed = settings.map_seed + 1
	_check(not MapGenerator.generate(other).equals(map), "another seed gives another map")
	var none := settings.duplicate() as MapSettings
	none.bush_density = 0.0
	var plain := MapGenerator.generate(none)
	_check(plain.count(MapData.Tile.BERRY_BUSH) == 0, "bush density 0 makes no bushes")
	var same_trees := true
	for y in map.height:
		for x in map.width:
			var a := plain.get_tile(x, y)
			var b := map.get_tile(x, y)
			if (a == MapData.Tile.TREE) != (b == MapData.Tile.TREE) or (a == MapData.Tile.STONE) != (b == MapData.Tile.STONE):
				same_trees = false
	_check(same_trees, "bushes never move a tree or a stone")
	var near_forest := true
	var reach := settings.bush_edge_distance + settings.bush_cluster_radius
	for y in map.height:
		for x in map.width:
			# Bushes within `reach` of the edge may belong to a forest in the next world cell.
			var inside := x >= reach and y >= reach and x < map.width - reach and y < map.height - reach
			if inside and map.get_tile(x, y) == MapData.Tile.BERRY_BUSH and not _tree_within(plain, x, y, reach):
				near_forest = false
	_check(near_forest, "every bush is near a forest")


func _tree_within(map: MapData, x: int, y: int, distance: int) -> bool:
	for dy in range(-distance, distance + 1):
		for dx in range(-distance, distance + 1):
			if map.in_bounds(x + dx, y + dy) and map.get_tile(x + dx, y + dy) == MapData.Tile.TREE:
				return true
	return false


func _test_nearest_bush() -> void:
	var world := _make_world()
	var near := Vector2i(6, 6)
	var far := Vector2i(10, 4)
	var outside := Vector2i(20, 15)
	for cell in [near, far, outside]:
		world.state.set_tile(cell, MapData.Tile.BERRY_BUSH)
	_check(not world.service.is_walkable(near), "a bush is solid")
	_check(world.bushes.bush_at(near) == _bush_def, "bush_at finds the bush")
	_check(world.bushes.bush_at(Vector2i(0, 0)) == null, "grass is no bush")
	var free := world.bushes.free_bushes_in_range(world.hut)
	_check(near in free and far in free and not outside in free, "free bushes: the ones in the work radius only")
	var found := world.bushes.find_nearest(world.hut, world.hut.entrance_cell())
	_check(not found.is_empty() and found["cell"] == near, "the nearest bush to walk to is chosen")
	var path: Array[Vector2i] = found["path"]
	_check(absi(path[-1].x - near.x) + absi(path[-1].y - near.y) == 1, "the path ends beside the bush")
	world.state.set_tile(near, MapData.Tile.BERRY_BUSH_EMPTY)
	_check(world.bushes.bush_at(near) == null, "an empty bush is not picked")
	found = world.bushes.find_nearest(world.hut, world.hut.entrance_cell())
	_check(found["cell"] == far, "with the near bush empty, the next one is chosen")
	world.hut.set_work_area(Rect2i(8, 2, 6, 6))
	_check(world.bushes.free_bushes_in_range(world.hut) == [far], "a chosen work area limits the bushes")
	# The search remembers which tiles hold a bush: a change must still be noticed.
	var grown := Vector2i(9, 3)
	world.state.set_tile(grown, MapData.Tile.BERRY_BUSH)
	_check(grown in world.bushes.free_bushes_in_range(world.hut), "a bush that grows after a search is found")
	world.hut.set_work_area(Rect2i(2, 8, 4, 4))
	world.state.set_tile(far, MapData.Tile.BERRY_BUSH_EMPTY)
	world.hut.set_work_area(Rect2i(8, 2, 6, 6))
	_check(world.bushes.free_bushes_in_range(world.hut) == [grown], "a bush emptied while the area was elsewhere is gone")


func _test_reservation() -> void:
	var world := _make_world()
	var bush := Vector2i(6, 6)
	world.state.set_tile(bush, MapData.Tile.BERRY_BUSH)
	var a := world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	var b := world.system.spawn_worker_at(_unit, Vector2i(11, 10))
	_check(world.bushes.reserve(bush, a) and world.bushes.reserved_by(bush) == a, "a forager can claim a bush")
	_check(not world.bushes.reserve(bush, b), "a second forager can't claim it")
	_check(world.bushes.free_bushes_in_range(world.hut).is_empty(), "a claimed bush is not free")
	_check(not world.bushes.reserve(Vector2i(0, 0), b), "grass can't be claimed")
	world.bushes.release(bush)
	_check(world.bushes.reserve(bush, b), "after release another can claim it")
	world.bushes.release_stale()
	_check(not world.bushes.is_reserved(bush), "a claim of a worker that is not going there is dropped")
	# Two foragers in one hut with two bushes pick different ones.
	var other := Vector2i(7, 7)
	world.state.set_tile(other, MapData.Tile.BERRY_BUSH)
	var first := _worker_inside(world, world.hut)
	var second := _worker_inside(world, world.hut)
	world.system.tick(1.0)
	_check(first.task is PickBerriesTask and second.task is PickBerriesTask, "both foragers set off")
	_check(_bush_of(first) != _bush_of(second), "they go to different bushes")


func _test_picking_and_carrying_home() -> void:
	var world := _make_world()
	var bush := Vector2i(6, 6)
	world.state.set_tile(bush, MapData.Tile.BERRY_BUSH)
	var worker := _worker_inside(world, world.hut)
	_check(TestHelpers.tick_until(world.system, worker, Worker.State.TO_BUSH), "the forager goes to the bush")
	_check(_bush_of(worker) == bush, "it picked the bush")
	_walk(worker, world)
	_check(worker.state == Worker.State.PICKING, "beside the bush it picks")
	world.system.tick(_bush_def.pick_time_seconds - 0.5)
	_check(_tile(world, bush) == MapData.Tile.BERRY_BUSH, "the bush is full until pick_time is up")
	world.system.tick(0.6)
	_check(_tile(world, bush) == MapData.Tile.BERRY_BUSH_EMPTY, "after pick_time the bush is empty")
	_check(not world.bushes.is_reserved(bush), "picking ends the claim")
	_check(worker.carried_resource == _berries and worker.carried_amount == _bush_def.berries_per_harvest, "it carries the bush's berries")
	_check(worker.state == Worker.State.TO_WORKPLACE, "and walks home")
	_check(WorkerText.state_text(worker) == "Carrying 4 berries", "its label says Carrying 4 berries")
	_check(world.hut.storage.free_space(_berries) == _hut.storage[_berries] - 4, "room for them is promised at the hut")
	_walk(worker, world)
	_check(world.hut.storage.get_amount(_berries) == 4, "the berries are in the hut")
	_check(worker.carried_amount == 0 and worker.state == Worker.State.AT_WORKPLACE, "the forager is inside again, empty-handed")
	_check(world.state.stockpile.total(_berries) == 4, "berries in the hut are already the player's")
	_check(FoodFinder.new(world.state, world.service).has_food(), "and settlers can eat them there")


func _test_labels() -> void:
	var world := _make_world()
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.BERRY_BUSH)
	var worker := _worker_inside(world, world.hut)
	TestHelpers.tick_until(world.system, worker, Worker.State.TO_BUSH)
	_check(worker.task is PickBerriesTask and WorkerText.state_text(worker) == "Going to bushes", "the label says Going to bushes")
	_walk(worker, world)
	_check(WorkerText.state_text(worker) == "Picking berries", "the label says Picking berries")


func _test_no_berries_status() -> void:
	var world := _make_world()
	var worker := _worker_inside(world, world.hut)
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE, "with no bush it stays inside")
	_check(world.hut.status == "No berries", "the hut says No berries")
	_check(WorkerText.state_text(worker) == "Idle: no berries", "the worker's label says it is idle")
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.BERRY_BUSH_EMPTY)
	world.system.tick(1.0)
	_check(world.hut.status == "No berries", "an empty bush is not berries")
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.BERRY_BUSH)
	world.system.tick(1.0)
	_check(world.hut.status == "" and worker.state == Worker.State.TO_BUSH, "a full bush appears: the warning goes and it sets off")


func _test_waits_when_hut_is_full() -> void:
	var world := _make_world()
	var bush := Vector2i(6, 6)
	world.state.set_tile(bush, MapData.Tile.BERRY_BUSH)
	world.hut.storage.add_produced(_berries, _hut.storage[_berries] - 2)   # only 2 berries of room
	var worker := _worker_inside(world, world.hut)
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE, "with no room for a full harvest it stays inside")
	_check(_tile(world, bush) == MapData.Tile.BERRY_BUSH, "the bush keeps its berries")
	world.hut.storage.remove_available(_berries, 10)
	world.system.tick(1.0)
	_check(worker.state == Worker.State.TO_BUSH, "once there is room it goes")
	# Room disappears while it picks: it goes back inside instead of standing at the bush.
	_walk(worker, world)
	world.hut.storage.add_produced(_berries, world.hut.storage.free_space(_berries))
	world.system.tick(20.0)
	_check(worker.task is GoToWorkTask and _tile(world, bush) == MapData.Tile.BERRY_BUSH, "full hut: it goes home and the bush keeps its berries")
	_check(world.bushes.reserved_by(bush) != worker, "the bush is free again")


func _test_regrowth_by_game_time() -> void:
	var world := _make_world()
	var cell := Vector2i(6, 6)
	world.state.set_tile(cell, MapData.Tile.BERRY_BUSH)
	var growth := world.system.workplaces.growth
	_check(not growth.is_growing(cell), "a full bush is not regrowing")
	world.state.set_tile(cell, MapData.Tile.BERRY_BUSH_EMPTY)
	var seconds := _bush_def.regrow_game_hours * world.state.clock.def.seconds_per_game_hour
	_check(growth.is_growing(cell) and growth.regrowing_bush_count() == 1, "an empty bush starts regrowing")
	_check(is_equal_approx(growth.time_left(cell), seconds), "it needs regrow_game_hours of game time (%.0f s)" % seconds)
	world.system.tick(seconds - 1.0)
	_check(_tile(world, cell) == MapData.Tile.BERRY_BUSH_EMPTY, "just before that it is still empty")
	world.system.tick(1.0)
	_check(_tile(world, cell) == MapData.Tile.BERRY_BUSH, "after regrow_game_hours it is full again")
	_check(not growth.is_growing(cell), "and no longer regrowing")
	_check(world.bushes.bush_at(cell) != null, "foragers can pick it again")


func _test_regrowth_pause_and_speed() -> void:
	var world := _make_world()
	var cell := Vector2i(6, 6)
	world.state.set_tile(cell, MapData.Tile.BERRY_BUSH_EMPTY)
	var seconds := _bush_def.regrow_game_hours * world.state.clock.def.seconds_per_game_hour
	world.state.clock.set_paused(true)
	_advance_clock(world, seconds * 10.0)
	_check(_tile(world, cell) == MapData.Tile.BERRY_BUSH_EMPTY, "while the game is paused, the bush does not regrow")
	world.state.clock.set_paused(false)
	_advance_clock(world, seconds - 5.0)   # 5 game seconds left
	_check(_tile(world, cell) == MapData.Tile.BERRY_BUSH_EMPTY, "at 1x it needs the full time")
	world.state.clock.set_speed(5)
	_advance_clock(world, 0.5)   # 2.5 game seconds
	_check(_tile(world, cell) == MapData.Tile.BERRY_BUSH_EMPTY, "(setup) 2.5 more game seconds is not enough")
	_advance_clock(world, 1.0)   # 5 more
	_check(_tile(world, cell) == MapData.Tile.BERRY_BUSH, "at 5x the last seconds pass 5 times as fast")



## A bush emptying or regrowing stays solid, so a walking worker keeps its route and walk
## (re-planning first sends it back to its tile centre, which looked like shaking). A walkable
## tile that turns solid (a tree) still makes it re-plan.
func _test_walkers_not_replanned() -> void:
	var world := _make_world()
	var bush := Vector2i(20, 10)
	world.state.set_tile(bush, MapData.Tile.BERRY_BUSH)
	var worker := world.system.spawn_worker_at(_unit, Vector2i(14, 10))
	world.state.execute(AssignWorkerCommand.new(worker, world.hut))
	world.system.tick(0.1)
	world.system.move_workers(0.1)
	_check(worker.state == Worker.State.TO_WORKPLACE and not worker.route.is_empty(), "(setup) the worker is walking to work")
	var replans: Array[int] = [0]
	worker.route_changed.connect(func() -> void: replans[0] += 1)
	world.state.set_tile(bush, MapData.Tile.BERRY_BUSH_EMPTY)
	world.state.set_tile(bush, MapData.Tile.BERRY_BUSH)
	_check(replans[0] == 0, "a bush emptying or regrowing does not re-plan a walking worker")
	world.state.set_tile(worker.route[-1] if worker.route.size() > 1 else Vector2i(8, 6), MapData.Tile.TREE)
	_check(replans[0] > 0, "a tree appearing on its way still does")

func _test_work_area_change() -> void:
	var world := _make_world()
	var bush := Vector2i(6, 6)
	world.state.set_tile(bush, MapData.Tile.BERRY_BUSH)
	var worker := _worker_inside(world, world.hut)
	TestHelpers.tick_until(world.system, worker, Worker.State.TO_BUSH)
	_check(world.bushes.reserved_by(bush) == worker, "(setup) the bush is claimed")
	world.state.execute(SetWorkAreaCommand.new(world.hut, Rect2i(10, 10, 4, 4)))
	_check(not worker.task is PickBerriesTask and worker.state != Worker.State.TO_BUSH, "a new area without the bush makes the forager drop the task and go back to work")
	_check(not world.bushes.is_reserved(bush), "and the claim is released")


func _test_hauled_to_storehouse() -> void:
	var world := _make_world()
	var store := world.state.add_building(_storehouse, Vector2i(14, 2))
	world.hut.storage.add_produced(_berries, 10)
	world.system.spawn_worker_at(_unit, store.entrance_cell())
	world.system.plan_jobs()
	_check(world.system.board.open_jobs().size() > 0, "(setup) a haul from the hut to the storehouse is planned")
	TestHelpers.run_until(world.system, func() -> bool: return store.storage.get_amount(_berries) >= 10, 120.0)
	_check(store.storage.get_amount(_berries) == 10, "10 berries reached the storehouse")
	_check(world.hut.storage.get_amount(_berries) == 0, "the hut is empty again")


func _test_full_loop_by_walking() -> void:
	var world := _make_world()
	world.state.add_building(_storehouse, Vector2i(14, 2))
	var bushes: Array[Vector2i] = [Vector2i(6, 6), Vector2i(7, 6), Vector2i(8, 6), Vector2i(6, 8)]
	for cell in bushes:
		world.state.set_tile(cell, MapData.Tile.BERRY_BUSH)
	var forager := world.system.spawn_worker_at(_unit, Vector2i(14, 10))
	world.state.execute(AssignWorkerCommand.new(forager, world.hut))
	world.system.spawn_worker_at(_unit, Vector2i(15, 10))   # a hauler for the storehouse
	var seconds := TestHelpers.run_until(world.system, func() -> bool: return world.state.stockpile.total(_berries) >= 10, 400.0)
	_check(world.state.stockpile.total(_berries) >= 10, "the forager picked, carried home, and haulers brought 10 berries to the storehouse (%.0f s)" % seconds)
	var picked := 0
	for cell in bushes:
		if _tile(world, cell) != MapData.Tile.BERRY_BUSH:
			picked += 1
	_check(picked >= 3, "at least 3 bushes were picked (%d)" % picked)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
