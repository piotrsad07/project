extends SceneTree
## No free worker stays idle for long while there is work it could take. A small settlement
## (storehouse, a producer with goods to haul, two construction sites) with three free workers
## runs with real walking. For every worker we time how long it has been IDLE while an open
## job with a reachable pickup is on the board; that time must never pass MAX_IDLE_SECONDS.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_idle_workers.gd

const MAX_IDLE_SECONDS := 20.0
const TOTAL_SECONDS := 120.0
const STEP := 0.05

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_free_workers_do_not_idle_beside_open_jobs()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_free_workers_do_not_idle_beside_open_jobs() -> void:
	var state := GameState.new(MapData.new(40, 24))
	state.rules = load("res://data/game_rules.tres")
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var store := state.add_building(_storehouse, Vector2i(18, 10))
	store.storage.deposit(_wood, 80)
	var source := state.add_building(StateFactory.timed_producer(_cutter), Vector2i(4, 3))
	source.storage.add_produced(_wood, 20)
	var finished: Array[int] = [0]
	state.construction_finished.connect(func(_building: PlacedBuilding, _site: ConstructionSite) -> void: finished[0] += 1)
	var site_a := PlaceBuildingCommand.new(_house, Vector2i(26, 4))
	var site_b := PlaceBuildingCommand.new(_house, Vector2i(26, 16))
	_check(state.execute(site_a) and state.execute(site_b), "(setup) both construction sites are placed")
	var start_cells: Array[Vector2i] = [Vector2i(14, 14), Vector2i(12, 6), Vector2i(22, 18)]
	for cell in start_cells:
		system.spawn_worker_at(_unit, cell)
	var idle_for: Dictionary[Worker, float] = {}
	var longest := 0.0
	var longest_name := ""
	var longest_job := ""
	var passed := 0.0
	while passed < TOTAL_SECONDS:
		system.tick(STEP)
		system.move_workers(STEP)
		passed += STEP
		for worker in system.workers:
			var job := _takeable_job(system, service, worker)
			if worker.state == Worker.State.IDLE and job != null:
				idle_for[worker] = idle_for.get(worker, 0.0) + STEP
				if idle_for[worker] > longest:
					longest = idle_for[worker]
					longest_name = worker.display_name
					longest_job = "%s %s -> %s" % [job.type, job.source.type.id, job.target.type.id]
			else:
				idle_for[worker] = 0.0
	_check(longest <= MAX_IDLE_SECONDS, "no worker idled over %.0f s beside an open job (longest %.1f s: %s, job %s)" % [MAX_IDLE_SECONDS, longest, longest_name, longest_job])
	_check(source.storage.get_amount(_wood) < 20, "(not vacuous) the producer's wood was hauled away")
	_check(finished[0] > 0, "(not vacuous) at least one construction site was finished (%d)" % finished[0])


## An open job this worker could take: its pickup can be walked to from where it stands.
func _takeable_job(system: WorkerSystem, service: PathfindingService, worker: Worker) -> Job:
	for job in system.board.open_jobs():
		if job.amount > worker.type.carry_capacity and job.type != Job.Type.BUILD:
			continue
		if not service.find_path_to_building(worker.tile, job.source).is_empty():
			return job
	return null


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
