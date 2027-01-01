class_name ParleyCommand
extends Command
## Pay sighted raiders to turn back.

var _system: WorkerSystem


func _init(system: WorkerSystem) -> void:
	_system = system


func is_valid(state: GameState) -> bool:
	var price := _system.raid_story.parley_price()
	return price > 0 and state.treasury.can_pay(price)


func apply(_state: GameState) -> void:
	_system.raid_story.pay_off()
