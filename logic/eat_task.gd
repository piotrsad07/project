class_name EatTask
extends WorkerTask
## Walk to a food source, eat, refill hunger.
## Labels: "Going to eat" (Worker.State.TO_EAT) and "Eating" (Worker.State.EATING).
## start() finds + claims food itself and returns false if there is none.
## units = min(max_units_per_meal, units needed to fill up, units available).
## Restores hunger by resource.food_value * def.hunger_per_food_value per unit, capped at max_hunger.
## Ends with worker.finish_task() (assigned workers walk back to work).

var finder: FoodFinder
var hunger_def: HungerDef

var _choice: Dictionary = {}
var _units := 0
## True once the goods are taken out of the storage (claim is used up).
var _taken := false
var _eat_timer := 0.0


func _init(path_service: PathfindingService, food_finder: FoodFinder, def: HungerDef) -> void:
	service = path_service
	finder = food_finder
	hunger_def = def


func start() -> bool:
	_choice = finder.find_nearest(worker.tile, worker.recent_meals)
	if _choice.is_empty():
		return false
	var resource: ResourceDef = _choice["resource"]
	var building: PlacedBuilding = _choice["building"]
	_units = _units_wanted(resource, building.storage.available_to_take(resource))
	if _units <= 0 or not finder.claim(_choice, _units):
		return false
	if not WorkerWalk.plan_route_to(worker, building, service):
		finder.release(_choice, _units)
		return false
	worker.enter_state(Worker.State.TO_EAT)
	return true


func on_arrived() -> void:
	if worker.state != Worker.State.TO_EAT:
		return
	var building: PlacedBuilding = _choice["building"]
	building.storage.take_reserved(_choice["resource"], _units)
	_taken = true
	_eat_timer = 0.0
	worker.enter_state(Worker.State.EATING)


func tick(delta: float) -> void:
	if worker.state != Worker.State.EATING:
		return
	_eat_timer += delta
	if _eat_timer >= hunger_def.eat_time_seconds:
		_finish_meal()


## The source is gone or empty: give up. Otherwise plan the route again.
func revalidate() -> bool:
	if worker.state != Worker.State.TO_EAT:
		return true
	var building: PlacedBuilding = _choice["building"]
	var resource: ResourceDef = _choice["resource"]
	var still_there := finder.is_still_there(_choice) and building.storage.get_amount(resource) >= _units
	if still_there and WorkerWalk.plan_route_to(worker, building, service):
		return true
	worker.drop_task()
	return false


func cancel() -> void:
	if _choice.is_empty():
		return
	if _taken:
		var building: PlacedBuilding = _choice["building"]
		building.storage.put_back(_choice["resource"], _units)
		_taken = false
	else:
		finder.release(_choice, _units)
	_units = 0


## The hunger to save: the food of a meal in progress is already out of the store, and tasks
## aren't saved, so it counts as eaten.
func hunger_to_save() -> float:
	if not _taken:
		return worker.hunger
	var resource: ResourceDef = _choice["resource"]
	return minf(worker.hunger + _units * resource.food_value * hunger_def.hunger_per_food_value, hunger_def.max_hunger)


func label() -> String:
	return "Eating" if worker.state == Worker.State.EATING else "Going to eat"


func destination() -> PlacedBuilding:
	return _choice.get("building") if not _choice.is_empty() else null


func _units_wanted(resource: ResourceDef, available: int) -> int:
	var per_unit := resource.food_value * hunger_def.hunger_per_food_value
	var missing := hunger_def.max_hunger - worker.hunger
	var needed := int(ceil(missing / per_unit)) if per_unit > 0.0 else 0
	return mini(mini(hunger_def.max_units_per_meal, maxi(needed, 1)), available)


func _finish_meal() -> void:
	var resource: ResourceDef = _choice["resource"]
	var gained := _units * resource.food_value * hunger_def.hunger_per_food_value
	worker.hunger = minf(worker.hunger + gained, hunger_def.max_hunger)
	worker.record_meal(resource)
	finder.count_eaten(resource, _units)
	_taken = false
	_units = 0
	worker.state_changed.emit()
	worker.finish_task()
