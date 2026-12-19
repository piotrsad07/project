class_name PlowFieldTask
extends FieldWorkTask
## A farmer plows an unplowed field tile it has claimed: TO_FIELD -> PLOWING for the farm's
## plow_time_seconds -> the tile is plowed. Then it goes on to the next unplowed tile (while
## plowing is allowed in the season) or home.


func work_state() -> Worker.State:
	return Worker.State.PLOWING


func wanted_state() -> FieldService.CropState:
	return FieldService.CropState.UNPLOWED


func work_time() -> float:
	return _farm.plow_time_seconds


func season_allows() -> bool:
	return _farm.can_plow_in(_context.state.clock.season())


func complete() -> void:
	_fields.plow(cell)


func work_label() -> String:
	return "Plowing"
