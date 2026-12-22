class_name HarvestCropTask
extends FieldWorkTask
## A farmer harvests a ripe tile it has claimed: TO_FIELD -> HARVESTING for the crop's
## harvest_time_seconds -> the harvest is carried (room for it is promised at the farmhouse first).
## It goes on to the next ripe tile while it can still carry another harvest and the farmhouse
## has room for it, then carries everything home (GoToWorkTask puts it in).
## One load is one crop: it never goes on to a tile with a different one.

## The crop of the tile just harvested.
var _picked: CropDef


func work_state() -> Worker.State:
	return Worker.State.HARVESTING


func wanted_state() -> FieldService.CropState:
	return FieldService.CropState.RIPE


func work_time() -> float:
	return _fields.crop_of(cell).harvest_time_seconds


## Harvesting is allowed in any season (a ripe crop may be picked even in winter).
func season_allows() -> bool:
	return true


## The farmhouse must have room for this harvest, or the farmer leaves the tile and goes home.
## (Waiting there with a load would starve it: nobody eats while carrying.)
func can_complete() -> bool:
	var home := worker.workplace
	var crop := _fields.crop_of(cell)
	return home != null and home.storage.free_space(crop.yields) >= _fields.yield_for(cell, crop)


func complete() -> void:
	_picked = _fields.crop_of(cell)
	var amount := _fields.harvest(cell)
	if amount <= 0:
		return
	worker.workplace.storage.reserve_space(_picked.yields, amount)
	worker.carried_resource = _picked.yields
	worker.carried_amount += amount
	worker.gathered.emit(_picked.yields, amount)


## Another harvest has to fit on the worker's back and in the farmhouse.
func can_chain() -> bool:
	var yield_amount := _fields.yield_for(cell, _picked) if _picked.is_tree() else _picked.yield_per_tile
	if worker.carried_amount + yield_amount > worker.carry_capacity():
		return false
	return worker.workplace.storage.free_space(_picked.yields) >= yield_amount


func accepts_next(next_cell: Vector2i) -> bool:
	if _fields.crop_of(next_cell) != _picked:
		return false
	# Trees near bees give more than others, so look at this very tree.
	return not _picked.is_tree() \
			or worker.carried_amount + _fields.yield_for(next_cell, _picked) <= worker.carry_capacity()


func work_label() -> String:
	return "Harvesting"
