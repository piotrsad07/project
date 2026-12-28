extends SceneTree
## Worker tasks: a new kind of work is just a new WorkerTask, with no change to Worker. Checks
## that the worker passes arrival, time, re-planning and labels to its task, that a finished
## task hands over to the next one (or back to work, or to idle), and that dropping a task
## gives back what it promised.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_worker_tasks.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


## A made-up task (as a new profession would add): walk to a building, wait 2 s, done.
class VisitTask:
	extends WorkerTask
	var target: PlacedBuilding
	var waited: float = 0.0
	var arrivals: int = 0
	var cancelled: bool = false

	func _init(building: PlacedBuilding, path_service: PathfindingService) -> void:
		target = building
		service = path_service

	func start() -> bool:
		worker.enter_state(Worker.State.TO_PICKUP)
		return WorkerWalk.plan_route_to(worker, target, service)

	func on_arrived() -> void:
		arrivals += 1
		worker.enter_state(Worker.State.WORKING)

	func tick(delta: float) -> void:
		if worker.state != Worker.State.WORKING:
			return
		waited += delta
		if waited >= 2.0:
			worker.finish_task()

	func cancel() -> void:
		cancelled = true

	func label() -> String:
		return "Visiting" if worker.state != Worker.State.WORKING else "Waiting"

	func destination() -> PlacedBuilding:
		return target


## A made-up work behaviour (as a new gatherer would add): sends the worker to visit `target`.
class VisitWork:
	extends WorkBehaviour
	var target: PlacedBuilding
	var asked: int = 0
	var unattended: int = 0

	func next_task(_worker: Worker, context: WorkplaceSystem) -> WorkerTask:
		asked += 1
		return VisitTask.new(target, context.service)

	func on_unattended(_building: PlacedBuilding) -> void:
		unattended += 1


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var state := GameState.new(MapData.new(20, 12))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var store := state.add_building(_storehouse, Vector2i(12, 4))

	var worker := system.spawn_worker_at(_unit, Vector2i(1, 1))
	var visit := VisitTask.new(store, service)
	_check(worker.begin(visit) and worker.task == visit, "a new task starts with no change to Worker")
	_check(WorkerText.state_text(worker) == "Visiting" and worker.destination_building() == store, "its label and destination come from the task")
	_check(worker.route[-1] == store.entrance_cell(), "it walks to the building's door")
	worker.tile = worker.route[-1]
	worker.on_route_finished()
	_check(visit.arrivals == 1 and WorkerText.state_text(worker) == "Waiting", "arrival goes to the task")
	system.tick(1.0)
	_check(worker.task == visit, "time goes to the task (still waiting after 1 s)")
	system.tick(1.0)
	_check(worker.task == null and worker.state == Worker.State.IDLE, "when it is done, a worker with no workplace is idle")

	var other := VisitTask.new(store, service)
	worker.begin(other)
	worker.drop_task()
	_check(other.cancelled and worker.task == null and worker.route.is_empty(), "dropping a task cancels it and stops the worker")

	var cutter := state.add_building(_cutter, Vector2i(2, 6))
	var assigned := system.spawn_worker_at(_unit, cutter.entrance_cell())
	state.execute(AssignWorkerCommand.new(assigned, cutter))
	_check(assigned.task is GoToWorkTask and assigned.is_at_work(), "an assigned worker's base task is GoToWorkTask (inside)")
	var errand := VisitTask.new(store, service)
	assigned.begin(errand)
	assigned.tile = assigned.route[-1]
	assigned.on_route_finished()
	system.tick(2.0)
	_check(assigned.task is GoToWorkTask and assigned.state == Worker.State.TO_WORKPLACE, "when its task ends it goes back to work")
	state.execute(UnassignWorkerCommand.new(assigned))
	_check(assigned.task == null and assigned.state == Worker.State.IDLE, "unassigned, it is idle with no task")
	_test_new_work_behaviour()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A building type with a made-up WorkBehaviour hands its workers that work, with no change
## to WorkplaceSystem or Worker.
func _test_new_work_behaviour() -> void:
	var state := GameState.new(MapData.new(20, 12))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var store := state.add_building(_storehouse, Vector2i(12, 4))
	var behaviour := VisitWork.new()
	behaviour.target = store
	var lodge_type := _cutter.duplicate() as BuildingDef
	lodge_type.id = &"visitor_lodge"
	lodge_type.work = behaviour
	var lodge := state.add_building(lodge_type, Vector2i(2, 6))
	system.tick(WorkplaceSystem.SEARCH_INTERVAL)
	_check(behaviour.unattended == 1 and behaviour.asked == 0, "with nobody assigned the behaviour is only told the building is unattended")
	var worker := system.spawn_worker_at(_unit, lodge.entrance_cell())
	state.execute(AssignWorkerCommand.new(worker, lodge))
	system.tick(WorkplaceSystem.SEARCH_INTERVAL)
	_check(behaviour.asked == 1 and worker.task is VisitTask, "a worker inside gets its next task from the building's behaviour")
	_check(worker.destination_building() == store, "and walks where that task says")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
