class_name WorkplaceSystem
extends RefCounted
## Gives workers inside their workplace their next task, by asking the building's work
## behaviour (BuildingDef.work, a WorkBehaviour such as ChopTreesWork). It knows no kind of work
## itself: a new gatherer needs a new behaviour file, not a change here.
## It is also the `context` handed to behaviours: the game state, pathfinding, trees and bushes.
## WorkerSystem calls tick() every frame.

## Seconds between workers inside asking their building's behaviour for work.
const SEARCH_INTERVAL := 0.5

var state: GameState
var service: PathfindingService
## The map's trees and who has claimed which (used by ChopTreesWork and its tasks).
var trees: TreeService
## The map's berry bushes and who has claimed which (used by GatherBerriesWork and its task).
var bushes: BushService
## Mushrooms under the trees after rain, also picked by foragers.
var mushrooms: MushroomService
## The map's deposits (stone, clay, sand), one service per material, and who has claimed which
## (used by MineDepositWork and its task). Ask for one with deposits_for(material).
var deposits: Dictionary[ResourceDef, DepositService] = {}
## The marked trees and stumps, for builders with no site and idle settlers.
var clearing: ClearingService
## Saplings growing into trees, and the planting spots foresters claim (`growth.spots`).
## It is also in the context for PlantTreesWork.
var growth: TileGrowthService
## The job board (set by WorkerSystem), for behaviours that take jobs (HaulJobsWork).
var board: JobBoard
## Every worker (set each tick), so behaviours can see who is busy where (BuildSitesWork).
var all_workers: Array[Worker] = []

var _search_timer: float = 0.0


func _init(game_state: GameState, pathfinding: PathfindingService) -> void:
	state = game_state
	service = pathfinding
	trees = TreeService.new(state, service)
	bushes = BushService.new(state, service)
	mushrooms = MushroomService.new(state, service)
	clearing = ClearingService.new(state, service, trees)
	growth = TileGrowthService.new(state, service)


## Every SEARCH_INTERVAL seconds, each worker inside a building with a work behaviour gets its next task.
func tick(delta: float, workers: Array[Worker]) -> void:
	all_workers = workers
	growth.tick(delta)
	state.fields.tick(delta)
	state.fields.release_stale()
	trees.release_stale()
	clearing.release_stale(workers)
	bushes.release_stale()
	mushrooms.release_stale()
	for deposit_service in deposits.values():
		deposit_service.release_stale()
	_search_timer += delta
	if _search_timer < SEARCH_INTERVAL:
		return
	_search_timer = 0.0
	_tell_unattended_buildings()
	for worker in workers:
		if worker.state == Worker.State.AT_WORKPLACE and (worker.try_start_meal() or worker.try_off_duty()):
			continue   # eat first if hungry, or stop for the day
		if worker.state == Worker.State.AT_WORKPLACE:
			var next := next_task_for(worker)
			if next != null:
				worker.begin(next)


## The deposit service of one material (made on first use).
func deposits_for(material: ResourceDef) -> DepositService:
	if not deposits.has(material):
		deposits[material] = DepositService.new(state, service, material)
	return deposits[material]


## The building got a new work area: its workers give up a tree or planting spot outside it
## (the claim is released and they walk back to work to look again). Saplings already planted
## are only map tiles, so they keep growing. Chopping a tree that is already inside is untouched.
func apply_work_area(building: PlacedBuilding) -> void:
	for worker in state.assigned_workers(building):
		if _targets_outside(worker, building):
			worker.begin(GoToWorkTask.new(service))   # starting a new task cancels the old one
	trees.release_outside_area(building)
	bushes.release_outside_area(building)
	mushrooms.release_outside_area(building)
	for deposit_service in deposits.values():
		deposit_service.release_outside_area(building)


## True if the worker is going to chop a tree or plant a spot that is outside the building's area.
func _targets_outside(worker: Worker, building: PlacedBuilding) -> bool:
	var chop := worker.task as ChopTreeTask
	if chop != null and worker.state in [Worker.State.TO_TREE, Worker.State.CHOPPING]:
		return not building.is_in_work_area(chop.tree_cell)
	var pick := worker.task as PickBerriesTask
	if pick != null:
		return not building.is_in_work_area(pick.bush_cell)
	var mine := worker.task as MineDepositTask
	if mine != null:
		return not building.is_in_work_area(mine.rock_cell)
	var plant := worker.task as PlantTreeTask
	if plant != null:
		return not building.is_in_work_area(plant.spot)
	return false


## The work behaviour of the worker's workplace, or null.
static func behaviour_of(worker: Worker) -> WorkBehaviour:
	return worker.workplace.type.work if worker.workplace != null else null


## What the worker inside its building does next (null = stay inside).
func next_task_for(worker: Worker) -> WorkerTask:
	var behaviour := behaviour_of(worker)
	if state.orders.is_stopped(worker.workplace):
		return _task_while_stopped(worker, behaviour)
	return behaviour.next_task(worker, self) if behaviour != null else null


## A stopped workplace (paused or at its limit): finish off goods already made, else help out
## by the settler's priorities (build, haul, clear), else wait inside.
func _task_while_stopped(worker: Worker, behaviour: WorkBehaviour) -> WorkerTask:
	if behaviour != null:
		var wrap_up := behaviour.next_task_while_stopped(worker, self)
		if wrap_up != null:
			return wrap_up
		if not behaviour.helps_carry_when_stopped():
			return null
	worker.try_help(board, service, clearing)   # begins the task itself
	return null


## A building with a behaviour and nobody assigned clears its warnings (e.g. "No trees").
func _tell_unattended_buildings() -> void:
	for building in state.buildings:
		if building.type.work != null and state.assigned_workers(building).is_empty():
			building.type.work.on_unattended(building)
