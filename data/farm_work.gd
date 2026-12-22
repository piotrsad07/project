class_name FarmWork
extends WorkBehaviour
## Farming: farmers harvest ripe field tiles first, then plant plowed tiles (in the crop's
## planting seasons), then plow unplowed tiles (in plow_seasons). Otherwise they stay inside.
## The tasks are PlowFieldTask, PlantCropTask and HarvestCropTask. The status above the building
## says why nothing happens: no fields, or only the season is in the way.

## The crop this farm grows.
@export var crop: CropDef
## Seconds to plow one tile.
@export_range(0.1, 60.0) var plow_time_seconds: float = 4.0
## Seasons in which the ground can be plowed (compared by id). Empty = any season.
@export var plow_seasons: Array[SeasonDef] = []
## Status when nothing can be done only because of the season.
@export var out_of_season_status: String = "Waiting for spring"
## Status when the farm has no fields.
@export var no_fields_status: String = "No fields"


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
	if _blocked_by_season(fields, building, season):
		_set_status(worker, building, out_of_season_status)
	else:
		_set_status(worker, building, "")
	return null


## The first task that can be done: harvest, then plant, then plow.
func _find_task(worker: Worker, context: WorkplaceSystem, season: SeasonDef) -> WorkerTask:
	var building := worker.workplace
	if building.storage.free_space(crop.yields) >= crop.yield_per_tile:
		var ripe := _claim(worker, context, FieldService.CropState.RIPE)
		if not ripe.is_empty():
			return HarvestCropTask.new(ripe["cell"], ripe["path"], self, context)
	if crop.can_plant_in(season):
		var plowed := _claim(worker, context, FieldService.CropState.PLOWED)
		if not plowed.is_empty():
			return PlantCropTask.new(plowed["cell"], plowed["path"], self, context)
	if can_plow_in(season):
		var unplowed := _claim(worker, context, FieldService.CropState.UNPLOWED)
		if not unplowed.is_empty():
			return PlowFieldTask.new(unplowed["cell"], unplowed["path"], self, context)
	return null


## Finds the nearest free tile in that state and claims it ({} if none).
func _claim(worker: Worker, context: WorkplaceSystem, wanted: FieldService.CropState) -> Dictionary:
	var fields := context.state.fields
	var found := fields.find_nearest(worker.workplace, worker.tile, wanted, context.service)
	if not found.is_empty():
		fields.reserve(found["cell"], worker)
	return found


func goods(_building: PlacedBuilding) -> Array[ResourceDef]:
	return [crop.yields]


## At the limit ripe fields are still harvested, so nothing is left to stand; paused does nothing.
func next_task_while_stopped(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	if building.work_paused or building.storage.free_space(crop.yields) < crop.yield_per_tile:
		return null
	var ripe := _claim(worker, context, FieldService.CropState.RIPE)
	if ripe.is_empty():
		return null
	return HarvestCropTask.new(ripe["cell"], ripe["path"], self, context)


## True if some tile waits only for the right season (plowed but not plantable, or unplowed but
## not plowable).
func _blocked_by_season(fields: FieldService, building: PlacedBuilding, season: SeasonDef) -> bool:
	for cell in fields.cells_of(building):
		var state := fields.crop_state(cell)
		if state == FieldService.CropState.PLOWED and not crop.can_plant_in(season):
			return true
		if state == FieldService.CropState.UNPLOWED and not can_plow_in(season):
			return true
	return false


func _set_status(worker: Worker, building: PlacedBuilding, text: String) -> void:
	if building.status == text:
		return
	building.set_status(text)
	worker.state_changed.emit()   # its label says it is idle
