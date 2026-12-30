class_name NatureSystem
extends RefCounted
## The world goes on without you: herds that move away, forest returning to old fields,
## disasters that hit the whole region, plague, and ruins. Runs once a day.
## Numbers: NatureDef. State: GameState.nature. No nodes.

## Tiles looked at for a sapling each day (the check is not free).
const SPOT_CHECKS := 12

var def: NatureDef = load("res://data/nature.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _region: RegionSystem


func _init(state: GameState, system: WorkerSystem, region: RegionSystem) -> void:
	_state = state
	_system = system
	_region = region
	rng.randomize()


func on_new_day() -> void:
	_herds()
	_regrow_forest()
	_disasters()
	_plague()
	_age_burnt()
	if _state.clock.day() % _region.def.step_days == 0:
		_resettle()


func _herds() -> void:
	var nature := _state.nature
	var day := _state.clock.day()
	nature.hunted = maxf(nature.hunted - def.hunted_forgotten_per_day, 0.0)
	if nature.herds_away():
		if day >= nature.herds_back_day:
			nature.herds_back_day = 0
			nature.hunted = 0.0
			if _state.rules.life != null:
				Wildlife.populate(_state, _state.rules.life.animals_at_start, rng)
			_state.messages.add(&"people", "The herds have come back")
		return
	if nature.hunted >= def.hunted_too_many:
		nature.herds_back_day = day + def.herds_away_days
		_state.life.animals.clear()
		_state.messages.add(&"people", "Too much hunting: the herds have moved away")
		return
	var season := _state.clock.season()
	if season != null and season.id == &"autumn" and _state.clock.day_in_season() == 1:
		var leaving := int(_state.life.animals.size() * def.autumn_leaving_share)
		for i in leaving:
			_state.life.animals.remove_at(rng.randi_range(0, _state.life.animals.size() - 1))
		if leaving > 0:
			_state.messages.add(&"people", "Some of the herd has moved off for the cold months")


## Old fields beside trees slowly sprout saplings, never where one would cut a route.
func _regrow_forest() -> void:
	var fallow := _state.nature.fallow
	if fallow.is_empty() or _state.clock.growth_multiplier() <= 0.0 or def.forest_tree == null:
		return
	var spots := _system.workplaces.growth.spots
	var entrances := spots.entrance_tiles()
	var planted := 0
	var checked := 0
	for cell: Vector2i in fallow.keys():
		var tile := _state.map.get_tile(cell.x, cell.y)
		if tile != MapData.Tile.GRASS and tile != MapData.Tile.STUMP:
			fallow.erase(cell)   # something else is there now
			continue
		if planted >= def.saplings_per_day or checked >= SPOT_CHECKS:
			break
		if _state.clock.day() - fallow[cell] < def.fallow_days \
				or not WeatherService.is_near(_state.map, cell, def.seed_reach, MapData.Tile.TREE):
			continue
		checked += 1
		if spots.is_plantable(cell, entrances):
			spots.plant(cell, def.forest_tree)
			fallow.erase(cell)
			planted += 1


## A hard winter, a dry summer or a spring flood hits every village, not only yours.
func _disasters() -> void:
	var clock := _state.clock
	var season := clock.season()
	if season == null:
		return
	var first_day := clock.day_in_season() == 1
	if first_day and season.id == &"winter" and Wilds.is_hard_winter(Wilds.def_of(_state), clock.year()):
		_strike("A hard winter grips the whole region")
	elif first_day and _state.fields.drought.is_dry_now():
		_strike("Drought: the whole region is short of water")
	elif _state.nature.flood_year != clock.year() \
			and WeatherService.is_flood_day(_state.rules.weather, clock, clock.day()):
		_state.nature.flood_year = clock.year()
		_strike("The rivers have flooded across the region")
		var lost := _state.fields.flood(_state.rules.flood_reach)
		if lost > 0:
			_state.messages.add(&"blight", "The flood washed away crops on %d tiles by the water" % lost)


func _strike(line: String) -> void:
	var day := _state.clock.day()
	for item in _state.region.living():
		item.fortune = maxf(item.fortune - def.fortune_lost, 0.0)
		item.short_of = &"bread"
		item.short_until = day + _region.def.step_days * _region.def.shortage_steps
	for trader in _state.region.traders:
		trader["delayed_until"] = day + def.trader_delay_days
	_region.add_news("disaster", 0, line)


func _plague() -> void:
	var nature := _state.nature
	var day := _state.clock.day()
	if nature.plague_days > 0:
		nature.plague_days -= 1
		if nature.plague_days == 0:
			_region.add_news("plague", 0, "The plague has passed")
	if not nature.plague_route.is_empty():
		if day >= nature.plague_next_day:
			_plague_step()
		return
	if nature.plague_gate_days > 0:
		nature.plague_gate_days -= 1
		if not nature.travellers_closed and nature.plague_days == 0 and rng.randf() < def.plague_entry_chance:
			nature.plague_days = def.plague_days
			nature.plague_gate_days = 0
			_region.add_news("plague", 0, "A traveller has brought the plague into the village")
		return
	if day % _region.def.step_days == 0 and _state.clock.year() >= def.plague_first_year \
			and nature.plague_year != _state.clock.year() and rng.randf() < def.plague_chance:
		start_plague()


## A plague breaks out in the farthest village and works its way towards yours.
func start_plague() -> void:
	var places := _state.region.living().filter(func(item: RegionPlace) -> bool: return not item.hamlet)
	if places.is_empty():
		return
	places.sort_custom(func(a: RegionPlace, b: RegionPlace) -> bool: return a.days_away() > b.days_away())
	var nature := _state.nature
	nature.plague_year = _state.clock.year()
	nature.plague_route.assign(places.map(func(item: RegionPlace) -> int: return item.id))
	_plague_step()


func _plague_step() -> void:
	var nature := _state.nature
	var item := _state.region.place(nature.plague_route.pop_front())
	nature.plague_next_day = _state.clock.day() + def.plague_step_days
	if item != null and item.alive():
		item.people = maxi(item.people - ceili(item.people * def.plague_death_share), 1)
		item.fortune = maxf(item.fortune - def.fortune_lost, 0.0)
		_region.add_news("plague", item.id, "Travellers say there is plague in %s, %d days away"
				% [item.name, item.days_away()])
	if nature.plague_route.is_empty():
		nature.plague_gate_days = def.plague_gate_days
		_region.add_news("plague", 0, "The plague is on your doorstep. Strangers could bring it in")


## A burnt building left too long is only a ruin, to be searched.
func _age_burnt() -> void:
	var day := _state.clock.day()
	var spots := _system.workplaces.growth.spots
	var left: Array[Dictionary] = []
	for entry in _state.burnt:
		var cell: Vector2i = entry["position"]
		if day - int(entry.get("day", day)) < def.ruin_after_days or not _state.is_tile_buildable(cell) \
				or spots.cuts_route(cell):
			if not entry.has("day"):
				entry["day"] = day
			left.append(entry)
			continue
		var type: BuildingDef = entry["type"]
		var loot := {}
		for resource in type.cost:
			var amount := int(type.cost[resource] * def.own_ruin_share)
			if amount > 0:
				loot[String(resource.id)] = amount
		_state.nature.own_ruins[cell] = loot
		_state.set_tile(cell, MapData.Tile.RUIN)
		_state.messages.add(&"people", "The burnt %s has fallen into ruin" % type.display_name.to_lower())
	_state.burnt.assign(left)


## After a while, newcomers move into a dead village.
func _resettle() -> void:
	for item in _state.region.places:
		if item.alive() or item.hamlet or _state.clock.day() - item.died < def.resettle_after_days \
				or rng.randf() >= def.resettle_chance:
			continue
		item.people = rng.randi_range(4, 8)
		item.died = 0
		item.fortune = 0.4
		_state.nature.searched_places.erase(item.id)
		_region.add_news("moved", item.id, "Newcomers have settled the ruins of %s" % item.name)
