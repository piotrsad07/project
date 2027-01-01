class_name ExpeditionSystem
extends RefCounted
## Parties sent to search a ruin on your land or a village that died out, or to scout a world
## cell (place SCOUT). Its members are out
## of the village until they return. Something may go wrong, more likely the farther they go.
## Numbers: NatureDef. No nodes.

## Somebody left or came back.
signal changed

## The `place` of a party that scouts a world cell.
const SCOUT := -1
## The `place` of one scout who looks for the bandit camp.
const CAMP := -2

var def: NatureDef = load("res://data/nature.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## {"members": Array[Worker], "cell": Vector2i (world cell when scouting),
## "place": place id (0 = a ruin tile, SCOUT = scouting),
## "back": total game hours, "homes": Array (PlacedBuilding or null), "jobs": Array (the same)}
var parties: Array[Dictionary] = []
var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	if state.clock != null:
		state.clock.hour_changed.connect(_on_hour_changed.unbind(1))


func can_go(worker: Worker) -> bool:
	return worker.hero == &"" and not worker.is_child() and not worker.is_ill() and not worker.is_lying()


func candidates() -> Array[Worker]:
	return _system.workers.filter(can_go)


## A ruin tile, a dead village nobody has searched, or land nobody has scouted; in each case
## with no party on the way.
func is_target(cell: Vector2i, place: int = 0) -> bool:
	if parties.any(func(p: Dictionary) -> bool: return p["place"] == place and (place > 0 or p["cell"] == cell)):
		return false
	if place == SCOUT:
		return not _state.world.is_scouted(cell)
	if place == CAMP:
		return cell == _state.bandits.camp and _state.bandits.has_camp() and not _state.bandits.found
	if place == 0:
		return _state.is_on_map(cell) and _state.map.get_tile(cell.x, cell.y) == MapData.Tile.RUIN
	var item := _state.region.place(place)
	return item != null and not item.alive() and not item.hamlet and not _state.nature.searched_places.has(place)


## Days away, for food and risk (0 = a walk on your own land). `cell` counts when scouting.
func days(place: int, cell: Vector2i = Vector2i.ZERO) -> int:
	if place == SCOUT:
		return _state.world.distance(cell) * def.scout_days_per_cell
	var item := _state.region.place(place)
	return item.days_away() * 2 if item != null else 0


func hours(cell: Vector2i, place: int = 0) -> int:
	if place > 0 or place == SCOUT:
		return days(place, cell) * _state.clock.def.hours_per_day
	var middle := _state.map.rect().get_center()
	return def.search_hours + ceili(Vector2(cell - middle).length() * 2.0 / def.tiles_per_hour)


func food_needed(count: int, place: int = 0, cell: Vector2i = Vector2i.ZERO) -> float:
	return count * def.food_per_head_day * maxi(days(place, cell), 1)


func risk(place: int = 0, cell: Vector2i = Vector2i.ZERO) -> float:
	return minf(def.risk_base + def.risk_per_day * days(place, cell), def.risk_max)


func party_max(place: int) -> int:
	return 1 if place == CAMP else def.party_max


## Why these settlers can't set off ("" if they can).
func blocked_reason(ids: Array, cell: Vector2i, place: int = 0) -> String:
	if not is_target(cell, place):
		return "There is nothing to search there"
	if ids.is_empty() or ids.size() > party_max(place):
		return "Pick one settler" if place == CAMP else "Pick 1 to %d settlers" % party_max(place)
	for id: int in ids:
		var worker := _system.worker_by_id(id)
		if worker == null or not can_go(worker):
			return "Only healthy adults can go"
	var adults := _system.workers.filter(func(w: Worker) -> bool: return not w.is_child()).size()
	if adults <= ids.size():
		return "Somebody has to stay at home"
	if _stored_food() < food_needed(ids.size(), place, cell):
		return "Not enough food for the journey"
	return ""


func send(ids: Array, cell: Vector2i, place: int = 0) -> void:
	VisitorSystem.take_food(_state, food_needed(ids.size(), place, cell))
	var party := {"members": [] as Array[Worker], "cell": cell, "place": place,
			"back": _state.clock.total_hours + hours(cell, place), "homes": [], "jobs": []}
	for id: int in ids:
		var worker := _system.worker_by_id(id)
		party["homes"].append(worker.home)
		party["jobs"].append(_state.workplace_of(worker))
		_state.life.drop_wishes_of(id)
		_system.remove_worker(worker)
		_system.family.mark_away(id)
		worker.home = null
		worker.mount = null
		worker.carried_resource = null
		worker.carried_amount = 0
		party["members"].append(worker)
	parties.append(party)
	_state.messages.add(&"people", ("Scouts have set off: %s" if place == SCOUT or place == CAMP else "An expedition has set off: %s") % _names(party["members"]))
	changed.emit()


func _on_hour_changed() -> void:
	for party in parties.duplicate():
		if _state.clock.total_hours >= party["back"]:
			parties.erase(party)
			_return(party)


func _return(party: Dictionary) -> void:
	var members: Array[Worker] = party["members"]
	for i in members.size():
		_rejoin(members[i], party["homes"][i], party["jobs"][i])
	var mishap := rng.randf() < risk(party["place"], party["cell"])
	if mishap and rng.randf() < def.hurt_share:
		var hurt := members[rng.randi_range(0, members.size() - 1)]
		hurt.ill_days = def.hurt_days
		hurt.untreated_days = 0
		_state.messages.add(&"people", "%s came home from the expedition ill" % hurt.display_name, hurt)
		mishap = false
	if mishap:
		_state.messages.add(&"people", "The expedition came home with empty hands")
	else:
		search(party)
	changed.emit()


func _rejoin(worker: Worker, home: PlacedBuilding, job: PlacedBuilding) -> void:
	var house := _system.house_for_newcomer(home if _state.buildings.has(home) else null)
	var cell: Vector2i = house.entrance_cell() if house != null else _any_doorstep()
	_system.rejoin(worker, house, cell)
	_system.family.forget_departed(worker.settler_id)
	if _state.can_assign_worker(worker, job):
		_state.assign_worker(worker, job)


func _any_doorstep() -> Vector2i:
	if not _system.workers.is_empty():
		return _system.workers[0].tile
	return _state.map.rect().get_center()


## Brings home what lies there, and the story of the people who lost it.
func search(party: Dictionary) -> void:
	var cell: Vector2i = party["cell"]
	var place: int = party["place"]
	var home := _state.map.rect().get_center()
	var loot: Dictionary[ResourceDef, int] = {}
	var line := ""
	if place == SCOUT:
		_state.world.mark_scouted(cell)
		line = ScoutReport.describe(_state, cell)
		_state.chronicle.add(&"journey", line, party["members"])
		_state.messages.add(&"people", line)
		return
	if place == CAMP:
		if is_target(cell, place):
			line = _system.camps.scout()
			_state.chronicle.add(&"journey", line, party["members"])
		else:
			_state.messages.add(&"people", "The scout found only cold ashes")
		return
	if place != 0:
		var item := _state.region.place(place)
		if item == null or item.alive():
			return
		var tale := fate(place)
		for resource in tale.loot:
			loot[resource] = tale.loot[resource] * def.village_loot_times
		_state.nature.searched_places.append(place)
		line = "In the empty village of %s. %s" % [item.name, tale.story]
	elif _state.map.get_tile(cell.x, cell.y) != MapData.Tile.RUIN:
		return
	elif cell == _state.visitors.cache and _state.rules.visitors != null:
		loot.assign(_state.rules.visitors.cache_loot)
		_state.treasury.add(_state.rules.visitors.cache_silver)
		line = "The cache from the map: goods and %d silver" % _state.rules.visitors.cache_silver
		_state.visitors.cache = VisitorState.NO_CACHE
		_state.set_tile(cell, MapData.Tile.GRASS)
		home = cell
	elif _state.nature.own_ruins.has(cell):
		var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
		var left: Dictionary = _state.nature.own_ruins[cell]
		for resource in catalog.resources:
			if left.has(String(resource.id)):
				loot[resource] = int(left[String(resource.id)])
		_state.nature.own_ruins.erase(cell)
		line = "What could be saved from your own ruin is home"
		_state.set_tile(cell, MapData.Tile.GRASS)
		home = cell
	else:
		var tale := fate(cell)
		loot.assign(tale.loot)
		line = tale.story
		_state.set_tile(cell, MapData.Tile.GRASS)
		home = cell
	_state.chronicle.add(&"journey", line, party["members"])
	_state.messages.add(&"people", line)
	_store(loot, home)


## The same ruin of the same map always tells the same story.
func fate(where: Variant) -> RuinFateDef:
	var seed_value := _state.map_settings.map_seed if _state.map_settings != null else 0
	return def.fates[absi(hash([seed_value, where])) % def.fates.size()]


## Into the stores; what nothing takes is left in a pile.
func _store(loot: Dictionary[ResourceDef, int], near: Vector2i) -> void:
	_state.store_or_pile(loot, near)


func _stored_food() -> float:
	var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
	var total := 0.0
	for resource in catalog.resources:
		total += resource.food_value * _state.stockpile.total(resource)
	return total


static func _names(members: Array[Worker]) -> String:
	return ", ".join(members.map(func(w: Worker) -> String: return w.display_name))
