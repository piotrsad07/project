class_name CaravanSystem
extends RefCounted
## Outposts on the world map and the caravans between them and the village. Their settlers are
## out of the village until they come home. Bandits may ambush; the fight is worked out at once
## with the Battle rules. Numbers: CaravanDef. No nodes.

## An outpost or a caravan changed.
signal changed

const FIELD := Vector2i(24, 12)

var def: CaravanDef = load("res://data/caravans.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## {"kind": String, "cell": Vector2i, "members": Array[Worker], "stock": float,
## "ready": total game hours when they get there}
var outposts: Array[Dictionary] = []
## Caravans on the road: {"type": "haul"/"home"/"trade", "cell": Vector2i, "members": Array[Worker],
## "cargo": {resource id or "silver": int}, "start": total hours, "arrive": total hours};
## "trade" (on the way there) also has "place": id, "take": cargo to bring back, "gets": silver;
## "raid" (on the way to rob them) has "place": the id of the village whose caravan it is
var trips: Array[Dictionary] = []
## The neighbours' own caravans: {"from": place id, "to": place id, "cargo": as above,
## "start": total hours, "arrive": total hours}
var theirs: Array[Dictionary] = []
var _state: GameState
var _system: WorkerSystem
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _field: Array = []
var _market: Market


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	if state.clock != null:
		state.clock.hour_changed.connect(_on_hour_changed.unbind(1))


# --- Where and who ---

## World cell -> the kind of outpost that can stand there. The same map always has the same.
func sites() -> Dictionary[Vector2i, OutpostDef]:
	var free: Array[Vector2i] = []
	for y in range(-def.max_distance, def.max_distance + 1):
		for x in range(-def.max_distance, def.max_distance + 1):
			var cell := Vector2i(x, y)
			if cell != WorldMap.START_CELL and _state.region.place_in_cell(cell) == null:
				free.append(cell)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(["outposts", _state.map_settings.map_seed if _state.map_settings != null else 0])
	var result: Dictionary[Vector2i, OutpostDef] = {}
	for kind in def.kinds:
		if not free.is_empty():
			result[free.pop_at(dice.randi() % free.size())] = kind
	return result


func kind_of(id: String) -> OutpostDef:
	for kind in def.kinds:
		if String(kind.id) == id:
			return kind
	return null


## The outpost in this cell, or {}.
func outpost_at(cell: Vector2i) -> Dictionary:
	for outpost in outposts:
		if outpost["cell"] == cell:
			return outpost
	return {}


func candidates() -> Array[Worker]:
	return _system.workers.filter(func(w: Worker) -> bool: return w.hero == &"" and not w.is_child() and not w.is_ill() and not w.is_lying())


## Settlers away at outposts or on the road. They still belong to the village.
func away_count() -> int:
	var count := 0
	for group: Dictionary in outposts + trips:
		count += group["members"].size()
	return count


func travel_days(cell: Vector2i) -> int:
	return maxi(_state.world.distance(cell), 1) * def.days_per_cell


func _travel_hours(cell: Vector2i) -> int:
	return travel_days(cell) * _state.clock.def.hours_per_day


## Why these settlers can't set off ("" if they can).
func party_problem(ids: Array, most: int) -> String:
	if _system.combat.is_fighting():
		return "Not in the middle of a fight"
	if ids.is_empty() or ids.size() > most:
		return "Pick 1 to %d settlers" % most
	var able := candidates()
	for id: int in ids:
		if not able.has(_system.worker_by_id(id)):
			return "Only healthy adults can go"
	var adults := _system.workers.filter(func(w: Worker) -> bool: return not w.is_child()).size()
	if adults <= ids.size():
		return "Somebody has to stay at home"
	return ""


# --- Outposts ---

func found_problem(cell: Vector2i, ids: Array) -> String:
	var kind: OutpostDef = sites().get(cell)
	if kind == null or not _state.world.is_scouted(cell):
		return "There is no spot for an outpost there"
	if not outpost_at(cell).is_empty():
		return "An outpost stands there already"
	var problem := party_problem(ids, def.workers_max)
	if problem.is_empty() and not _state.stockpile.can_afford(kind.cost):
		return "Needs %s" % StockpileService.describe(kind.cost)
	return problem


## Without checking. Use execute(FoundOutpostCommand).
func found(cell: Vector2i, ids: Array) -> void:
	var kind: OutpostDef = sites()[cell]
	_state.stockpile.spend(kind.cost)
	var members := _leave(ids)
	outposts.append({"kind": String(kind.id), "cell": cell, "members": members, "stock": 0.0,
			"ready": _state.clock.total_hours + _travel_hours(cell)})
	_tell("%s set off to start a %s" % [_names(members), kind.display_name.to_lower()])
	changed.emit()


## Closes the outpost: everybody walks home with what was dug.
func recall(cell: Vector2i) -> void:
	var outpost := outpost_at(cell)
	if outpost.is_empty():
		return
	outposts.erase(outpost)
	_send("home", cell, outpost["members"], _load_up(outpost))
	_tell("The outpost is closed and its people are coming home")
	changed.emit()


func on_new_day() -> void:
	_maybe_theirs()
	_maybe_plea()
	for outpost in outposts.duplicate():
		if outpost["members"].is_empty():
			outposts.erase(outpost)
			_tell("Nobody is left at the %s" % kind_of(outpost["kind"]).display_name.to_lower())
		elif _state.clock.total_hours >= outpost["ready"]:
			_work(outpost)
	changed.emit()


func _work(outpost: Dictionary) -> void:
	var members: Array[Worker] = outpost["members"]
	var kind := kind_of(outpost["kind"])
	for worker in members:
		worker.health = mini(worker.health + def.heal_per_day, 100)
		_system.combat.hurt(worker, 0)   # refreshes how the wounds slow them
	if VisitorSystem.take_food(_state, members.size() * def.food_per_head_day):
		outpost["stock"] += kind.per_worker_day * members.size()
	else:
		_tell("No food for the %s: they dug nothing today" % kind.display_name.to_lower())
	if _state.bandits.has_camp() and rng.randf() < def.outpost_raid_chance:
		_tell("Bandits attack the %s!" % kind.display_name.to_lower())
		if not _fight(members, _bandits()):
			_lose(_load_up(outpost))
		if members.is_empty():
			return
	var on_road := trips.any(func(t: Dictionary) -> bool: return t["type"] == "haul" and t["cell"] == outpost["cell"])
	if _state.clock.day() % def.every_days == 0 and not on_road and outpost["stock"] >= 1.0:
		_send("haul", outpost["cell"], [] as Array[Worker], _load_up(outpost))


## Takes the whole units out of the outpost's store, as caravan cargo.
func _load_up(outpost: Dictionary) -> Dictionary:
	var amount := int(outpost["stock"])
	if amount <= 0:
		return {}
	outpost["stock"] -= amount
	var kind := kind_of(outpost["kind"])
	return {String(kind.good.id) if kind.good != null else "silver": amount}


# --- Trade with villages ---

## What the village pays for one of these.
func sell_price(place: RegionPlace, good: ResourceDef) -> float:
	var price := good.silver_value * def.sell_share * (1.0 + def.opinion_step * place.opinion)
	if place.wants.has(good.id):
		price *= def.wanted_bonus
	if place.short_of == good.id:
		price *= (load("res://data/region.tres") as RegionDef).shortage_price
	# Never more than it asks, so nothing bought there can be sold straight back.
	return minf(price, buy_price(place, good))


func buy_price(place: RegionPlace, good: ResourceDef) -> float:
	return good.silver_value * def.buy_share * (1.0 - def.opinion_step * place.opinion)


func village_silver(place: RegionPlace) -> int:
	return place.people * def.silver_per_person


## What it has to sell.
func village_goods(place: RegionPlace) -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	for id in place.sells:
		var good := _catalog.find(id)
		if good != null and Market.can_trade(good):
			result.append(good)
	return result


## Silver you get (below 0: pay) for this deal.
func balance(place: RegionPlace, give: Dictionary[ResourceDef, int], take: Dictionary[ResourceDef, int]) -> int:
	var sum := 0.0
	for good in give:
		sum += sell_price(place, good) * give[good]
	var cost := 0.0
	for good in take:
		cost += buy_price(place, good) * take[good]
	return int(floor(sum + 0.0001)) - int(ceil(cost - 0.0001))


## The merchant's rules also say what may leave the village. Null without a market.
func market() -> Market:
	if _market == null and _state.rules != null:
		_market = Market.new(_state.rules.market, load("res://data/hunger.tres"), _catalog, _system)
	return _market


func trade_food(place: RegionPlace, count: int) -> float:
	return count * def.food_per_head_day * place.days_away() * def.days_per_cell * 2


func trade_problem(place_id: int, give: Dictionary[ResourceDef, int], take: Dictionary[ResourceDef, int],
		ids: Array) -> String:
	var place := _state.region.place(place_id)
	if place == null or place.hamlet or not place.alive():
		return "Nobody there to trade with"
	if (load("res://data/region.tres") as RegionDef).at_war(place.opinion):
		return "%s is at war with you" % place.name
	if give.is_empty() and take.is_empty():
		return "Choose goods to sell or buy"
	var problem := party_problem(ids, def.traders_max)
	if problem.is_empty():
		problem = market().give_problem(_state, give)
	if not problem.is_empty():
		return problem
	var offered := village_goods(place)
	for good in take:
		if not offered.has(good) or take[good] <= 0 or take[good] > def.village_stock or give.has(good):
			return "They can't sell you that"
	var silver := balance(place, give, take)
	if silver > village_silver(place):
		return "%s has only %d silver" % [place.name, village_silver(place)]
	if silver < 0 and not _state.treasury.can_pay(-silver):
		return "Needs %d silver" % -silver
	# The journey's food comes from what is not being sold.
	var stored := 0.0
	for good in _catalog.resources:
		stored += good.food_value * (_state.stockpile.total(good) - give.get(good, 0))
	if stored < trade_food(place, ids.size()):
		return "Not enough food for the journey"
	return ""


# --- Escorting a family ---

## The family waiting for an escort: {"place": village id, "until": day}, or empty.
var plea: Dictionary = {}


## The village the waiting family is in (null = nobody waits).
func plea_place() -> RegionPlace:
	return _state.region.place(int(plea["place"])) if not plea.is_empty() else null


func _maybe_plea() -> void:
	var day := _state.clock.day()
	if not plea.is_empty():
		if day >= int(plea["until"]) or plea_place() == null or not plea_place().alive():
			plea = {}
			_tell("The family gave up waiting for an escort")
		return
	if day < def.escort_from or trips.any(func(t: Dictionary) -> bool: return t["type"] == "escort") \
			or rng.randf() >= def.escort_chance:
		return
	var places := _state.region.living().filter(func(p: RegionPlace) -> bool: return not p.hamlet)
	if places.is_empty():
		return
	var place: RegionPlace = places[rng.randi() % places.size()]
	plea = {"place": place.id, "until": day + def.escort_wait_days}
	_tell("A family in %s asks for an escort to your village" % place.name)


func escort_days() -> int:
	return raid_days(int(plea["place"])) * 2 if not plea.is_empty() else 0


func escort_food(count: int) -> float:
	return count * def.food_per_head_day * escort_days()


func escort_problem(ids: Array) -> String:
	if plea_place() == null:
		return "Nobody is waiting for an escort"
	var problem := party_problem(ids, def.escorts_max)
	if not problem.is_empty():
		return problem
	for id: int in ids:
		if _system.worker_by_id(id).weapon == null:
			return "Only armed settlers can escort"
	if _system.house_for_newcomer(null) == null:
		return "No free bed for the family"
	var stored := 0.0
	for good in _catalog.resources:
		stored += good.food_value * _state.stockpile.total(good)
	return "Not enough food for the journey" if stored < escort_food(ids.size()) else ""


## Without checking. Use execute(EscortFamilyCommand).
func escort(ids: Array) -> void:
	var place := plea_place()
	var days := escort_days()
	VisitorSystem.take_food(_state, escort_food(ids.size()))
	var trip := _send("escort", place.cell, _leave(ids), {})
	trip["place"] = place.id
	trip["arrive"] = _state.clock.total_hours + days * _state.clock.def.hours_per_day
	plea = {}
	_tell("%s set off to fetch a family from %s" % [_names(trip["members"]), place.name])
	changed.emit()


func _at_home_with_family(members: Array[Worker]) -> void:
	var safe := true
	if rng.randf() < def.escort_ambush_chance:
		_tell("Bandits ambush the family on the road!")
		safe = _fight(members, _bandits())
	for worker in members:
		_come_home(worker)
	if safe:
		_welcome_family()
	else:
		_tell("The family fled back the way they came")


## A couple and their child move into the free beds there are.
func _welcome_family() -> void:
	var house := _system.house_for_newcomer(null)
	if house == null:
		_tell("There is no free bed, so the family moved on")
		return
	var unit: UnitDef = load("res://data/units/worker.tres")
	var father := _system.make_newcomer(unit, house, Worker.Gender.MALE)
	_system.take_in(father, house)
	var second := _system.house_for_newcomer(house)
	if second != null:
		var mother := _system.make_newcomer(unit, second, Worker.Gender.FEMALE)
		mother.surname = father.surname
		_system.take_in(mother, second)
		mother.partner_id = father.settler_id
		father.partner_id = mother.settler_id
		if second == house and _system.has_free_bed(house, true):
			var child := _system.spawn_worker(unit, house)
			if child != null:
				child.mother_id = mother.settler_id
				child.father_id = father.settler_id
				child.surname = father.surname
				child.age = def.escort_child_age
				child.refresh_move_speed()
	_tell("The %s family has moved in" % father.surname)


## Without checking. Use execute(SendCaravanCommand).
func send_trade(place_id: int, give: Dictionary[ResourceDef, int], take: Dictionary[ResourceDef, int], ids: Array) -> void:
	var place := _state.region.place(place_id)
	var silver := balance(place, give, take)
	_state.stockpile.spend(give)
	VisitorSystem.take_food(_state, trade_food(place, ids.size()))
	var cargo := _by_id(give)
	if silver < 0:
		_state.treasury.pay(-silver)
		cargo["silver"] = -silver
	var trip := _send("trade", place.cell, _leave(ids), cargo)
	var worth := 0.0
	for good in give:
		worth += good.silver_value * give[good]
	trip.merge({"place": place_id, "take": _by_id(take), "gets": maxi(silver, 0), "worth": int(worth)})
	trip["arrive"] = _state.clock.total_hours + place.days_away() * def.days_per_cell * _state.clock.def.hours_per_day
	_tell("%s set off to trade with %s" % [_names(trip["members"]), place.name])
	changed.emit()


## At the village: swap the load and turn for home. A village lost or at war swaps nothing.
func _at_village(trip: Dictionary) -> void:
	var place := _state.region.place(int(trip["place"]))
	var numbers: RegionDef = load("res://data/region.tres")
	var cargo: Dictionary = trip["cargo"]
	if place == null or not place.alive() or numbers.at_war(place.opinion):
		_tell("The caravan was turned away and is coming home")
	elif not cargo.is_empty():
		var worth := int(trip["worth"])
		cargo = trip["take"].duplicate()
		if int(trip["gets"]) > 0:
			cargo["silver"] = int(trip["gets"])
		var day := _state.clock.day()
		if worth >= numbers.trade_min_silver and day - _state.region.trade_day >= def.opinion_gap_days:
			_state.region.trade_day = day
			RegionSystem.change_opinion(_state, place, numbers.trade_opinion)
	var back := _send("home", trip["cell"], trip["members"], cargo)
	back["arrive"] = _state.clock.total_hours + (trip["arrive"] - trip["start"])


static func _by_id(goods: Dictionary[ResourceDef, int]) -> Dictionary:
	var result := {}
	for good in goods:
		result[String(good.id)] = goods[good]
	return result


# --- The neighbours' caravans ---

func _maybe_theirs() -> void:
	if theirs.size() >= def.their_most or rng.randf() >= def.their_chance:
		return
	var villages := _state.region.living().filter(func(p: RegionPlace) -> bool: return not p.hamlet)
	var senders := villages.filter(func(p: RegionPlace) -> bool:
		return not village_goods(p).is_empty() and their_caravan(p.id).is_empty())
	if senders.is_empty() or villages.size() < 2:
		return
	var from: RegionPlace = senders[rng.randi() % senders.size()]
	villages.erase(from)
	var to: RegionPlace = villages[rng.randi() % villages.size()]
	var goods := village_goods(from)
	var good := goods[rng.randi() % goods.size()]
	var apart := (to.cell - from.cell).abs()
	var days := maxi(maxi(apart.x, apart.y), 1) * def.days_per_cell
	theirs.append({"from": from.id, "to": to.id,
			"cargo": {String(good.id): rng.randi_range(def.load_min, def.load_max),
					"silver": from.people * def.silver_per_head_carried},
			"start": _state.clock.total_hours, "arrive": _state.clock.total_hours + days * _state.clock.def.hours_per_day})
	changed.emit()


## The caravan this village has on the road, or {}.
func their_caravan(place_id: int) -> Dictionary:
	for cart in theirs:
		if cart["from"] == place_id:
			return cart
	return {}


## Where a neighbour's cart is now, in world cells.
func their_spot(cart: Dictionary) -> Vector2:
	var from := Vector2(_state.region.place(cart["from"]).cell)
	var to := Vector2(_state.region.place(cart["to"]).cell)
	var done := clampf(inverse_lerp(cart["start"], cart["arrive"], _state.clock.total_hours), 0.0, 1.0)
	return from.lerp(to, done) + Vector2(0.5, 0.5)


## The cart seen in this cell, or else the one its village sent out. {} = none.
func their_caravan_in(cell: Vector2i) -> Dictionary:
	for cart in theirs:
		if Vector2i(their_spot(cart).floor()) == cell:
			return cart
	var village := _state.region.place_in_cell(cell)
	return their_caravan(village.id) if village != null else {}


func guards_of(place_id: int) -> Array[EnemyDef]:
	var place := _state.region.place(place_id)
	var result: Array[EnemyDef] = []
	var kinds := _system.raids.def.kinds
	for i in clampi(int(place.people / float(def.people_per_guard)), def.guards_min, def.guards_max):
		result.append(kinds[i % kinds.size()])
	return result


## The chance (percent) that these settlers beat the guards, as Simulate Battle counts it.
func raid_odds(place_id: int, ids: Array) -> int:
	var members: Array[Worker] = []
	for id: int in ids:
		var worker := _system.worker_by_id(id)
		if worker != null:
			members.append(worker)
	if members.is_empty():
		return 0
	return BattleForecast.of(battle_against(members, guards_of(place_id), RandomNumberGenerator.new())).win_percent


func raid_days(place_id: int) -> int:
	return maxi(_state.region.place(place_id).days_away(), 1) * def.days_per_cell


func raid_food(place_id: int, count: int) -> float:
	return count * def.food_per_head_day * raid_days(place_id) * 2


func _being_raided(place_id: int) -> bool:
	return trips.any(func(t: Dictionary) -> bool: return t["type"] == "raid" and int(t["place"]) == place_id)


func raid_problem(place_id: int, ids: Array) -> String:
	if their_caravan(place_id).is_empty():
		return "That caravan is gone"
	if _being_raided(place_id):
		return "Your people are on their way already"
	var problem := party_problem(ids, def.raiders_max)
	if not problem.is_empty():
		return problem
	for id: int in ids:
		if _system.worker_by_id(id).weapon == null:
			return "Only armed settlers can raid"
	var stored := 0.0
	for good in _catalog.resources:
		stored += good.food_value * _state.stockpile.total(good)
	return "Not enough food for the journey" if stored < raid_food(place_id, ids.size()) else ""


## Without checking. Use execute(RaidCaravanCommand).
func raid(place_id: int, ids: Array) -> void:
	VisitorSystem.take_food(_state, raid_food(place_id, ids.size()))
	var trip := _send("raid", _state.region.place(place_id).cell, _leave(ids), {})
	trip["place"] = place_id
	trip["arrive"] = _state.clock.total_hours + raid_days(place_id) * _state.clock.def.hours_per_day
	_tell("%s set off after a caravan" % _names(trip["members"]))
	changed.emit()


## They catch the cart: fight, take the load, turn for home. The village knows who did it.
func _at_their_caravan(trip: Dictionary) -> void:
	var members: Array[Worker] = trip["members"]
	var cart := their_caravan(int(trip["place"]))
	var cargo := {}
	if not cart.is_empty():
		var place := _state.region.place(int(trip["place"]))
		if _fight(members, guards_of(place.id)):
			cargo = cart["cargo"]
			theirs.erase(cart)
			_tell("You took %s from %s's caravan" % [describe(cargo), place.name])
		else:
			_tell("%s's guards drove your people off" % place.name)
		var numbers: RegionDef = load("res://data/region.tres")
		RegionSystem.change_opinion(_state, place, numbers.caravan_raid_opinion)
	if members.is_empty():
		return
	var back := _send("home", trip["cell"], members, cargo)
	back["arrive"] = _state.clock.total_hours + (trip["arrive"] - trip["start"])


# --- Caravans ---

func _send(type: String, cell: Vector2i, members: Array[Worker], cargo: Dictionary) -> Dictionary:
	var trip := {"type": type, "cell": cell, "members": members, "cargo": cargo,
			"start": _state.clock.total_hours, "arrive": _state.clock.total_hours + _travel_hours(cell)}
	trips.append(trip)
	return trip


func _on_hour_changed() -> void:
	for cart in theirs.duplicate():
		if _state.clock.total_hours >= cart["arrive"] and not _being_raided(cart["from"]):
			theirs.erase(cart)
			changed.emit()
	for trip in trips.duplicate():
		if _state.clock.total_hours >= trip["arrive"]:
			trips.erase(trip)
			_arrive(trip)
			changed.emit()


func _arrive(trip: Dictionary) -> void:
	var members: Array[Worker] = trip["members"]
	# A haul is guarded by the outpost's people; anyone else by their own party.
	var guards: Array[Worker] = members
	if trip["type"] == "haul":
		guards = outpost_at(trip["cell"]).get("members", [] as Array[Worker])
	if not trip["cargo"].is_empty() and _state.bandits.has_camp() and rng.randf() < def.ambush_chance:
		_tell("Bandits ambush the caravan!")
		if not _fight(guards, _bandits()):
			_lose(trip["cargo"])
			trip["cargo"] = {}
	if trip["type"] == "trade":
		_at_village(trip)
		return
	if trip["type"] == "raid":
		_at_their_caravan(trip)
		return
	if trip["type"] == "escort":
		_at_home_with_family(members)
		return
	for worker in members:
		_come_home(worker)
	_deliver(trip["cargo"])


## Into the stores and the treasury.
func _deliver(cargo: Dictionary) -> void:
	if cargo.is_empty():
		return
	var goods: Dictionary[ResourceDef, int] = {}
	for id: String in cargo:
		if id == "silver":
			_state.treasury.add(cargo[id])
			continue
		var good := _catalog.find(StringName(id))
		if good != null:
			goods[good] = cargo[id]
	var home: Variant = _system.raids.village_door()
	if not goods.is_empty() and home != null:
		_state.store_or_pile(goods, home)
	_tell("A caravan came home with %s" % describe(cargo))


func describe(cargo: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id: String in cargo:
		var good := _catalog.find(StringName(id))
		parts.append("%d %s" % [cargo[id], good.display_name.to_lower() if good != null else id])
	return ", ".join(parts) if not parts.is_empty() else "nothing"


## The ambushers take the load to their camp: burning it gets it back.
func _lose(cargo: Dictionary) -> void:
	for id: String in cargo:
		_state.bandits.chest[id] = _state.bandits.chest.get(id, 0) + int(cargo[id])
	if not cargo.is_empty():
		var line := "Bandits carried off %s" % describe(cargo)
		_state.chronicle.add(&"hardship", line)
		_tell(line)


# --- The fight ---

func _bandits() -> Array[EnemyDef]:
	var size := rng.randi_range(def.ambushers_min, def.ambushers_max)
	var raiders := _system.raids.def.kinds
	var enemies: Array[EnemyDef] = []
	for i in size:
		enemies.append(raiders[rng.randi() % raiders.size()])
	return enemies


## These settlers against those enemies. True if they won. The fallen leave `members`.
func _fight(members: Array[Worker], enemies: Array[EnemyDef]) -> bool:
	if members.is_empty():
		return false
	var battle := battle_against(members, enemies, rng)
	battle.simulate()
	var won := battle.enemies().is_empty() and not battle.defenders().is_empty()
	for fighter in battle.fighters:
		fighter.provoker = null   # two pointing at each other would never be freed
		if not fighter.is_enemy():
			_apply(fighter, members)
	return won


## A battle on an empty field far from the village, with copies of these settlers.
func battle_against(members: Array[Worker], enemies: Array[EnemyDef], dice: RandomNumberGenerator) -> Battle:
	if _field.is_empty():
		var ground := GameState.new(MapData.new(FIELD.x, FIELD.y))
		_field = [ground, PathfindingService.new(ground, load("res://data/terrain_catalog.tres"))]
	var ground_state: GameState = _field[0]
	var paths: PathfindingService = _field[1]
	var rules: CombatDef = _system.combat.def
	var battle := Battle.new(rules, ground_state.map, paths, dice)
	_system.combat.set_sky(battle)
	battle.adults = away_count() + _system.workers.filter(func(w: Worker) -> bool: return not w.is_child()).size()
	for i in members.size():
		var fighter := Combatant.for_worker(members[i], rules).copy(paths)
		fighter.walker.position = Worker.tile_centre(Vector2i(8, 1 + i % (FIELD.y - 2)))
		fighter.walker.previous_position = fighter.walker.position
		fighter.post = Worker.NO_POST
		fighter.refuge = Worker.NO_POST
		fighter.mounted = false
		fighter.banner = false
		fighter.charge = true
		fighter.engaged = true
		battle.fighters.append(fighter)
	for i in enemies.size():
		battle.fighters.append(Combatant.for_enemy(enemies[i], i + 1, Vector2i(14, 1 + i % (FIELD.y - 2))))
	_system.combat.befriend(battle)
	return battle


## Wounds, arrows, practice and death go back to the settler.
func _apply(fighter: Combatant, members: Array[Worker]) -> void:
	var worker := fighter.worker
	worker.ammo_count = fighter.ammo
	_system.combat.train(worker, fighter)
	if fighter.dead:
		members.erase(worker)
		var line := _system.combat.def.death_text.format(
				{"name": worker.display_name, "age": worker.age, "day": _state.clock.day()})
		_system.family.mark_dead(worker.settler_id)
		_state.life.memorials.append(line)
		_tell(line)
		_system.combat.died.emit(worker, line)
		return
	worker.health = clampi(fighter.health, 1, worker.health)
	_system.combat.hurt(worker, 0)
	if fighter.lowest_health < _system.combat.def.injured_below:
		_system.combat.maybe_scar(worker)


# --- Leaving and coming home ---

func _leave(ids: Array) -> Array[Worker]:
	var members: Array[Worker] = []
	for id: int in ids:
		var worker := _system.worker_by_id(id)
		var weapon := worker.weapon
		var shield := worker.shield
		var armour := worker.armour
		var ammo := worker.ammo_count
		var arrows := worker.ammo_good()
		_state.life.drop_wishes_of(id)
		_system.remove_worker(worker)
		_system.family.mark_away(id)
		# Leaving hands the gear in; take it along again.
		worker.weapon = weapon if _take(weapon, 1) else null
		worker.shield = shield if _take(shield, 1) else null
		worker.armour = armour if _take(armour, 1) else null
		worker.ammo_count = ammo if worker.weapon != null and _take(arrows, ammo) else 0
		worker.home = null
		worker.mount = null
		worker.carried_resource = null
		worker.carried_amount = 0
		members.append(worker)
	return members


func _take(good: ResourceDef, amount: int) -> bool:
	return good != null and amount > 0 and _state.stockpile.spend({good: amount} as Dictionary[ResourceDef, int])


func _come_home(worker: Worker) -> void:
	var house := _system.house_for_newcomer(null)
	var door: Variant = house.entrance_cell() if house != null else _system.raids.village_door()
	_system.rejoin(worker, house, door if door != null else _state.map.rect().get_center())
	_system.family.forget_departed(worker.settler_id)


func _tell(line: String) -> void:
	_state.messages.add(&"region", line)


static func _names(members: Array[Worker]) -> String:
	return ", ".join(members.map(func(w: Worker) -> String: return w.display_name))
