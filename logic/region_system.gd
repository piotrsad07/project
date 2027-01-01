class_name RegionSystem
extends RefCounted
## The world goes on without you: neighbour villages grow and shrink, traders make their rounds,
## travellers pass through, people leave for elsewhere, a rival family settles nearby and bandits
## rob the neighbours. Numbers: RegionDef. State: GameState.region. No nodes.

## Somebody walks across the map without stopping.
signal traveller_passing(person: String, from_place: String, to_place: String)

var def: RegionDef = load("res://data/region.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	state.stranger_left.connect(_on_stranger_left)
	state.stranger_welcomed.connect(_on_stranger_welcomed)
	system.worker_removed.connect(_on_worker_removed)


## Makes the neighbours and traders of a new game (the same map seed gives the same ones).
func found() -> void:
	var region := _state.region
	if not region.places.is_empty() or _state.map_settings == null:
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("region:%d" % _state.map_settings.map_seed)
	var cells: Array[Vector2i] = []
	for y in range(-def.max_distance, def.max_distance + 1):
		for x in range(-def.max_distance, def.max_distance + 1):
			if maxi(absi(x), absi(y)) >= def.min_distance:
				cells.append(Vector2i(x, y))
	var names := Array(def.village_names)
	var families := Array(def.family_names)
	for i in mini(def.village_count, cells.size()):
		var item := _new_place(_take(names, dice), _take(families, dice), _take(cells, dice), dice)
		item.people = dice.randi_range(def.people_min, def.people_max)
	var trader_names := Array(def.trader_names)
	for i in def.trader_count:
		var stops: Array = region.places.map(func(item: RegionPlace) -> int: return item.id)
		var wants: Array = []
		var pool := def.goods.duplicate()
		for n in mini(3, pool.size()):
			wants.append(String(_take(pool, dice)))
		if trader_names.is_empty():
			break
		region.traders.append({"name": _take(trader_names, dice), "stops": stops,
				"stop": i % maxi(stops.size(), 1), "wants": wants, "delayed_until": 0})
	region.changed.emit()


func on_new_day() -> void:
	found()
	_market_day()
	_count_days()
	_maybe_leave()
	_hear_of_people()
	_maybe_traveller()
	if _state.clock.day() % def.step_days == 0:
		_season_step()


## The one way a neighbour's opinion of you changes. Tells the player when its standing changes.
static func change_opinion(state: GameState, place: RegionPlace, delta: int) -> void:
	var numbers: RegionDef = load("res://data/region.tres")
	var before := place.opinion
	place.opinion = clampi(before + delta, numbers.opinion_min, numbers.opinion_max)
	if numbers.opinion_word(before) != numbers.opinion_word(place.opinion):
		var line := "%s: %s" % [place.name, numbers.opinion_word(place.opinion)]
		if numbers.at_war(place.opinion):
			line = "%s has declared war on you" % place.name
			state.chronicle.add(&"hardship", line)
			# A village at war asks for nothing.
			if int(state.region.request.get("place", 0)) == place.id:
				state.region.request = {}
		elif numbers.at_war(before):
			line = "The war with %s is over" % place.name
			state.chronicle.add(&"journey", line)
		state.messages.add(&"region", line)
	if place.opinion != before:
		state.region.changed.emit()


## A big enough deal on a market day pleases the village the merchant goes to next.
static func reward_trade(state: GameState, every_days: int, worth: int) -> void:
	var numbers: RegionDef = load("res://data/region.tres")
	var day := state.clock.day()
	if worth < numbers.trade_min_silver or state.region.trade_day == day or day % every_days != 0 \
			or state.region.traders.is_empty():
		return
	var place := stop_of(state, trader_on(state, every_days, day))
	if place == null or not place.alive() or numbers.at_war(place.opinion):
		return
	state.region.trade_day = day
	change_opinion(state, place, numbers.trade_opinion)


static func trader_on(state: GameState, every_days: int, day: int) -> Dictionary:
	@warning_ignore("integer_division")
	return state.region.traders[(day / every_days) % state.region.traders.size()]


static func stop_of(state: GameState, trader: Dictionary) -> RegionPlace:
	var stops: Array = trader.get("stops", [])
	return state.region.place(int(stops[int(trader["stop"])])) if not stops.is_empty() else null


## The trader due on this market day (empty if it is no market day).
func trader_for(day: int) -> Dictionary:
	var market := _state.rules.market if _state.rules != null else null
	if market == null or _state.region.traders.is_empty() or day % market.every_days != 0:
		return {}
	return trader_on(_state, market.every_days, day)


## How likely bandits are to pick a village of this size and wealth (part 4 uses it for yours).
static func temptation(people: int, fortune: float) -> float:
	return people * (0.5 + fortune)


## `told` false: it happened, but the village only hears of it through rumours (WorldEvents).
func add_news(kind: String, place_id: int, text: String, told: bool = true) -> void:
	var region := _state.region
	region.news.append({"day": _state.clock.day(), "kind": kind, "place": place_id, "text": text})
	while region.news.size() > def.news_kept:
		region.news.pop_front()
	if told:
		_state.messages.add(&"region", text)
	region.changed.emit()


## Sends a settler, with their partner and children, to live elsewhere.
func leave(worker: Worker, why: String) -> void:
	var group := _household(worker)
	var places := _state.region.living().filter(func(item: RegionPlace) -> bool: return not item.hamlet)
	var home_id: int = _state.region.origin.get(worker.settler_id, 0)
	var target: RegionPlace = _state.region.place(home_id)
	if (target == null or not target.alive()) and not places.is_empty():
		target = places[rng.randi_range(0, places.size() - 1)]
	var where := target.name if target != null else "lands unknown"
	var who := worker.display_name if group.size() == 1 else "%s and family" % worker.display_name
	var text := "%s %s and left for %s" % [who, why, where]
	_state.chronicle.add(&"journey", text, group)
	for person in group:
		_state.life.drop_wishes_of(person.settler_id)
		_system.remove_worker(person)
		_system.family.mark_away(person.settler_id)
		person.home = null
		person.mount = null
		person.carried_resource = null
		person.carried_amount = 0
	if target != null:
		target.people += group.size()
		_state.region.people.append({"name": worker.display_name, "place": target.id, "kind": "left",
				"day": _state.clock.day(), "heard": false})
	add_news("left", target.id if target != null else 0, text)


func _new_place(title: String, family: String, cell: Vector2i, dice: RandomNumberGenerator) -> RegionPlace:
	var item := RegionPlace.new()
	item.id = _state.region.places.size() + 1
	item.name = title
	item.surname = family
	item.cell = cell
	var size := Vector2i(_state.map_settings.width, _state.map_settings.height)
	item.spot = Vector2i(dice.randi_range(int(size.x / 4.0), int(size.x * 3 / 4.0)),
			dice.randi_range(int(size.y / 4.0), int(size.y * 3 / 4.0)))
	item.fortune = dice.randf_range(0.3, 0.7)
	var pool := def.goods.duplicate()
	for n in mini(2, pool.size()):
		item.wants.append(_take(pool, dice))
	for n in mini(2, pool.size()):
		item.sells.append(_take(pool, dice))
	_state.region.places.append(item)
	return item


static func _take(from: Array, dice: RandomNumberGenerator) -> Variant:
	if from.is_empty():
		return ""
	return from.pop_at(dice.randi_range(0, from.size() - 1))


## Whether today's trader stops: they skip a village with nothing they want.
func _market_day() -> void:
	var region := _state.region
	var day := _state.clock.day()
	var trader := trader_for(day)
	if trader.is_empty() or not _state.ranks.has_reached(_state.rules.market.opens_at_rank):
		return
	var stops: Array = trader["stops"]
	if not stops.is_empty():
		trader["stop"] = (int(trader["stop"]) + 1) % stops.size()
	var reason := ""
	if _state.nature.travellers_closed:
		reason = "you turn travellers away"
	elif int(trader["delayed_until"]) > day:
		reason = "the roads are not safe"
	elif _state.treasury.silver < def.trader_min_silver and not _has_wanted(trader):
		reason = "there is nothing here they want"
	if not reason.is_empty():
		region.skipped_day = day
		add_news("trader", 0, "%s passed by without stopping: %s" % [trader["name"], reason])


func _has_wanted(trader: Dictionary) -> bool:
	for good: String in trader["wants"]:
		var resource: ResourceDef = load("res://data/resources/%s.tres" % good)
		if resource != null and Market.spare_above_keep(_state, resource) > 0:
			return true
	return false


## The place a trader goes to next (null = nowhere).
func next_stop(trader: Dictionary) -> RegionPlace:
	return stop_of(_state, trader)


func _count_days() -> void:
	var region := _state.region
	for worker in _system.workers:
		if worker.is_child():
			continue
		var id := worker.settler_id
		region.miserable[id] = region.miserable.get(id, 0) + 1 if worker.happiness < def.leave_happiness else 0
		if worker.happiness >= 50 and worker.hunger_status.is_empty():
			region.good_days[id] = region.good_days.get(id, 0) + 1


## At most one household leaves a day.
func _maybe_leave() -> void:
	if _state.clock.day() < def.leave_from_day:
		return
	var catalog: AmbitionCatalog = load("res://data/ambitions.tres")
	for worker in _system.workers:
		if worker.is_child():
			continue
		if _state.region.miserable.get(worker.settler_id, 0) >= def.leave_days:
			leave(worker, "had been miserable too long")
			return
		var dream := catalog.find(worker.ambition)
		if dream != null and worker.ambition_done and not dream.leave_text.is_empty() \
				and (dream.goal != AmbitionDef.Goal.MARRY_AWAY or _system.family.partner(worker.settler_id) == 0) \
				and rng.randf() < def.dream_leave_chance:
			leave(worker, dream.leave_text)
			return


func _household(worker: Worker) -> Array[Worker]:
	var partner := _system.family.partner(worker.settler_id)
	var parents: Array[int] = [worker.settler_id]
	if partner != 0:
		parents.append(partner)
	var group: Array[Worker] = [worker]
	for other in _system.workers:
		if other != worker and (other.settler_id == partner or (other.is_child()
				and (parents.has(other.mother_id) or parents.has(other.father_id)))):
			group.append(other)
	return group


## Once, a season or more after they went, news of how someone is doing.
func _hear_of_people() -> void:
	for entry in _state.region.people:
		if entry["heard"] or _state.clock.day() - int(entry["day"]) < def.step_days * 2:
			continue
		var home := _state.region.place(int(entry["place"]))
		entry["heard"] = true
		if home == null:
			continue
		var line := "%s is thriving in %s" if home.alive() else "%s was lost when %s died out"
		add_news("heard", home.id, line % [entry["name"], home.name])
		return


func _maybe_traveller() -> void:
	var places := _state.region.living()
	if places.size() < 2 or rng.randf() >= def.traveller_chance:
		return
	var from: RegionPlace = places.pop_at(rng.randi_range(0, places.size() - 1))
	var to := places[rng.randi_range(0, places.size() - 1)]
	var who: String = "One of the %ss" % def.family_names[rng.randi_range(0, def.family_names.size() - 1)]
	traveller_passing.emit(who, from.name, to.name)


func _season_step() -> void:
	var day := _state.clock.day()
	for item in _state.region.living():
		if item.short_of != &"" and day >= item.short_until:
			item.short_of = &""
		item.fortune = clampf(item.fortune + rng.randf_range(-0.12, 0.12), 0.0, 1.0)
		item.people += roundi((item.fortune - 0.5) * 6.0 + rng.randf_range(-1.0, 1.0))
		if item.people <= 0:
			_die(item)
		elif item.short_of == &"" and not item.wants.is_empty() and rng.randf() < def.shortage_chance:
			item.short_of = item.wants[rng.randi_range(0, item.wants.size() - 1)]
			item.short_until = day + def.shortage_steps * def.step_days
			add_news("shortage", item.id, "%s is running short of %s, so traders pay and charge more for it" % [item.name, String(item.short_of)])
	var nature := _state.nature
	var plague := nature.plague_days > 0 or nature.plague_gate_days > 0 or not nature.plague_route.is_empty()
	if nature.travellers_closed and not plague:
		for item in _state.region.living():
			if not item.hamlet:
				change_opinion(_state, item, def.closed_road_opinion)
	_maybe_raid()
	_maybe_hamlet()
	_maybe_rival()
	_state.region.changed.emit()


func _die(item: RegionPlace) -> void:
	item.people = 0
	item.died = _state.clock.day()
	if item.hamlet:
		_state.region.claim_radius = 0
		add_news("died", item.id, "The %ss have gone. Their forest is free again" % item.surname)
	else:
		add_news("died", item.id, "%s has died out" % item.name)


## A neighbour starts making something before your village is known for it.
func _maybe_rival() -> void:
	var region := _state.region
	var places := region.living().filter(func(entry: RegionPlace) -> bool: return not entry.hamlet)
	var free: Array = def.rival_goods.keys().filter(func(id: StringName) -> bool:
		var holder := region.place(region.built.get(String(id), 0))
		return (holder == null or not holder.alive()) and _state.legacy.known_for != def.rival_renown.get(id, String(id)))
	if places.is_empty() or free.is_empty() or rng.randf() >= def.rival_chance:
		return
	var good: StringName = free[rng.randi_range(0, free.size() - 1)]
	var item: RegionPlace = places[rng.randi_range(0, places.size() - 1)]
	region.built[String(good)] = item.id
	add_news("rival", item.id, "%s has built a %s. Traders will pay you less for %s" % [item.name, def.rival_goods[good], String(good)])


## Bandits pick a neighbour, the tempting ones more often. Your village is left to part 4.
func _maybe_raid() -> void:
	var targets := _state.region.living()
	if targets.is_empty() or rng.randf() >= def.raid_chance:
		return
	var total := 0.0
	for item in targets:
		total += temptation(item.people, item.fortune)
	var roll := rng.randf() * total
	for item in targets:
		roll -= temptation(item.people, item.fortune)
		if roll <= 0.0:
			_raid(item)
			return


func _raid(item: RegionPlace) -> void:
	item.people -= rng.randi_range(2, 6)
	item.fortune = maxf(item.fortune - 0.25, 0.0)
	for trader in _state.region.traders:
		var next := next_stop(trader)
		if next == item:
			trader["delayed_until"] = _state.clock.day() + def.raid_delay_days
	add_news("raid", item.id, "Bandits robbed %s" % item.name)
	if item.people <= 0:
		_die(item)


## From the second year a family may settle in the best forest away from your village.
func _maybe_hamlet() -> void:
	var region := _state.region
	if _state.clock.day() < def.hamlet_from_day or _state.map_settings == null \
			or region.places.any(func(entry: RegionPlace) -> bool: return entry.hamlet) \
			or rng.randf() >= def.hamlet_chance:
		return
	var centre: Variant = _best_forest()
	if centre == null:
		return
	var families := Array(def.family_names).filter(func(surname: String) -> bool:
		return not region.places.any(func(entry: RegionPlace) -> bool: return entry.surname == surname))
	var family: String = _take(families if not families.is_empty() else Array(def.family_names), rng)
	var item := _new_place("%s's hamlet" % family, family, Vector2i.ZERO, rng)
	item.hamlet = true
	item.spot = centre
	item.people = rng.randi_range(4, 8)
	item.founded = _state.clock.day()
	region.claim_centre = centre
	region.claim_radius = def.claim_radius
	add_news("hamlet", item.id, "The %s family has settled nearby and claims the good forest" % family)


## The most wooded free spot of the start cell, away from the village, or null.
func _best_forest() -> Variant:
	var size := Vector2i(_state.map_settings.width, _state.map_settings.height)
	var reach := def.claim_radius
	var best: Variant = null
	var best_trees := 0
	for y in range(reach, size.y - reach, 3):
		for x in range(reach, size.x - reach, 3):
			var centre := Vector2i(x, y)
			if Vector2(centre - Vector2i(Vector2(size) / 2.0)).length() < def.claim_keep_clear or _is_built(centre, reach + 2):
				continue
			var trees := 0
			for dy in range(-reach, reach + 1):
				for dx in range(-reach, reach + 1):
					var tile := centre + Vector2i(dx, dy)
					if _state.map.get_tile(tile.x, tile.y) == MapData.Tile.TREE:
						trees += 1
			if trees > best_trees:
				best_trees = trees
				best = centre
	return best


func _is_built(centre: Vector2i, reach: int) -> bool:
	for building in _state.buildings:
		for cell in building.cells():
			if Vector2(cell - centre).length() <= reach:
				return true
	return _state.road_cells().any(func(cell: Vector2i) -> bool: return Vector2(cell - centre).length() <= reach)


## Turned away or left waiting: they try a neighbour instead.
func _on_stranger_left(person: Worker, _turned_away: bool) -> void:
	var places := _state.region.living().filter(func(item: RegionPlace) -> bool: return not item.hamlet)
	if places.is_empty():
		return
	var home: RegionPlace = places[rng.randi_range(0, places.size() - 1)]
	home.people += 1
	home.fortune = minf(home.fortune + 0.05, 1.0)
	_state.region.people.append({"name": person.display_name, "place": home.id, "kind": "turned_away",
			"day": _state.clock.day(), "heard": false})
	add_news("moved", home.id, "%s went on to %s" % [person.display_name, home.name])


func _on_stranger_welcomed(worker: Worker) -> void:
	var places := _state.region.living().filter(func(item: RegionPlace) -> bool: return not item.hamlet)
	if not places.is_empty() and rng.randf() < def.from_neighbour_chance:
		_state.region.origin[worker.settler_id] = places[rng.randi_range(0, places.size() - 1)].id


func _on_worker_removed(worker: Worker) -> void:
	_state.region.miserable.erase(worker.settler_id)
