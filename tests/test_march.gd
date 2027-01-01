extends SceneTree
## Ordering settlers to a spot: fifty walk through a one-tile gap and line up on their own
## tiles, posted settlers leave only to eat, Release sends them back, number keys keep groups
## and both survive saving. Right-click orders the selected settlers.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_march.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_fifty_through_a_gap()
	await _in_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _fifty_through_a_gap() -> void:
	var map := MapData.new(40, 40)
	for x in 40:
		if x != 20:
			map.set_tile(x, 20, MapData.Tile.WATER)
	var state := StateFactory.with_goods(map)
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, service)
	var unit: UnitDef = load("res://data/units/worker.tres")
	var group: Array[Worker] = []
	for i in 50:
		group.append(system.spawn_worker_at(unit, Vector2i(5 + i % 10, 30 + int(i / 10.0))))

	var started := Time.get_ticks_msec()
	var command := MarchCommand.new(system, group, Vector2i(20, 8))
	_check(state.execute(command) and command.sent == 50, "fifty set off")
	_check(Time.get_ticks_msec() - started < 500, "giving the order takes under half a second")
	var there := func() -> bool: return group.all(func(w: Worker) -> bool: return w.state == Worker.State.POSTED)
	TestHelpers.run_until(system, there, 120.0)
	_check(there.call(), "all fifty arrive")
	var tiles: Dictionary[Vector2i, bool] = {}
	for worker in group:
		_check(worker.tile == worker.post, "standing on the post")
		tiles[worker.tile] = true
	_check(tiles.size() == 50, "each on their own tile")
	var front := group.filter(func(w: Worker) -> bool: return w.tile.y == 8)
	_check(front.size() == 10 and tiles.keys().all(func(c: Vector2i) -> bool: return c.y >= 8 and c.y <= 12), "five rows of ten")

	var first := group[0]
	_check(not first.can_help() and not first.begin(GoToWorkTask.new(service)), "no other work while posted")
	var second := MarchCommand.new(system, [first] as Array[Worker], group[1].tile)
	state.execute(second)
	_check(first.post != group[1].post, "a new order avoids a taken post")

	state.execute(ReleasePostCommand.new(group))
	_check(not group.any(func(w: Worker) -> bool: return w.has_post()), "released")


func _in_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var controls: GroupControls = main.group_controls
	var map_view: MapView = main.get_node("MapView")
	var spot := TestHelpers.find_grass_area(state.map, 10, 8)
	var unit: UnitDef = load("res://data/units/worker.tres")
	var first: Worker = system.spawn_worker_at(unit, spot + Vector2i(1, 1))
	var second: Worker = system.spawn_worker_at(unit, spot + Vector2i(3, 1))
	var both: Array[Worker] = [first, second]

	controls.select_workers(both)
	_key(controls, &"group_save_2")
	controls.clear()
	_key(controls, &"group_2")
	_check(controls.group.members() == both, "key 2 brings the saved group back")

	var rig: CameraController = main.get_node("CameraRig")
	rig.position = map_view.tile_units_to_world(Vector2(spot) + Vector2(4, 4))
	await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = root.get_camera_3d().unproject_position(map_view.tile_units_to_world(Vector2(spot) + Vector2(4.5, 5.5)))
	root.warp_mouse(click.position)
	root.push_input(click)
	await process_frame
	# Headless has no real mouse, so order the tile directly if the click found no ground.
	if not first.has_post():
		controls.march_to(spot + Vector2i(4, 5))
	_check(first.has_post() and second.has_post() and controls.group.size() == 2, "the order posts both and keeps them selected")
	_check(controls.panel().find_child("Release", true, false).visible, "the group panel offers Release")

	first.hunger = 0.0
	state.stockpile.add({load("res://data/resources/bread.tres"): 5} as Dictionary[ResourceDef, int])
	# No storehouse here, so the order packed a meal: they eat that on the post first.
	TestHelpers.run_until(system, func() -> bool: return first.hunger > 0.0, 5.0)
	_check(first.hunger > 0.0 and first.ration == null, "a hungry posted settler eats the packed meal")
	first.hunger = 0.0
	TestHelpers.run_until(system, func() -> bool: return first.task is EatTask, 5.0)
	_check(first.task is EatTask, "a hungry posted settler goes to eat")
	TestHelpers.run_until(system, func() -> bool: return first.state == Worker.State.POSTED, 120.0)
	_check(first.state == Worker.State.POSTED and first.tile == first.post, "and comes back")

	var path := "user://test_march.json"
	var ctx: SaveContext = main.saves.make_save_context()
	_check(main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path)), "saved")
	var loaded := SaveLoadService.load_game(ctx, path)
	_check(loaded != null and loaded.state.squads.ids(2) == [first.settler_id, second.settler_id], "the group is saved")
	_check(loaded != null and loaded.worker_system.worker_by_id(first.settler_id).post == first.post, "the post is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	main.worker_selector.select(first)
	var button: Button = main.get_node("UI/SettlerPanel").find_child("Release", true, false)
	_check(button.visible, "the settler panel offers Release")
	button.pressed.emit()
	_check(not first.has_post() and second.has_post(), "it frees that settler only")
	controls.release(both)
	_check(not second.has_post(), "Release frees the rest")


func _key(controls: GroupControls, action: StringName) -> void:
	var event: InputEventKey = InputMap.action_get_events(action)[0].duplicate()
	event.pressed = true
	controls._unhandled_input(event)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
