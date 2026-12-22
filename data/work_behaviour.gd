class_name WorkBehaviour
extends Resource
## What workers assigned to a building do when they are inside and free: the one step that
## picks their next task (a WorkerTask). Set on BuildingDef.work; a building without one just
## keeps its workers inside (they produce there if it has a `production`).
## Behaviours are stateless: everything a worker is doing lives in its task, so one behaviour
## file can be shared by every building of a type. To add a new kind of gatherer (quarry,
## fisher): a WorkBehaviour script, its .tres in data/work/, and the tasks it hands out.
## WorkplaceSystem asks it every half second.


## The task a worker inside `worker.workplace` should start now, or null to stay inside.
## `context` gives the services a behaviour may need (map, pathfinding, trees).
func next_task(_worker: Worker, _context: WorkplaceSystem) -> WorkerTask:
	return null


## The goods this work brings in (a production limit on all of them stops the building).
func goods(building: PlacedBuilding) -> Array[ResourceDef]:
	return WorkOrders.outputs_of(building.type)


## While the workplace is stopped: a task that only finishes off goods already made, or null.
func next_task_while_stopped(_worker: Worker, _context: WorkplaceSystem) -> WorkerTask:
	return null


## True if a stopped workplace's workers carry goods meanwhile (haulers and builders just wait).
func helps_carry_when_stopped() -> bool:
	return true


## Called when nobody is assigned to the building, so it can clear any warning it showed.
func on_unattended(building: PlacedBuilding) -> void:
	building.set_status("")


## What is left for this work on these tiles, e.g. "34 trees" ("" if there is nothing to count).
func count_left(_cells: Array[Vector2i], _context: WorkplaceSystem) -> String:
	return ""


## How many of these tiles the service would let a worker harvest (claimed ones included).
static func nodes_in(cells: Array[Vector2i], nodes: HarvestNodeService) -> int:
	var amount := 0
	for cell in cells:
		if nodes.is_node(cell):
			amount += 1
	return amount


## "1 tree" or "34 trees".
static func counted(amount: int, one: String, many: String) -> String:
	return "%d %s" % [amount, one if amount == 1 else many]
