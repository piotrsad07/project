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
	var residents := {}   # house -> who lives there, gathered when first needed
	var gathered := false
	for worker in _system.workers:
		worker.homeless_work_multiplier = penalty
		if worker.home != null:
			continue
		if not gathered:
			gathered = true
			for other in _system.workers:
				if other.home != null:
					_residents_of(residents, other.home).append(other)
		var home := _best_house_for(worker, residents)
		if home != null:
			worker.home = home
			_residents_of(residents, home).append(worker)
			worker.state_changed.emit()
	_system.family.update_couples()


## The house with a free bed for this settler. An adult prefers a house where it makes a couple
## (the one adult living there is of the other gender); otherwise any free bed, same gender allowed.
func _best_house_for(worker: Worker, residents: Dictionary) -> PlacedBuilding:
	var fallback: PlacedBuilding = null
	var child := worker.is_child()
	for building in _state.buildings:
		if not building.type.is_house() or building.is_under_construction():
			continue
		var same_age := _residents_of(residents, building).filter(
				func(other: Worker) -> bool: return other.is_child() == child)
		if same_age.size() >= (building.type.child_beds if child else building.type.adult_beds - building.guests):
			continue
		if not child and same_age.size() == 1 and same_age[0].is_female() != worker.is_female():
			return building
		if fallback == null:
			fallback = building
	return fallback


## The list of residents of this house in `residents` (made empty if it isn't there yet).
func _residents_of(residents: Dictionary, house: PlacedBuilding) -> Array:
	if not residents.has(house):
		residents[house] = []
	return residents[house]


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
	var beds := building.type.child_beds if child else building.type.adult_beds - building.guests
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
