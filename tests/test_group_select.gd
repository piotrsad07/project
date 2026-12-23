extends SceneTree
## Selecting several settlers: the box picks visible settlers at any camera angle, one opens
## the settler panel and more open the group panel with rings, "Put to work at..." fills a
## workplace, routes are drawn for walkers, and buildings of the selected kind are tinted.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_group_select.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var map_view: MapView = main.get_node("MapView")
	var controls: GroupControls = main.group_controls
	var selector: WorkerSelector = main.worker_selector
	var spot := TestHelpers.find_grass_area(state.map, 12, 10)
	var unit: UnitDef = load("res://data/units/worker.tres")
	var first: Worker = main.worker_system.spawn_worker_at(unit, spot + Vector2i(1, 8))
	var second: Worker = main.worker_system.spawn_worker_at(unit, spot + Vector2i(3, 8))
	var third: Worker = main.worker_system.spawn_worker_at(unit, spot + Vector2i(5, 8))
	var rig: CameraController = main.get_node("CameraRig")
	rig.position = map_view.tile_units_to_world(second.walker.position)
	await process_frame

	for degrees in [0.0, 90.0, 217.0]:
		rig.rotation_degrees.y = degrees
		var camera := root.get_camera_3d()
		var around := Rect2(camera.unproject_position(map_view.tile_units_to_world(second.walker.position)), Vector2.ZERO)
		for worker in [first, second, third]:
			around = around.expand(camera.unproject_position(map_view.tile_units_to_world(worker.walker.position)))
		var found := controls.box().workers_in(around.grow(30.0))
		_check(first in found and second in found and third in found, "the box finds all three at %d degrees" % int(degrees))
	rig.rotation_degrees.y = 0.0
	_check(controls.box().workers_in(Rect2(-500, -500, 10, 10)).is_empty(), "a box elsewhere finds nobody")

	# A real drag: press, move, release.
	var camera := root.get_camera_3d()
	var from := camera.unproject_position(map_view.tile_units_to_world(first.walker.position)) - Vector2(60, 60)
	var to := camera.unproject_position(map_view.tile_units_to_world(third.walker.position)) + Vector2(60, 60)
	controls.box()._unhandled_input(_button(from, true))
	var motion := InputEventMouseMotion.new()
	motion.position = to
	controls.box()._input(motion)
	_check(controls.box().is_dragging(), "moving with the button held starts a box")
	controls.box()._input(_button(to, false))
	_check(controls.group.size() >= 3 and not controls.box().is_dragging(), "letting go selects the group")

	var group: Array[Worker] = [first, second, third]
	controls.select_workers(group)
	_check(controls.panel().visible and controls.panel().row_texts().size() == 3, "the group panel lists three")
	_check(controls.ring_count() == 3, "three gold rings")
	_check(selector.selected() == null and not main._esc_is_free(), "Esc belongs to the group")

	var one: Array[Worker] = [second]
	controls.select_workers(one)
	_check(selector.selected() == second and controls.group.is_empty() and not controls.panel().visible, "one settler opens the settler panel")

	controls.select_workers(group)
	var cancel := InputEventAction.new()
	cancel.action = &"select_cancel"
	cancel.pressed = true
	controls._unhandled_input(cancel)
	_check(controls.group.is_empty() and controls.ring_count() == 0 and main._esc_is_free(), "Esc drops the group")

	# Put to work.
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(1, 2))
	controls.select_workers(group)
	controls.toggle_picking()
	_check(controls.is_picking() and main._tools.is_active(), "picking a workplace counts as a tool")
	_check(controls.put_to_work_at(cutter.grid_position), "a click on the woodcutter is taken")
	var hired := state.assigned_workers(cutter).size()
	_check(hired == mini(3, cutter.type.worker_slots) and hired > 0, "the free places are filled")
	_check(not controls.is_picking() and controls.group.size() == 3, "picking ends, the group stays")
	_check(not controls.put_to_work_at(spot + Vector2i(10, 8)), "empty ground is not a workplace")
	controls.clear()

	# Routes.
	var route: Array[Vector2] = [first.walker.position + Vector2(4, 0)]
	first.walker.follow(route)
	selector.select(first)
	_check(controls.routes().end_count() == 1 and controls.routes().dot_count() >= 8, "the selected walker shows a route")
	first.walker.stop()
	controls.routes().refresh()
	_check(controls.routes().end_count() == 0 and controls.routes().dot_count() == 0, "no route when standing")
	selector.deselect()

	# Highlight one kind.
	var highlight: KindHighlightView = main.get_node("KindHighlight")
	var house_def: BuildingDef = load("res://data/buildings/house.tres")
	var house := state.add_building(house_def, spot + Vector2i(5, 2))
	var other := state.add_building(house_def, spot + Vector2i(9, 2))
	main.building_selector.select_cell(house.grid_position)
	_check(other in highlight.shown() and not house in highlight.shown() and not cutter in highlight.shown(), "other houses are tinted")
	if house_def.upgrade_to != null:
		_check(BuildingKind.same(house_def, house_def.upgrade_to) and BuildingKind.same(house_def.upgrade_to, house_def), "upgrade tiers are one kind")
	main.building_selector.deselect()
	_check(highlight.shown().is_empty(), "deselecting clears the tint")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _button(at: Vector2, down: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = down
	return event


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)
