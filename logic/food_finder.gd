class_name FoodFinder
extends RefCounted
## Finds and claims food in storehouses and piles.
## A choice is a Dictionary: {"building": PlacedBuilding, "resource": ResourceDef,
## "path": Array[Vector2i]} (empty Dictionary = nothing found).
## Claiming uses storage.reserve_take (so StockpileService.total() never counts it twice).

var _state: GameState
var _service: PathfindingService


func _init(state: GameState, service: PathfindingService) -> void:
	_state = state
	_service = service


## True if any unowned, finished warehouse/pile has unreserved food (food_value > 0).
func has_food() -> bool:
	for source in _sources():
		if not _food_in(source).is_empty():
			return true
	return false


## The food highest in the player's eating order that can be reached, taken from the source
## that is cheapest to walk to. Skips owned piles, sites, unreachable. `recent` = the eater's
## last meals, for the "Mix foods" switch.
func find_nearest(from: Vector2i, recent: Array[ResourceDef] = []) -> Dictionary:
	var sources := _sources()
	var foods: Array[ResourceDef] = []
	for source in sources:
		for resource in _food_in(source):
			if not foods.has(resource):
				foods.append(resource)
	var paths: Dictionary = {}   # source -> path, so each is planned once
	for resource in _state.food_order.for_settler(foods, recent):
		var choice := _nearest_with(resource, sources, from, paths)
		if not choice.is_empty():
			return choice
	return {}


func _nearest_with(resource: ResourceDef, sources: Array[PlacedBuilding], from: Vector2i, paths: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_cost := INF
	for source in sources:
		if source.storage.available_to_take(resource) <= 0:
			continue
		if not paths.has(source):
			paths[source] = _service.find_path_to_building(from, source)
		var path: Array[Vector2i] = paths[source]
		if path.is_empty():
			continue
		var cost := _service.path_cost(path)
		if cost < best_cost:
			best_cost = cost
			best = {"building": source, "resource": resource, "path": path}
	return best


## Reserve `amount` units. False if no longer available.
func claim(choice: Dictionary, amount: int) -> bool:
	if choice.is_empty():
		return false
	var building: PlacedBuilding = choice["building"]
	return building.storage.reserve_take(choice["resource"], amount)


## True while the chosen building is still on the map (a demolished one keeps its goods in
## memory, but nobody can eat there any more).
func is_still_there(choice: Dictionary) -> bool:
	return not choice.is_empty() and _state.buildings.has(choice["building"])


## A meal was finished: count it as used.
func count_eaten(resource: ResourceDef, amount: int) -> void:
	_state.ledger.record(DailyLedger.USED, resource, amount)


## Give a claim back (cancel_reserved_take).
func release(choice: Dictionary, amount: int) -> void:
	if choice.is_empty():
		return
	var building: PlacedBuilding = choice["building"]
	building.storage.cancel_reserved_take(choice["resource"], amount)


## Unowned, finished piles and warehouses.
func _sources() -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	for source in _state.stockpile.piles() + _state.stockpile.warehouses():
		if source.is_under_construction() or source.is_owned_pile():
			continue
		result.append(source)
	return result


## Food resources with unreserved stock in this building (food_value > 0).
func _food_in(source: PlacedBuilding) -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	for resource in source.storage.resources_inside():
		if resource.food_value > 0 and source.storage.available_to_take(resource) > 0:
			result.append(resource)
	return result
