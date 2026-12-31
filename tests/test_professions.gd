extends SceneTree
## Professions and worker slots: assigning and unassigning workers, production that needs
## workers inside and gets faster with more of them, assigned workers ignoring haul jobs,
## demolishing freeing workers, worker names and auto-assign.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_professions.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
## Makes wood on a timer (the real woodcutter chops trees; see test_woodcutting).
var _cutter: BuildingDef = StateFactory.timed_producer(load("res://data/buildings/woodcutter.tres"))
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_assign_and_unassign()
	_test_refused_assignments()
	_test_no_production_without_workers()
	_test_production_scales_with_workers()
	_test_assigned_workers_ignore_haul_jobs()
	_test_hauler_drops_its_job_when_assigned()
	_test_demolish_frees_workers()
	_test_names()
	_test_nearest_free_worker()
	_test_best_free_worker()
	_test_new_profession_needs_no_code()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x14 grass map with a woodcutter (x 2-3, y 2-3, door tile (2, 4)) and a storehouse (x 20-21, y 8-9).
class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var cutter: PlacedBuilding
	var store: PlacedBuilding


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 14))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.cutter = world.state.add_building(_cutter, Vector2i(2, 2))
	world.store = world.state.add_building(_storehouse, Vector2i(20, 8))
	return world


## A worker standing on this tile.
func _worker_at(world: World, cell: Vector2i) -> Worker:
	return world.system.spawn_worker_at(_unit, cell)


## Pretends the worker walked its whole route.
func _walk(worker: Worker, world: World) -> void:
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)


## Assigns a worker standing at the woodcutter's door, so it goes straight inside.
func _worker_inside(world: World) -> Worker:
	var worker := _worker_at(world, world.cutter.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, world.cutter))
	return worker


func _test_assign_and_unassign() -> void:
	var world := _make_world()
	var worker := _worker_at(world, Vector2i(10, 10))
	var events: Array = []
	world.state.worker_assignment_changed.connect(func(w: Worker, b: PlacedBuilding) -> void: events.append([w, b]))
	_check(worker.profession().id == &"hauler" and worker.workplace == null, "a new worker is a hauler with no workplace")
	_check(world.state.free_slots(world.cutter) == 2, "the woodcutter has 2 free slots")
	_check(world.state.execute(AssignWorkerCommand.new(worker, world.cutter)), "assigning a worker to the woodcutter works")
	_check(events.size() == 1 and events[0][0] == worker and events[0][1] == world.cutter, "the assignment signal names the worker and the building")
	_check(world.state.workplace_of(worker) == world.cutter and world.state.assigned_workers(world.cutter) == [worker], "the state knows where it works")
	_check(world.state.free_slots(world.cutter) == 1, "one slot is left")
	_check(worker.profession().id == &"woodcutter", "it is a woodcutter now")
	_check(worker.state == Worker.State.TO_WORKPLACE and worker.route[-1] == world.cutter.entrance_cell(), "it walks to the woodcutter's door")
	_walk(worker, world)
	_check(worker.state == Worker.State.AT_WORKPLACE and worker.is_at_work(), "at the door it goes inside")
	_check(WorkerText.state_text(worker) == "Working inside", "its label says it works inside")
	_check(world.state.execute(UnassignWorkerCommand.new(worker)), "unassigning works")
	_check(events.size() == 2 and events[1][1] == null, "the signal says it has no workplace any more")
	_check(world.state.workplace_of(worker) == null and worker.workplace == null, "it has no workplace")
	_check(worker.state == Worker.State.IDLE and worker.profession().id == &"hauler", "it is an idle hauler again")
	_check(world.state.free_slots(world.cutter) == 2, "both slots are free again")


func _test_refused_assignments() -> void:
	var world := _make_world()
	var first := _worker_inside(world)
	var second := _worker_inside(world)
	var third := _worker_at(world, Vector2i(10, 10))
	_check(world.state.free_slots(world.cutter) == 0, "two workers fill the woodcutter")
	_check(not world.state.execute(AssignWorkerCommand.new(third, world.cutter)), "a third worker is refused: no free slot")
	_check(not world.state.execute(AssignWorkerCommand.new(first, world.cutter)), "assigning a worker where it already works is refused")
	var house := world.state.add_building(load("res://data/buildings/house.tres") as BuildingDef, Vector2i(20, 14))
	_check(not world.state.execute(AssignWorkerCommand.new(third, house)), "a building without worker slots is refused")
	_check(not world.state.execute(UnassignWorkerCommand.new(third)), "unassigning a worker with no workplace is refused")
	var site := world.state.add_construction_site(_cutter, Vector2i(8, 2))
	_check(not world.state.execute(AssignWorkerCommand.new(third, site)), "a construction site is refused")
	var other := world.state.add_building(_cutter, Vector2i(14, 2))
	_check(world.state.execute(AssignWorkerCommand.new(second, other)), "a worker can move to another woodcutter")
	_check(world.state.assigned_workers(world.cutter) == [first] and world.state.workplace_of(second) == other, "it left its old slot")
	_check(second.state == Worker.State.TO_WORKPLACE and second.route[-1] == other.entrance_cell(), "it walks to the new woodcutter")


func _test_no_production_without_workers() -> void:
	var world := _make_world()
	world.system.tick(60.0)
	_check(world.cutter.storage.get_amount(_wood) == 0, "with 0 workers the woodcutter makes nothing in 60 s")
	var walker := _worker_at(world, Vector2i(10, 10))
	world.state.execute(AssignWorkerCommand.new(walker, world.cutter))
	world.system.tick(0.4)   # under the claim interval, so nothing else happens
	world.system.tick(20.0)
	_check(world.cutter.storage.get_amount(_wood) == 0, "a worker still on its way doesn't count")
	_walk(walker, world)
	world.system.tick(10.0)
	_check(world.cutter.storage.get_amount(_wood) == 5, "once inside it makes 5 wood in 10 s")
	world.state.execute(UnassignWorkerCommand.new(walker))
	world.system.tick(30.0)
	_check(world.cutter.storage.get_amount(_wood) == 5, "after unassigning, production stops")


func _test_production_scales_with_workers() -> void:
	var one := _make_world()
	_worker_inside(one)
	one.system.tick(10.0)
	_check(one.cutter.storage.get_amount(_wood) == 5, "1 worker: 5 wood in 10 s")
	var two := _make_world()
	_worker_inside(two)
	_worker_inside(two)
	_check(two.system.workers_inside(two.cutter).size() == 2, "(setup) both workers are inside")
	two.system.tick(10.0)
	_check(two.cutter.storage.get_amount(_wood) == 10, "2 workers: 10 wood in 10 s (twice as fast)")
	two.system.tick(5.0)
	_check(two.cutter.storage.get_amount(_wood) == 15, "2 workers: 5 more wood after only 5 s")


func _test_assigned_workers_ignore_haul_jobs() -> void:
	var world := _make_world()
	var woodsman := _worker_inside(world)
	world.cutter.storage.add_produced(_wood, 20)
	world.system.plan_jobs()
	_check(world.system.board.open_jobs().size() == 2, "(setup) 20 wood waits as two haul jobs")
	_check(not woodsman.try_claim(world.system.board, world.service), "an assigned worker won't claim a haul job")
	world.system.tick(1.0)
	_check(woodsman.state == Worker.State.AT_WORKPLACE and woodsman.job == null, "after a tick it is still inside, with no job")
	_check(world.system.board.claimed_jobs().is_empty(), "nobody claimed the jobs")
	var hauler := _worker_at(world, Vector2i(10, 10))
	world.system.tick(1.0)
	_check(hauler.job != null and hauler.state == Worker.State.TO_PICKUP, "an unassigned worker takes a haul job as before")


func _test_hauler_drops_its_job_when_assigned() -> void:
	var world := _make_world()
	world.cutter.storage.add_produced(_wood, 10)
	var worker := _worker_at(world, Vector2i(10, 10))
	world.system.plan_jobs()
	worker.try_claim(world.system.board, world.service)
	_walk(worker, world)
	_check(worker.state == Worker.State.TO_TARGET and worker.carried_amount == 10, "(setup) the worker carries 10 wood")
	world.state.execute(AssignWorkerCommand.new(worker, world.cutter))
	_check(worker.job == null and worker.carried_amount == 0, "assigned, it drops its haul job")
	_check(world.cutter.storage.get_amount(_wood) == 10, "the wood goes back to the woodcutter")
	_check(world.system.board.open_jobs().size() == 1, "the haul job is open again for someone else")
	_check(worker.state == Worker.State.AT_WORKPLACE, "it was at the woodcutter's door, so it goes straight in")


func _test_demolish_frees_workers() -> void:
	var world := _make_world()
	var first := _worker_inside(world)
	var second := _worker_inside(world)
	_check(world.state.execute(DemolishBuildingCommand.new(world.cutter.grid_position)), "(setup) the woodcutter is demolished")
	_check(world.state.workplace_of(first) == null and world.state.workplace_of(second) == null, "both workers lost their workplace")
	_check(first.workplace == null and first.state == Worker.State.IDLE and second.state == Worker.State.IDLE, "both are idle")
	_check(first.profession().id == &"hauler" and second.profession().id == &"hauler", "both are haulers again")
	var other := world.state.add_building(_cutter, Vector2i(8, 2))
	other.storage.add_produced(_wood, 10)
	world.system.tick(1.0)
	_check(first.job != null or second.job != null, "a freed worker takes haul jobs again")


func _test_names() -> void:
	var world := _make_world()
	world.system.names.rng.seed = 7
	var seen: Dictionary = {}
	for i in 10:
		var worker := _worker_at(world, Vector2i(10 + i, 12))
		_check(worker.first_name in WorkerProfiles.name_list_for(_unit, worker.gender).names, "worker %d has a name from the list of their gender (%s)" % [i, worker.first_name])
		seen[worker.first_name] = true
	_check(seen.size() == 10, "10 workers get 10 different names")
	var pool := NamePool.new()
	var short := NameListDef.new()
	short.names = PackedStringArray(["Odo"])
	_check(pool.next(short) == "Odo" and pool.next(short) == "Odo II" and pool.next(short) == "Odo III", "when names run out they get a number")
	_check(NamePool.new().next(null, "Worker") == "Worker 1", "without a list workers are numbered")


func _test_nearest_free_worker() -> void:
	var world := _make_world()
	var far := _worker_at(world, Vector2i(25, 12))
	var near := _worker_at(world, Vector2i(6, 6))
	_check(world.system.nearest_free_worker(world.cutter) == near, "auto-assign picks the nearest free worker")
	world.state.execute(AssignWorkerCommand.new(near, world.cutter))
	_check(world.system.nearest_free_worker(world.cutter) == far, "an assigned worker is skipped")
	world.state.execute(AssignWorkerCommand.new(far, world.cutter))
	_check(world.system.nearest_free_worker(world.cutter) == null, "no free worker left: none")


func _test_best_free_worker() -> void:
	var world := _make_world()
	var woodcutting: SkillDef = load("res://data/skills/woodcutting.tres")
	var far := _worker_at(world, Vector2i(25, 12))
	var near := _worker_at(world, Vector2i(6, 6))
	_check(world.system.best_free_worker(world.cutter) == near, "with equal skill, auto-assign picks the nearest free worker")
	far.skills.add_xp(woodcutting, woodcutting.xp_per_level * 3.0)
	_check(world.system.best_free_worker(world.cutter) == far, "a free worker with more Woodcutting is picked over a nearer one")
	near.skills.add_xp(load("res://data/skills/farming.tres") as SkillDef, 9999.0)
	_check(world.system.best_free_worker(world.cutter) == far, "skill in another profession doesn't count")
	world.state.execute(AssignWorkerCommand.new(far, world.cutter))
	_check(world.system.best_free_worker(world.cutter) == near, "an assigned worker is skipped")
	world.state.execute(AssignWorkerCommand.new(near, world.cutter))
	_check(world.system.best_free_worker(world.cutter) == null, "no free worker left: none")


## A stonecutter and a quarry made only from data (as a new .tres would be) work like the woodcutter.
func _test_new_profession_needs_no_code() -> void:
	var stonecutter := ProfessionDef.new()
	stonecutter.id = &"test_stonecutter"
	stonecutter.display_name = "Test stonecutter"
	var stone: ResourceDef = load("res://data/resources/stone.tres")
	var quarry := BuildingDef.new()
	quarry.id = &"quarry"
	quarry.display_name = "Quarry"
	quarry.footprint = Vector2i(2, 2)
	quarry.entrance_offset = Vector2i(0, 2)
	quarry.output = stone
	quarry.production = ProductionDef.new()
	quarry.production.amount = 3
	quarry.production.interval_seconds = 6.0
	quarry.storage = {stone: 30}
	quarry.worker_slots = 3
	quarry.required_profession = stonecutter
	var catalog := ProfessionCatalog.new()
	catalog.professions.assign((load("res://data/profession_catalog.tres") as ProfessionCatalog).professions)
	catalog.professions.append(stonecutter)
	var world := _make_world()
	var site := world.state.add_building(quarry, Vector2i(8, 2))
	var workers: Array[Worker] = []
	for i in 3:
		var worker := _worker_at(world, site.entrance_cell())
		_check(world.state.execute(AssignWorkerCommand.new(worker, site)), "stonecutter %d is assigned to the quarry" % (i + 1))
		workers.append(worker)
	_check(workers[0].profession() == stonecutter, "they are stonecutters")
	world.system.tick(6.0)
	_check(site.storage.get_amount(stone) == 9, "3 stonecutters make 3 x 3 stone in 6 s")
	_check(JobsPanel.profession_counts(world.system.workers, catalog) == "Hauler 0 · Woodcutter 0 · Forester 0 · Forager 0 · Farmer 0 · Builder 0 · Stonecutter 0 · Digger 0 · Miner 0 · Sawyer 0 · Miller 0 · Baker 0 · Brickmaker 0 · Glassmaker 0 · Stonemason 0 · Charcoal burner 0 · Scholar 0 · Fisher 0 · Hunter 0 · Bard 0 · Healer 0 · Blacksmith 0 · Herder 0 · Weaver 0 · Tailor 0 · Beekeeper 0 · Chandler 0 · Salter 0 · Brewer 0 · Pupil 0 · Guard 0 · Test stonecutter 3", "the Jobs tab counts the new profession")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
