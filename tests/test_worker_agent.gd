extends SceneTree
## Runs the whole worker loop in the real Main scene, stepping time by hand:
## a house spawns a worker, the woodcutter makes wood, the worker walks it to the storehouse,
## and its label shows each state. Needs no window.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_worker_agent.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	# This test follows one house's worker, so the game's starting workers are left out.
	var settings: StartSettings = (main.get("start_settings") as StartSettings).duplicate()
	settings.starting_workers = 0
	main.set("start_settings", settings)
	root.add_child(main)
	await process_frame
	# Time is stepped by hand below, so switch off the real-time updates.
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var view: WorkersView = main.get_node("WorkersView")

	var spot := _find_grass_area(state.map, 12, 4)
	_check(spot != Vector2i(-1, -1), "found a grass area for the test")
	var house := state.add_building(load("res://data/buildings/house.tres"), spot)
	system.spawn_worker(load("res://data/units/worker.tres"), house)
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(4, 0))
	var store := state.add_building(load("res://data/buildings/storehouse.tres"), spot + Vector2i(8, 0))
	_check(view.agents.size() == 1, "the house's worker appears in the scene")
	var agent := view.agents[0]
	agent.set_process(false)
	var label: Label3D = agent.get_node("StateLabel")
	_check(label.text.begins_with(agent.worker.display_name + "\nIdle"), "the label starts with the name and Idle")
	_check(label.text.contains("\nHunger "), "the label also shows the hunger")
	_check(agent.model != null and agent.model.get_node_or_null("Nose") != null, "the visible worker has a model with a nose")
	_check(agent.turn_speed == agent.worker.type.turn_speed, "it turns at the speed from its UnitDef")
	_check(agent.worker.walker.corner_radius > 0.0 and agent.worker.walker.corner_check.is_valid(), "it rounds corners (in the rules), using the walkability check")

	# A woodcutter works inside so it makes wood (an extra worker, assigned at the door).
	var woodsman := system.spawn_worker_at(load("res://data/units/worker.tres"), cutter.entrance_cell())
	state.execute(AssignWorkerCommand.new(woodsman, cutter))
	var seen_labels: Dictionary = {}
	var seen_between_tiles := false
	var step := 0.1
	var seconds := 0.0
	while store.storage.get_amount(_wood) < 10 and seconds < 300.0:
		system.tick(step)
		agent.advance(step)
		agent.worker.tile = main.get_node("MapView").world_to_grid(agent.position)
		seen_labels[label.text.split("\nHunger ")[0]] = true   # the name and state lines only
		var centre: Vector3 = main.get_node("MapView").footprint_center(agent.worker.tile, Vector2i.ONE)
		if agent.is_moving() and not agent.position.is_equal_approx(centre):
			seen_between_tiles = true
		seconds += step
	_check(store.storage.get_amount(_wood) == 10, "10 wood reached the storehouse (%.0f s of game time)" % seconds)
	var name_line := agent.worker.display_name + "\n"
	_check(seen_labels.has(name_line + "To pickup") and seen_labels.has(name_line + "Carrying 10 wood"), "the label showed 'To pickup' and 'Carrying 10 wood' on the way")
	_check(seen_between_tiles, "the worker was seen walking between tile centres")
	# One more step lets it register arrival and go idle.
	for i in 5:
		system.tick(step)
		agent.advance(step)
	_check(agent.worker.state == Worker.State.IDLE or agent.worker.state == Worker.State.TO_PICKUP, "afterwards it is back at work, not stuck")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## The top-left tile of a width x height block that is all grass, or (-1,-1).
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
