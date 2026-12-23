class_name PlantTreesWork
extends WorkBehaviour
## Forestry: the worker claims the nearest free planting spot within the building's
## work_radius (stumps first, then open grass) and plants a sapling there (PlantTreeTask).
## The sapling grows into `tree` (see TileGrowthService). With no spot in range the worker
## stays inside and the building's status shows `no_spot_status`.

## The tree that is planted (its sapling_tile is put on the spot).
@export var tree: TreeDef
## Seconds the worker needs to plant one sapling.
@export var plant_time_seconds: float = 4.0
## Shown above the building when there is nowhere to plant.
@export var no_spot_status: String = "No room to plant"


func next_task(worker: Worker, context: WorkplaceSystem) -> WorkerTask:
	var building := worker.workplace
	var spots := context.growth.spots
	var found := spots.find_nearest(building, worker.tile)
	if found.is_empty():
		building.set_status(no_spot_status)
		worker.state_changed.emit()   # its label says it is idle
		return null
	building.set_status("")
	var cell: Vector2i = found["cell"]
	var path: Array[Vector2i] = found["path"]
	spots.reserve(cell, worker)
	return PlantTreeTask.new(cell, path, tree, plant_time_seconds, spots, context.service)


func count_left(cells: Array[Vector2i], context: WorkplaceSystem) -> String:
	var free := 0
	var spots := context.growth.spots
	var entrances := spots.entrance_tiles()
	var stood_on := spots.unit_tiles()
	for cell in cells:
		if spots.is_plantable(cell, entrances, stood_on):
			free += 1
	return counted(free, "free spot to plant", "free spots to plant")
