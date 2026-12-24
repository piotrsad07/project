class_name FeastService
extends RefCounted
## The rules of the harvest feast (numbers: FeastDef). Hold it with HoldFeastCommand.
## GameState remembers the year of the last feast (`last_feast_year`, saved). No nodes.

## The id of the feast's entry in GameState.effects.
const EFFECT_ID := &"feast"

var def: FeastDef
var _hunger: HungerDef
var _system: WorkerSystem
var _foods: Array[ResourceDef] = []


func _init(feast_def: FeastDef, hunger_def: HungerDef, catalog: ResourceCatalog, system: WorkerSystem) -> void:
	def = feast_def
	_hunger = hunger_def
	_system = system
	for resource in catalog.resources:
		if resource.food_value > 0.0:
			_foods.append(resource)


## The season the feast belongs to.
func season_id() -> StringName:
	return def.season_id


## True during the feast's season while no feast was held this year and someone lives here.
func is_offered(state: GameState) -> bool:
	var season := state.clock.season()
	if season == null or season.id != def.season_id:
		return false
	return state.last_feast_year != state.clock.year() and not _system.workers.is_empty()


func can_hold(state: GameState) -> bool:
	return is_offered(state) and not food_cost(state.stockpile).is_empty()


func meals_needed() -> float:
	return def.meals_per_settler * _system.workers.size()


## The goods the feast would take, drawing first from the food there is most of.
## Empty if the stores don't hold enough.
func food_cost(stockpile: StockpileService) -> Dictionary[ResourceDef, int]:
	var cost: Dictionary[ResourceDef, int] = {}
	var missing := meals_needed()
	var foods := _foods.duplicate()
	foods.sort_custom(func(a: ResourceDef, b: ResourceDef) -> bool:
		return SettlementSummary.meals_from(stockpile, a, _hunger) > SettlementSummary.meals_from(stockpile, b, _hunger))
	for resource: ResourceDef in foods:
		var per_unit := resource.food_value * _hunger.hunger_per_food_value / _hunger.max_hunger
		var units := mini(int(ceil(missing / per_unit - 0.0001)), stockpile.total(resource))
		if units <= 0:
			continue
		cost[resource] = units
		missing -= units * per_unit
		if missing <= 0.0001:
			return cost
	return {}


## Spends the food, fills everyone up and starts the bonus. Use execute(HoldFeastCommand).
func hold(state: GameState) -> void:
	var cost := food_cost(state.stockpile)
	if cost.is_empty() or not state.stockpile.spend(cost):
		return
	for worker in _system.workers:
		worker.hunger = _hunger.max_hunger
		var dishes: Array = cost.keys()
		dishes.reverse()   # the main dish last, so "Last meal" names it
		for food: ResourceDef in dishes:
			worker.record_meal(food)
		worker.state_changed.emit()
	state.last_feast_year = state.clock.year()
	state.add_village_effect(EFFECT_ID, Stats.WORK_SPEED, def.work_speed_bonus,
			def.bonus_days * state.clock.def.hours_per_day)
	state.feast_held.emit(_system.workers.duplicate())
