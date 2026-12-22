class_name Housing
extends RefCounted
## Who sleeps where: free beds, moving the homeless in and pairing up couples. WorkerSystem owns
## it. No nodes.

var _state: GameState
var _service: PathfindingService
var _system: WorkerSystem


func _init(state: GameState, service: PathfindingService, system: WorkerSystem) -> void:
	_state = state
	_service = service
	_system = system


## Homeless settlers move into free beds of finished houses (adults into adult beds, children
## into child beds). Nobody spawns: the population only changes through other rules.
func settle_homeless() -> void:
	var penalty := _state.rules.homeless_work_multiplier if _state.rules != null else 1.0
	for worker in _system.workers:
		worker.homeless_work_multiplier = penalty
		if worker.home != null:
			continue
		var home := _best_house_for(worker)
		if home != null:
			worker.home = home
			worker.state_changed.emit()
	_system.family.update_couples()


## The house with a free bed for this settler. An adult prefers a house where it makes a couple
## (the one adult living there is of the other gender); otherwise any free bed, same gender allowed.
func _best_house_for(worker: Worker) -> PlacedBuilding:
	var fallback: PlacedBuilding = null
	for building in _state.buildings:
		if not has_free_bed(building, worker.is_child()):
			continue
		if not worker.is_child() and completes_couple(building, worker.is_female()):
			return building
		if fallback == null:
			fallback = building
	return fallback


## True if exactly one adult lives here and its gender differs from `female` (a free adult bed
## is needed for the second one, checked by the caller).
func completes_couple(building: PlacedBuilding, female: bool) -> bool:
	var adults := _system.workers_of(building).filter(func(worker: Worker) -> bool: return not worker.is_child())
	return adults.size() == 1 and adults[0].is_female() != female


## A finished house with a free adult (or child) bed, or null.
func house_with_free_bed(child: bool) -> PlacedBuilding:
	for building in _state.buildings:
		if has_free_bed(building, child):
			return building
	return null


func has_free_bed(building: PlacedBuilding, child: bool) -> bool:
	if not building.type.is_house() or building.is_under_construction():
		return false
	var beds := building.type.child_beds if child else building.type.adult_beds
	var used := _system.workers_of(building).filter(func(worker: Worker) -> bool: return worker.is_child() == child)
	return used.size() < beds


## A house with a free adult bed and an open door: `preferred` if it still is one, else any.
func house_for_newcomer(preferred: PlacedBuilding) -> PlacedBuilding:
	var options: Array[PlacedBuilding] = [preferred]
	options.append_array(_state.buildings)
	for house in options:
		if house != null and has_free_bed(house, false) and _service.is_entrance_open(house):
			return house
	return null
