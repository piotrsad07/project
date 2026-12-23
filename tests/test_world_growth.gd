extends SceneTree
## Checks that the map grows when a world cell is merged (rules only, plus MapView drawing):
## MapData grows without moving anything (negative coordinates too), the new tiles are the
## generator's tiles for that cell, unowned cells are solid void, and pathfinding, building
## and the map view follow.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_world_growth.gd

var _failures: int = 0
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")


func _initialize() -> void:
	_test_map_data_grows_in_place()
	_test_new_cell_tiles_are_the_generators()
	_test_negative_cells_keep_coordinates()
	_test_unowned_cells_are_void()
	_test_pathfinding_follows_a_merge()
	_test_buildings_stay_put_and_can_be_placed_in_new_cell()
	await _test_map_view_draws_new_cell()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _settings() -> MapSettings:
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	settings.river_count = 0   # this is about merged cells: no river in the way
	settings.ridge_count = 0
	settings.width = 32
	settings.height = 32
	return settings


## A state on the generated start cell, remembering the settings so a merge can grow the map.
func _state() -> GameState:
	var settings := _settings()
	var state := StateFactory.with_goods(MapGenerator.generate(settings))
	state.map_settings = settings
	return state


func _test_map_data_grows_in_place() -> void:
	var map := MapData.new(4, 4)
	map.set_tile(1, 2, MapData.Tile.STONE)
	map.grow_to_include(Rect2i(-4, 0, 4, 4))
	_check(map.rect() == Rect2i(-4, 0, 8, 4), "the map grows to the union of both areas")
	_check(map.get_tile(1, 2) == MapData.Tile.STONE, "an old tile keeps its coordinates")
	_check(map.get_tile(-1, 1) == MapData.Tile.VOID, "the new area is void until it is filled")
	_check(map.in_bounds(-4, 3) and not map.in_bounds(-5, 3) and not map.in_bounds(4, 0), "bounds follow the new rectangle")


func _test_new_cell_tiles_are_the_generators() -> void:
	var state := _state()
	var settings := state.map_settings
	state.merge_cell(Vector2i(1, 0))
	var next := settings.duplicate() as MapSettings
	next.world_cell = Vector2i(1, 0)
	var expected := MapGenerator.generate(next)
	var same := true
	for y in 32:
		for x in 32:
			if state.map.get_tile(32 + x, y) != expected.get_tile(x, y):
				same = false
	_check(same, "the merged cell holds exactly the tiles the generator makes for it")
	_check(state.map.rect() == Rect2i(0, 0, 64, 32), "the map is two cells wide")


func _test_negative_cells_keep_coordinates() -> void:
	var state := _state()
	var before := state.map.get_tile(5, 6)
	state.merge_cell(Vector2i(-1, 0))
	_check(state.map.rect() == Rect2i(-32, 0, 64, 32), "merging west moves the map origin to -32")
	_check(state.map.get_tile(5, 6) == before, "the start cell's tiles did not move")
	var west := _settings()
	west.world_cell = Vector2i(-1, 0)
	_check(state.map.get_tile(-1, 5) == MapGenerator.generate(west).get_tile(31, 5), "the west cell's right edge is at x -1")


func _test_unowned_cells_are_void() -> void:
	var state := _state()
	state.merge_cell(Vector2i(1, 0))
	state.merge_cell(Vector2i(1, 1))
	_check(state.map.get_tile(5, 40) == MapData.Tile.VOID, "the unowned cell south of the start is void")
	_check(not state.is_tile_buildable(Vector2i(5, 40)), "void can't be built on")
	_check(state.is_on_map(Vector2i(5, 40)), "void is inside the map rectangle (L shape)")


func _test_pathfinding_follows_a_merge() -> void:
	var state := _state()
	var service := PathfindingService.new(state, _terrain)
	var east := Vector2i(40, 5)
	_check(not service.is_walkable(east), "a tile outside the owned cells is solid")
	state.merge_cell(Vector2i(1, 0))
	var east_tile := _grass_tile(state.map, Rect2i(34, 0, 28, 32))
	_check(service.is_walkable(east_tile), "the same kind of tile in the merged cell is walkable")
	var start := _grass_tile(state.map, Rect2i(0, 0, 8, 32))
	var path := service.find_path(start, east_tile)
	_check(not _enclosed(service, east_tile), "(setup) the far tile is not boxed in")
	_check(not path.is_empty(), "routes cross from the start cell into the merged one")
	state.merge_cell(Vector2i(1, 1))
	_check(not service.is_walkable(Vector2i(5, 40)), "the unowned cell between stays solid")
	_check(service.is_walkable(_grass_tile(state.map, Rect2i(34, 34, 28, 28))), "a tile in the second merge is walkable")


func _test_buildings_stay_put_and_can_be_placed_in_new_cell() -> void:
	var state := _state()
	var spot: Variant = state.find_building_spot(_house, Vector2i(16, 16))
	var building := state.add_building(_house, spot as Vector2i)
	state.merge_cell(Vector2i(-1, 0))
	_check(state.building_at(building.grid_position) == building, "an existing building stays where it was")
	var free: Variant = state.find_building_spot(_house, Vector2i(-16, 16))
	_check(free != null and (free as Vector2i).x < 0, "a building can be placed in the merged cell (negative x)")


func _test_map_view_draws_new_cell() -> void:
	var settings := _settings()
	var view := MapView.new()
	view.settings = settings
	root.add_child(view)
	await process_frame
	var state := StateFactory.with_goods(view.map)
	state.map_settings = settings
	view.watch(state)
	var width_before := view.get_world_bounds().size.x
	state.merge_cell(Vector2i(-1, 0))
	_check(is_equal_approx(view.get_world_bounds().size.x, width_before * 2.0), "the view's bounds are twice as wide")
	var tree := _first_tile(state.map, MapData.Tile.TREE, Rect2i(-32, 0, 32, 32))
	_check(tree.x < 0 and view.shows_tree(tree), "a tree of the merged cell is drawn")
	var round_trip := view.world_to_grid(view.footprint_center(Vector2i(-5, 7), Vector2i.ONE))
	_check(round_trip == Vector2i(-5, 7), "world and grid positions agree in the negative cell")
	var old_tree := _first_tile(state.map, MapData.Tile.TREE, Rect2i(0, 0, 32, 32))
	_check(view.shows_tree(old_tree), "a tree of the start cell is still drawn")
	view.queue_free()


func _grass_tile(map: MapData, area: Rect2i) -> Vector2i:
	return _first_tile(map, MapData.Tile.GRASS, area)


func _first_tile(map: MapData, tile: MapData.Tile, area: Rect2i) -> Vector2i:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if map.get_tile(x, y) == tile:
				return Vector2i(x, y)
	return Vector2i(-9999, -9999)


## True if no neighbour of the tile can be walked on (the test can't expect a route then).
func _enclosed(service: PathfindingService, cell: Vector2i) -> bool:
	return service.is_boxed_in(cell)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
