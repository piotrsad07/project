class_name SwapJobsCommand
extends Command
## "Let these two trade jobs." Both move to the other's workplace. If only one has a job, the
## other takes it over and the first becomes free. Valid if problem() finds nothing wrong.
## The number of workers in each building stays the same, so no free place is needed.

var first: Worker
var second: Worker


func _init(first_worker: Worker, second_worker: Worker) -> void:
	first = first_worker
	second = second_worker


## Why these two can't swap, in words for the player, or "" if they can.
static func problem(state: GameState, a: Worker, b: Worker) -> String:
	if a == null or b == null or a == b:
		return "Pick two different settlers."
	var job_a := state.workplace_of(a)
	var job_b := state.workplace_of(b)
	if job_a == null and job_b == null:
		return "Neither of them has a job."
	if job_a == job_b:
		return "They work in the same place."
	for pair: Array in [[a, job_b], [b, job_a]]:
		var worker: Worker = pair[0]
		var job: PlacedBuilding = pair[1]
		if worker.is_child():
			return "%s is too young to work." % worker.display_name
		if job != null and not worker.can_work_as(job.type.required_profession):
			return "%s can't work as %s." % [worker.display_name, job.type.required_profession.display_name]
	return ""


func is_valid(state: GameState) -> bool:
	return problem(state, first, second) == ""


func apply(state: GameState) -> void:
	var job_first := state.workplace_of(first)
	var job_second := state.workplace_of(second)
	_move(state, first, job_second)
	_move(state, second, job_first)


func _move(state: GameState, worker: Worker, job: PlacedBuilding) -> void:
	if job == null:
		state.unassign_worker(worker)
	else:
		state.assign_worker(worker, job)
