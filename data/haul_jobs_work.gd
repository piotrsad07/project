class_name HaulJobsWork
extends WorkBehaviour
## Storehouse haulers: the worker takes the nearest haul job from the job board (never a BUILD
## job) and carries it out (HaulTask), then comes back. Its workplace's carry_multiplier (a cart)
## lets it carry more, so it takes several loads of the same goods at once. With no job the
## worker stays inside and the building's status shows `no_job_status`.

## Shown above the building when there is nothing to haul.
@export var no_job_status: String = "Nothing to haul"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	var job := context.board.claim_nearest(worker, worker.tile, context.service, worker.carry_capacity(), false)
	if job == null:
		building.set_status(no_job_status)
		worker.state_changed.emit()   # its label says it is idle
		return null
	building.set_status("")
	return HaulTask.new(job, context.board, context.service)


func helps_carry_when_stopped() -> bool:
	return false


func on_unattended(building: PlacedBuilding) -> void:
	if building.status == no_job_status:
		building.set_status("")
