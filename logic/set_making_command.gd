class_name SetMakingCommand
extends Command
## "Make this from now on" for a workshop with a choice (the Blacksmith: tools or a weapon).

var cell: Vector2i
var good: ResourceDef


func _init(target_cell: Vector2i, make: ResourceDef) -> void:
	cell = target_cell
	good = make


func is_valid(state: GameState) -> bool:
	var building := state.building_at(cell)
	return building != null and not building.is_under_construction() \
			and building.output() != good and good in building.type.outputs()


func apply(state: GameState) -> void:
	var building := state.building_at(cell)
	building.making = null if good == building.type.output else good
	building.set_status("")
	state.work_orders_changed.emit()
