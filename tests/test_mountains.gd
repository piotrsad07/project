extends SceneTree
## Mountains: they block walking, ridge passes are always open, clumps stay away from the
## start and line up across world cells.

var _failed := 0


func _initialize() -> void:
	var defaults: MapSettings = load("res://data/default_map_settings.tres")
	_test_blocks_walking()
	for map_seed in [12345, 1, 2, 3, 4, 5, 6, 7]:
		var settings := defaults.duplicate() as MapSettings
		settings.map_seed = map_seed
		_test_passes_open(settings)
		_test_clumps_keep_clear(settings)
		_test_cells_line_up(settings)
		_test_north_reachable(settings)
	var old := MapSettings.new()
	_check(MapGenerator.generate(old).count(MapData.Tile.MOUNTAIN) == 0, "plain settings make no mountains")
	print("FAILED: %d" % _failed if _failed > 0 else "test_mountains PASSED")
	quit(1 if _failed > 0 else 0)


func _test_blocks_walking() -> void:
	var state := GameState.new(MapData.new(8, 8))
	state.map.set_tile(3, 3, MapData.Tile.MOUNTAIN)
	var paths := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	_check(not paths.is_walkable(Vector2i(3, 3)), "a mountain blocks walking")
	_check(not state.is_tile_buildable(Vector2i(3, 3)), "nothing is built on a mountain")


## Every pass column of the ridge has no mountain anywhere near the ridge line.
func _test_passes_open(settings: MapSettings) -> void:
	var map := MapGenerator.generate(settings)
	var line := int(settings.height / 2.0) - settings.ridge_offset
	var blocked := 0
	for x in map.width:
		if posmod(x, settings.ridge_gap_every) >= settings.ridge_gap_width:
			continue
		for y in range(line - 5, line + 6):
			if map.get_tile(x, y) == MapData.Tile.MOUNTAIN:
				blocked += 1
	_check(blocked == 0, "seed %d: ridge passes are open" % settings.map_seed)


func _test_clumps_keep_clear(settings: MapSettings) -> void:
	var with_clumps := MapGenerator.generate(settings)
	var without := settings.duplicate() as MapSettings
	without.massif_threshold = 1.0
	var plain := MapGenerator.generate(without)
	var middle := Vector2(settings.width, settings.height) / 2.0
	var near := 0
	for y in plain.height:
		for x in plain.width:
			if with_clumps.get_tile(x, y) != plain.get_tile(x, y) \
					and Vector2(x + 0.5, y + 0.5).distance_to(middle) < settings.massif_keep_clear:
				near += 1
	_check(near == 0, "seed %d: no clump near the start" % settings.map_seed)
	_check(with_clumps.count(MapData.Tile.MOUNTAIN) > plain.count(MapData.Tile.MOUNTAIN),
			"seed %d: there are clumps besides the ridge" % settings.map_seed)


## A cell made next to the start cell equals the same area of one wider map.
func _test_cells_line_up(settings: MapSettings) -> void:
	var only_mountains := settings.duplicate() as MapSettings
	only_mountains.lake_count = 0
	only_mountains.river_count = 0
	only_mountains.ridge_count = 0
	var right := only_mountains.duplicate() as MapSettings
	right.world_cell = Vector2i(1, 0)
	var wide := only_mountains.duplicate() as MapSettings
	wide.width = only_mountains.width * 2
	# The wide map's "start" sits elsewhere, so leave the keep-clear circle out of both.
	wide.massif_keep_clear = 0
	right.massif_keep_clear = 0
	var wide_map := MapGenerator.generate(wide)
	var right_map := MapGenerator.generate(right)
	var different := 0
	for y in right_map.height:
		for x in right_map.width:
			var a := right_map.get_tile(x, y) == MapData.Tile.MOUNTAIN
			var b := wide_map.get_tile(x + only_mountains.width, y) == MapData.Tile.MOUNTAIN
			if a != b:
				different += 1
	_check(different == 0, "seed %d: clumps line up across cells" % settings.map_seed)


## From the start you can walk north of the ridge. Trees and stone count as open, because
## workers can clear them.
func _test_north_reachable(settings: MapSettings) -> void:
	var map := MapGenerator.generate(settings)
	var line := int(settings.height / 2.0) - settings.ridge_offset
	var start := Vector2i(int(settings.width / 2.0), int(settings.height / 2.0))
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	var north := false
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if cell.y < line - 6:
			north = true
			break
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + offset
			if seen.has(next) or not map.in_bounds(next.x, next.y):
				continue
			if map.get_tile(next.x, next.y) in [MapData.Tile.MOUNTAIN, MapData.Tile.WATER]:
				continue
			seen[next] = true
			queue.append(next)
	_check(north, "seed %d: the land north of the ridge can be reached" % settings.map_seed)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)
