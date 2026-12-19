extends SceneTree
## The grass colour follows the season: it starts at the current season's tint, eases to the new
## tint when a season starts, and a stump tile turned into a field is cleaned up.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_season_tint.gd

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.get("game_state")
	var view: MapView = main.get_node("MapView")

	var season: SeasonDef = state.clock.season()
	var start_tint := MapView.GRASS_COLOR if season == null else season.ground_tint
	_check(view.ground_color().is_equal_approx(start_tint), "at the start the grass has the season's tint")

	# A new season starts: the colour moves towards the new tint, and reaches it after the fade.
	var winter := SeasonDef.new()
	winter.ground_tint = Color(0.82, 0.86, 0.88)
	state.clock.emit_signal("season_changed", winter)
	_check(view.target_ground_color().is_equal_approx(winter.ground_tint), "the target is the new tint")
	_check(view.ground_color().is_equal_approx(start_tint), "the colour has not jumped")
	view._process(view.season_fade_seconds / 2.0)
	var middle := view.ground_color()
	_check(not middle.is_equal_approx(start_tint) and not middle.is_equal_approx(winter.ground_tint), "halfway it is in between")
	_check(_gap(middle, winter.ground_tint) < _gap(start_tint, winter.ground_tint), "and closer to the new tint")
	view._process(view.season_fade_seconds)
	_check(view.ground_color().is_equal_approx(winter.ground_tint), "after the fade it is the new tint")
	_check(not view.is_processing(), "the fade stops running")

	# A stump tile that becomes a field loses its stump.
	var cell := Vector2i(-1, -1)
	for y in state.map.height:
		for x in state.map.width:
			if cell.x < 0 and state.map.get_tile(x, y) == MapData.Tile.GRASS:
				cell = Vector2i(x, y)
	state.set_tile(cell, MapData.Tile.STUMP)
	_check(view.shows_stump(cell), "(setup) the stump is drawn")
	state.set_tile(cell, MapData.Tile.FIELD)
	_check(not view.shows_stump(cell), "the stump is gone once the tile is a field")
	state.set_tile(cell, MapData.Tile.SAPLING)
	state.set_tile(cell, MapData.Tile.FIELD)
	_check(not view.shows_sapling(cell), "and a sapling too")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _gap(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
