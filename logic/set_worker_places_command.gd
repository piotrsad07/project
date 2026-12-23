class_name SetWorkerPlacesCommand
extends Command
## "This many settlers may work in the building on this tile." From 0 to the type's worker
## slots. If more work there than that, the ones who joined last leave their job and become
## free helpers.

var cell: Vector2i
var places: int


func _init(target_cell: Vector2i, open_places: int) -> void:
	cell = target_cell
	places = open_places


func is_valid(state: GameState) -> bool:
	var building := state.building_at(cell)
	return building != null and not building.is_under_construction() \
			and building.type.worker_slots > 0 and places >= 0 \
			and places <= building.type.worker_slots and places != building.worker_places()


func apply(state: GameState) -> void:
	set_places(state, state.building_at(cell), places)
	state.work_orders_changed.emit()


## Closes or opens places and sends the newest members away if there are now too many.
## Returns how many left.
static func set_places(state: GameState, building: PlacedBuilding, open_places: int) -> int:
	building.closed_places = maxi(building.type.worker_slots - open_places, 0)
	var crew := state.assigned_workers(building)
	var left := 0
	while crew.size() > building.worker_places():
		state.unassign_worker(crew.pop_back())
		left += 1
	return left
