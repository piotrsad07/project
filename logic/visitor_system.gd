class_name VisitorSystem
extends RefCounted
## People and things from outside: inn guests, travelling players, map pieces, the old road and
## dyes. Numbers: VisitorsDef (GameRulesDef.visitors; none = nothing happens). Nobody is ever
## hurt: visitors only cost food and goods. No nodes.

const DYED_MOMENT := "Dyed clothes"

## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	state.road_placed.connect(_on_road_placed)
	# A painted door goes with its house.
	state.building_removed.connect(func(building: PlacedBuilding) -> void:
		state.visitors.painted.erase(building.grid_position))
	state.building_moved.connect(func(_building: PlacedBuilding, old_cells: Array[Vector2i]) -> void:
		for cell in old_cells:
			state.visitors.painted.erase(cell))


func def() -> VisitorsDef:
	return _state.rules.visitors if _state.rules != null else null


func on_new_day() -> void:
	if def() == null:
		return
	_inn_guests()
	_players()
	_offer_piece()
	_dye()


## Takes food worth `value` from the stores, keeping `keep` behind. False if there isn't enough.
static func take_food(state: GameState, value: float, keep: float = 0.0) -> bool:
	var foods: Array[ResourceDef] = []
	var all: ResourceCatalog = load("res://data/resource_catalog.tres")
	var stored := 0.0
	for resource in all.resources:
		if resource.food_value > 0:
			foods.append(resource)
			stored += resource.food_value * state.stockpile.total(resource)
	if stored - value < keep:
		return false
	var cost: Dictionary[ResourceDef, int] = {}
	var missing := value
	for resource in state.food_order.ordered(foods):
		var units := mini(ceili(missing / resource.food_value), state.stockpile.total(resource))
		if units > 0:
			cost[resource] = units
			missing -= units * resource.food_value
		if missing <= 0.0:
			break
	if missing > 0.0 or not state.stockpile.spend(cost):
		return false
	for resource in cost:
		state.ledger.record(DailyLedger.USED, resource, cost[resource])
	return true


func _kept_food() -> float:
	return def().food_kept_per_settler * _system.workers.size()


## Beds for travellers in all finished inns (the old road brings more of them).
func guest_beds() -> int:
	var beds := 0
	for building in _state.buildings:
		if not building.is_under_construction():
			beds += building.type.guest_beds
	if beds > 0 and _state.visitors.road_open:
		beds += def().road_guests
	return beds


func _inn_guests() -> void:
	var beds := guest_beds()
	if beds == 0 or rng.randf() >= def().guest_chance:
		return
	var served := 0
	for i in rng.randi_range(1, beds):
		if not take_food(_state, def().guest_food_value, _kept_food()):
			break
		served += 1
	if served == 0:
		_state.messages.add(&"people", "Travellers passed the inn by: there was no food to spare")
		return
	_state.treasury.add(served * def().guest_silver)
	_state.messages.add(&"people", "Travellers at the inn: %d, who paid %d silver" % [served, served * def().guest_silver])


func _players() -> void:
	var today := _state.clock.day()
	var last := _state.visitors.players_day
	if _system.workers.size() < def().players_min_settlers or (last > 0 and today - last < def().players_gap_days) \
			or rng.randf() >= def().players_chance:
		return
	perform()


## The travelling players arrive: a meal for a good evening and some news.
func perform() -> void:
	_state.visitors.players_day = _state.clock.day()
	if not take_food(_state, def().players_food_value, _kept_food()):
		_state.messages.add(&"people", "Travelling players moved on: there was no food to spare")
		return
	var stage := _state.buildings.any(func(b: PlacedBuilding) -> bool:
		return b.type.has_bard and not b.is_under_construction())
	var points := def().players_points + (def().players_stage_points if stage else 0)
	for worker in _system.workers:
		_system.happiness.add_moment(worker, "The travelling players", points, def().players_hours)
	_system.happiness.refresh()
	var line := "Travelling players performed in the village"
	_state.chronicle.add(&"players", line)
	_state.messages.add(&"people", "%s. Their news: %s" % [line, _news()])


func _news() -> String:
	var lines: Array = Array(def().news)
	var market := _state.rules.market
	if market != null:
		var day := (int(_state.clock.day() / float(market.every_days)) + 1) * market.every_days
		lines.append("a merchant will be on the road on day %d" % day)
	return lines[rng.randi_range(0, lines.size() - 1)] if not lines.is_empty() else "all is quiet"


func _offer_piece() -> void:
	var market := _state.rules.market
	var today := _state.clock.day()
	var visitors := _state.visitors
	if market == null or today % market.every_days != 0 or visitors.cache != VisitorState.NO_CACHE \
			or not _state.ranks.has_reached(market.opens_at_rank) or _state.stockpile.warehouses().is_empty() \
			or rng.randf() >= def().piece_chance:
		return
	visitors.offer_day = today
	_state.messages.add(&"people", "The merchant has a piece of an old map (see Trade)")
	visitors.changed.emit()


## The finished map: a ruin appears on open ground far from the middle. False if there is no room.
static func place_cache(state: GameState) -> bool:
	var numbers := state.rules.visitors
	var area := state.map.rect()
	var middle := area.get_center()
	var spots: Array[Vector2i] = []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var cell := Vector2i(x, y)
			var distance := Vector2(cell - middle).length()
			if distance >= numbers.cache_min_distance and distance <= numbers.cache_max_distance \
					and _is_open_ground(state, cell):
				spots.append(cell)
	if spots.is_empty():
		return false
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([state.clock.day(), spots.size()])
	state.visitors.cache = spots[dice.randi_range(0, spots.size() - 1)]
	state.set_tile(state.visitors.cache, MapData.Tile.RUIN)
	return true


## Buildable, with buildable ground all round, so a ruin there closes no path.
static func _is_open_ground(state: GameState, cell: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if not state.is_tile_buildable(cell + Vector2i(dx, dy)):
				return false
	return true


## One dye for each set of warm clothes not dyed yet, then one house door a day.
func _dye() -> void:
	var dye := def().dye
	if dye == null:
		return
	for worker in _system.workers:
		if not worker.has_warm_clothes() or worker.moments.any(func(m: Dictionary) -> bool: return m["text"] == DYED_MOMENT):
			continue
		if not _use_dye():
			return
		_system.happiness.add_moment(worker, DYED_MOMENT, def().clothes_points,
				worker.clothes_left * float(_state.clock.def.hours_per_day))
	for building in _state.buildings:
		if building.type.is_house() and not building.is_under_construction() \
				and not _state.visitors.painted.has(building.grid_position) and not _system.workers_of(building).is_empty():
			if _use_dye():
				_state.visitors.painted.append(building.grid_position)
				_state.visitors.changed.emit()
			return


func _use_dye() -> bool:
	var dye := def().dye
	if Market.spare_above_keep(_state, dye) <= 0:
		return false
	var cost: Dictionary[ResourceDef, int] = {dye: 1}
	if not _state.stockpile.spend(cost):
		return false
	_state.ledger.record(DailyLedger.USED, dye, 1)
	return true


## A restored tile of the old road: when none is broken, the road is open again.
func _on_road_placed(_cell: Vector2i, road: RoadDef) -> void:
	if def() == null or _state.visitors.road_open or road != def().restored_road \
			or _state.has_road_of(def().broken_road):
		return
	_state.visitors.road_open = true
	var line := "The old road is open again: more travellers will come"
	_state.chronicle.add(&"old_road", line)
	_state.messages.add(&"people", line)
	_state.visitors.changed.emit()
