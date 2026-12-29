class_name CopyWorkplaceSettingsCommand
extends Command
## "Give every workplace of this type the open places, pause and hours of the one on this tile."
## Upgraded tiers count as the same type (BuildingKind). A fully open source opens the others
## fully; otherwise they get the same number of open places (at most their own slots).

var cell: Vector2i
## How many settlers lost their job, filled in by apply().
var left: int = 0


func _init(source_cell: Vector2i) -> void:
	cell = source_cell


## The other finished workplaces of the same kind.
static func others(state: GameState, source: PlacedBuilding) -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	if source.type.worker_slots <= 0:
		return result
	for building in state.buildings:
		if building != source and not building.is_under_construction() \
				and building.type.worker_slots > 0 and BuildingKind.same(source.type, building.type):
			result.append(building)
	return result


func is_valid(state: GameState) -> bool:
	var source := state.building_at(cell)
	if source == null or source.is_under_construction():
		return false
	for other in others(state, source):
		if other.work_paused != source.work_paused \
				or other.hours_length != source.hours_length or other.hours_shift != source.hours_shift \
				or other.worker_places() != _places_for(source, other):
			return true
	return false


func apply(state: GameState) -> void:
	var source := state.building_at(cell)
	left = 0
	for other in others(state, source):
		other.work_paused = source.work_paused
		other.hours_length = source.hours_length
		other.hours_shift = source.hours_shift
		left += SetWorkerPlacesCommand.set_places(state, other, _places_for(source, other))
	state.work_orders_changed.emit()


static func _places_for(source: PlacedBuilding, other: PlacedBuilding) -> int:
	if source.closed_places == 0:
		return other.type.worker_slots
	return mini(source.worker_places(), other.type.worker_slots)
