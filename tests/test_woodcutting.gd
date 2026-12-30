extends SceneTree
## Woodcutters chopping trees: the nearest reachable tree inside the work radius, trees
## reserved so two woodcutters never chop the same one, the stump becoming walkable, log piles
## appearing and being emptied in trips, wood reaching the building (and then the warehouse),
## other workers leaving a woodcutter's log pile alone until it lets go, and no trees = idle.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_woodcutting.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _tree_def: TreeDef = (load("res://data/terrain/trees.tres") as TerrainDef).tree


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_nearest_tree_in_range()
	_test_tree_reservation()
	_test_stump_becomes_walkable()
	_test_log_pile_emptied_and_wood_reaches_building()
	_test_tree_on_the_pile_door()
	_test_others_leave_the_log_pile_alone()
	_test_demolish_frees_the_log_pile()
	_test_removed_log_pile_keeps_other_routes()
	_test_no_trees_gives_idle()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x20 grass map with a woodcutter (x 2-3, y 2-3, door tile (2, 4), work radius 8 from
## the footprint's middle (4, 4)) and a storehouse far away at (20, 12). `trees` are tree tiles.
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var trees: TreeService
	var cutter: PlacedBuilding
	var store: PlacedBuilding


func _make_world(tree_cells: Array[Vector2i], stones: Array[Vector2i] = []) -> World:
	var map := MapData.new(30, 20)
	for cell in tree_cells:
		map.set_tile(cell.x, cell.y, MapData.Tile.TREE)
	for cell in stones:
		map.set_tile(cell.x, cell.y, MapData.Tile.STONE)
	var world := World.new()
	world.state = GameState.new(map)
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.trees = world.system.workplaces.trees
	world.cutter = world.state.add_building(_cutter, Vector2i(2, 2))
	world.store = world.state.add_building(_storehouse, Vector2i(20, 12))
	return world


## A woodcutter assigned while standing at the door, so it is inside at once.
func _woodcutter_inside(world: World) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, world.cutter.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, world.cutter))
	return worker


## Pretends the worker walked its whole route.
func _walk(worker: Worker, world: World) -> void:
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)


## Takes a fresh woodcutter from inside its building through walking to a tree and chopping
## it down. Returns the log pile.
func _chop_one_tree(world: World, worker: Worker) -> PlacedBuilding:
	TestHelpers.tick_until(world.system, worker, Worker.State.TO_TREE)
	_walk(worker, world)
	TestHelpers.tick_until(world.system, worker, Worker.State.AT_LOGS)
	return worker.log_pile


func _test_nearest_tree_in_range() -> void:
	# (2, 9): 4 steps from the door to stand at (2, 8). (8, 4): 5 steps to (7, 4).
	# (5, 7) is nearer but walled in by stone. (3, 14) is the nearest by walking beyond the
	# radius line, but outside the radius (10.5 tiles from the middle).
	var walled := Vector2i(5, 7)
	var stones: Array[Vector2i] = [Vector2i(4, 7), Vector2i(6, 7), Vector2i(5, 6), Vector2i(5, 8)]
	var world := _make_world([Vector2i(8, 4), Vector2i(2, 9), walled, Vector2i(3, 14)], stones)
	_check(TreeService.in_work_radius(_cutter, Vector2i(2, 2), 0, Vector2i(2, 9)), "(2, 9) is inside the work radius")
	_check(not TreeService.in_work_radius(_cutter, Vector2i(2, 2), 0, Vector2i(3, 14)), "(3, 14) is outside the work radius")
	var in_range := world.trees.free_trees_in_range(world.cutter)
	_check(in_range.size() == 3 and not in_range.has(Vector2i(3, 14)), "three trees are in range, the far one is not")
	var found := world.trees.find_nearest(world.cutter, world.cutter.entrance_cell())
	_check(not found.is_empty() and found["cell"] == Vector2i(2, 9), "the nearest reachable tree by walking is (2, 9) (got %s)" % [found.get("cell")])
	_check(not found.is_empty() and (found["path"] as Array)[-1] == Vector2i(2, 8), "the route ends next to it, at (2, 8)")
	var worker := _woodcutter_inside(world)
	TestHelpers.tick_until(world.system, worker, Worker.State.TO_TREE)
	_check(worker.state == Worker.State.TO_TREE and worker.tree_cell == Vector2i(2, 9), "an assigned woodcutter walks to that tree")
	_check(WorkerText.state_text(worker) == "Going to tree", "its label says it is going to the tree")
	world.trees.reserve(Vector2i(2, 9), worker)
	world.state.set_tile(Vector2i(2, 9), MapData.Tile.STUMP)
	var next := world.trees.find_nearest(world.cutter, world.cutter.entrance_cell())
	_check(not next.is_empty() and next["cell"] == Vector2i(8, 4), "without it, the next nearest is (8, 4), never the walled-in one")


func _test_tree_reservation() -> void:
	var world := _make_world([Vector2i(2, 9), Vector2i(8, 4)])
	var first := _woodcutter_inside(world)
	var second := _woodcutter_inside(world)
	TestHelpers.tick_until(world.system, first, Worker.State.TO_TREE)
	TestHelpers.tick_until(world.system, second, Worker.State.TO_TREE)
	_check(first.state == Worker.State.TO_TREE and second.state == Worker.State.TO_TREE, "both woodcutters set off")
	_check(first.tree_cell != second.tree_cell, "they go to different trees")
	_check(world.trees.reserved_by(first.tree_cell) == first and world.trees.reserved_by(second.tree_cell) == second, "each tree is reserved by its woodcutter")
	_check(not world.trees.reserve(first.tree_cell, second), "a tree reserved by one can't be reserved by the other")
	var third_world := _make_world([Vector2i(2, 9)])
	var a := _woodcutter_inside(third_world)
	var b := _woodcutter_inside(third_world)
	third_world.system.tick(1.0)
	var going := [a, b].filter(func(w: Worker) -> bool: return w.state == Worker.State.TO_TREE)
	_check(going.size() == 1, "with one tree, only one woodcutter goes; the other waits")
	var waiting: Worker = b if going[0] == a else a
	_check(waiting.state == Worker.State.AT_WORKPLACE, "the other stays inside")
	world.state.execute(UnassignWorkerCommand.new(first))
	world.system.tick(0.25)
	_check(not world.trees.is_reserved(Vector2i(2, 9)) or world.trees.reserved_by(Vector2i(2, 9)) != first, "unassigning a woodcutter frees its tree")


func _test_stump_becomes_walkable() -> void:
	var tree := Vector2i(2, 9)
	var world := _make_world([tree])
	_check(not world.service.is_walkable(tree), "a tree is solid")
	_check(world.service.find_path(Vector2i(2, 4), tree).is_empty(), "no route goes onto a tree")
	var worker := _woodcutter_inside(world)
	TestHelpers.tick_until(world.system, worker, Worker.State.TO_TREE)
	_walk(worker, world)
	_check(worker.state == Worker.State.CHOPPING and WorkerText.state_text(worker) == "Chopping", "next to the tree it chops")
	world.system.tick(_tree_def.chop_time_seconds - 1.0)
	_check(world.state.map.get_tile(tree.x, tree.y) == MapData.Tile.TREE, "the tree stands until the chop time is up")
	world.system.tick(1.0)
	_check(world.state.map.get_tile(tree.x, tree.y) == MapData.Tile.STUMP, "after chop_time it is a stump")
	_check(world.service.is_walkable(tree), "the stump is walkable, even with the log pile on it")
	_check(not world.service.find_path(Vector2i(2, 4), Vector2i(2, 12)).is_empty() and world.service.find_path(Vector2i(2, 4), tree).size() > 0, "routes can go over it")
	_check(not world.trees.is_reserved(tree) and world.trees.tree_at(tree) == null, "it is no longer a tree or reserved")


func _test_log_pile_emptied_and_wood_reaches_building() -> void:
	var tree := Vector2i(2, 9)
	var world := _make_world([tree])
	var worker := _woodcutter_inside(world)
	var pile := _chop_one_tree(world, worker)
	_check(pile != null and world.state.building_at(tree) == pile and pile.type.is_pile, "a log pile appears on the stump")
	_check(pile != null and pile.storage.get_amount(_wood) == _tree_def.wood_amount, "it holds the tree's %d wood" % _tree_def.wood_amount)
	_check(pile != null and pile.owner_worker == worker and pile.entrance_cell() == worker.tile, "it belongs to the woodcutter, entrance where it stands")
	world.system.tick(0.25)
	_check(worker.state == Worker.State.TO_WORKPLACE and worker.carried_amount == _unit.carry_capacity, "it carries a full load (%d) home" % _unit.carry_capacity)
	_check(WorkerText.state_text(worker) == "Carrying %d wood" % _unit.carry_capacity, "its label says what it carries")
	_check(pile.storage.get_amount(_wood) == _tree_def.wood_amount - _unit.carry_capacity, "the pile has the rest")
	_walk(worker, world)
	world.system.tick(0.25)
	_check(world.cutter.storage.get_amount(_wood) == _unit.carry_capacity and worker.carried_amount == 0, "the first load is in the building")
	TestHelpers.tick_until(world.system, worker, Worker.State.TO_LOGS)
	_check(worker.state == Worker.State.TO_LOGS and worker.route[-1] == pile.entrance_cell(), "it goes back to the pile")
	_walk(worker, world)
	world.system.tick(0.25)
	var rest := _tree_def.wood_amount - _unit.carry_capacity
	_check(worker.carried_amount == rest and pile.storage.is_empty(), "it takes the last %d" % rest)
	_walk(worker, world)
	world.system.tick(0.5)
	_check(world.cutter.storage.get_amount(_wood) == _tree_def.wood_amount, "all %d wood reached the building" % _tree_def.wood_amount)
	_check(not world.state.buildings.has(pile) and world.state.building_at(tree) == null, "the empty pile is gone")
	_check(worker.log_pile == null, "the woodcutter looks for the next tree")
	world.system.plan_jobs()
	var hauls := world.system.board.open_jobs().filter(func(job: Job) -> bool: return job.source == world.cutter)
	_check(not hauls.is_empty() and hauls[0].target == world.store, "the building's wood is hauled to the storehouse as before")


## A tree grown on the pile's doorstep: the pile turns its door to a free side. With every side
## closed the woodcutter gives the pile up and chops the next tree.
func _test_tree_on_the_pile_door() -> void:
	var tree := Vector2i(2, 9)
	var world := _make_world([tree, Vector2i(8, 4)])
	var worker := _woodcutter_inside(world)
	var pile := _chop_one_tree(world, worker)
	world.system.tick(0.25)
	var door := pile.entrance_cell()
	_walk(worker, world)
	world.state.set_tile(door, MapData.Tile.TREE)
	TestHelpers.tick_until(world.system, worker, Worker.State.TO_LOGS)
	_check(worker.state == Worker.State.TO_LOGS and pile.entrance_cell() != door and worker.route[-1] == pile.entrance_cell(), "with a tree on the door it goes to another side of the pile")
	var shut := _make_world([tree, Vector2i(8, 4)])
	var other := _woodcutter_inside(shut)
	var closed := _chop_one_tree(shut, other)
	shut.system.tick(0.25)
	_walk(other, shut)
	for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		shut.state.set_tile(tree + offset, MapData.Tile.STONE)
	TestHelpers.tick_until(shut.system, other, Worker.State.TO_TREE)
	_check(other.state == Worker.State.TO_TREE and other.log_pile == null and not closed.is_owned_pile(), "with no side left it gives the pile up and goes to the next tree")


func _test_others_leave_the_log_pile_alone() -> void:
	var world := _make_world([Vector2i(2, 9)])
	var woodcutter := _woodcutter_inside(world)
	var hauler := world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	var pile := _chop_one_tree(world, woodcutter)
	var before := world.state.stockpile.total(_wood)
	world.system.plan_jobs()
	_check(_jobs_from(world, pile).is_empty(), "no haul job is posted for a woodcutter's log pile")
	world.system.tick(1.0)
	_check(hauler.state == Worker.State.IDLE, "an idle hauler doesn't go for it")
	_check(before == 0, "its wood doesn't count in the player's resources")
	var site := world.state.add_construction_site(_cutter, Vector2i(14, 2))
	world.system.plan_jobs()
	_check(_jobs_from(world, pile).is_empty() and site != null, "a construction site doesn't take from it either")
	world.state.remove_building(site)
	var left := pile.storage.get_amount(_wood) + woodcutter.carried_amount
	world.state.execute(UnassignWorkerCommand.new(woodcutter))
	_check(pile.owner_worker == null and pile.storage.get_amount(_wood) == left, "unassigned, the woodcutter drops its logs back on the pile and lets go")
	_check(world.state.stockpile.total(_wood) == left, "now the pile counts as the player's wood")
	world.system.plan_jobs()
	_check(not _jobs_from(world, pile).is_empty(), "and haulers get jobs to carry it to the storehouse")


func _test_demolish_frees_the_log_pile() -> void:
	var world := _make_world([Vector2i(2, 9)])
	var woodcutter := _woodcutter_inside(world)
	var pile := _chop_one_tree(world, woodcutter)
	world.system.tick(0.25)   # it picks up a load and walks home
	_check(woodcutter.carried_amount > 0, "(setup) the woodcutter carries logs")
	world.state.execute(DemolishBuildingCommand.new(world.cutter.grid_position))
	_check(pile.owner_worker == null and pile.storage.get_amount(_wood) == _tree_def.wood_amount, "demolishing the woodcutter puts the logs back and frees the pile")
	world.system.plan_jobs()
	_check(not _jobs_from(world, pile).is_empty(), "haulers can take it to the storehouse")


func _test_removed_log_pile_keeps_other_routes() -> void:
	var world := _make_world([Vector2i(2, 9)])
	var walker := _woodcutter_inside(world)
	world.system.tick(0.5)
	_check(walker.state == Worker.State.TO_TREE, "(setup) a settler is walking")
	var goods: Dictionary[ResourceDef, int] = {_wood: 1}
	var pile := world.state.add_pile(_tree_def.pile_type, Vector2i(14, 8), 0, goods, null)
	var plans := [0]
	walker.route_changed.connect(func() -> void: plans[0] += 1)
	world.state.remove_building(pile)
	_check(plans[0] == 0, "a log pile elsewhere disappearing doesn't make it plan its route again")
	var hauler := world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	pile = world.state.add_pile(_tree_def.pile_type, Vector2i(14, 8), 0, goods, null)
	world.system.plan_jobs()
	TestHelpers.tick_until(world.system, hauler, Worker.State.TO_PICKUP)
	_check(hauler.destination_building() == pile, "(setup) a hauler heads for the pile")
	world.state.remove_building(pile)
	_check(hauler.destination_building() != pile, "the pile gone, the hauler drops the job")


func _test_no_trees_gives_idle() -> void:
	var world := _make_world([Vector2i(20, 3)])   # one tree, but outside the radius
	var worker := _woodcutter_inside(world)
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE and worker.route.is_empty(), "with no tree in range it stays inside, idle")
	_check(world.cutter.status == "No trees", "the building's status says No trees")
	_check(WorkerText.state_text(worker) == "Idle: no trees", "the worker's label says it is idle")
	world.state.set_tile(Vector2i(3, 8), MapData.Tile.TREE)
	world.system.tick(0.5)
	_check(worker.state == Worker.State.TO_TREE and world.cutter.status == "", "a tree in range: it sets off and the warning goes")
	world.state.execute(UnassignWorkerCommand.new(worker))
	var empty := _make_world([])
	var lone := _woodcutter_inside(empty)
	empty.system.tick(1.0)
	_check(empty.cutter.status == "No trees", "(setup) no trees")
	empty.state.execute(UnassignWorkerCommand.new(lone))
	empty.system.tick(1.0)
	_check(empty.cutter.status == "", "with nobody assigned the warning goes away")


func _jobs_from(world: World, source: PlacedBuilding) -> Array[Job]:
	var result: Array[Job] = []
	for job in world.system.board.open_jobs() + world.system.board.claimed_jobs():
		if job.source == source:
			result.append(job)
	return result


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
