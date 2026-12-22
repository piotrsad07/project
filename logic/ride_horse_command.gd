class_name RideHorseCommand
extends Command
## "This settler rides a horse from this stable." Valid if the stable is finished and has a horse
## nobody rides, and the settler is grown. A settler who rode another horse gives it back.

var worker: Worker
var stable: PlacedBuilding


func _init(rider: Worker, from_stable: PlacedBuilding) -> void:
	worker = rider
	stable = from_stable


func is_valid(state: GameState) -> bool:
	return worker != null and not worker.is_child() and worker.mount != stable \
			and state.buildings.has(stable) and not stable.is_under_construction() \
			and stable.herd != null and stable.herd.has_free_mount()


func apply(_state: GameState) -> void:
	if worker.mount != null:
		worker.mount.herd.remove_rider(worker)
	stable.herd.add_rider(worker, stable)
