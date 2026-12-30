class_name MapGenerator
extends RefCounted
## Turns MapSettings into MapData. Everything is worked out from the seed and the tile's
## position in the whole world (cell * map size + tile), so two neighbouring world cells
## continue each other: the same forests, stone, bush clusters and lakes cross the border.
## The same settings always give the same map.


## Raise this whenever a change makes the same settings give a different map (saves store only the
## differences from the generated map).
## 2: trees, bushes and lakes depend on the world position (world cells), not on drawing order.
## 3: clay and sand patches on grass.
## 4: deep deposits (coal) under the map (saves made before it are refused).
## 5: mountain clumps, and ridge passes are always cleared.
## 6: tiles sealed inside mountains are filled, and a boxed-in start is opened.
## 7: winding rivers that differ from cell to cell, west-east rivers, and fords.
const GENERATOR_VERSION: int = 7

## Tiles cleared on each side of the ridge's middle line inside a pass.
const PASS_REACH: int = 4
## No mountain clump starts this close to the ridge, so clumps never wall off a pass.
const MASSIF_RIDGE_GAP: int = 8
## A piece of land cut off inside a cell is kept only if it reaches the cell's edge (so it may go
## on in the next cell) and has at least this many tiles.
const MIN_CUT_OFF_TILES: int = 16
## What a settler can walk on in a freshly made map.
const OPEN_GROUND: Array[MapData.Tile] = [MapData.Tile.GRASS, MapData.Tile.CLAY, MapData.Tile.SAND]
## What may be cleared to grass to open a boxed-in start.
const CLEARABLE: Array[MapData.Tile] = [MapData.Tile.TREE, MapData.Tile.BERRY_BUSH,
		MapData.Tile.STONE, MapData.Tile.RUIN]
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


## What the generator needs while it works out tiles: the settings, the two noises and one
## random number generator that is reseeded for every roll (see _roll).
class Ctx extends RefCounted:
	var settings: MapSettings
	var forest: FastNoiseLite
	var stone: FastNoiseLite
	var clay: FastNoiseLite
	var sand: FastNoiseLite
	var rng := RandomNumberGenerator.new()


static func generate(settings: MapSettings) -> MapData:
	var ctx := Ctx.new()
	ctx.settings = settings
	ctx.forest = _make_noise(settings.map_seed, settings.forest_frequency)
	# A different seed for stone so stone patches don't line up with forests.
	ctx.stone = _make_noise(settings.map_seed + 1, settings.stone_frequency)
	ctx.clay = _make_noise(settings.map_seed + 4, settings.clay_frequency)
	ctx.sand = _make_noise(settings.map_seed + 5, settings.sand_frequency)
	var map := MapData.new(settings.width, settings.height)
	var origin := world_origin(settings)
	for y in settings.height:
		for x in settings.width:
			map.set_tile(x, y, _base_tile(ctx, origin.x + x, origin.y + y))
	_place_bushes(map, ctx, origin)
	_place_ground_deposits(map, ctx, origin)
	_place_lakes(map, ctx, origin)
	_place_massifs(map, ctx, origin)
	_place_ridge(map, ctx, origin)
	_place_river(map, ctx, origin)
	_seal_pockets(map)
	_place_ruins(map, ctx, origin)
	if settings.world_cell == WorldMap.START_CELL:
		_open_start(map, settings)
	return map


## The tiles of `area` (world tile positions) that hold a deep deposit. Worked out from the seed and
## the world position only, so the deposits of neighbouring world cells line up.
static func deposit_cells(settings: MapSettings, area: Rect2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if settings.deep_deposit == null:
		return result
	var noise := _make_noise(settings.map_seed + 6, settings.deposit_frequency)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if noise.get_noise_2d(x, y) > settings.deposit_threshold:
				result.append(Vector2i(x, y))
	return result


## Adds the tiles of a world cell to `map` (it grows to hold them, nothing already on it moves).
## `settings` are the start cell's settings; the cell's tiles are what generate() makes for it.
static func add_cell(map: MapData, settings: MapSettings, cell: Vector2i) -> void:
	var cell_settings := settings.duplicate() as MapSettings
	cell_settings.world_cell = cell
	var area := Rect2i(world_origin(cell_settings), Vector2i(settings.width, settings.height))
	map.grow_to_include(area)
	map.paste(generate(cell_settings), area.position)


## The map of a settlement that owns these world cells: the start cell plus every other one.
static func generate_world(settings: MapSettings, cells: Array[Vector2i]) -> MapData:
	var map := generate(settings)
	for cell in cells:
		if cell != settings.world_cell:
			add_cell(map, settings, cell)
	return map


## Only the water of generate(settings): lakes, the river and the cleared ridge passes. Used
## for ground heights, which must be flat beside water. Top-left is 0, 0.
static func water_map(settings: MapSettings) -> MapData:
	var ctx := Ctx.new()
	ctx.settings = settings
	var map := MapData.new(settings.width, settings.height)
	var origin := world_origin(settings)
	_place_lakes(map, ctx, origin)
	_place_ridge(map, ctx, origin)
	_place_river(map, ctx, origin)
	return map


## World position (in tiles) of the top-left tile of the settings' world cell.
static func world_origin(settings: MapSettings) -> Vector2i:
	return settings.world_cell * Vector2i(settings.width, settings.height)


## What the land is before bushes and lakes: STONE, TREE or GRASS at one world position.
static func _base_tile(ctx: Ctx, wx: int, wy: int) -> MapData.Tile:
	var settings := ctx.settings
	if ctx.stone.get_noise_2d(wx, wy) > settings.stone_threshold:
		return MapData.Tile.STONE
	if ctx.forest.get_noise_2d(wx, wy) > settings.forest_threshold \
			and _roll(ctx, 0, wx, wy) < settings.tree_density:
		return MapData.Tile.TREE
	return MapData.Tile.GRASS


## A repeatable number from 0 to 1 for (kind, world position): the same input always gives
## the same number, whatever order the tiles are visited in or which cell is being made.
static func _roll(ctx: Ctx, kind: int, wx: int, wy: int) -> float:
	ctx.rng.seed = _mix(ctx.settings.map_seed, kind, wx, wy)
	return ctx.rng.randf()


static func _mix(map_seed: int, kind: int, wx: int, wy: int) -> int:
	return (map_seed * 1000003) ^ (kind * 83492791) ^ (wx * 73856093) ^ (wy * 19349663)


## Clay and sand patches on plain grass (after trees, stone and bushes, so none of those move).
## Worked out from the world position only, so patches continue across world cells.
static func _place_ground_deposits(map: MapData, ctx: Ctx, origin: Vector2i) -> void:
	for y in map.height:
		for x in map.width:
			if map.get_tile(x, y) != MapData.Tile.GRASS:
				continue
			var wx := origin.x + x
			var wy := origin.y + y
			if ctx.clay.get_noise_2d(wx, wy) > ctx.settings.clay_threshold:
				map.set_tile(x, y, MapData.Tile.CLAY)
			elif ctx.sand.get_noise_2d(wx, wy) > ctx.settings.sand_threshold:
				map.set_tile(x, y, MapData.Tile.SAND)


## Small berry bush clusters on grass near forest edges. A tile gets a bush if it is a cluster
## start, or lies within the cluster radius of a start and wins its own roll. Starts are found
## from world positions, so a cluster can reach across the border into the next cell.
static func _place_bushes(map: MapData, ctx: Ctx, origin: Vector2i) -> void:
	var settings := ctx.settings
	if settings.bush_density <= 0.0:
		return
	var radius := settings.bush_cluster_radius
	for y in map.height:
		for x in map.width:
			var wx := origin.x + x
			var wy := origin.y + y
			if map.get_tile(x, y) != MapData.Tile.GRASS:
				continue
			if _is_bush_start(ctx, wx, wy) or _in_cluster(ctx, wx, wy, radius):
				map.set_tile(x, y, MapData.Tile.BERRY_BUSH)


## True if some cluster start within `radius` tiles gives this (grass) tile a bush.
static func _in_cluster(ctx: Ctx, wx: int, wy: int, radius: int) -> bool:
	var size := radius * 2 + 1
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if (dx != 0 or dy != 0) and _is_bush_start(ctx, wx + dx, wy + dy):
				# One roll per (offset from the start, tile), so a cluster is the same from any cell.
				var kind := 2 + (dx + radius) * size + (dy + radius)
				if _roll(ctx, kind, wx, wy) < ctx.settings.bush_fill_chance:
					return true
	return false


## A cluster starts on a grass tile near a tree, with chance `bush_density`.
static func _is_bush_start(ctx: Ctx, wx: int, wy: int) -> bool:
	if _roll(ctx, 1, wx, wy) >= ctx.settings.bush_density:
		return false
	if _base_tile(ctx, wx, wy) != MapData.Tile.GRASS:
		return false
	var distance := ctx.settings.bush_edge_distance
	for dy in range(-distance, distance + 1):
		for dx in range(-distance, distance + 1):
			if _base_tile(ctx, wx + dx, wy + dy) == MapData.Tile.TREE:
				return true
	return false


## Round-ish WATER lakes, placed last. Every world cell has its own lakes (worked out from
## the seed and the cell), so a lake from a neighbouring cell can flood into this one.
## Lakes stay `lake_keep_clear` tiles away from the middle of their cell (the start area).
static func _place_lakes(map: MapData, ctx: Ctx, origin: Vector2i) -> void:
	var settings := ctx.settings
	if settings.lake_count <= 0:
		return
	var shore := _make_noise(settings.map_seed + 3, 0.25)
	var largest := maxi(settings.lake_radius_min, settings.lake_radius_max)
	var reach := ceili(largest * (1.0 + settings.lake_shore_roughness) / float(mini(settings.width, settings.height)))
	for cy in range(-reach, reach + 1):
		for cx in range(-reach, reach + 1):
			for lake in _lakes_of_cell(settings, settings.world_cell + Vector2i(cx, cy)):
				var centre: Vector2 = lake["centre"]
				var radius: float = lake["radius"]
				_flood(map, settings, shore, origin, centre, radius)


## The lakes of one world cell: [{"centre": world position (Vector2), "radius": float}, ...].
static func _lakes_of_cell(settings: MapSettings, cell: Vector2i) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = _mix(settings.map_seed + 3, 99, cell.x, cell.y)
	var size := Vector2(settings.width, settings.height)
	var first := Vector2(cell * Vector2i(settings.width, settings.height))
	var middle := first + size / 2.0
	var smallest := mini(settings.lake_radius_min, settings.lake_radius_max)
	var largest := maxi(settings.lake_radius_min, settings.lake_radius_max)
	var lakes: Array = []
	for _lake in settings.lake_count:
		var radius := float(rng.randi_range(smallest, largest))
		var reach := radius * (1.0 + settings.lake_shore_roughness)
		for _attempt in 20:
			var centre := first + Vector2(rng.randf_range(0.0, size.x), rng.randf_range(0.0, size.y))
			if centre.distance_to(middle) >= settings.lake_keep_clear + reach:
				lakes.append({"centre": centre, "radius": radius})
				break
	return lakes


## Turns the tiles of this map within `radius` of the world position `centre` (made uneven by
## the shore noise) into WATER, except inside the keep-clear circle around the middle of the map.
static func _flood(map: MapData, settings: MapSettings, shore: FastNoiseLite, origin: Vector2i,
		centre: Vector2, radius: float) -> void:
	var middle := Vector2(origin) + Vector2(map.width, map.height) / 2.0
	var reach := ceili(radius * (1.0 + settings.lake_shore_roughness))
	for dy in range(-reach, reach + 1):
		for dx in range(-reach, reach + 1):
			var wx := floori(centre.x) + dx
			var wy := floori(centre.y) + dy
			var x := wx - origin.x
			var y := wy - origin.y
			if not map.in_bounds(x, y):
				continue
			var spot := Vector2(wx + 0.5, wy + 0.5)
			if spot.distance_to(middle) < settings.lake_keep_clear:
				continue
			var edge := radius * (1.0 + settings.lake_shore_roughness * shore.get_noise_2d(wx, wy))
			if spot.distance_to(centre) <= edge:
				map.set_tile(x, y, MapData.Tile.WATER)


## Clumps of mountain away from the start and the ridge. World positions only, so they continue
## into neighbouring cells. Water stays water.
static func _place_massifs(map: MapData, ctx: Ctx, origin: Vector2i) -> void:
	var settings := ctx.settings
	if settings.massif_threshold >= 1.0:
		return
	var noise := _make_noise(settings.map_seed + 9, settings.massif_frequency)
	var start := Vector2(settings.width, settings.height) / 2.0
	for y in map.height:
		for x in map.width:
			var spot := Vector2i(origin.x + x, origin.y + y)
			if map.get_tile(x, y) == MapData.Tile.WATER \
					or noise.get_noise_2d(spot.x, spot.y) <= settings.massif_threshold \
					or (Vector2(spot) + Vector2(0.5, 0.5)).distance_to(start) < settings.massif_keep_clear \
					or _near_ridge(settings, spot.y):
				continue
			map.set_tile(x, y, MapData.Tile.MOUNTAIN)


static func _near_ridge(settings: MapSettings, wy: int) -> bool:
	return settings.ridge_count > 0 and absi(wy - _ridge_middle(settings)) <= MASSIF_RIDGE_GAP


static func _ridge_middle(settings: MapSettings) -> int:
	return int(settings.height / 2.0) - settings.ridge_offset


## A ridge three tiles thick across every start-row cell, with a pass every so often. A pass is
## cleared to grass on both sides too, so forest, stone or a lake can't close it.
## World positions only, so it continues into neighbouring cells.
static func _place_ridge(map: MapData, ctx: Ctx, origin: Vector2i) -> void:
	var settings := ctx.settings
	if settings.ridge_count <= 0:
		return
	var wobble := _make_noise(settings.map_seed + 7, 0.05)
	for x in map.width:
		var wx := origin.x + x
		var is_pass := posmod(wx, settings.ridge_gap_every) < settings.ridge_gap_width
		var centre := _ridge_middle(settings) + roundi(wobble.get_noise_1d(wx) * 3.0)
		var reach := PASS_REACH if is_pass else 1
		for wy in range(centre - reach, centre + reach + 1):
			if map.in_bounds(x, wy - origin.y):
				map.set_tile(x, wy - origin.y, MapData.Tile.GRASS if is_pass else MapData.Tile.MOUNTAIN)


## Fills small or fully enclosed pieces of land that mountains cut off from the rest of the cell.
## Only the cell's own tiles are looked at, so neighbouring cells still fit together.
static func _seal_pockets(map: MapData) -> void:
	var is_land := func(tile: MapData.Tile) -> bool: return tile != MapData.Tile.MOUNTAIN
	var seen := {}
	var pieces: Array[Dictionary] = []
	var largest := {}
	for y in map.height:
		for x in map.width:
			var cell := Vector2i(x, y)
			if seen.has(cell) or map.get_tile(x, y) == MapData.Tile.MOUNTAIN:
				continue
			var start: Array[Vector2i] = [cell]
			var piece := _flood_land(map, start, is_land)
			seen.merge(piece)
			pieces.append(piece)
			if piece.size() > largest.size():
				largest = piece
	for piece in pieces:
		if not is_same(piece, largest) and not (piece.size() >= MIN_CUT_OFF_TILES and _reaches_edge(map, piece)):
			_fill_with_mountain(map, piece)


static func _reaches_edge(map: MapData, piece: Dictionary) -> bool:
	return piece.keys().any(func(cell: Vector2i) -> bool:
		return cell.x == 0 or cell.y == 0 or cell.x == map.width - 1 or cell.y == map.height - 1)


## Water stays water: water_map() must agree with this map about it.
static func _fill_with_mountain(map: MapData, piece: Dictionary) -> void:
	for cell: Vector2i in piece:
		if map.get_tile(cell.x, cell.y) != MapData.Tile.WATER:
			map.set_tile(cell.x, cell.y, MapData.Tile.MOUNTAIN)


## If settlers at the middle could walk to fewer than `start_min_open_tiles` tiles, clears
## trees, bushes, stone and ruins in a growing circle there until they can.
static func _open_start(map: MapData, settings: MapSettings) -> void:
	var middle := Vector2i(int(map.width / 2.0), int(map.height / 2.0))
	for radius in range(1, maxi(map.width, map.height)):
		if _open_area(map, middle) >= settings.start_min_open_tiles:
			return
		_clear_circle(map, middle, radius)


## How many tiles can be walked to from the open tile nearest `middle`.
static func _open_area(map: MapData, middle: Vector2i) -> int:
	var is_open := func(tile: MapData.Tile) -> bool: return OPEN_GROUND.has(tile)
	for radius in 10:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var cell := middle + Vector2i(dx, dy)
				if map.in_bounds(cell.x, cell.y) and OPEN_GROUND.has(map.get_tile(cell.x, cell.y)):
					var start: Array[Vector2i] = [cell]
					return _flood_land(map, start, is_open).size()
	return 0


static func _clear_circle(map: MapData, middle: Vector2i, radius: int) -> void:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var cell := middle + Vector2i(dx, dy)
			if dx * dx + dy * dy <= radius * radius and map.in_bounds(cell.x, cell.y) \
					and CLEARABLE.has(map.get_tile(cell.x, cell.y)):
				map.set_tile(cell.x, cell.y, MapData.Tile.GRASS)


## The cells joined (4 ways) to any of `from`, passing only tiles `passes` accepts.
static func _flood_land(map: MapData, from: Array[Vector2i], passes: Callable) -> Dictionary:
	var seen := {}
	for cell in from:
		seen[cell] = true
	var queue := from.duplicate()
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side in SIDES:
			var next: Vector2i = cell + side
			if not seen.has(next) and map.in_bounds(next.x, next.y) and passes.call(map.get_tile(next.x, next.y)):
				seen[next] = true
				queue.append(next)
	return seen


## Rivers two tiles wide, with a ford every so often: the home river east of the start, one far to
## each side, and side streams that run into the home river. Away from the start row they wander,
## so nothing lines up with the world cells. World positions only, so they continue across cells.
static func _place_river(map: MapData, ctx: Ctx, origin: Vector2i) -> void:
	var settings := ctx.settings
	if settings.river_count <= 0:
		return
	var bends := _make_noise(settings.map_seed + 8, 0.03)
	var wander := _make_noise(settings.map_seed + 10, 0.006)
	for line: int in [0, -1, 1]:
		var last := _river_x(settings, bends, wander, line, origin.y - 1)
		for wy in range(origin.y, origin.y + map.height):
			var x := _river_x(settings, bends, wander, line, wy)
			# Fill the step from the row above, so a slanting river has no gaps.
			for wx in range(mini(last, x), maxi(last, x) + 2):
				_river_tile(map, settings, origin, Vector2i(wx, wy), wy)
			last = x
	for stream in settings.tributary_count:
		_place_tributary(map, ctx, origin, bends, wander, stream)


## The west bank of a north to south river in one row. Line 0 is the home river, which keeps
## close to its place in the start row; -1 and 1 run far to the west and east.
static func _river_x(settings: MapSettings, bends: FastNoiseLite, wander: FastNoiseLite,
		line: int, wy: int) -> int:
	var x := int(settings.width / 2.0) + settings.river_offset + line * settings.river_spacing
	var free := 1.0
	if line == 0:
		free = clampf((absf(wy - settings.height / 2.0) - settings.height / 2.0) / settings.height, 0.0, 1.0)
	return x + roundi(bends.get_noise_2d(line * 1000.0, wy) * settings.river_meander
			+ wander.get_noise_2d(line * 1000.0, wy) * settings.river_wander * free)


## A side stream: it leaves the home river north or south of the start and runs off at a slant,
## away from the start row. The first two go north, the next two south, and so on.
static func _place_tributary(map: MapData, ctx: Ctx, origin: Vector2i, bends: FastNoiseLite,
		wander: FastNoiseLite, stream: int) -> void:
	var settings := ctx.settings
	@warning_ignore("integer_division")
	var away := -1 if (stream / 2) % 2 == 0 else 1
	var side := -1 if stream % 2 == 0 else 1
	@warning_ignore("integer_division")
	var rows := 1 + stream / 4 + stream % 2
	var join_y := int(settings.height / 2.0) + away * roundi((rows + _roll(ctx, 2000, stream, 0) * 0.5) * settings.height)
	var join_x := _river_x(settings, bends, wander, 0, join_y)
	var slant := 0.3 + _roll(ctx, 2001, stream, 0) * 0.6
	var start := bends.get_noise_2d(stream * 500.0 + 3000.0, 0.0)
	var last := join_y
	for along in settings.width * 4:
		var bend := (bends.get_noise_2d(stream * 500.0 + 3000.0, along) - start) * settings.river_meander * 2.0
		var y := join_y + roundi(away * slant * along + bend)
		for wy in range(mini(last, y), maxi(last, y) + 2):
			_river_tile(map, settings, origin, Vector2i(join_x + side * along, wy), along)
		last = y


## One river tile at a world position; `along` is how far down the river it is (places fords).
static func _river_tile(map: MapData, settings: MapSettings, origin: Vector2i, spot: Vector2i, along: int) -> void:
	var local := spot - origin
	if not map.in_bounds(local.x, local.y):
		return
	# A ford never turns part of a lake into a causeway.
	var ford := posmod(along, settings.ford_every) < settings.ford_width
	if ford and map.get_tile(local.x, local.y) == MapData.Tile.WATER:
		return
	map.set_tile(local.x, local.y, MapData.Tile.FORD if ford else MapData.Tile.WATER)


## The land as the world map draws it: forest, stone, lakes, mountains and rivers of one world
## cell, without the small things generate() also places. Top-left is 0, 0.
static func preview(settings: MapSettings) -> MapData:
	var ctx := Ctx.new()
	ctx.settings = settings
	ctx.forest = _make_noise(settings.map_seed, settings.forest_frequency)
	ctx.stone = _make_noise(settings.map_seed + 1, settings.stone_frequency)
	var map := MapData.new(settings.width, settings.height)
	var origin := world_origin(settings)
	for y in settings.height:
		for x in settings.width:
			map.set_tile(x, y, _base_tile(ctx, origin.x + x, origin.y + y))
	_place_lakes(map, ctx, origin)
	_place_massifs(map, ctx, origin)
	_place_ridge(map, ctx, origin)
	_place_river(map, ctx, origin)
	return map


static func _place_ruins(map: MapData, ctx: Ctx, origin: Vector2i) -> void:
	if ctx.settings.ruin_density <= 0.0:
		return
	for y in map.height:
		for x in map.width:
			if map.get_tile(x, y) == MapData.Tile.GRASS \
					and _roll(ctx, 1000, origin.x + x, origin.y + y) < ctx.settings.ruin_density:
				map.set_tile(x, y, MapData.Tile.RUIN)


static func _make_noise(noise_seed: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = noise_seed
	noise.frequency = frequency
	return noise
