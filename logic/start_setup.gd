class_name StartSetup
extends RefCounted
## Puts a new game's beginning on a fresh map, as its StartSettings say: the season, the pile
## of goods, houses, ruins and settlers. No nodes.

## How many tiles apart the starting workers stand at least.
const WORKER_SPACING := 2
## Houses are looked for this far (in tiles) from the middle of the map, so the pile has room.
const HOUSE_DISTANCE := 5
## Ruins lie between these two distances from the middle of the map.
const RUIN_NEAR := 6
const RUIN_FAR := 12


## Call once, right after the GameState is made and before any view reads the clock.
static func set_season(clock: GameClock, start: StartSettings) -> void:
	clock.seasons.start_in(start.start_season)


## The free pile near the middle holds the starting goods: the player builds from it, and
## workers carry its goods into the first warehouse that gets built.
static func place(state: GameState, system: WorkerSystem, pathfinding: PathfindingService,
		start: StartSettings) -> void:
	if start.starting_pile == null:
		return
	var middle := Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0))
	var spot: Variant = state.find_building_spot(start.starting_pile, middle)
	if spot == null:
		push_warning("No room for the starting pile.")
		return
	var pile := state.add_pile(start.starting_pile, spot as Vector2i, 0, start.starting_amounts)
	_place_houses(state, start, middle)
	_place_ruins(state, start, middle, pile.entrance_cell())
	_spawn_workers(system, pathfinding, start, pile.entrance_cell())
	system.settle_homeless()


static func _place_houses(state: GameState, start: StartSettings, middle: Vector2i) -> void:
	if start.house == null:
		return
	var sides: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for i in start.standing_houses + start.broken_houses:
		var near := middle + sides[i % sides.size()] * HOUSE_DISTANCE
		var spot: Variant = state.find_building_spot(start.house, near)
		if spot == null:
			continue
		if i < start.standing_houses:
			state.add_building(start.house, spot as Vector2i)
		else:
			_add_broken_house(state, start, spot as Vector2i)


static func _add_broken_house(state: GameState, start: StartSettings, spot: Vector2i) -> void:
	var site := state.add_construction_site(start.house, spot)
	var there := ConstructionSite.share_of(start.house.cost, start.broken_share)
	for resource in there:
		site.storage.deposit(resource, there[resource])


## Ruins on free grass around the start. The same map seed gives the same places.
static func _place_ruins(state: GameState, start: StartSettings, middle: Vector2i, door: Vector2i) -> void:
	var spots: Array[Vector2i] = []
	for dy in range(-RUIN_FAR, RUIN_FAR + 1):
		for dx in range(-RUIN_FAR, RUIN_FAR + 1):
			var cell := middle + Vector2i(dx, dy)
			if maxi(absi(dx), absi(dy)) >= RUIN_NEAR and cell != door and state.is_on_map(cell) \
					and state.map.get_tile(cell.x, cell.y) == MapData.Tile.GRASS \
					and state.building_at(cell) == null:
				spots.append(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = state.map.width * 1009 + spots.size()
	for i in mini(start.ruins, spots.size()):
		var index := rng.randi_range(0, spots.size() - 1)
		state.set_tile(spots[index], MapData.Tile.RUIN)
		spots.remove_at(index)


## Adults with no home, men and women alternating so every house can fill with a couple,
## spread out near the pile's entrance so they don't stand on top of each other.
static func _spawn_workers(system: WorkerSystem, pathfinding: PathfindingService,
		start: StartSettings, door: Vector2i) -> void:
	if start.starting_worker_unit == null:
		return
	var tiles := _spread_tiles_near(pathfinding, door, start.starting_workers)
	for i in tiles.size():
		var gender := Worker.Gender.MALE if i % 2 == 0 else Worker.Gender.FEMALE
		system.spawn_worker_at(start.starting_worker_unit, tiles[i], gender)


## Up to `count` walkable tiles that are each at least WORKER_SPACING tiles from one another
## (counting diagonal steps as 1), the given tile first, then outward ring by ring. Only
## tiles from which the given tile can be walked to are used.
static func _spread_tiles_near(pathfinding: PathfindingService, cell: Vector2i, count: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for radius in range(0, WORKER_SPACING * count + 3):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius or result.size() >= count:
					continue
				var tile := cell + Vector2i(dx, dy)
				if _is_spread_spot(pathfinding, tile, cell, result):
					result.append(tile)
	return result


static func _is_spread_spot(pathfinding: PathfindingService, tile: Vector2i, cell: Vector2i,
		taken: Array[Vector2i]) -> bool:
	if not pathfinding.is_walkable(tile):
		return false
	for other in taken:
		if maxi(absi(tile.x - other.x), absi(tile.y - other.y)) < WORKER_SPACING:
			return false
	return tile == cell or not pathfinding.find_path(tile, cell).is_empty()
