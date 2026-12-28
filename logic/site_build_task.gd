class_name SiteBuildTask
extends WorkerTask
## A builder from a Builder's workshop builds a construction site: TO_PICKUP (walk to the site)
## -> WORKING (WorkerSystem adds building progress each frame, also from other builders there)
## -> done when the site is finished (finish()), then back to the workshop. Unlike BuildTask it
## holds no job, so several builders can work on one site.

## The construction site being built.
var site: PlacedBuilding


func _init(target_site: PlacedBuilding, path_service: PathfindingService) -> void:
	site = target_site
	service = path_service


func start() -> bool:
	if not WorkerWalk.plan_route_to(worker, site, service) and worker.tile != site.entrance_cell():
		return false
	worker.enter_state(Worker.State.TO_PICKUP)
	if worker.tile == site.entrance_cell() and worker.route.is_empty():
		worker.enter_state(Worker.State.WORKING)
	return true


func on_arrived() -> void:
	if worker.state == Worker.State.TO_PICKUP:
		worker.route = []
		worker.enter_state(Worker.State.WORKING)


## A builder already at its site stays; one on the way plans again or gives up.
func revalidate() -> bool:
	if not site.is_under_construction():
		worker.finish_task()
		return false
	if worker.state == Worker.State.WORKING or WorkerWalk.plan_route_to(worker, site, service):
		return true
	worker.drop_task()
	return false


## The site is finished (or gone): back to the workshop.
func finish() -> void:
	worker.finish_task()


func label() -> String:
	return "Building" if worker.state == Worker.State.WORKING else "Going to build"


func destination() -> PlacedBuilding:
	return site
