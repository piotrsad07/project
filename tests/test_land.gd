extends SceneTree
## River, ridge, ruins, bridges and floods.

var _failed := 0


func _init() -> void:
	var settings: MapSettings = load("res://data/default_map_settings.tres")
	var map := MapGenerator.generate(settings)
	_check(map.count(MapData.Tile.MOUNTAIN) > 0, "there is a ridge")
	_check(map.count(MapData.Tile.RUIN) > 0, "there are ruins (%d)" % map.count(MapData.Tile.RUIN))
	var old := MapSettings.new()
	old.lake_count = 3
	_check(MapGenerator.generate(old).count(MapData.Tile.MOUNTAIN) == 0, "old settings get no new land")

	var state := GameState.new(MapData.new(8, 8))
	state.rules = load("res://data/game_rules.tres")
	state.map.set_tile(3, 3, MapData.Tile.WATER)
	var bridge: RoadDef = load("res://data/roads/bridge.tres")
	_check(not state.can_place_road(Vector2i(1, 1), bridge), "no bridge on grass")
	_check(state.can_place_road(Vector2i(3, 3), bridge), "a bridge on water")
	var paths := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	_check(not paths.is_walkable(Vector2i(3, 3)), "water blocks")
	state.add_road(bridge, Vector2i(3, 3))
	_check(paths.is_walkable(Vector2i(3, 3)), "the bridge can be walked")

	state.map.set_tile(5, 5, MapData.Tile.RUIN)
	var expeditions := ExpeditionSystem.new(state, WorkerSystem.new(state, paths))
	expeditions.search({"cell": Vector2i(5, 5), "place": 0, "members": [] as Array[Worker]})
	_check(state.map.get_tile(5, 5) == MapData.Tile.GRASS, "the ruin is searched")
	_check(not expeditions.is_target(Vector2i(5, 5)), "only once")

	_check(WeatherService.is_near_water(state.map, Vector2i(5, 3), 2), "near water")
	_check(not WeatherService.is_near_water(state.map, Vector2i(6, 3), 2), "far from water")
	var clock := GameClock.new(load("res://data/game_clock.tres"))
	var floods := 0
	for day in range(1, 400):
		if WeatherService.is_flood_day(state.rules.weather, clock, day):
			floods += 1
			_check(clock.seasons.season_at((day - 1) * 24.0).id == &"spring", "floods only in spring")
	_check(floods > 0, "some spring days flood (%d)" % floods)
	print("FAILED: %d" % _failed if _failed > 0 else "test_land PASSED")
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)
