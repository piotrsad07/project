extends SceneTree
## Game starts: the New game menu offers them, each one sets up its own goods, season and
## buildings in the real Main scene, and a winter start survives saving and loading.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_start_presets.gd

const SLOT := "test_starts_a"

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_season_offset()
	_test_every_start_can_build()
	await _test_starts()
	SaveSlots.delete(SLOT)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _test_season_offset() -> void:
	var clock := GameClock.new(load("res://data/game_clock.tres") as GameClockDef)
	clock.seasons.start_in(&"winter")
	_check(clock.day() == 1 and clock.season().id == &"winter", "a winter start is day 1, in winter")
	_check(clock.day_in_season() == 1 and clock.year() == 1, "first day of winter, year 1")
	var winter_days := clock.season().length_days
	clock.total_hours += 24.0 * winter_days
	_check(clock.day() == winter_days + 1 and clock.season().id == &"spring", "spring follows")
	_check(clock.year() == 2, "that spring is year 2")
	clock.seasons.start_in(&"")
	_check(clock.seasons.offset_days == 0, "no season named means spring")


## Waits for a scene reload and returns the new Main.
func _reloaded(old: Node) -> Node:
	for i in 10:
		await process_frame
		if current_scene != null and current_scene != old:
			break
	await process_frame
	return current_scene


func _new_game(main: Node, start_id: StringName) -> Node:
	var menu: PauseMenu = main.get_node("UI/PauseMenu")
	menu.open()
	menu.show_new_game()
	menu.select_start(start_id)
	var lit := menu.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.toggle_mode and b.button_group != null and b.button_pressed)
	_check(lit.size() == 1, "only the picked start is lit")
	menu.request_new_game("777", true)
	return await _reloaded(main)


func _resource(id: String) -> ResourceDef:
	return load("res://data/resources/%s.tres" % id) as ResourceDef


func _houses(main: Node, broken: bool) -> Array:
	return main.game_state.buildings.filter(func(b: PlacedBuilding) -> bool:
		return b.type.is_house() and b.is_under_construction() == broken)


func _ruins(main: Node) -> int:
	var map: MapData = main.game_state.map
	var count := 0
	for y in map.height:
		for x in map.width:
			if map.get_tile(x, y) == MapData.Tile.RUIN:
				count += 1
	return count


## Without a storehouse, felled logs never become wood the player can spend, so every start
## must be able to pay for one and for a woodcutter.
func _test_every_start_can_build() -> void:
	var needed: Dictionary[ResourceDef, int] = {}
	for id in ["storehouse", "woodcutter"]:
		var type := load("res://data/buildings/%s.tres" % id) as BuildingDef
		for resource in type.cost:
			needed[resource] = needed.get(resource, 0) + type.cost[resource]
	for start in (load("res://data/start_catalog.tres") as StartCatalog).starts:
		var aside: int = 0 if start.house == null else start.broken_houses * ConstructionSite.share_of(
				start.house.cost, 1.0 - start.broken_share).get(_resource("wood"), 0)
		for resource in needed:
			var spare: int = start.starting_amounts.get(resource, 0) - (aside if resource.id == &"wood" else 0)
			_check(spare >= needed[resource], "%s can pay for a storehouse and woodcutter (%s)" % [start.display_name, resource.id])


func _test_starts() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await process_frame
	_check(main.worker_system.workers.size() == 4, "the usual start has 4 settlers")
	_check(main.game_state.stockpile.total(_resource("wood")) == 160, "and 160 wood")
	_check(main.game_state.clock.season().id == &"spring", "in spring")

	var winter := await _new_game(main, &"hard_winter")
	var map_ruins := _ruins(winter)   # the same seed (777) as the hamlet below
	_check(winter.game_state.clock.season().id == &"winter", "A hard winter begins in winter")
	_check(winter.game_state.clock.day() == 1, "on day 1")
	_check(winter.game_state.stockpile.total(_resource("wood")) == 120, "with 120 wood")
	_check(winter.game_state.stockpile.total(_resource("food")) == 80, "and 80 food")
	_check(winter.worker_system.workers.all(func(w: Worker) -> bool: return w.is_cold), "homeless settlers are cold")
	_check(winter.saves.save_to_slot(SLOT, "Winter"), "a winter game saves")
	winter.saves.load_from_slot(SLOT)
	var loaded := await _reloaded(winter)
	_check(loaded.game_state.clock.season().id == &"winter" and loaded.game_state.clock.day() == 1,
			"and loads back in winter")

	var ruined := await _new_game(loaded, &"ruined_hamlet")
	_check(ruined.game_state.clock.season().id == &"spring", "Ruined hamlet begins in spring")
	_check(ruined.worker_system.workers.size() == 5, "with 5 settlers")
	_check(_houses(ruined, false).size() == 1, "one house stands")
	_check(_houses(ruined, true).size() == 2, "two are broken")
	_check(_houses(ruined, true).all(func(b: PlacedBuilding) -> bool:
		return b.construction.materials.get_amount(_resource("wood")) == 15), "each is half supplied")
	_check(ruined.game_state.stockpile.total(_resource("wood")) == 120, "120 wood is free to spend")
	_check(_ruins(ruined) == map_ruins + 3, "three ruins to search")
	_check(ruined.worker_system.workers.filter(func(w: Worker) -> bool: return w.home != null).size() == 2,
			"two settlers live in the standing house")

	var again := await _new_game(ruined, &"settlers")
	_check(again.worker_system.workers.size() == 4 and _houses(again, false).is_empty(),
			"the usual start can be picked again")
