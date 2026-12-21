extends SceneTree
## Checks that map generation is repeatable, and the lakes: none when lake_count is 0, solid
## WATER that only replaces the flooded tiles, a dry start area, and old saves stay lake-free.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_map_generator.gd

var _failures: int = 0


func _initialize() -> void:
	_test_same_seed_gives_same_map()
	_test_different_seed_gives_different_map()
	_test_map_has_trees_and_stone()
	_test_no_lakes_by_default()
	_test_lakes_only_flood_their_tiles()
	_test_lakes_keep_the_start_dry()
	_test_lakes_are_repeatable()
	_test_water_is_solid()
	_test_old_save_settings_have_no_lakes()
	_test_default_map_has_lakes()
	_test_cell_zero_is_the_default_cell()
	_test_neighbour_cells_continue_each_other()
	_test_lakes_cross_the_border()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_same_seed_gives_same_map() -> void:
	var settings := _settings(42)
	_check(MapGenerator.generate(settings).equals(MapGenerator.generate(settings)),
		"same seed gives same map")


func _test_different_seed_gives_different_map() -> void:
	var a := MapGenerator.generate(_settings(42))
	var b := MapGenerator.generate(_settings(43))
	_check(not a.equals(b), "different seed gives different map")


func _test_map_has_trees_and_stone() -> void:
	var map := MapGenerator.generate(load("res://data/default_map_settings.tres") as MapSettings)
	var trees := map.count(MapData.Tile.TREE)
	var stones := map.count(MapData.Tile.STONE)
	print("  default map: %dx%d, %d trees, %d stone, %d grass" % [
		map.width, map.height, trees, stones, map.count(MapData.Tile.GRASS)])
	_check(trees > 0 and stones > 0, "default map has trees and stone")


func _test_no_lakes_by_default() -> void:
	var map := MapGenerator.generate(_settings(7))
	_check(map.count(MapData.Tile.WATER) == 0, "lake_count 0 (the script default) makes no water")


func _lake_settings(map_seed: int) -> MapSettings:
	var settings := _settings(map_seed)
	settings.lake_count = 4
	return settings


func _test_lakes_only_flood_their_tiles() -> void:
	var dry := MapGenerator.generate(_settings(21))
	var wet := MapGenerator.generate(_lake_settings(21))
	var others_same := true
	for y in dry.height:
		for x in dry.width:
			if wet.get_tile(x, y) != MapData.Tile.WATER and wet.get_tile(x, y) != dry.get_tile(x, y):
				others_same = false
	print("  lake map: %d water tiles" % wet.count(MapData.Tile.WATER))
	_check(wet.count(MapData.Tile.WATER) > 0, "lake_count 4 makes water")
	_check(others_same, "every tile that isn't water is the same as on the map without lakes")


func _test_lakes_keep_the_start_dry() -> void:
	for map_seed in [1, 2, 3, 99, 12345]:
		var settings := _lake_settings(map_seed)
		settings.lake_count = 12
		var map := MapGenerator.generate(settings)
		var middle := Vector2(map.width, map.height) / 2.0
		var wet_middle := false
		for y in map.height:
			for x in map.width:
				if map.get_tile(x, y) == MapData.Tile.WATER and Vector2(x + 0.5, y + 0.5).distance_to(middle) < settings.lake_keep_clear:
					wet_middle = true
		_check(not wet_middle, "seed %d: no water within lake_keep_clear of the middle" % map_seed)


func _test_lakes_are_repeatable() -> void:
	var a := MapGenerator.generate(_lake_settings(5))
	var b := MapGenerator.generate(_lake_settings(5))
	_check(a.equals(b), "same seed, same lakes")


func _test_water_is_solid() -> void:
	var map := MapGenerator.generate(_lake_settings(21))
	var state := GameState.new(map)
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres") as TerrainCatalog)
	var water_walkable := false
	for y in map.height:
		for x in map.width:
			if map.get_tile(x, y) == MapData.Tile.WATER and service.is_walkable(Vector2i(x, y)):
				water_walkable = true
	_check(not water_walkable, "workers can't walk on lake tiles")


func _test_old_save_settings_have_no_lakes() -> void:
	var old := SaveWorldSerializer.read_settings({"settings": {"map_seed": 12345, "width": 64, "height": 64}})
	_check(old != null and old.lake_count == 0, "a save from before lakes (no lake settings) loads with no lakes, so its map is unchanged")


func _test_default_map_has_lakes() -> void:
	var settings := load("res://data/default_map_settings.tres") as MapSettings
	var map := MapGenerator.generate(settings)
	_check(settings.lake_count > 0 and map.count(MapData.Tile.WATER) > 0, "the default map has lakes (lake_count %d)" % settings.lake_count)


func _test_cell_zero_is_the_default_cell() -> void:
	var plain := _settings(8)
	var explicit := _settings(8)
	explicit.world_cell = Vector2i.ZERO
	_check(MapGenerator.generate(plain).equals(MapGenerator.generate(explicit)), "world_cell 0,0 is the default map")
	var next := _settings(8)
	next.world_cell = Vector2i(1, 0)
	_check(not MapGenerator.generate(plain).equals(MapGenerator.generate(next)), "cell 1,0 is a different map from cell 0,0")


## Two neighbouring cells together must equal one map twice as wide: same forests, stone and bush
## clusters right across the border (lakes are left out: they keep their own cell middles dry).
func _test_neighbour_cells_continue_each_other() -> void:
	for map_seed in [3, 77, 12345]:
		var wide := _settings(map_seed)
		wide.width = 128
		var left := _settings(map_seed)
		var right := _settings(map_seed)
		right.world_cell = Vector2i(1, 0)
		# The wide map's cells are 128 wide, so reuse cell sizes of 64 by generating it as one cell.
		var wide_map := MapGenerator.generate(wide)
		var left_map := MapGenerator.generate(left)
		var right_map := MapGenerator.generate(right)
		var same := true
		for y in 64:
			for x in 64:
				if left_map.get_tile(x, y) != wide_map.get_tile(x, y) or right_map.get_tile(x, y) != wide_map.get_tile(x + 64, y):
					same = false
		_check(same, "seed %d: cells 0,0 and 1,0 together equal one map twice as wide" % map_seed)
		_check(wide_map.count(MapData.Tile.BERRY_BUSH) > 0, "seed %d: the map has bushes to compare" % map_seed)


func _test_lakes_cross_the_border() -> void:
	var joined := 0
	for map_seed in [1, 2, 3, 4, 5, 6]:
		var left := _lake_settings(map_seed)
		left.lake_count = 20
		var right := left.duplicate() as MapSettings
		right.world_cell = Vector2i(1, 0)
		var a := MapGenerator.generate(left)
		var b := MapGenerator.generate(right)
		for y in left.height:
			if a.get_tile(left.width - 1, y) == MapData.Tile.WATER and b.get_tile(0, y) == MapData.Tile.WATER:
				joined += 1
	_check(joined > 0, "a lake continues across the border into the next cell (%d joined rows)" % joined)


func _settings(map_seed: int) -> MapSettings:
	var settings := MapSettings.new()
	settings.map_seed = map_seed
	return settings


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
