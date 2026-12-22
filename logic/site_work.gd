class_name SiteWork
extends RefCounted
## The work at construction sites: builders add progress, the finished site turns into the real
## building, and builders are moved to the site the player wants first. WorkerSystem owns it.

var _state: GameState
var _service: PathfindingService
var _system: WorkerSystem
var board: JobBoard


func _init(state: GameState, service: PathfindingService, system: WorkerSystem) -> void:
	_state = state
	_service = service
	_system = system
	board = system.board


## Builders working elsewhere switch to the first site, as long as it has room for them.
## A free hauler building elsewhere only leaves if the site's BUILD job is still unclaimed
## (otherwise it would have nothing to do there and go straight back).
func call_builders_to(site: PlacedBuilding) -> void:
	var job := site.construction.build_job
	var job_free := job != null and job.state == Job.State.OPEN
	for worker in _system.workers:
		var other := worker.building_site()
		if other == null or other == site or WorkerSystem.builders_at(_system.workers, site) >= site.type.max_builders:
			continue
		if _service.find_path_to_building(worker.tile, site).is_empty() and worker.tile != site.entrance_cell():
			continue
		if worker.task is SiteBuildTask:
			worker.begin(SiteBuildTask.new(site, _service))
		elif job_free:
			worker.finish_building(board)   # a free hauler claims the first site's job next
			job_free = false


## Builders standing at their site add the time passed to its progress. When a site has had
## enough work it turns into the real building.
func tick(delta: float) -> void:
	for worker in _system.workers:
		if not worker.is_building():
			continue
		var site := worker.building_site()
		if site == null or not site.can_be_worked_on():
			worker.finish_building(board)   # finished by another builder this frame, or paused
			continue
		site.construction.progress += worker.work_progress(delta)
		if site.construction.is_built():
			complete_site(site)


## A site has had enough work: every worker going to or building it stops (builders go back
## to their workshop), an unclaimed BUILD job is dropped, and the real building appears.
func complete_site(site: PlacedBuilding) -> void:
	var job := site.construction.build_job
	site.construction.build_job = null
	for worker in _system.workers:
		if worker.is_building() and worker.building_site() == site:
			_system.earned.add(worker, EarnedNameDef.Deed.BUILDINGS, 1)
	stop_builders_of(site)
	if job != null and job.state == Job.State.OPEN:
		board.cancel(job)
	_state.finish_construction(site)


## Ends the build work of every worker heading to or working on this site.
func stop_builders_of(site: PlacedBuilding) -> void:
	for worker in _system.workers:
		if worker.building_site() == site:
			worker.finish_building(board)
