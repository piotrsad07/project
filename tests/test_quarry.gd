extends SceneTree
## Quarry and stone mining: the deposit / quarry / stonecutter / Mining skill definitions (numbers
## in data), the nearest free stone tile in the work area, one miner per tile, mining (the tile
## becomes ground, the stone is carried home into the quarry), "No stone", hidden deposits being
## ignored, a full quarry waiting, the Mining skill speeding the work, a work area change,
## hauling to the storehouse, and the whole loop with real walking.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_quarry.gd

var _failures: int = 0
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _deposit: DepositDef = load("res://data/deposits/stone.tres")
var _quarry: BuildingDef = load("res://data/buildings/quarry.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _buildings: BuildingCatalog = load("res://data/building_catalog.tres")
var _professions: ProfessionCatalog = load("res://data/profession_catalog.tres")
var _skills: SkillCatalog = load("res://data/skill_catalog.tres")
var _work: MineDepositWork = load("res://data/work/mine_stone.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the timings
	_test_definitions()
	_test_nearest_stone()
	_test_reservation()
	_test_mining_and_carrying_home()
	_test_labels()
	_test_no_deposit_status()
	_test_hidden_deposit_ignored()
	_test_waits_when_quarry_is_full()
	_test_full_while_mining_gives_up()
	_test_deposit_runs_out()
	_test_mining_skill()
	_test_work_area_change()
	_test_hauled_to_storehouse()
	_test_full_loop_by_walking()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x20 grass map with a quarry at (2, 2) (tiles x 2-3, y 2-3, door tile (2, 4), work radius 8).
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var stone: DepositService
	var quarry: PlacedBuilding


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.stone = world.system.workplaces.deposits_for(_stone)
	world.quarry = world.state.add_building(_quarry, Vector2i(2, 2))
	return world


func _worker_inside(world: World, building: PlacedBuilding) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, building.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, building))
	return worker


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


func _tile(world: World, cell: Vector2i) -> MapData.Tile:
	return world.state.map.get_tile(cell.x, cell.y)


func _rock_of(worker: Worker) -> Vector2i:
	var task := worker.task as MineDepositTask
	return task.rock_cell if task != null else Vector2i(-1, -1)


func _test_definitions() -> void:
	_check(_deposit.yields == _stone and _deposit.amount > 0 and _deposit.mine_time_seconds > 0.0, "the stone deposit yields stone, numbers in its file")
	_check(not _deposit.hidden_until_researched, "surface stone is not hidden")
	_check(_deposit.depleted_tile == MapData.Tile.GRASS, "a used-up deposit becomes grass")
	_check(_terrain.find(MapData.Tile.STONE).deposit == _deposit and not _terrain.find(MapData.Tile.STONE).walkable, "the stone tile holds the deposit and is solid")
	_check(_quarry in _buildings.buildings, "the quarry is in the building catalog")
	_check(_quarry.cost.get(load("res://data/resources/wood.tres"), 0) == 40 and _quarry.footprint == Vector2i(2, 2) and _quarry.worker_slots == 2, "the quarry costs 40 wood, is 2x2 with 2 slots")
	_check(_quarry.output == _stone and _quarry.work == _work and _quarry.storage.get(_stone, 0) >= _deposit.amount, "it outputs stone, mines it, and holds a full haul")
	_check(_storehouse.storage.get(_stone, 0) > 0, "the storehouse can store stone")
	_check(_quarry.required_profession != null and _quarry.required_profession.id == &"stonecutter" and _quarry.required_profession in _professions.professions, "the quarry needs stonecutters (in the catalog)")
	var mining := _skills.find(&"mining")
	_check(mining != null and mining.profession == _quarry.required_profession and not mining.bonuses.is_empty(), "Mining is a skill of the stonecutter with a work speed bonus")
	_check(_work.no_deposit_status == "No stone", "the status text is in the data")


func _test_nearest_stone() -> void:
	var world := _make_world()
	var near := Vector2i(6, 6)
	var far := Vector2i(10, 4)
	var outside := Vector2i(20, 15)
	for cell in [near, far, outside]:
		world.state.set_tile(cell, MapData.Tile.STONE)
	_check(world.stone.deposit_at(near) == _deposit, "deposit_at finds the stone")
	_check(world.stone.deposit_at(Vector2i(0, 0)) == null, "grass holds no deposit")
	var free := world.stone.free_in_range(world.quarry)
	_check(near in free and far in free and not outside in free, "free stone: the work radius only")
	var found := world.stone.find_nearest(world.quarry, world.quarry.entrance_cell())
	_check(not found.is_empty() and found["cell"] == near, "the nearest stone to walk to is chosen")
	var path: Array[Vector2i] = found["path"]
	_check(absi(path[-1].x - near.x) + absi(path[-1].y - near.y) == 1, "the path ends beside the stone")


func _test_reservation() -> void:
	var world := _make_world()
	var rock := Vector2i(6, 6)
	world.state.set_tile(rock, MapData.Tile.STONE)
	var a := world.system.spawn_worker_at(_unit, Vector2i(10, 10))
	var b := world.system.spawn_worker_at(_unit, Vector2i(11, 10))
	_check(world.stone.reserve(rock, a) and not world.stone.reserve(rock, b), "one miner per stone tile")
	_check(world.stone.free_in_range(world.quarry).is_empty(), "a claimed tile is not free")
	world.stone.release_stale()
	_check(not world.stone.is_reserved(rock), "a claim of a worker that is not going there is dropped")
	world.state.set_tile(Vector2i(7, 7), MapData.Tile.STONE)
	var first := _worker_inside(world, world.quarry)
	var second := _worker_inside(world, world.quarry)
	world.system.tick(1.0)
	_check(first.task is MineDepositTask and second.task is MineDepositTask and _rock_of(first) != _rock_of(second), "two miners go to different tiles")


func _test_mining_and_carrying_home() -> void:
	var world := _make_world()
	var rock := Vector2i(6, 6)
	world.state.set_tile(rock, MapData.Tile.STONE)
	var worker := _worker_inside(world, world.quarry)
	_check(_tick_until(world, worker, Worker.State.TO_ROCK) and _rock_of(worker) == rock, "the stonecutter goes to the stone")
	_walk(worker, world)
	_check(worker.state == Worker.State.MINING, "beside the stone it mines")
	world.system.tick(_deposit.mine_time_seconds - 0.5)
	_check(_tile(world, rock) == MapData.Tile.STONE, "the stone stays until mine_time is up")
	world.system.tick(0.6)
	_check(_tile(world, rock) == MapData.Tile.GRASS, "after mine_time the tile is plain ground")
	_check(world.service.is_walkable(rock), "and walkable")
	_check(not world.stone.is_reserved(rock), "mining ends the claim")
	_check(worker.carried_resource == _stone and worker.carried_amount == _deposit.amount and worker.state == Worker.State.TO_WORKPLACE, "it carries the stone home")
	_walk(worker, world)
	_check(world.quarry.storage.get_amount(_stone) == _deposit.amount, "the stone is in the quarry")
	_check(worker.carried_amount == 0 and worker.state == Worker.State.AT_WORKPLACE, "the worker is inside again, empty-handed")


func _test_labels() -> void:
	var world := _make_world()
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.STONE)
	var worker := _worker_inside(world, world.quarry)
	_tick_until(world, worker, Worker.State.TO_ROCK)
	_check(worker.state_text() == "Going to stone", "the label says Going to stone")
	_walk(worker, world)
	_check(worker.state_text() == "Mining", "the label says Mining")


func _test_no_deposit_status() -> void:
	var world := _make_world()
	var worker := _worker_inside(world, world.quarry)
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE and world.quarry.status == "No stone", "with no stone it stays inside and the quarry says No stone")
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.STONE)
	world.system.tick(1.0)
	_check(world.quarry.status == "" and worker.state == Worker.State.TO_ROCK, "stone appears: the warning goes and it sets off")


func _test_hidden_deposit_ignored() -> void:
	var world := _make_world()
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.STONE)
	_deposit.hidden_until_researched = true
	_check(world.stone.deposit_at(Vector2i(6, 6)) == null and world.stone.find_nearest(world.quarry, world.quarry.entrance_cell()).is_empty(), "a deposit hidden until researched is not mined")
	_deposit.hidden_until_researched = false
	_check(world.stone.deposit_at(Vector2i(6, 6)) == _deposit, "(restored) it is mined again when not hidden")


func _test_waits_when_quarry_is_full() -> void:
	var world := _make_world()
	var rock := Vector2i(6, 6)
	world.state.set_tile(rock, MapData.Tile.STONE)
	world.quarry.storage.add_produced(_stone, _quarry.storage[_stone] - 2)
	var worker := _worker_inside(world, world.quarry)
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE and _tile(world, rock) == MapData.Tile.STONE, "with no room for a haul it stays inside and the stone is kept")
	world.quarry.storage.remove_available(_stone, 10)
	world.system.tick(1.0)
	_check(worker.state == Worker.State.TO_ROCK, "once there is room it goes")


func _test_full_while_mining_gives_up() -> void:
	var world := _make_world()
	var rock := Vector2i(6, 6)
	world.state.set_tile(rock, MapData.Tile.STONE)
	var worker := _worker_inside(world, world.quarry)
	world.system.tick(1.0)
	_walk(worker, world)
	_check(worker.state == Worker.State.MINING, "(setup) it mines")
	world.quarry.storage.add_produced(_stone, _quarry.storage[_stone])
	world.system.tick(_deposit.mine_time_seconds + 1.0)
	_check(worker.state != Worker.State.MINING and _tile(world, rock) == MapData.Tile.STONE, "a quarry that fills up sends the miner back, stone kept")


func _test_deposit_runs_out() -> void:
	var world := _make_world()
	var rock := Vector2i(6, 6)
	world.state.set_tile(rock, MapData.Tile.STONE)
	_check(world.stone.mine(rock) == _deposit, "mining a stone tile works")
	_check(world.stone.mine(rock) == null and not world.stone.is_node(rock), "a used-up deposit can't be mined again")
	_check(world.stone.find_nearest(world.quarry, world.quarry.entrance_cell()).is_empty(), "and no longer attracts workers")


func _test_mining_skill() -> void:
	var world := _make_world()
	var worker := _worker_inside(world, world.quarry)
	var mining := _skills.find(&"mining")
	var before := worker.work_speed_multiplier()
	var top := worker.skills.cap(mining)
	worker.skills.add_xp(mining, mining.xp_per_level * top)
	_check(worker.skills.level(mining) == top, "mining work trains the Mining skill up to its cap")
	_check(worker.work_speed_multiplier() > before * 1.4, "a top level Mining skill makes mining faster (%.2f -> %.2f)" % [before, worker.work_speed_multiplier()])
	var rock := Vector2i(6, 6)
	world.state.set_tile(rock, MapData.Tile.STONE)
	_tick_until(world, worker, Worker.State.TO_ROCK)
	_walk(worker, world)
	worker.skills.xp[mining.id] = 0.0   # no longer at the cap, so it can earn again
	var xp := worker.skills.xp_of(mining)
	world.system.tick(1.0)
	_check(worker.skills.xp_of(mining) > xp, "mining itself earns Mining experience")


func _test_work_area_change() -> void:
	var world := _make_world()
	var rock := Vector2i(6, 6)
	world.state.set_tile(rock, MapData.Tile.STONE)
	var worker := _worker_inside(world, world.quarry)
	_tick_until(world, worker, Worker.State.TO_ROCK)
	world.state.execute(SetWorkAreaCommand.new(world.quarry, Rect2i(10, 10, 4, 4)))
	_check(not worker.task is MineDepositTask and not world.stone.is_reserved(rock), "a new area without the stone drops the task and the claim")


func _test_hauled_to_storehouse() -> void:
	var world := _make_world()
	var store := world.state.add_building(_storehouse, Vector2i(14, 2))
	world.quarry.storage.add_produced(_stone, 10)
	world.system.spawn_worker_at(_unit, store.entrance_cell())
	world.system.plan_jobs()
	_check(world.system.board.open_jobs().size() > 0, "(setup) a haul from the quarry to the storehouse is planned")
	var before := world.state.stockpile.total(_stone)
	_run(world.system, func() -> bool: return world.state.stockpile.total(_stone) >= before + 10, 120.0)
	_check(world.state.stockpile.total(_stone) == before + 10, "10 stone reached the storehouse")


func _test_full_loop_by_walking() -> void:
	var world := _make_world()
	world.state.add_building(_storehouse, Vector2i(14, 2))
	var rocks: Array[Vector2i] = [Vector2i(6, 6), Vector2i(7, 6), Vector2i(8, 6)]
	for cell in rocks:
		world.state.set_tile(cell, MapData.Tile.STONE)
	var miner := world.system.spawn_worker_at(_unit, Vector2i(14, 10))
	world.state.execute(AssignWorkerCommand.new(miner, world.quarry))
	world.system.spawn_worker_at(_unit, Vector2i(15, 10))   # a hauler
	var before := world.state.stockpile.total(_stone)
	var seconds := _run(world.system, func() -> bool: return world.state.stockpile.total(_stone) >= before + 16, 600.0)
	_check(world.state.stockpile.total(_stone) >= before + 16, "stone was mined, carried home and hauled to the storehouse (%.0f s)" % seconds)
	var mined := 0
	for cell in rocks:
		if _tile(world, cell) == MapData.Tile.GRASS:
			mined += 1
	_check(mined >= 2, "at least 2 stone tiles were mined out (%d)" % mined)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
