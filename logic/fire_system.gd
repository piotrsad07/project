class_name FireSystem
extends RefCounted
## Fires: a building with an open flame may catch fire, settlers carry buckets from a well or
## lake, big fires jump to close neighbours, and a fire nobody stops destroys the building.
## WorkerSystem owns it and ticks it. Numbers: FireDef (GameRulesDef.fire); without one nothing
## happens. No nodes.

signal fire_started(building: PlacedBuilding, spread: bool)
signal fire_put_out(building: PlacedBuilding)
## The building is gone (already removed from the state).
signal building_burned(building: PlacedBuilding)
## A building is about to be destroyed by fire; those who live there still do.
signal burning_down(building: PlacedBuilding)

## Seconds between calling more settlers to a fire.
const CALL_INTERVAL := 0.5
## How many of the nearest lake shore tiles are tried when looking for water.
const SHORE_TRIES := 6
const SIDES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]

## Set rng.seed in tests.
var rng := RandomNumberGenerator.new()

var _state: GameState
var _system: WorkerSystem
var _service: PathfindingService
var _hour: int = -1
var _call_timer: float = 0.0
var _second: float = 0.0
## Building -> distance to the nearest lake (-1 = none). Lakes never move.
var _lake_distances: Dictionary[PlacedBuilding, float] = {}
## Building -> tiles beside lake water near it, nearest first.
var _shores: Dictionary[PlacedBuilding, Array] = {}


func _init(state: GameState, system: WorkerSystem, service: PathfindingService) -> void:
	_state = state
	_system = system
	_service = service
	rng.randomize()
	state.building_removed.connect(func(building: PlacedBuilding) -> void:
		_lake_distances.erase(building)
		_shores.erase(building))
	state.building_moved.connect(func(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
		_lake_distances.erase(building)
		_shores.erase(building))
	state.world_cell_merged.connect(func(_cell: Vector2i) -> void:
		_lake_distances.clear()
		_shores.clear())


func def() -> FireDef:
	return _state.rules.fire if _state.rules != null else null


func burning() -> Array[PlacedBuilding]:
	return _state.buildings.filter(func(building: PlacedBuilding) -> bool: return building.is_burning())


func tick(delta: float) -> void:
	var fire := def()
	if fire == null:
		return
	_roll_for_accident(fire)
	var fires := burning()
	if fires.is_empty():
		return
	for building in fires:
		_burn(fire, building, delta)
	_second += delta
	if _second >= 1.0:
		_second -= 1.0
		_spread(fire)
	_call_timer -= delta
	if _call_timer <= 0.0:
		_call_timer = CALL_INTERVAL
		for building in burning():
			call_fighters(building)


## Sets a building alight, if it can burn and is not burning already.
func ignite(building: PlacedBuilding, spread: bool = false) -> bool:
	if def() == null or not can_catch_fire(building):
		return false
	building.flames = def().start_flames
	building.fire_damage = 0.0
	if not spread:
		_state.last_fire_day = _state.clock.day()
	fire_started.emit(building, spread)
	_call_timer = 0.0
	return true


func can_catch_fire(building: PlacedBuilding) -> bool:
	return building != null and building.type.burns and not building.is_under_construction() \
			and not building.is_burning() and _state.buildings.has(building)


## True if a fire is burning in this building's hearth, oven or kiln right now.
func has_open_flame(building: PlacedBuilding) -> bool:
	if not building.type.has_open_fire or not can_catch_fire(building):
		return false
	if building.type.is_house():
		var season := _state.clock.season()
		return season != null and season.needs_heating and not _system.workers_of(building).is_empty()
	return building.type.worker_slots == 0 or not _state.assigned_workers(building).is_empty()


## Chance that this flame starts a fire today, with the season and the weather.
func daily_chance() -> float:
	var fire := def()
	var season := _state.clock.season()
	var weather := WeatherService.today(_state.rules.weather, _state.clock)
	var chance := fire.daily_chance_per_flame
	if season != null:
		chance *= season.fire_multiplier
	if weather != null:
		chance *= weather.fire_multiplier
	var life := _system.life.def()
	if life != null and _system.routine != null and _system.routine.watch_posted():
		chance *= life.watch_fire_multiplier
	return chance


## THE one place that decides who may carry water to a fire.
func can_fight(worker: Worker) -> bool:
	if _state.life.fear_of(worker.settler_id) == "fire" \
			or worker.is_child() or worker.is_gravely_ill() or worker.task is BucketTask or worker.task is EatTask:
		return false
	# Hands must be free; a hauler's load goes back to where it came from.
	return worker.carried_amount == 0 or (worker.job != null and worker.state == Worker.State.TO_TARGET)


func fighters_of(building: PlacedBuilding) -> Array[Worker]:
	return _system.workers.filter(func(worker: Worker) -> bool:
		var task := worker.task as BucketTask
		return task != null and task.target == building)


## Sends the nearest settlers who may fight, up to FireDef.max_fighters.
func call_fighters(building: PlacedBuilding) -> void:
	var missing := def().max_fighters - fighters_of(building).size()
	if missing <= 0:
		return
	var stand: Variant = stand_tile(building, building.entrance_cell())
	if stand == null or water_spot(building) == null:
		return
	var free: Array[Worker] = _system.workers.filter(can_fight)
	free.sort_custom(func(a: Worker, b: Worker) -> bool:
		return Vector2(a.tile - stand).length_squared() < Vector2(b.tile - stand).length_squared())
	for worker in free:
		if missing <= 0:
			return
		if _service.find_path(worker.tile, stand).is_empty() and worker.tile != stand:
			continue
		if worker.begin(BucketTask.new(building, self, _service)):
			missing -= 1
		elif worker.workplace != null:
			worker.begin(GoToWorkTask.new(_service))   # no way to the water: back to work


## A walkable tile beside the building that can be reached from `from`, the cheapest; or null.
func stand_tile(building: PlacedBuilding, from: Vector2i) -> Variant:
	var origin := building.grid_position
	var size := building.size()
	var ring: Array[Vector2i] = []
	for x in range(size.x):
		ring.append(origin + Vector2i(x, -1))
		ring.append(origin + Vector2i(x, size.y))
	for y in range(size.y):
		ring.append(origin + Vector2i(-1, y))
		ring.append(origin + Vector2i(size.x, y))
	return _cheapest(from, ring)


## Where buckets for this building are filled: beside the well or lake shore that is the
## shortest walk from it, or null when there is no water in reach.
func water_spot(building: PlacedBuilding) -> Variant:
	var from: Variant = stand_tile(building, building.entrance_cell())
	if from == null:
		return null
	var spots: Array[Vector2i] = []
	for other in _state.buildings:
		if other.type.gives_water and not other.is_under_construction():
			spots.append(other.entrance_cell())
	var shore: Array[Vector2i] = _shore_near(building).filter(_service.is_walkable)
	spots.append_array(shore.slice(0, SHORE_TRIES))
	return _cheapest(from, spots)


## Straight-line distance in tiles to the nearest well or lake, or -1.0 with none in reach.
func water_distance(building: PlacedBuilding) -> float:
	var centre := building.footprint_centre()
	if not _lake_distances.has(building):
		var shore := _shore_near(building)
		_lake_distances[building] = -1.0 if shore.is_empty() else centre.distance_to(Vector2(shore[0]) + Vector2(0.5, 0.5))
	var best: float = _lake_distances[building]
	for other in _state.buildings:
		if other.type.gives_water and not other.is_under_construction():
			var distance := centre.distance_to(other.footprint_centre())
			if best < 0.0 or distance < best:
				best = distance
	return best


## Water thrown on a burning building.
func douse(building: PlacedBuilding) -> void:
	if not building.is_burning():
		return
	building.flames -= def().bucket_power
	if building.flames <= 0.0:
		building.flames = 0.0
		building.fire_damage = 0.0
		fire_put_out.emit(building)


func _roll_for_accident(fire: FireDef) -> void:
	var hour := int(_state.clock.total_hours)
	if hour == _hour:
		return
	var first := _hour < 0
	_hour = hour
	var day := _state.clock.day()
	if first or day <= fire.grace_days or day - _state.last_fire_day < fire.min_days_between:
		return
	var chance := daily_chance() / _state.clock.def.hours_per_day
	for building in _state.buildings:
		if has_open_flame(building) and rng.randf() < chance:
			ignite(building)
			return


func _burn(fire: FireDef, building: PlacedBuilding, delta: float) -> void:
	building.flames = minf(building.flames + fire.growth_per_second * delta, 1.0)
	building.fire_damage += building.flames * delta / fire.seconds_to_destroy
	if building.fire_damage >= 1.0:
		_destroy(fire, building)


func _spread(fire: FireDef) -> void:
	for source in burning():
		if source.flames < fire.spread_flames:
			continue
		for other in _state.buildings.duplicate():
			if can_catch_fire(other) and gap_between(source, other) <= fire.spread_gap \
					and rng.randf() < fire.spread_chance_per_second:
				ignite(other, true)


## Empty tiles between two buildings (0 = touching).
static func gap_between(a: PlacedBuilding, b: PlacedBuilding) -> int:
	var a_end := a.grid_position + a.size()
	var b_end := b.grid_position + b.size()
	var x := maxi(b.grid_position.x - a_end.x, a.grid_position.x - b_end.x)
	var y := maxi(b.grid_position.y - a_end.y, a.grid_position.y - b_end.y)
	return maxi(maxi(x, y), 0)


func _destroy(fire: FireDef, building: PlacedBuilding) -> void:
	burning_down.emit(building)
	building.flames = 0.0
	building.fire_damage = 0.0
	if building.upgrade_site != null:
		_state.remove_building(building.upgrade_site)
	_state.remove_building(building)
	# Counted after removing: cancelled hauls have put their loads back by now.
	var saved: Dictionary[ResourceDef, int] = {}
	if building.type.is_warehouse:
		for resource in building.storage.resources_inside():
			var amount := floori(building.storage.get_amount(resource) * fire.salvage_ratio)
			if amount > 0:
				saved[resource] = amount
	var pile_type := _state.rules.pile_type
	if not saved.is_empty() and pile_type != null:
		_state.add_pile(pile_type, DemolishBuildingCommand.pile_tile(building),
				DemolishBuildingCommand.pile_rotation(building, pile_type), saved)
	_state.burnt.append({"type": BuildingTiers.lower(building.type),
			"position": building.grid_position, "rotation": building.rotation_degrees})
	building_burned.emit(building)


## The walkable tile among `tiles` with the cheapest route from `from`, or null.
func _cheapest(from: Vector2i, tiles: Array[Vector2i]) -> Variant:
	var best: Variant = null
	var best_cost := INF
	for tile in tiles:
		if not _service.is_walkable(tile):
			continue
		if tile == from:
			return tile
		var path := _service.find_path(from, tile)
		if path.is_empty():
			continue
		var cost := _service.path_cost(path)
		if cost < best_cost:
			best_cost = cost
			best = tile
	return best


## Tiles beside lake water within FireDef.lake_reach of the building, nearest first (kept, since
## lakes never move; the caller checks which are walkable now).
func _shore_near(building: PlacedBuilding) -> Array[Vector2i]:
	if _shores.has(building):
		var kept: Array[Vector2i] = []
		kept.assign(_shores[building])
		return kept
	var reach := def().lake_reach
	var centre := building.footprint_centre()
	var middle := Vector2i(centre)
	var found: Dictionary[Vector2i, bool] = {}
	for y in range(middle.y - reach, middle.y + reach + 1):
		for x in range(middle.x - reach, middle.x + reach + 1):
			if not _state.is_on_map(Vector2i(x, y)) or _state.map.get_tile(x, y) != MapData.Tile.WATER:
				continue
			for side in SIDES:
				var beside := Vector2i(x, y) + side
				if _state.is_on_map(beside) and _state.map.get_tile(beside.x, beside.y) != MapData.Tile.WATER:
					found[beside] = true
	var result: Array[Vector2i] = []
	result.assign(found.keys())
	result.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return centre.distance_squared_to(Vector2(a) + Vector2(0.5, 0.5)) < centre.distance_squared_to(Vector2(b) + Vector2(0.5, 0.5)))
	_shores[building] = result
	return result.duplicate()
