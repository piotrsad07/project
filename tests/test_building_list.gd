extends SceneTree
## Goods made this season and in a settler's life (counting, turns, saving), and the building
## list (rows, sorting, filters, the key and the tag).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_building_list.gd

var _failures: int = 0


func _initialize() -> void:
	seed(5)
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	await process_frame
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var type: BuildingDef = load("res://data/buildings/bakery.tres")
	var bakery := state.add_building(type, TestHelpers.find_grass_area(state.map, 8, 8), 0)
	_test_counts(state, system.workers[0], bakery)
	_test_save(main, bakery)
	_test_list(state, bakery)
	await _test_panel(main, bakery)
	main.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)


func _test_counts(state: GameState, worker: Worker, bakery: PlacedBuilding) -> void:
	var bread: ResourceDef = load("res://data/resources/bread.tres")
	_check(ProducedGoods.text(ProducedGoods.this_season(bakery, state.clock)) == ProducedGoods.NOTHING_TEXT, "nothing made yet")
	ProducedGoods.record(state, bakery, worker, bread, 3)
	ProducedGoods.record(state, bakery, null, bread, 2)
	ProducedGoods.record(state, null, worker, bread, 0)
	_check(ProducedGoods.text(ProducedGoods.this_season(bakery, state.clock)) == "5 bread", "season count")
	_check(worker.made.get(bread, 0) == 3, "life count")
	var start := bakery.made_since
	bakery.made_since = start - 1
	_check(ProducedGoods.this_season(bakery, state.clock).is_empty(), "an old season is not shown")
	ProducedGoods.record(state, bakery, null, bread, 4)
	_check(bakery.made.get(bread, 0) == 4 and bakery.made_since == start, "a new season starts from zero")
	worker.gathered.emit(bread, 2)
	_check(worker.made.get(bread, 0) == 5, "gathering counts for the settler")


func _test_save(main: Node, bakery: PlacedBuilding) -> void:
	var ctx: SaveContext = main.saves.make_save_context()
	var data := {}
	main.saves.save_paused_free(func(session: GameSession) -> bool:
		data.merge(SaveLoadService.to_dictionary(session, ctx))
		return true)
	var loaded := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(loaded != null, "loads")
	if loaded == null:
		return
	var copy := loaded.state.building_at(bakery.grid_position)
	_check(ProducedGoods.total(copy.made) == ProducedGoods.total(bakery.made) and copy.made_since == bakery.made_since, "the season count is saved")
	var made := ProducedGoods.total(main.worker_system.workers[0].made)
	_check(ProducedGoods.total(loaded.worker_system.workers[0].made) == made and made > 0, "the life count is saved")
	for entry: Dictionary in data["workers"]:
		entry.erase("made")
	var older := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(older != null and older.worker_system.workers[0].made.is_empty(), "an older save starts from nothing")


func _test_list(state: GameState, bakery: PlacedBuilding) -> void:
	_check(BuildingList.listed(state).has(bakery), "listed")
	_check(not BuildingList.listed(state).any(func(b: PlacedBuilding) -> bool: return b.type.is_pile), "no piles")
	_check(BuildingList.matches(bakery, "bak") and not BuildingList.matches(bakery, "zzzz"), "search")
	bakery.set_status("")
	_check(not BuildingList.matches(bakery, "", true), "no problem")
	bakery.set_status("Needs flour")
	_check(BuildingList.matches(bakery, "", true), "a problem")
	_check(BuildingList.sorted(state, BuildingList.Column.STATUS)[0] == bakery, "problems first")
	_check(BuildingList.sorted(state, BuildingList.Column.MADE)[0] == bakery, "most made first")
	_check(BuildingList.cell(state, bakery, BuildingList.Column.MADE) == "4 bread", "made cell")


func _test_panel(main: Node, bakery: PlacedBuilding) -> void:
	var panel: BuildingListPanel = main.building_list
	var key := InputEventAction.new()
	key.action = "toggle_buildings"
	key.pressed = true
	main._unhandled_input(key)
	_check(panel.is_open(), "the key opens the list")
	main._unhandled_input(key)
	_check(not panel.is_open(), "the key closes it")
	main.hud_tags.tag_pressed.emit(&"buildings")
	_check(panel.is_open(), "the tag opens the list")
	panel.sort_by(BuildingList.Column.MADE)
	await process_frame
	var first: Button = panel.name_buttons()[0]
	_check(first.text == bakery.display_name, "a row per building")
	panel.search_box().text = "zzzz"
	panel.search_box().text_changed.emit("zzzz")
	_check(panel.name_buttons().is_empty(), "the search hides rows")
	panel.search_box().text = ""
	panel.search_box().text_changed.emit("")
	first.pressed.emit()
	_check(not panel.is_open() and main.building_selector.selected() == bakery, "a name opens the building")
	await process_frame
	var tags := Rect2(main.hud_tags.global_position, main.hud_tags.size)
	_check(not tags.intersects(main.get_node("UI/ClockPanel").get_global_rect()), "the tags clear the clock")
	for banner: Control in main.hud_banners.get_children():
		_check(not banner.is_visible_in_tree() or not tags.intersects(banner.get_global_rect()), "the tags clear %s" % banner.name)
