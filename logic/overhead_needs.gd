class_name OverheadNeeds
extends RefCounted
## Which "needs" icons a settler shows over their head (no nodes).

enum Need { HUNGRY, COLD, SLEEPY, BLEEDING }


## The needs of this settler right now, in the order the icons are drawn.
static func of(worker: Worker) -> Array[Need]:
	var result: Array[Need] = []
	if worker.is_bleeding():
		result.append(Need.BLEEDING)
	if is_hungry(worker):
		result.append(Need.HUNGRY)
	if worker.is_cold:
		result.append(Need.COLD)
	if is_sleepy(worker):
		result.append(Need.SLEEPY)
	return result


static func is_hungry(worker: Worker) -> bool:
	return worker.hunger_def != null and worker.hunger < worker.hunger_def.eat_below


## Walking home to bed, or outdoors at night on the way to sleep or sleeping rough.
## (The game has no tiredness value.)
static func is_sleepy(worker: Worker) -> bool:
	if not worker.task is HomeTask or worker.is_indoors():
		return false
	return worker.state == Worker.State.TO_HOME or worker.routine.phase(worker) == DailyRoutine.Phase.NIGHT
