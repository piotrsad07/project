class_name FarmWork
extends WorkBehaviour
## Farming: farmers harvest ripe field tiles first, then plant plowed tiles (in the crop's
## planting seasons), then plow unplowed tiles (in plow_seasons). Otherwise they stay inside.
## The tasks are PlowFieldTask, PlantCropTask and HarvestCropTask. The status above the building
## says why nothing happens: no fields, or only the season is in the way. A farm told to rest its
## fields (PlacedBuilding.fields_resting) only harvests what is ripe.

## The crop a farm grows until the player picks another.
@export var crop: CropDef
## The crops the player can pick between, per farmhouse (SetCropCommand).
@export var crops: Array[CropDef] = []
## Seconds to plow one tile.
@export_range(0.1, 60.0) var plow_time_seconds: float = 4.0
## Seasons in which the ground can be plowed (compared by id). Empty = any season.
@export var plow_seasons: Array[SeasonDef] = []
## Status when nothing can be done only because of the season.
@export var out_of_season_status: String = "Waiting for spring"
## Status while the player rests the fields.
@export var resting_status: String = "Resting fields"
## Status when the farm has no fields.
@export var no_fields_status: String = "No fields"
## Orchards: status while there is nothing to do but wait for the trees (empty = none).
@export var trees_growing_status: String = ""


## The crop this farmhouse sows now: the player's pick, or the default.
func crop_for(building: PlacedBuilding) -> CropDef:
	return building.crop if building.crop != null else crop


## What to sow on this tile now, or null if the season allows nothing. A rotating farm takes
## the crop after the one the tile grew last, skipping those out of season.
func crop_to_plant(building: PlacedBuilding, cell: Vector2i, fields: FieldService, season: SeasonDef) -> CropDef:
	if building.rotation.is_empty():
		var one := crop_for(building)
		return one if one.can_plant_in(season) else null
	var last := fields.last_crop(cell)
	var from := -1
	for i in crops.size():
		if crops[i].id == last:
			from = i
	for step in range(1, crops.size() + 1):
		var next := crops[(from + step) % crops.size()]
		if building.rotation.has(next) and next.can_plant_in(season):
			return next
	return null


## True if the season allows any of what this farm sows.
func can_sow_in(building: PlacedBuilding, season: SeasonDef) -> bool:
	if building.rotation.is_empty():
		return crop_for(building).can_plant_in(season)
	return building.rotation.any(func(one: CropDef) -> bool: return one.can_plant_in(season))


## False for an orchard: trees never tire the ground, so there is nothing to switch or rest.
func tires_soil() -> bool:
	return crop == null or not crop.is_tree()


## The pick after this farmhouse's present one, going round: each crop in the list, then resting
## the fields (null).
func next_choice(building: PlacedBuilding) -> CropDef:
	if crops.is_empty():
		return null
	if building.fields_resting:
		return crops[0]
	var index := crops.find(crop_for(building)) + 1
	return crops[index] if index < crops.size() else null


## True if the ground may be plowed in this season (null season = no seasons = always).
func can_plow_in(season: SeasonDef) -> bool:
	if season == null or plow_seasons.is_empty():
		return true
	for allowed in plow_seasons:
		if allowed != null and allowed.id == season.id:
			return true
	return false


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	var fields := context.state.fields
	if fields.cells_of(building).is_empty():
		_set_status(worker, building, no_fields_status)
		return null
	var season := context.state.clock.season()
	var task := _find_task(worker, context, season)
	if task != null:
		_set_status(worker, building, "")
		return task
	if building.fields_resting:
		_set_status(worker, building, resting_status)
	elif _blocked_by_season(fields, building, season):
		_set_status(worker, building, out_of_season_status)
	elif _waits_for_trees(fields, building):
		_set_status(worker, building, trees_growing_status)
	else:
		_set_status(worker, building, "")
	return null


## The first task that can be done: harvest, then plant, then plow.
func _find_task(worker: Worker, context: WorkplaceSystem, season: SeasonDef) -> WorkerTask:
	var building := worker.workplace
	var sick := _claim(worker, context, FieldService.CropState.BLIGHTED)
	if not sick.is_empty():
		return CutBlightTask.new(sick["cell"], sick["path"], self, context)
	var ripe := _claim(worker, context, FieldService.CropState.RIPE, _has_room_for(building, context))
	if not ripe.is_empty():
		return HarvestCropTask.new(ripe["cell"], ripe["path"], self, context)
	if building.fields_resting:
		return null
	if can_sow_in(building, season):
		var plowed := _claim(worker, context, FieldService.CropState.PLOWED)
		if not plowed.is_empty():
			return PlantCropTask.new(plowed["cell"], plowed["path"], self, context)
	if can_plow_in(season):
		var unplowed := _claim(worker, context, FieldService.CropState.UNPLOWED)
		if not unplowed.is_empty():
			return PlowFieldTask.new(unplowed["cell"], unplowed["path"], self, context)
	return null


## Finds the nearest free tile in that state and claims it ({} if none).
func _claim(worker: Worker, context: WorkplaceSystem, wanted: FieldService.CropState,
		accepts := Callable()) -> Dictionary:
	var fields := context.state.fields
	var found := fields.find_nearest(worker.workplace, worker.tile, wanted, context.service, accepts)
	if not found.is_empty():
		fields.reserve(found["cell"], worker)
	return found


func goods(building: PlacedBuilding) -> Array[ResourceDef]:
	if building.rotation.is_empty():
		return [crop_for(building).yields]
	var result: Array[ResourceDef] = []
	for one in building.rotation:
		if not result.has(one.yields):
			result.append(one.yields)
	return result


## At the limit ripe fields are still harvested, so nothing is left to stand; paused does nothing.
func next_task_while_stopped(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	if worker.workplace.work_paused:
		return null
	var sick := _claim(worker, context, FieldService.CropState.BLIGHTED)
	if not sick.is_empty():
		return CutBlightTask.new(sick["cell"], sick["path"], self, context)
	var ripe := _claim(worker, context, FieldService.CropState.RIPE, _has_room_for(worker.workplace, context))
	if ripe.is_empty():
		return null
	return HarvestCropTask.new(ripe["cell"], ripe["path"], self, context)


## Says whether the farmhouse has room for one tile of the crop growing on a cell.
func _has_room_for(building: PlacedBuilding, context: WorkplaceSystem) -> Callable:
	return func(cell: Vector2i) -> bool:
		var grown := context.state.fields.crop_of(cell)
		return building.storage.free_space(grown.yields) >= context.state.fields.yield_for(cell, grown)


## True if some tile waits only for the right season (plowed but not plantable, or unplowed but
## not plowable).
func _blocked_by_season(fields: FieldService, building: PlacedBuilding, season: SeasonDef) -> bool:
	for cell in fields.cells_of(building):
		var state := fields.crop_state(cell)
		if state == FieldService.CropState.PLOWED and not can_sow_in(building, season):
			return true
		if state == FieldService.CropState.UNPLOWED and not can_plow_in(season):
			return true
	return false


## True if some tile holds a tree without fruit.
func _waits_for_trees(fields: FieldService, building: PlacedBuilding) -> bool:
	for cell in fields.cells_of(building):
		var tree := fields.crop_of(cell)
		if tree != null and tree.is_tree() and fields.crop_state(cell) == FieldService.CropState.GROWING:
			return true
	return false


func _set_status(worker: Worker, building: PlacedBuilding, text: String) -> void:
	if building.status == text:
		return
	building.set_status(text)
	worker.state_changed.emit()   # its label says it is idle
