class_name BuildSitesWork
extends WorkBehaviour
## Builders: the worker walks to the nearest construction site that has all its materials and
## still has room for another builder (PlacedBuilding.builder_limit() of the site), and builds there
## (SiteBuildTask). Several builders can work on one site at once; their work adds up. With
## no such site the worker stays inside and the building's status shows `no_site_status`.

## Shown above the building when no site is ready to build.
@export var no_site_status: String = "No sites to build"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	if context.state.orders.is_stopped(building):
		return null   # paused while out clearing
	var best: PlacedBuilding = null
	var best_cost := INF
	for site in context.state.buildings:
		if not site.can_be_worked_on() or not site.construction.has_all_materials():
			continue
		if WorkerSystem.builders_at(context.all_workers, site) >= site.builder_limit():
			continue
		var path := context.service.find_path_to_building(worker.tile, site)
		if path.is_empty() and worker.tile != site.entrance_cell():
			continue
		# The site the player wants first beats any walk.
		var cost := -1.0 if site.is_first_in_line() else context.service.path_cost(path)
		if cost < best_cost:
			best_cost = cost
			best = site
	if best == null:
		var clear := context.clearing.take(worker)
		if clear != null:
			building.set_status("")
			clear.next_task = next_task.bind(worker, context)
			return clear
		building.set_status(no_site_status)
		worker.state_changed.emit()   # its label says it is idle
		return null
	building.set_status("")
	return SiteBuildTask.new(best, context.service)


func helps_carry_when_stopped() -> bool:
	return false


func on_unattended(building: PlacedBuilding) -> void:
	if building.status == no_site_status:
		building.set_status("")
