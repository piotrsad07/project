extends "res://tests/sweep_base.gd"
## Overnight sweep, map generation with the game's default settings over many fixed seeds:
## determinism, valid tiles, no order dependence between world cells, a dry and roomy start,
## and every part of the map reachable once rivers are bridged and trees and stone cleared.

const SEEDS := 40
const MIN_START_TILES := 200
const WALKABLE: Array[MapData.Tile] = [MapData.Tile.GRASS, MapData.Tile.STUMP, MapData.Tile.SAPLING,
		MapData.Tile.FIELD, MapData.Tile.CLAY, MapData.Tile.SAND, MapData.Tile.RUIN]

var _default: MapSettings = load("res://data/default_map_settings.tres")


func _run() -> void:
	test("same_seed_same_map_and_deposits", _determinism)
	test("tiles_are_valid_and_no_void", _valid_tiles)
	test("cell_merge_order_does_not_matter", _merge_order)
	test("shipped_seed_start_area_is_open", _start_open_shipped)
	test("other_seeds_start_area_is_open", _start_open_others)
	test("only_mountains_cut_nothing_off", _reachable)
	test("extreme_settings_finish", _extremes)
	test("names_are_never_empty_or_repeated", _names)


func _settings(seed_value: int) -> MapSettings:
	var settings := _default.duplicate() as MapSettings
	settings.map_seed = seed_value
	return settings


func _determinism() -> void:
	for seed_value in SEEDS:
		var settings := _settings(seed_value)
		check(MapGenerator.generate(settings).equals(MapGenerator.generate(settings)), "map differs, seed %d" % seed_value)
		var area := Rect2i(0, 0, settings.width, settings.height)
		check(MapGenerator.deposit_cells(settings, area) == MapGenerator.deposit_cells(settings, area), "deposits differ, seed %d" % seed_value)


func _valid_tiles() -> void:
	for seed_value in SEEDS:
		var map := MapGenerator.generate(_settings(seed_value))
		var counted := 0
		for tile in MapData.Tile.values():
			counted += map.count(tile)
		check(counted == map.width * map.height, "unknown tile, seed %d" % seed_value)
		check(map.count(MapData.Tile.VOID) == 0, "void tile, seed %d" % seed_value)


func _merge_order() -> void:
	for seed_value in 10:
		var settings := _settings(seed_value)
		var a := MapGenerator.generate_world(settings, [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1)])
		var b := MapGenerator.generate_world(settings, [Vector2i.ZERO, Vector2i(0, -1), Vector2i(-1, 0)])
		check(a.equals(b), "order changes the map, seed %d" % seed_value)
		var alone := MapGenerator.generate(settings)
		for y in alone.height:
			for x in alone.width:
				if a.get_tile(x, y) != alone.get_tile(x, y):
					check(false, "start cell changed after merging, seed %d tile %d,%d" % [seed_value, x, y])
					return


## Tiles connected (4 ways) to `from`, passing only tiles not in `blocked`.
func _flood(map: MapData, from: Vector2i, blocked: Array) -> Dictionary:
	var seen := {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if not seen.has(next) and map.in_bounds(next.x, next.y) and not map.get_tile(next.x, next.y) in blocked:
				seen[next] = true
				queue.append(next)
	return seen


func _walkable_near(map: MapData, centre: Vector2i) -> Vector2i:
	for radius in 10:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var cell := centre + Vector2i(dx, dy)
				if map.get_tile(cell.x, cell.y) in WALKABLE:
					return cell
	return Vector2i(-1, -1)


## How many walkable tiles a settler at the middle of the map can walk around in.
func _start_size(seed_value: int) -> int:
	var blocked: Array = MapData.Tile.values().filter(func(t: int) -> bool: return not t in WALKABLE)
	var map := MapGenerator.generate(_settings(seed_value))
	var start := _walkable_near(map, Vector2i(int(map.width / 2.0), int(map.height / 2.0)))
	return 0 if start == Vector2i(-1, -1) else _flood(map, start, blocked).size()


func _start_open_shipped() -> void:
	var size := _start_size(_default.map_seed)
	print("  seed %d: %d walkable tiles from the middle" % [_default.map_seed, size])
	check(size >= MIN_START_TILES, "boxed-in start: %d tiles" % size)


func _start_open_others() -> void:
	var boxed: Array[String] = []
	for seed_value in SEEDS:
		var size := _start_size(seed_value)
		if size < MIN_START_TILES:
			boxed.append("seed %d: %d" % [seed_value, size])
	expect(boxed.is_empty(), "at least %d walkable tiles from the middle for seeds 0-%d" % [MIN_START_TILES, SEEDS - 1],
			"%d boxed in (%s)" % [boxed.size(), ", ".join(boxed)])


func _reachable() -> void:
	for seed_value in SEEDS:
		var map := MapGenerator.generate(_settings(seed_value))
		var start := _walkable_near(map, Vector2i(int(map.width / 2.0), int(map.height / 2.0)))
		var reached := _flood(map, start, [MapData.Tile.MOUNTAIN]).size()
		var open := map.width * map.height - map.count(MapData.Tile.MOUNTAIN)
		check(reached == open, "seed %d: %d of %d non-mountain tiles reachable" % [seed_value, reached, open])


func _extremes() -> void:
	var settings := _settings(1)
	settings.width = 24
	settings.height = 24
	settings.lake_count = 20
	settings.lake_radius_min = 20
	settings.lake_radius_max = 1
	settings.lake_keep_clear = 64
	settings.tree_density = 1.0
	settings.bush_density = 1.0
	var map := MapGenerator.generate(settings)
	check(map != null and map.width == 24 and map.height == 24, "no map")


func _names() -> void:
	var list := NameListDef.new()
	list.names = PackedStringArray(["Ann", "Bob"])
	var pool := NamePool.new()
	pool.rng.seed = 1
	var given := {}
	for i in 60:
		var name_text := pool.next(list)
		check(not name_text.is_empty() and not given.has(name_text), "bad or repeated name '%s'" % name_text)
		given[name_text] = true
	check(not NamePool.new().next(null).is_empty(), "no fallback name")
