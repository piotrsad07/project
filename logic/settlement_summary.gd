class_name SettlementSummary
extends RefCounted
## Read-only numbers about the settlement for the HUD tags: settlers, beds, meals.
## Holds no counters of its own: everything is worked out live from the game state, the
## worker system and the stockpile. `changed` is a hint that something may have changed; it
## fires at most once per frame (deferred), after all other handlers of the same event ran.

signal changed

## food_days() stops counting here.
const MAX_FOOD_DAYS := 999

var _state: GameState
var _system: WorkerSystem
var _hunger: HungerDef
var _hours_per_day: int = 24
var _foods: Array[ResourceDef] = []
var _change_queued: bool = false


func setup(state: GameState, system: WorkerSystem, resources: ResourceCatalog, hunger: HungerDef, hours_per_day: int) -> void:
	_state = state
	_system = system
	_hunger = hunger
	_hours_per_day = hours_per_day
	_foods.clear()
	for resource in resources.resources:
		if resource.food_value > 0.0:
			_foods.append(resource)
	state.stockpile.changed.connect(_queue_change)
	state.building_placed.connect(_on_building_event)
	state.building_removed.connect(_on_building_event)
	state.construction_finished.connect(_on_construction_finished)
	system.worker_spawned.connect(_on_worker_spawned)
	system.happiness.changed.connect(_queue_change)
	state.treasury.changed.connect(_queue_change)


## The village's silver.
func silver() -> int:
	return _state.treasury.silver


## Every worker in the settlement.
func settlers() -> int:
	return _system.workers.size()


## Settlers old enough to work.
func adults() -> int:
	return _system.workers.filter(func(worker: Worker) -> bool: return not worker.is_child()).size()


func children() -> int:
	return settlers() - adults()


func idle() -> int:
	var count := 0
	for worker in _system.workers:
		if worker.state == Worker.State.IDLE:
			count += 1
	return count


## Settlers that are doing something (everything except idle).
func working() -> int:
	return settlers() - idle()


## Buildings and sites in the building list.
func building_count() -> int:
	return BuildingList.listed(_state).size()


## Beds (adult and child) in finished houses.
func beds() -> int:
	var total := 0
	for building in _finished_houses():
		total += building.type.beds()
	return total


func house_count() -> int:
	return _finished_houses().size()


## Beds per house when every house has the same, otherwise 0.
func beds_per_house() -> int:
	var houses := _finished_houses()
	if houses.is_empty():
		return 0
	var first: int = houses[0].type.beds()
	for building in houses:
		if building.type.beds() != first:
			return 0
	return first


func beds_used() -> int:
	var count := 0
	for worker in _system.workers:
		if worker.home != null:
			count += 1
	return count


func homeless() -> int:
	return settlers() - beds_used()


## False when the game has no happiness rules (or nobody lives here).
func has_happiness() -> bool:
	return _system.happiness.def() != null and not _system.workers.is_empty()


## The village average, 0 to 100.
func average_happiness() -> int:
	return HappinessSystem.average_of(_system.workers)


func unhappy() -> int:
	return _system.happiness.unhappy_count()


func happiness_reasons() -> Array[Dictionary]:
	return HappinessSystem.common_reasons(_system.workers)


func food_types() -> Array[ResourceDef]:
	return _foods


## Meals all food types can give (what the stockpile counts: claimed food is not included).
func food_meals() -> float:
	var total := 0.0
	for resource in _foods:
		total += meals_of(resource)
	return total


func meals_of(res: ResourceDef) -> float:
	return meals_from(_state.stockpile, res, _hunger)


## Meals the settlers eat in one game day, if everyone eats as hunger drops: the same rules as
## HungerSystem (sleeping at home, traits, the charter and its rest days).
func meals_eaten_per_day() -> float:
	var routine: DailyRoutineDef = _system.routine.def if _system.routine != null else null
	var asleep_hours := 0
	if routine != null:
		asleep_hours = posmod(routine.work_start_hour - routine.sleep_hour, _hours_per_day)
	var total := 0.0
	for worker in _system.workers:
		var hours := float(_hours_per_day)
		if routine != null and worker.home != null:
			hours -= asleep_hours * (1.0 - routine.sleep_hunger_multiplier)
		total += hours * HungerSystem.appetite(worker)
	total *= _hunger.loss_per_game_hour * _system.life.hunger_multiplier() / _hunger.max_hunger
	var rest_every := _system.life.rest_every_days()
	if rest_every > 0:
		total *= 1.0 - 1.0 / rest_every
	return total


## How many game days the stored food lasts if only the settlers eat and nothing new comes in,
## counting what rots in the storehouses. -1.0 when nobody eats.
func food_days() -> float:
	var eaten := meals_eaten_per_day()
	if eaten <= 0.0:
		return -1.0
	var stored := food_meals()
	var rot := 0.0
	if _state.rules != null and _state.rules.life != null and stored > 0.0:
		rot = Spoilage.rate(_state, _state.rules.life) * _warehouse_share()
	var days := 0.0
	while stored > 0.0 and days < MAX_FOOD_DAYS:
		if stored < eaten:
			return days + stored / eaten
		stored = (stored - eaten) * (1.0 - rot)
		days += 1.0
	return days


## The part of the stored meals that lies in storehouses (only those rot).
func _warehouse_share() -> float:
	var inside := 0.0
	var total := 0.0
	for resource in _foods:
		total += _state.stockpile.total(resource) * resource.food_value
		for building in _state.stockpile.warehouses():
			inside += building.storage.available_to_take(resource) * resource.food_value
	return 0.0 if total <= 0.0 else clampf(inside / total, 0.0, 1.0)


## Meals one resource gives: amount x food value x hunger restored per value / a full stomach.
static func meals_from(stockpile: StockpileService, res: ResourceDef, hunger: HungerDef) -> float:
	return stockpile.total(res) * res.food_value * hunger.hunger_per_food_value / hunger.max_hunger


func _finished_houses() -> Array[PlacedBuilding]:
	var result: Array[PlacedBuilding] = []
	for building in _state.buildings:
		if building.type.is_house() and not building.is_under_construction():
			result.append(building)
	return result


func _on_building_event(_building: PlacedBuilding) -> void:
	_queue_change()


func _on_construction_finished(_building: PlacedBuilding, _site: ConstructionSite) -> void:
	_queue_change()


func _on_worker_spawned(_worker: Worker) -> void:
	_queue_change()


func _queue_change() -> void:
	if _change_queued:
		return
	_change_queued = true
	_emit_changed.call_deferred()


func _emit_changed() -> void:
	_change_queued = false
	changed.emit()
