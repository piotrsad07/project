extends SceneTree
## Selecting settlers in Main: worker_near picks the settler under a click (not one inside a
## building), selecting opens the settler panel and the gold ring, building and settler
## selection replace each other, Esc / the X button / a click on nothing deselect, and a click
## on a name in the Jobs scroll selects that settler.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_worker_selector.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var map_view: MapView = main.get_node("MapView")
	var selector: WorkerSelector = main.worker_selector
	var panel: SettlerPanel = main.get_node("UI/SettlerPanel")
	var spot := _find_grass_area(state.map, 10, 6)
	var house := state.add_building(load("res://data/buildings/house.tres"), spot)
	var worker: Worker = main.worker_system.spawn_worker_at(load("res://data/units/worker.tres"), spot + Vector2i(6, 4))
	var feet := map_view.tile_units_to_world(worker.walker.position)

	_check(selector.worker_near(feet) == worker, "a click at the settler's feet finds them")
	_check(selector.worker_near(feet + Vector3(0.3, 0, 0.3) * map_view.settings.tile_size) == worker, "a click a little off still finds them")
	_check(selector.worker_near(map_view.tile_units_to_world(worker.walker.position + Vector2(3, 0))) == null, "a click 3 tiles away finds nobody")

	selector.select(worker)
	_check(selector.selected() == worker and panel.visible and panel.shown_worker() == worker, "selecting opens the panel")
	_check(selector.ring().is_showing(), "the gold ring shows")
	_check(not main._esc_is_free(), "Esc belongs to the selection, not the Esc menu")

	main.building_selector.select_cell(house.grid_position)
	_check(selector.selected() == null and not panel.visible, "selecting a building closes the settler panel")
	selector.select(worker)
	_check(main.building_selector.selected() == null, "selecting a settler drops the selected building")

	var cancel := InputEventAction.new()
	cancel.action = &"select_cancel"
	cancel.pressed = true
	selector._unhandled_input(cancel)
	_check(selector.selected() == null and not panel.visible and not selector.ring().is_showing(), "Esc deselects and hides panel and ring")
	_check(main._esc_is_free(), "after that Esc may open the menu again")

	selector.select(worker)
	(panel.find_child("Close", true, false) as Button).pressed.emit()
	_check(selector.selected() == null, "the X button deselects")

	main._on_jobs_worker_clicked(worker)
	_check(selector.selected() == worker and panel.visible, "clicking a name in the Jobs scroll selects the settler")

	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(0, 8))
	worker.workplace = cutter
	worker.state = Worker.State.AT_WORKPLACE
	_check(selector.worker_near(feet) == null, "a settler inside a building can't be clicked")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _find_grass_area(map: MapData, width: int, height: int) -> Vector2i:
	for y in range(8, map.height - height - 8):
		for x in range(8, map.width - width - 8):
			var clear := true
			for dy in height:
				for dx in width:
					if map.get_tile(x + dx, y + dy) != MapData.Tile.GRASS:
						clear = false
			if clear:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)
