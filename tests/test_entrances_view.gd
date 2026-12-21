extends SceneTree
## Checks what you see of entrances in the real Main scene: the model's door, the debug
## markers (the E key), and workers turning to face the door when they arrive. No window needed.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_entrances_view.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_model_door_matches_the_data()
	_test_unit_mover_face_turns_gradually()
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	# This test follows one house's worker, so the game's starting workers are left out.
	var settings: StartSettings = (main.get("start_settings") as StartSettings).duplicate()
	settings.starting_workers = 0
	main.set("start_settings", settings)
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var map_view: MapView = main.get_node("MapView")
	var markers: EntranceMarkers = main.get_node("EntranceMarkers")
	_check(InputMap.has_action("debug_entrances"), "debug_entrances action exists")
	var events := InputMap.action_get_events("debug_entrances")
	_check(events.size() == 1 and (events[0] as InputEventKey).physical_keycode == KEY_E, "the debug key is E")
	_check(not markers.visible, "the markers are hidden at the start")

	var markers_at_start := markers.marker_count()
	var spot := _find_grass_area(state.map, 14, 6)
	var house := state.add_building(load("res://data/buildings/house.tres"), spot + Vector2i(11, 3))
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(4, 0))
	var store := state.add_building(load("res://data/buildings/storehouse.tres"), spot + Vector2i(8, 0), 90)
	cutter.storage.add_produced(_wood, 20)
	_check(markers.marker_count() == markers_at_start + 3, "one marker per building")
	for building in [house, cutter, store]:
		var expected := map_view.footprint_center(building.entrance_cell(), Vector2i.ONE)
		var marker := markers.marker_of(building)
		_check(marker != null and is_equal_approx(marker.position.x, expected.x) and is_equal_approx(marker.position.z, expected.z), "%s: the marker sits on its entrance tile %s" % [building.type.id, building.entrance_cell()])
	var press := InputEventAction.new()
	press.action = "debug_entrances"
	press.pressed = true
	markers._unhandled_input(press)
	_check(markers.visible, "the E key shows them")
	markers._unhandled_input(press)
	_check(not markers.visible, "and hides them again")
	state.execute(DemolishBuildingCommand.new(house.grid_position))
	await process_frame
	_check(markers.marker_count() == markers_at_start + 2 and markers.marker_of(house) == null, "a demolished building's marker is removed")
	var house2 := state.add_building(load("res://data/buildings/house.tres"), spot + Vector2i(11, 3))
	main.worker_system.spawn_worker(load("res://data/units/worker.tres"), house2)

	# Workers face the door when they arrive.
	var agent: WorkerAgent = (main.get_node("WorkersView") as WorkersView).agents[0]
	agent.set_process(false)
	_check(agent.worker.tile == house2.entrance_cell(), "the worker starts on its house's entrance tile")
	var arrivals: Array[Dictionary] = []
	var last_destination: Array = [null]
	agent.finished.connect(func() -> void:
		var building := last_destination[0] as PlacedBuilding
		if building != null:
			arrivals.append({"building": building, "heading": agent.heading, "tile": agent.worker.tile}))
	var step := 0.1
	var seconds := 0.0
	while arrivals.size() < 2 and seconds < 300.0:
		last_destination[0] = agent.worker.destination_building()
		main.worker_system.tick(step)
		agent.advance(step)
		agent.worker.tile = map_view.world_to_grid(agent.position)
		seconds += step
	_check(arrivals.size() >= 2, "the worker arrived at both the pickup and the store (%.0f s)" % seconds)
	for arrival in arrivals:
		var building: PlacedBuilding = arrival["building"]
		var door := building.door_direction()
		var heading: Vector3 = arrival["heading"]
		_check(arrival["tile"] == building.entrance_cell(), "%s: it arrived on the entrance tile" % building.type.id)
		_check(heading.is_equal_approx(Vector3(-door.x, 0.0, -door.y)), "%s: it faces the door (%s)" % [building.type.id, heading])

	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## The dark door strip is the last child of the model; it sits over the door tile on the door's face.
func _test_model_door_matches_the_data() -> void:
	var tile := 1.5
	var cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")   # 2x2, door south, left column
	var model := BuildingModel.create(cutter, tile)
	var door := model.get_child(model.get_child_count() - 1) as MeshInstance3D
	_check(is_equal_approx(door.position.x, -0.5 * tile), "woodcutter: the door strip is over the left column (x %.2f)" % door.position.x)
	_check(door.position.z > cutter.footprint.y * tile / 2.0 - 0.2, "and on the south face (z %.2f)" % door.position.z)
	var west_door := BuildingDef.new()
	west_door.footprint = Vector2i(2, 2)
	west_door.entrance_offset = Vector2i(-1, 1)
	west_door.height = 1.5
	var west_model := BuildingModel.create(west_door, tile)
	var west_strip := west_model.get_child(west_model.get_child_count() - 1) as MeshInstance3D
	_check(west_strip.position.x < -0.9 * tile and is_equal_approx(west_strip.position.z, 0.5 * tile), "a west door puts the strip on the west face, in the lower row")
	model.free()
	west_model.free()


func _test_unit_mover_face_turns_gradually() -> void:
	var mover := UnitMover.new()
	var model := Node3D.new()
	mover.model = model
	mover.add_child(model)
	mover.turn_speed = 8.0
	mover.face(Vector3(1, 5, 0))
	_check(mover.heading.is_equal_approx(Vector3.RIGHT), "face() sets the heading and ignores height")
	mover.advance(1.0 / 60.0)
	var turned := absf(angle_difference(model.rotation.y, Facing.yaw_for(Vector3.RIGHT)))
	_check(turned > 0.5, "after one frame the model has only started turning (still %.2f rad away)" % turned)
	for i in 120:
		mover.advance(1.0 / 60.0)
	_check(absf(angle_difference(model.rotation.y, Facing.yaw_for(Vector3.RIGHT))) < 0.01, "and gets there")
	mover.face(Vector3.ZERO)
	_check(mover.heading.is_equal_approx(Vector3.RIGHT), "a zero direction changes nothing")
	mover.free()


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
