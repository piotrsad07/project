class_name PlantCropTask
extends FieldWorkTask
## A farmer sows the farmhouse's chosen crop on a plowed tile it has claimed: TO_FIELD -> SOWING for the
## crop's plant_time_seconds -> the crop is growing. Then it goes on to the next plowed tile
## (while the crop may be planted in the season) or home.


func work_state() -> Worker.State:
	return Worker.State.SOWING


func wanted_state() -> FieldService.CropState:
	return FieldService.CropState.PLOWED


func work_time() -> float:
	return _crop().plant_time_seconds


func season_allows() -> bool:
	return _pick() != null


## The season may end while the farmer is on its way or sowing: then it gives the tile up.
func _tile_still_fits() -> bool:
	return season_allows() and super._tile_still_fits()


func complete() -> void:
	_fields.plant(cell, _crop())


func work_label() -> String:
	return "Planting " + _crop().display_name.to_lower()


## What the tile's farmhouse sows now (the player may switch while the farmer walks).
func _crop() -> CropDef:
	var picked := _pick()
	return picked if picked != null else _farm.crop_for(worker.workplace)


func _pick() -> CropDef:
	return _farm.crop_to_plant(worker.workplace, cell, _fields, _context.state.clock.season())
