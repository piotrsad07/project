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
## The pile's door must reach at least this many tiles, so nobody starts shut in.
const MIN_OPEN_TILES := 100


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
	var open_door := func(corner: Vector2i) -> bool:
		var cells := Footprint.cells(start.starting_pile.footprint, corner, 0)
		var door := corner + start.starting_pile.entrance_offset
		return _open_tiles(pathfinding, door, cells).size() >= MIN_OPEN_TILES
	var spot: Variant = state.find_building_spot(start.starting_pile, middle, 40, open_door)
	if spot == null:
		spot = state.find_building_spot(start.starting_pile, middle)
	if spot == null:
		push_warning("No room for the starting pile.")
		return
	var goods := start.starting_amounts.duplicate()
	for good in goods:
		goods[good] = roundi(goods[good] * state.difficulty.starting_goods)
	var pile := state.add_pile(start.starting_pile, spot as Vector2i, 0, goods)
	var doors: Array[Vector2i] = []
	_place_houses(state, pathfinding, start, middle, pile.entrance_cell(), doors)
	_place_ruins(state, pathfinding, start, middle, pile.entrance_cell(), doors)
	_place_grove(state, pathfinding, middle, pile.entrance_cell(), doors)
	_lay_old_road(state, middle)
	spawn_workers(system, pathfinding, start, pile.entrance_cell())
	system.settle_homeless()


## The tiles that can be walked to from `from` if `blocked` were built over (empty if `from`
## itself is not open).
static func _open_tiles(pathfinding: PathfindingService, from: Vector2i, blocked: Array[Vector2i]) -> Dictionary:
	var seen := {}
	if blocked.has(from) or not pathfinding.is_walkable(from):
		return seen
	seen[from] = true
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + side
			if not seen.has(next) and not blocked.has(next) and pathfinding.is_walkable(next):
				seen[next] = true
				queue.append(next)
	return seen


## True if building over `blocked` would leave the start and every door in `doors` joined.
static func _keeps_open(pathfinding: PathfindingService, door: Vector2i, doors: Array[Vector2i],
		blocked: Array[Vector2i]) -> bool:
	var open := _open_tiles(pathfinding, door, blocked)
	return open.size() >= MIN_OPEN_TILES and doors.all(func(other: Vector2i) -> bool: return open.has(other))


static func _place_houses(state: GameState, pathfinding: PathfindingService, start: StartSettings,
		middle: Vector2i, door: Vector2i, doors: Array[Vector2i]) -> void:
	if start.house == null:
		return
	var sides: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	for i in start.standing_houses + start.broken_houses:
		var near := middle + sides[i % sides.size()] * HOUSE_DISTANCE
		var reachable := func(corner: Vector2i) -> bool:
			var wanted: Array[Vector2i] = doors.duplicate()
			wanted.append(corner + start.house.entrance_offset)
			return _keeps_open(pathfinding, door, wanted, Footprint.cells(start.house.footprint, corner, 0))
		var spot: Variant = state.find_building_spot(start.house, near, 40, reachable)
		if spot == null:
			continue
		doors.append((spot as Vector2i) + start.house.entrance_offset)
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
static func _place_ruins(state: GameState, pathfinding: PathfindingService, start: StartSettings,
		middle: Vector2i, door: Vector2i, doors: Array[Vector2i]) -> void:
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
		var alone: Array[Vector2i] = [spots[index]]
		if _keeps_open(pathfinding, door, doors, alone):
			state.set_tile(spots[index], MapData.Tile.RUIN)
		spots.remove_at(index)


## A small grove of trees in a clearing some way from the start, on ground settlers can walk
## to. The same map seed gives the same place. None if the map has no room for it.
static func _place_grove(state: GameState, pathfinding: PathfindingService, middle: Vector2i,
		door: Vector2i, doors: Array[Vector2i]) -> void:
	var grove := state.grove.def()
	if grove == null:
		return
	var spots: Array[Vector2i] = []
	for dy in range(-grove.distance_max, grove.distance_max + 1):
		for dx in range(-grove.distance_max, grove.distance_max + 1):
			var centre := middle + Vector2i(dx, dy)
			var distance := Vector2(dx, dy).length()
			if distance >= grove.distance_min and distance <= grove.distance_max \
					and _fits_grove(state, centre):
				spots.append(centre)
	var rng := RandomNumberGenerator.new()
	rng.seed = state.map_settings.map_seed if state.map_settings != null else state.map.width
	while not spots.is_empty():
		var index := rng.randi_range(0, spots.size() - 1)
		var centre := spots[index]
		spots.remove_at(index)
		# The tile beside the middle tree is open in the finished grove.
		var inside := centre + Vector2i.UP
		var trees: Array[Vector2i] = []
		for offset in SacredGrove.SHAPE:
			trees.append(centre + offset)
		if pathfinding.is_walkable(inside) and not pathfinding.find_path(door, inside).is_empty() \
				and _keeps_open(pathfinding, door, doors, trees):
			_grow_grove(state, centre)
			return


static func _fits_grove(state: GameState, centre: Vector2i) -> bool:
	for dy in range(-SacredGrove.HALF_SIZE, SacredGrove.HALF_SIZE + 1):
		for dx in range(-SacredGrove.HALF_SIZE, SacredGrove.HALF_SIZE + 1):
			var cell := centre + Vector2i(dx, dy)
			if not state.is_on_map(cell) or state.building_at(cell) != null:
				return false
			var tile := state.map.get_tile(cell.x, cell.y)
			if tile != MapData.Tile.GRASS and tile != MapData.Tile.TREE:
				return false
	return true


static func _grow_grove(state: GameState, centre: Vector2i) -> void:
	for dy in range(-SacredGrove.HALF_SIZE, SacredGrove.HALF_SIZE + 1):
		for dx in range(-SacredGrove.HALF_SIZE, SacredGrove.HALF_SIZE + 1):
			var offset := Vector2i(dx, dy)
			var tile := MapData.Tile.TREE if SacredGrove.SHAPE.has(offset) else MapData.Tile.GRASS
			state.set_tile(centre + offset, tile)
	var trees: Array[Vector2i] = []
	for offset in SacredGrove.SHAPE:
		trees.append(centre + offset)
	state.grove.plant(trees)


## The broken road from the western edge to near the start; blocked tiles leave gaps.
static func _lay_old_road(state: GameState, middle: Vector2i) -> void:
	var numbers := state.rules.visitors if state.rules != null else null
	if numbers == null or numbers.broken_road == null:
		return
	var area := state.map.rect()
	for x in range(area.position.x, middle.x - numbers.road_end_gap):
		var cell := Vector2i(x, middle.y + numbers.road_row_offset)
		var alone: Array[Vector2i] = [cell]
		if state.is_tile_buildable(cell) and not state.grove.would_disturb(alone):
			state.add_road(numbers.broken_road, cell)


## Adults with no home, men and women alternating so every house can fill with a couple,
## spread out near the pile's entrance so they don't stand on top of each other.
static func spawn_workers(system: WorkerSystem, pathfinding: PathfindingService,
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
