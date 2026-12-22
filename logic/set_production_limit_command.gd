class_name SetProductionLimitCommand
extends Command
## "Stop making this good once the stores hold this many." One limit per good for the whole
## village; 0 removes it.

var resource: ResourceDef
var limit: int


func _init(good: ResourceDef, amount: int) -> void:
	resource = good
	limit = amount


func is_valid(state: GameState) -> bool:
	return resource != null and limit >= 0 and state.orders.limit_of(resource) != limit


func apply(state: GameState) -> void:
	state.orders.set_limit(resource, limit)
	state.work_orders_changed.emit()
