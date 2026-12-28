extends SceneTree
## Map seeds: typed numbers and words, and "New game" from the Esc menu in the real Main scene
## (same seed = same map, a fresh village, the seed survives saving and loading).
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_new_game.gd

const SLOT := "test_newgame_a"

var _failures: int = 0


func _initialize() -> void:
	_test_seed_text()
	await _test_new_game()
	SaveSlots.delete(SLOT)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _test_seed_text() -> void:
	_check(MapSeed.from_text(" 42 ") == 42, "a number is used as it is")
	_check(MapSeed.from_text("Thornvale") == MapSeed.from_text("Thornvale"), "a word always gives the same seed")
	_check(MapSeed.from_text("Thornvale") != MapSeed.from_text("Oakvale"), "different words give different seeds")
	for text in ["-5", "99999999999999999999", "a word", ""]:
		var value := MapSeed.from_text(text)
		_check(value >= 0 and value <= MapSeed.MAX_SEED, "'%s' gives a seed in range" % text)


func _tiles(main: Node) -> Array:
	var map: MapData = main.game_state.map
	var area := map.rect()
	var result: Array = []
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			result.append(map.get_tile(x, y))
	return result


## Waits for a scene reload and returns the new Main.
func _reloaded(old: Node) -> Node:
	for i in 10:
		await process_frame
		if current_scene != null and current_scene != old:
			break
	await process_frame
	return current_scene


func _new_game(main: Node, seed_text: String) -> Node:
	var menu: PauseMenu = main.get_node("UI/PauseMenu")
	menu.open()
	menu.show_new_game()
	menu.request_new_game(seed_text, true)
	return await _reloaded(main)


func _test_new_game() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	var standard: int = (load("res://data/default_map_settings.tres") as MapSettings).map_seed
	_check(main._map_view.settings.map_seed == standard, "starting the game still opens the standard map")
	var standard_tiles := _tiles(main)
	var workers: int = main.worker_system.workers.size()
	main.game_state.clock.total_hours += 30.0

	var first := await _new_game(main, "777")
	_check(first != main and first._map_view.settings.map_seed == 777, "New game uses the typed seed")
	_check(first.game_state.clock.day() == 1, "the new village starts on day 1")
	_check(first.autosave_enabled, "a reloaded game scene autosaves")
	_check(first.worker_system.workers.size() == workers, "with its settlers")
	_check(not first.get_node("UI/PauseMenu").is_open(), "the menu is closed")
	var first_tiles := _tiles(first)
	_check(first_tiles != standard_tiles, "another seed gives another map")

	_check(first.saves.save_to_slot(SLOT, "seed 777"), "it saves")
	var other := await _new_game(first, "778")
	_check(_tiles(other) != first_tiles, "seed 778 differs from 777")
	other.saves.load_from_slot(SLOT)
	var loaded := await _reloaded(other)
	_check(loaded._map_view.settings.map_seed == 777, "a loaded save keeps its seed")

	var again := await _new_game(loaded, "777")
	_check(_tiles(again) == first_tiles, "the same seed gives the same map")
	_check((load("res://data/default_map_settings.tres") as MapSettings).map_seed == standard, "the standard settings are not changed")
	again.queue_free()
	await process_frame
