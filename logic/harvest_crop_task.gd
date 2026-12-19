class_name HarvestCropTask
extends FieldWorkTask
## A farmer harvests a ripe tile it has claimed: TO_FIELD -> HARVESTING for the crop's
## harvest_time_seconds -> the wheat is carried (room for it is promised at the farmhouse first).
## It goes on to the next ripe tile while it can still carry another harvest and the farmhouse
## has room for it, then carries everything home (GoToWorkTask puts it in).


func work_state() -> Worker.State:
	return Worker.State.HARVESTING


func wanted_state() -> FieldService.CropState:
	return FieldService.CropState.RIPE


func work_time() -> float:
	return _farm.crop.harvest_time_seconds


## Harvesting is allowed in any season (a ripe crop may be picked even in winter).
func season_allows() -> bool:
	return true


## The farmhouse must have room for this harvest, or the farmer waits on the tile.
func can_complete() -> bool:
	var home := worker.workplace
	return home != null and home.storage.free_space(_farm.crop.yields) >= _farm.crop.yield_per_tile


func complete() -> void:
	var amount := _fields.harvest(cell)
	if amount <= 0:
		return
	worker.workplace.storage.reserve_space(_farm.crop.yields, amount)
	worker.carried_resource = _farm.crop.yields
	worker.carried_amount += amount


## Another harvest has to fit on the worker's back and in the farmhouse.
func can_chain() -> bool:
	var yield_amount := _farm.crop.yield_per_tile
	if worker.carried_amount + yield_amount > worker.type.carry_capacity:
		return false
	return worker.workplace.storage.free_space(_farm.crop.yields) >= yield_amount


func work_label() -> String:
	return "Harvesting"
