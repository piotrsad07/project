class_name PauseWorkplaceCommand
extends Command
## "Pause (or resume) the workplace on this tile." Its workers keep their job; while paused they
## make nothing new (see WorkOrders). A trip already under way is finished first.

var cell: Vector2i
var pause: bool


func _init(target_cell: Vector2i, should_pause: bool) -> void:
	cell = target_cell
	pause = should_pause


func is_valid(state: GameState) -> bool:
	var building := state.building_at(cell)
	return building != null and not building.is_under_construction() \
			and building.type.worker_slots > 0 and building.work_paused != pause


func apply(state: GameState) -> void:
	var building := state.building_at(cell)
	building.work_paused = pause
	state.work_orders_changed.emit()
