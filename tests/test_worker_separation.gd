extends SceneTree
## Checks the workers' soft bodies: the SoftSeparation maths, and in the real Main scene
## (no window needed) that two workers on one tile are drawn apart, never over a solid tile,
## while their real positions, tiles and routes stay unchanged.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_worker_separation.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_maths()
	await _test_in_the_scene()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_maths() -> void:
	var always_open := func(_p: Vector3) -> bool: return true
	var apart: Array[Vector3] = [Vector3(0, 0, 0), Vector3(1, 0, 0)]
	var offsets := SoftSeparation.target_offsets(apart, 0.3, always_open)
	_check(offsets[0] == Vector3.ZERO and offsets[1] == Vector3.ZERO, "units further apart than two radii are not pushed")
	var close: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0.2, 0, 0)]
	offsets = SoftSeparation.target_offsets(close, 0.3, always_open)
	var drawn := (close[1] + offsets[1]).distance_to(close[0] + offsets[0])
	_check(is_equal_approx(drawn, 0.6), "close units are drawn two radii apart (%.2f)" % drawn)
	_check(offsets[0].x < 0.0 and offsets[1].x > 0.0, "each is pushed away from the other")
	var same: Array[Vector3] = [Vector3(1, 0, 1), Vector3(1, 0, 1)]
	offsets = SoftSeparation.target_offsets(same, 0.3, always_open)
	_check(offsets[0] != offsets[1] and offsets[0].length() <= 0.3 + 0.0001, "units on the very same spot still separate, by at most one radius each")
	_check(is_zero_approx(offsets[0].y) and is_zero_approx(offsets[1].y), "pushes stay flat on the ground")
	var blocked := func(p: Vector3) -> bool: return p.x >= 1.0
	offsets = SoftSeparation.target_offsets(same, 0.3, blocked)
	_check(offsets[0] == Vector3.ZERO, "a push toward a spot that isn't open is dropped")


func _test_in_the_scene() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var system: WorkerSystem = main.get("worker_system")
	var service: PathfindingService = main.get("pathfinding")
	var map_view: MapView = main.get_node("MapView")
	var view: WorkersView = main.get_node("WorkersView")
	view.set_process(false)
	var a := view.agents[0]
	var b := view.agents[1]
	for agent in view.agents:
		agent.set_process(false)
	# Put both workers on the same tile.
	b.worker.tile = a.worker.tile
	b.position = a.position
	var tile := a.worker.tile
	for i in 60:
		view.separate(0.05)   # 3 seconds
	var gap := a.body_position().distance_to(b.body_position())
	var tile_size := map_view.settings.tile_size
	_check(gap > tile_size * 0.5, "two workers on one tile are drawn apart (%.2f tiles)" % (gap / tile_size))
	_check(a.position == b.position and a.worker.tile == tile and b.worker.tile == tile, "their real positions and tiles did not change")
	_check(a.worker.route.is_empty() and b.worker.route.is_empty(), "and no route was made for them")
	_check(service.is_walkable(map_view.world_to_grid(a.body_position())) and service.is_walkable(map_view.world_to_grid(b.body_position())),
			"neither is drawn over a solid tile")
	var model := a.model
	_check(model.position == a.body_offset, "the model is what moves")
	# Apart again: the models ease back onto the workers' real positions.
	b.position = a.position + Vector3(tile_size * 3.0, 0, 0)
	for i in 60:
		view.separate(0.05)
	_check(a.body_offset.length() < 0.01 and b.body_offset.length() < 0.01, "when they are apart the models slide back")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)
