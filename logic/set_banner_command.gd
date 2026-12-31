class_name SetBannerCommand
extends Command
## Give a grown settler the village banner, or take it back.

var _system: WorkerSystem
var worker: Worker
var on: bool


func _init(system: WorkerSystem, who: Worker, carry: bool) -> void:
	_system = system
	worker = who
	on = carry


func is_valid(_state: GameState) -> bool:
	return worker != null and not worker.is_child() and worker.carries_banner != on


func apply(state: GameState) -> void:
	GearSystem.set_banner(state, _system.workers, worker, on)
