extends SceneTree
## Saving the world cells: a settlement with merged cells (also to the west, so with negative
## tile coordinates) saves and loads with the same cells, the same bigger map, its changed tiles
## and roads, and can merge again after loading; a save from before world cells loads as one cell.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_world_save.gd

var _failures: int = 0
var _road: RoadDef = load("res://data/roads/dirt_road.tres")


func _initialize() -> void:
	var ctx := _make_context()
	var session := _make_session(ctx)
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveLoadService.to_dictionary(session, ctx)))
	var loaded := SaveLoadService.from_dictionary(data, ctx)
	_check(loaded != null, "the save loads")
	if loaded != null:
		_test_loaded_world(session, loaded)
		_test_can_merge_after_loading(loaded)
	_test_old_save_loads_as_one_cell(session, ctx)
	_test_save_again_after_merging(session, ctx)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_loaded_world(original: GameSession, loaded: GameSession) -> void:
	_check(loaded.state.world.count() == 3, "three cells are owned after loading")
	_check(loaded.state.world.is_scouted(Vector2i(2, 1)), "a scouted cell stays scouted")
	for cell in original.state.world.owned_cells():
		_check(loaded.state.world.owns(cell), "cell %s is owned after loading" % cell)
	_check(loaded.state.map.equals(original.state.map), "the loaded map is the same as the saved one (size and every tile)")
	_check(loaded.state.map.rect() == Rect2i(-32, 0, 96, 32), "the map covers the west and east cells")
	_check(loaded.state.map.get_tile(-5, 5) == MapData.Tile.STUMP, "a tile changed in the west cell stays changed")
	_check(loaded.state.road_at(Vector2i(40, 5)) != null, "a road in the east cell is back")
	_check(loaded.state.map_settings == loaded.settings, "the state can generate more cells")


func _test_can_merge_after_loading(loaded: GameSession) -> void:
	loaded.state.merge_cell(Vector2i(0, 1))
	_check(loaded.state.map.rect() == Rect2i(-32, 0, 96, 64) and loaded.state.world.count() == 4, "a loaded game can merge another cell")
	_check(loaded.pathfinding.is_walkable(_grass(loaded.state.map, Rect2i(0, 33, 32, 30))), "and its tiles are walkable")


func _test_old_save_loads_as_one_cell(session: GameSession, ctx: SaveContext) -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveLoadService.to_dictionary(session, ctx)))
	data["world"].erase("cells")
	data["world"]["tiles"] = []
	data["world"]["roads"] = []
	var old := SaveLoadService.from_dictionary(data, ctx)
	_check(old != null and old.state.world.count() == 1 and old.state.map.rect() == Rect2i(0, 0, 32, 32),
			"a save without cells loads as the start cell only")


## The second save follows a merge, so it must not compare with the map of the first one.
func _test_save_again_after_merging(session: GameSession, ctx: SaveContext) -> void:
	session.state.merge_cell(Vector2i(0, 1))
	session.state.set_tile(Vector2i(5, 40), MapData.Tile.STUMP)
	for turn in 2:
		var data: Dictionary = JSON.parse_string(JSON.stringify(SaveLoadService.to_dictionary(session, ctx)))
		var loaded := SaveLoadService.from_dictionary(data, ctx)
		_check(loaded != null and loaded.state.map.equals(session.state.map), "save %d after a merge round-trips" % (turn + 1))
		session.state.set_tile(Vector2i(5, 40), MapData.Tile.GRASS)


func _make_session(ctx: SaveContext) -> GameSession:
	var settings: MapSettings = (load("res://data/default_map_settings.tres") as MapSettings).duplicate()
	settings.width = 32
	settings.height = 32
	var session := GameSession.new()
	session.settings = settings
	session.state = GameState.new(MapGenerator.generate(settings))
	session.state.map_settings = settings
	session.state.rules = ctx.game_rules
	session.state.clock = GameClock.new(ctx.clock_def)
	session.pathfinding = PathfindingService.new(session.state, ctx.terrain_catalog)
	session.worker_system = WorkerSystem.new(session.state, session.pathfinding)
	session.path_wear = PathWearSystem.new(session.state, session.pathfinding, ctx.path_wear_def)
	session.worker_system.wear = session.path_wear
	session.hunger_system = HungerSystem.new(ctx.hunger_def, session.state.clock.def.seconds_per_game_hour)
	session.state.merge_cell(Vector2i(-1, 0))
	session.state.merge_cell(Vector2i(1, 0))
	session.state.world.mark_scouted(Vector2i(2, 1))
	session.state.map.set_tile(-5, 5, MapData.Tile.GRASS)
	session.state.set_tile(Vector2i(-5, 5), MapData.Tile.STUMP)
	session.state.map.set_tile(40, 5, MapData.Tile.GRASS)
	session.state.add_road(_road, Vector2i(40, 5))
	return session


func _grass(map: MapData, area: Rect2i) -> Vector2i:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if map.get_tile(x, y) == MapData.Tile.GRASS:
				return Vector2i(x, y)
	return Vector2i(-9999, -9999)


func _make_context() -> SaveContext:
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.road_catalog = load("res://data/road_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.terrain_catalog = load("res://data/terrain_catalog.tres")
	ctx.path_wear_def = load("res://data/path_wear.tres")
	ctx.game_rules = load("res://data/game_rules.tres")
	ctx.clock_def = load("res://data/game_clock.tres")
	ctx.hunger_def = load("res://data/hunger.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	return ctx


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
