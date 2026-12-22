extends SceneTree
## Checks HoverHighlight: the building box, the worker ring that follows, the box over a
## workplace while the worker is inside, and clearing. Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_hover_highlight.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var map_view: MapView = main.get_node("MapView")
	var highlight := HoverHighlight.new()
	root.add_child(highlight)
	highlight.setup(state, map_view)
	var box: MeshInstance3D = highlight.get_node("BuildingHighlight")
	var ring: MeshInstance3D = highlight.get_node("WorkerHighlight")
	_check(not highlight.is_showing() and not box.visible and not ring.visible, "nothing shows at the start")

	var spot := _find_grass_area(state.map, 8, 4)
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot)
	var other := state.add_building(load("res://data/buildings/house.tres"), spot + Vector2i(4, 0))

	# Building box.
	highlight.show_building(cutter)
	var t := map_view.settings.tile_size
	var size := cutter.size()
	var expected := Vector3(size.x * t, cutter.type.height, size.y * t) * highlight.margin
	_check(box.visible and highlight.shown_building() == cutter and highlight.is_showing(), "show_building shows the box")
	_check((box.mesh as BoxMesh).size.is_equal_approx(expected), "the box has the building's size times the margin")
	var middle := map_view.footprint_center(cutter.grid_position, size) + Vector3(0, cutter.type.height / 2.0, 0)
	_check(box.position.is_equal_approx(middle), "the box sits on the footprint middle")
	_check((( box.mesh as BoxMesh).material as StandardMaterial3D).albedo_color.a < 1.0, "the box is see-through")
	highlight.show_building(null)
	_check(not box.visible and not highlight.is_showing() and highlight.shown_building() == null, "show_building(null) hides it")

	# Worker ring follows.
	var worker: Worker = main.worker_system.spawn_worker_at(load("res://data/units/worker.tres"), spot + Vector2i(2, 3))
	highlight.show_worker(worker)
	_check(ring.visible and not box.visible and highlight.shown_worker() == worker, "show_worker shows the ring")
	var at := map_view.tile_units_to_world(worker.walker.position)
	_check(is_equal_approx(highlight.ring_position().x, at.x) and is_equal_approx(highlight.ring_position().z, at.z), "the ring is under the worker")
	_check(highlight.ring_position().y > map_view.ground_height(highlight.ring_position()), "the ring lies slightly above the ground")
	worker.walker.position += Vector2(3.0, 1.5)
	highlight._process(0.016)
	at = map_view.tile_units_to_world(worker.walker.position)
	_check(is_equal_approx(highlight.ring_position().x, at.x) and is_equal_approx(highlight.ring_position().z, at.z), "the ring follows after the worker moved")

	# Inside the workplace: box over the workplace.
	worker.workplace = cutter
	worker.state = Worker.State.AT_WORKPLACE
	highlight._process(0.016)
	_check(box.visible and not ring.visible, "a worker inside shows the workplace box instead of the ring")
	_check(box.position.is_equal_approx(middle), "the box is over the workplace")
	worker.state = Worker.State.IDLE
	highlight._process(0.016)
	_check(ring.visible and not box.visible, "it switches back to the ring when the worker comes out")

	# Showing a building after a worker hides the ring.
	highlight.show_building(other)
	_check(box.visible and not ring.visible and highlight.shown_worker() == null, "showing a building clears the worker ring")
	highlight.show_worker(worker)
	_check(ring.visible and not box.visible and highlight.shown_building() == null, "showing a worker clears the building box")

	# Removing the shown building clears.
	highlight.show_building(other)
	state.remove_building(other)
	_check(not highlight.is_showing() and highlight.shown_building() == null, "removing the shown building clears the highlight")

	# Main's wiring: the Jobs tab's hover and click signals reach the highlight and the camera.
	var panel: JobsPanel = main.get_node("UI/JobsPanel")
	var camera: CameraController = main.get_node("CameraRig")
	panel.building_hovered.emit(cutter)
	_check(main.hover_highlight.shown_building() == cutter, "hovering a workplace name highlights it in the world")
	panel.building_hovered.emit(null)
	_check(not main.hover_highlight.is_showing(), "leaving the name hides the highlight")
	panel.worker_hovered.emit(worker)
	_check(main.hover_highlight.shown_worker() == worker, "hovering a worker name highlights the worker")
	panel.building_clicked.emit(cutter)
	_check(camera.is_focusing(), "clicking a workplace name glides the camera to it")
	for i in 200:
		camera._process(0.05)
	var target := map_view.footprint_center(cutter.grid_position, cutter.size())
	_check(is_equal_approx(camera.position.x, target.x) and is_equal_approx(camera.position.z, target.z), "the camera ends over the building")
	worker.workplace = cutter
	worker.state = Worker.State.AT_WORKPLACE
	panel.worker_clicked.emit(worker)
	for i in 200:
		camera._process(0.05)
	_check(is_equal_approx(camera.position.x, target.x) and is_equal_approx(camera.position.z, target.z), "clicking a worker who is inside glides to its workplace")

	main.queue_free()
	highlight.queue_free()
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
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
