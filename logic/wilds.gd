class_name Wilds
extends RefCounted
## The daily rules of the wilds: signs of a hard winter, wolves at the pens and the game coming
## back. VillageLife runs it once a day. Numbers: WildsDef (LifeDef.wilds).


## The wilds numbers, or null with none.
static func def_of(state: GameState) -> WildsDef:
	return state.rules.life.wilds if state.rules != null and state.rules.life != null else null


## Worked out from the year alone, so saves need nothing extra.
static func is_hard_winter(def: WildsDef, year: int) -> bool:
	return def != null and year >= def.first_hard_year \
			and rand_from_seed(year * 104729 + 31)[0] % 100 < def.hard_winter_percent


## How many times more fuel a house burns: more than 1 only in a hard winter and the autumn
## before it (so the player can stock up).
static func heat_scale(state: GameState) -> float:
	var def := def_of(state)
	var season := state.clock.season()
	if def == null or season == null or not [def.sign_season, def.winter_season].has(season.id):
		return 1.0
	return def.hard_heat_multiplier if is_hard_winter(def, state.clock.year()) else 1.0


## Returns the lines to tell the player today.
static func on_new_day(state: GameState, life: LifeDef, rng: RandomNumberGenerator,
		watched: bool = false) -> Array[String]:
	var lines: Array[String] = []
	var def := life.wilds
	var season := state.clock.season()
	if def == null or season == null:
		return lines
	var day := state.clock.day_in_season()
	var hard := is_hard_winter(def, state.clock.year())
	if day == 1:
		if def.roaming_news.has(season.id):
			lines.append(def.roaming_news[season.id])
		if season.id == def.hunt_season and _has_lodge(state):
			lines.append("The autumn hunt can be called at a hunter's lodge")
		if hard and season.id == def.winter_season:
			lines.append(def.hard_winter_news)
	if hard and season.id == def.sign_season and day <= def.signs.size():
		lines.append(def.signs[day - 1])
	if season.id == def.winter_season:
		var wolves := _wolves(state, life, hard, watched, rng)
		if wolves != "":
			lines.append(wolves)
	if season.freezes_water:
		lines.append_array(_thin_ice(state, life, rng))
	if season.id == def.arrival_season and not state.nature.herds_away():
		var wanted := mini(state.life.animals.size() + def.arrivals_per_day, life.animals_at_start)
		Wildlife.populate(state, wanted, rng)
	return lines


## Wolves may visit one pen: a watchtower drives them off, else they take one animal.
static func _wolves(state: GameState, life: LifeDef, hard: bool, watched: bool,
		rng: RandomNumberGenerator) -> String:
	var def := life.wilds
	var pens := state.buildings.filter(func(building: PlacedBuilding) -> bool:
		return building.herd != null and not building.is_under_construction() \
				and building.herd.count > def.wolves_leave)
	if pens.is_empty():
		return ""
	var chance := def.wolf_chance
	if hard:
		chance *= def.hard_wolf_multiplier
	if state.life.dogs > 0:
		chance *= def.dog_wolf_multiplier
	if rng.randf() >= chance:
		return ""
	var pen: PlacedBuilding = pens[rng.randi() % pens.size()]
	var animals := pen.herd.type.display_name.to_lower()
	var radius := maxi(def.guard_radius, life.watch_guard_radius) if watched else def.guard_radius
	if _is_guarded(state, radius, pen):
		return "Wolves came for the %s, but the watch drove them off" % animals
	pen.herd.count -= 1
	_frighten(state, life, pen, "wolves")
	return "Wolves took one of the %s. A watchtower nearby would keep them off" % animals


## The ice may crack under an ice fisher: the fish in the hut go under (nobody is hurt).
static func _thin_ice(state: GameState, life: LifeDef, rng: RandomNumberGenerator) -> Array[String]:
	var def := life.wilds
	var lines: Array[String] = []
	for hut in state.buildings:
		if hut.type.ice_amount <= 0 or hut.is_under_construction() or state.assigned_workers(hut).is_empty():
			continue
		var stored := hut.storage.available_to_take(hut.type.output)
		if stored == 0 or rng.randf() >= def.thin_ice_chance:
			continue
		var lost := hut.storage.remove_available(hut.type.output, stored)
		_frighten(state, life, hut, "ice")
		lines.append("The ice cracked at the %s: %d %s went under" % [
				hut.display_name, lost, hut.type.output.display_name.to_lower()])
	return lines


## True if a finished lookout (the watchtower) stands close enough to the pen.
static func _is_guarded(state: GameState, radius: int, pen: PlacedBuilding) -> bool:
	return state.buildings.any(func(building: PlacedBuilding) -> bool:
		return building.type.warns_weather and not building.is_under_construction() \
				and Vector2(building.grid_position - pen.grid_position).length() <= radius)


## Those who work at a place where something went wrong are afraid for a while.
static func _frighten(state: GameState, life: LifeDef, place: PlacedBuilding, kind: String) -> void:
	for worker in state.assigned_workers(place):
		state.life.frighten(worker.settler_id, kind, state.clock.day() + life.fear_days)


static func _has_lodge(state: GameState) -> bool:
	return state.buildings.any(func(building: PlacedBuilding) -> bool:
		return building.type.hunts and not building.is_under_construction())
