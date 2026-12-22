extends SceneTree
## Checks the worn path visuals and the real scene: tinted tiles appear and disappear, the
## O debug toggle shows footstep numbers, and workers hauling goods wear a path.
## Needs no window. Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_path_wear_view.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_check(InputMap.has_action("debug_wear"), "debug_wear action exists")
	var events := InputMap.action_get_events("debug_wear")
	_check(events.size() == 1 and (events[0] as InputEventKey).physical_keycode == KEY_O, "the debug key is O")

	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	# This test follows one house's worker, so the game's starting workers are left out.
	var settings: StartSettings = (main.get("start_settings") as StartSettings).duplicate()
	settings.starting_workers = 0
	# 100 wood in the start pile, so there is room in the storehouse for 100 more.
	settings.starting_amounts = settings.starting_amounts.duplicate()
	var start_wood_type: ResourceDef = load("res://data/resources/wood.tres")
	settings.starting_amounts[start_wood_type] = 100
	main.set("start_settings", settings)
	root.add_child(main)
	await process_frame
	main.set_process(false)   # time is stepped by hand
	var state: GameState = main.game_state
	var wear: PathWearSystem = main.path_wear
	var view: PathWearView = main.get_node("PathWearView")
	var def := wear.definition()
	var spot := _find_grass_area(state.map, 12, 4)

	# Tints appear and disappear with the stage.
	var cell := spot + Vector2i(0, 3)
	for i in int(def.stages[1].threshold):
		wear.record_step(cell)
	await process_frame
	_check(view.tint_count() == 1, "a tinted tile appears when a tile becomes trampled")
	wear.tick(1.0e6)
	await process_frame
	_check(view.tint_count() == 0, "and is removed when the wear fades")

	# The debug toggle.
	wear.record_step(cell)
	wear.record_step(cell + Vector2i(1, 0))
	_check(not view.is_debug_on() and view.label_count() == 0, "footstep numbers are off at the start")
	var press := InputEventAction.new()
	press.action = "debug_wear"
	press.pressed = true
	view._unhandled_input(press)
	_check(view.is_debug_on() and view.label_count() == 2, "pressing the debug key shows a number on each counted tile")
	view._unhandled_input(press)
	await process_frame
	_check(not view.is_debug_on() and view.label_count() == 0, "pressing it again hides them")
	wear.tick(1.0e6)

	# Real workers wear a path.
	var house := state.add_building(load("res://data/buildings/house.tres"), spot)
	main.worker_system.spawn_worker(load("res://data/units/worker.tres"), house)
	var cutter := state.add_building(StateFactory.timed_producer(load("res://data/buildings/woodcutter.tres")), spot + Vector2i(4, 0))
	state.add_building(load("res://data/buildings/storehouse.tres"), spot + Vector2i(8, 0))
	var agent: WorkerAgent = (main.get_node("WorkersView") as WorkersView).agents[0]
	agent.set_process(false)
	# A woodcutter works inside so it makes wood (an extra worker, assigned at the door).
	var woodsman: Worker = main.worker_system.spawn_worker_at(load("res://data/units/worker.tres"), cutter.entrance_cell())
	state.execute(AssignWorkerCommand.new(woodsman, cutter))
	_check(wear.counts().is_empty(), "(setup) nothing is worn before the worker walks")
	var step := 0.1
	var seconds := 0.0
	var peak := 0.0
	var map_view: MapView = main.get_node("MapView")
	var start_wood := state.stockpile.total(load("res://data/resources/wood.tres"))
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	# Run until 100 wood have been delivered to the warehouses.
	while state.stockpile.total(wood) < start_wood + 100 and seconds < 900.0:
		main.worker_system.tick(step)
		wear.tick(step)
		agent.advance(step)
		agent.worker.tile = map_view.world_to_grid(agent.position)
		for count in wear.counts().values():
			peak = maxf(peak, count)
		seconds += step
	_check(state.stockpile.total(wood) >= start_wood + 100, "the worker delivered 100 wood to the warehouses (%.0f s of game time)" % seconds)
	_check(peak >= 8.0, "the busiest tile counted many footsteps on the way (peak %.1f)" % peak)
	for worn_cell in wear.counts():
		var on_building := state.building_at(worn_cell) != null or state.road_at(worn_cell) != null
		_check(not on_building and state.map.get_tile(worn_cell.x, worn_cell.y) == MapData.Tile.GRASS, "worn tile %s is open grass" % worn_cell)
	# With nobody walking any more, the wear fades away and so do the tints.
	wear.tick(1.0e6)
	await process_frame
	_check(wear.counts().is_empty() and view.tint_count() == 0, "with no more traffic, all wear and tints fade away")

	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _highest_stage(wear: PathWearSystem) -> int:
	var highest := 0
	for cell in wear.counts():
		highest = maxi(highest, wear.stage_at(cell))
	return highest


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
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
