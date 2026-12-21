extends SceneTree
## Hills and dips: flat without the setting, flat at the start and by water, gentle, the same
## from any world cell, they slow walking a little and never block it.

var _failed := 0


func _initialize() -> void:
	var defaults: MapSettings = load("res://data/default_map_settings.tres")
	_check(TerrainHeight.new(MapSettings.new()).corner_height(Vector2i(5, 5)) == 0.0, "plain settings are flat")
	var heights := TerrainHeight.new(defaults)
	var start := Vector2i(int(defaults.width / 2.0), int(defaults.height / 2.0))
	var flat := true
	for y in range(-8, 9):
		for x in range(-8, 9):
			flat = flat and heights.corner_height(start + Vector2i(x, y)) == 0.0
	_check(flat, "flat around the start")
	_test_shape(defaults, heights)
	_test_water_is_level(defaults, heights)
	_test_slopes_slow(defaults, heights)
	_check(is_equal_approx(TerrainHeight.new(defaults).corner_height(Vector2i(70, -3)), heights.corner_height(Vector2i(70, -3))),
			"the same place always has the same height, also outside the start cell")
	var saved := SaveWorldSerializer.read_settings({"settings": {"hill_height": 1.8, "hill_flat_radius": 14}})
	_check(saved.hill_height == 1.8 and saved.hill_flat_radius == 14, "hill settings are saved")
	print("FAILED: %d" % _failed if _failed > 0 else "test_hills PASSED")
	quit(1 if _failed > 0 else 0)


func _test_shape(settings: MapSettings, heights: TerrainHeight) -> void:
	var low := 0.0
	var high := 0.0
	var steepest := 0.0
	for y in settings.height:
		for x in settings.width:
			low = minf(low, heights.corner_height(Vector2i(x, y)))
			high = maxf(high, heights.corner_height(Vector2i(x, y)))
			steepest = maxf(steepest, heights.steepness(Vector2i(x, y)))
	print("  heights %.2f to %.2f m, steepest tile %.2f m" % [low, high, steepest])
	_check(high > 0.3 and low < -0.3, "there are hills and dips")
	_check(steepest < 0.75, "no tile is steep")


func _test_water_is_level(settings: MapSettings, heights: TerrainHeight) -> void:
	var map := MapGenerator.generate(settings)
	var water := MapGenerator.water_map(settings)
	var mismatched := 0
	var raised := 0
	for y in map.height:
		for x in map.width:
			if map.get_tile(x, y) != MapData.Tile.WATER:
				continue
			if water.get_tile(x, y) != MapData.Tile.WATER:
				mismatched += 1
			if heights.steepness(Vector2i(x, y)) != 0.0 or heights.corner_height(Vector2i(x, y)) != 0.0:
				raised += 1
	_check(mismatched == 0, "water_map has all the water of the map")
	_check(raised == 0, "water is level")


func _test_slopes_slow(settings: MapSettings, heights: TerrainHeight) -> void:
	var state := GameState.new(MapData.new(settings.width, settings.height))
	var paths := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var steep := Vector2i.ZERO
	for y in settings.height:
		for x in settings.width:
			if heights.steepness(Vector2i(x, y)) > heights.steepness(steep):
				steep = Vector2i(x, y)
	paths.set_slopes(heights, settings.hill_slowdown)
	var speed := paths.speed_factor(steep)
	_check(speed < 1.0 and speed > 0.6, "a slope is a little slower (%.2f)" % speed)
	_check(paths.is_walkable(steep), "slopes don't block")
	_check(is_equal_approx(paths.get_cost(steep), 1.0 / speed), "route cost matches speed")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)
