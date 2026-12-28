class_name NightSpeed
extends RefCounted
## "Run faster while everyone sleeps": the rule for when the night may be hurried. No nodes.
## Main multiplies the frame's real time by the factor, so the village is simulated in the same
## slices as at normal speed.


## True at night while every settler is in bed (or on watch) and nothing burns.
static func everyone_asleep(system: WorkerSystem) -> bool:
	var routine := system.routine
	if routine == null or routine.works_late or routine.phase() != DailyRoutine.Phase.NIGHT:
		return false
	if system.workers.is_empty() or not system.fire.burning().is_empty():
		return false
	for worker in system.workers:
		var task := worker.task as PastimeTask
		if worker.state != Worker.State.AT_HOME and (task == null or task.kind != PastimeTask.Kind.WATCH):
			return false
	return true


## How many times faster this frame should run (1 = as chosen).
static func factor(state: GameState, system: WorkerSystem, enabled: bool) -> int:
	if not enabled or state.clock.paused or not everyone_asleep(system):
		return 1
	return state.clock.def.night_speed_multiplier
