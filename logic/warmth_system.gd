class_name WarmthSystem
extends RefCounted
## In a heating season every lived-in house burns fuel from the storehouses and piles once a day.
## A house that can't get it is cold: its residents (and settlers with no home) work and walk
## slower. A cold house tries again every game hour. Numbers: WarmthDef, BuildingDef.heat_per_day,
## ResourceDef.heat_value. No nodes.

## Sent when houses that were warm turned cold; `count` = how many did.
signal homes_went_cold(count: int)

var def: WarmthDef
var _state: GameState
var _system: WorkerSystem
## Fuels, the warmest first, so wood is kept for building while charcoal lasts.
var _fuels: Array[ResourceDef] = []


func _init(warmth_def: WarmthDef, state: GameState, system: WorkerSystem, catalog: ResourceCatalog) -> void:
	def = warmth_def
	_state = state
	_system = system
	if catalog != null:
		for resource in catalog.resources:
			if resource.heat_value > 0:
				_fuels.append(resource)
	_fuels.sort_custom(func(a: ResourceDef, b: ResourceDef) -> bool: return a.heat_value > b.heat_value)
	state.clock.day_changed.connect(func(_day: int) -> void: on_new_day())
	state.clock.hour_changed.connect(on_new_hour)


## True while the current season needs fuel.
func is_heating_season() -> bool:
	var season := _state.clock.season()
	return def != null and season != null and season.needs_heating


## Every lived-in house burns today's fuel.
func on_new_day() -> void:
	_heat(_lived_in_houses())
	apply()


## Cold houses try again. Hour 0 is left to on_new_day, so a day is never paid twice.
func on_new_hour(hour: int) -> void:
	if hour != 0:
		_heat(_lived_in_houses().filter(func(house: PlacedBuilding) -> bool: return house.is_cold))
	apply()


## Gives every house its status and every settler their speed. Burns nothing (used after a load).
func apply() -> void:
	if def == null:
		return
	var heating := is_heating_season()
	for building in _state.buildings:
		if not building.type.is_house():
			continue
		if not heating or _system.workers_of(building).is_empty():
			building.is_cold = false
		building.set_status(def.cold_status if building.is_cold else "")
	for worker in _system.workers:
		var cold := heating and (worker.home == null or worker.home.is_cold)
		var work_factor := def.clothed_cold_work_multiplier if worker.has_warm_clothes() else def.cold_work_multiplier
		worker.set_cold(cold, work_factor if cold else 1.0, def.cold_walk_multiplier if cold else 1.0)


## "3 wood or 1 charcoal": one day of fuel for this kind of house ("" if it needs none).
func fuel_text(type: BuildingDef) -> String:
	if type.heat_per_day <= 0:
		return ""
	var parts: PackedStringArray = []
	for i in range(_fuels.size() - 1, -1, -1):
		var fuel := _fuels[i]
		parts.append("%d %s" % [ceili(float(_need(type)) / fuel.heat_value), fuel.display_name.to_lower()])
	return " or ".join(parts)


## How much more wood-worth of warmth the next heating season needs than is stored now. 0 unless
## the next season is a heating one and this one is not.
func shortfall_for_next_season() -> int:
	var seasons := _state.clock.seasons
	if def == null or not seasons.has_seasons() or is_heating_season():
		return 0
	var index := seasons.season_index_at(_state.clock.total_hours)
	var next := seasons.catalog.seasons[(index + 1) % seasons.catalog.seasons.size()]
	if not next.needs_heating:
		return 0
	var per_day := 0
	for house in _lived_in_houses():
		per_day += _need(house.type)
	var stored := 0
	for fuel in _fuels:
		stored += _state.stockpile.total(fuel) * fuel.heat_value
	return maxi(per_day * next.length_days - stored, 0)


## How the stored fuel covers the rest of a heating season: {"burns_left": mornings still to
## heat, "covered": how many of them every lived-in house can, "cold": homes without fire now}.
## Empty outside a heating season or with no lived-in house.
func forecast() -> Dictionary:
	if not is_heating_season():
		return {}
	var houses := _lived_in_houses()
	if houses.is_empty():
		return {}
	var burns_left := maxi(_state.clock.season().length_days - _state.clock.day_in_season(), 0)
	var stock := _fuel_stock()
	var cold := houses.filter(func(house: PlacedBuilding) -> bool: return house.is_cold).size()
	var covered := 0
	while covered < burns_left and houses.all(func(house: PlacedBuilding) -> bool:
			return _take(stock, _need(house.type))):
		covered += 1
	return {"burns_left": burns_left, "covered": covered, "cold": cold}


## One day of fuel for this kind of house; more in a hard winter.
func _need(type: BuildingDef) -> int:
	return ceili(type.heat_per_day * Wilds.heat_scale(_state))


func _fuel_stock() -> Dictionary[ResourceDef, int]:
	var stock: Dictionary[ResourceDef, int] = {}
	for fuel in _fuels:
		stock[fuel] = _state.stockpile.total(fuel)
	return stock


## One burn taken out of a pretend stock. False (and nothing taken) if it can't pay.
func _take(stock: Dictionary[ResourceDef, int], need: int) -> bool:
	if need <= 0:
		return true
	var cost := _cost_of(stock, need)
	for fuel in cost:
		stock[fuel] -= cost[fuel]
	return not cost.is_empty()


## The fuel one burn of `need` takes out of `stock`, the warmest first; empty if not enough.
func _cost_of(stock: Dictionary[ResourceDef, int], need: int) -> Dictionary[ResourceDef, int]:
	var cost: Dictionary[ResourceDef, int] = {}
	var left := need
	for fuel in _fuels:
		if left <= 0:
			break
		var units := mini(stock[fuel], ceili(float(left) / fuel.heat_value))
		if units > 0:
			cost[fuel] = units
			left -= units * fuel.heat_value
	if left > 0:
		cost.clear()
	return cost


func _lived_in_houses() -> Array[PlacedBuilding]:
	return _state.buildings.filter(func(building: PlacedBuilding) -> bool:
		return building.type.is_house() and not building.is_under_construction() \
				and not _system.workers_of(building).is_empty())


func _heat(houses: Array) -> void:
	if not is_heating_season():
		return
	var newly_cold := 0
	for house: PlacedBuilding in houses:
		var warm := _burn(_need(house.type))
		if not warm and not house.is_cold:
			newly_cold += 1
		house.is_cold = not warm
	if newly_cold > 0:
		homes_went_cold.emit(newly_cold)


## Takes fuel worth `need` out of the stores. All or nothing.
func _burn(need: int) -> bool:
	if need <= 0:
		return true
	var cost := _cost_of(_fuel_stock(), need)
	return not cost.is_empty() and _state.stockpile.spend(cost)
