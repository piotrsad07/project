class_name HungerSystem
extends RefCounted
## Lowers every worker's hunger with GAME time (no nodes, no input).

var def: HungerDef
var seconds_per_game_hour: float
## How fast hunger falls compared with the def (the village charter sets it).
var multiplier: float = 1.0


func _init(hunger_def: HungerDef, game_seconds_per_hour: float) -> void:
	def = hunger_def
	seconds_per_game_hour = game_seconds_per_hour


## Also fades skills nobody trained this tick (see WorkerSkills.fade).
## game_delta = game seconds (0 while paused). Floors at 0 (nobody dies).
## Emits worker.state_changed when int(hunger) changes, so labels refresh.
func tick(workers: Array[Worker], game_delta: float) -> void:
	if game_delta <= 0.0 or seconds_per_game_hour <= 0.0:
		return
	var loss: float = def.loss_per_game_hour * multiplier * game_delta / seconds_per_game_hour
	var hours: float = game_delta / seconds_per_game_hour
	for worker: Worker in workers:
		if worker.hours_since_meal >= 0.0:
			worker.hours_since_meal += hours
		var before: int = int(worker.hunger)
		if worker.environment_multiplier > 0.0:   # resting settlers get no hungrier
			worker.hunger = maxf(0.0, worker.hunger - loss * worker.stat(Stats.HUNGER_DRAIN))
		if worker.type.skills != null:
			worker.skills.fade(worker.type.skills.skills, hours)
		if int(worker.hunger) != before:
			worker.state_changed.emit()


func is_hungry(worker: Worker) -> bool:
	return worker.hunger < def.eat_below
