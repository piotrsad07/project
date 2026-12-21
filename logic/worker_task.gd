class_name WorkerTask
extends RefCounted
## One piece of work a worker is doing (base class): hauling, building, going to work,
## chopping a tree, fetching logs. The worker holds one task at a time (`Worker.task`) and
## passes events to it; the task decides what the worker does and sets `Worker.state`, which
## the UI and tests read. A new kind of work is a new task file; Worker itself doesn't change.
## A task that ends calls `worker.finish_task(next)`; an assigned worker with no next task
## goes back to its workplace.

## The worker doing this task (set by Worker.begin).
var worker: Worker
## Routes are planned with this.
var service: PathfindingService


## Starts the task (plans the first route and sets the state). False if it can't start; then
## it must have given back anything it promised.
func start() -> bool:
	return true


## The worker walked its whole route.
func on_arrived() -> void:
	pass


## Time passes (chopping and other timed work). Called every frame by WorkerSystem.
func tick(_delta: float) -> void:
	pass


## A building, road or tile changed: plan the route again. False if the task had to stop.
func revalidate() -> bool:
	return true


## The worker drops the task early: give back promised goods, room and claims.
func cancel() -> void:
	pass


## Text for the label above the worker and the Jobs tab.
func label() -> String:
	return "Idle"


## The building the worker is walking to or standing at (null if none), so it faces the door.
func destination() -> PlacedBuilding:
	return null


## True while the worker is out of sight inside a house or tavern.
func is_indoors() -> bool:
	return false
