extends SceneTree
## Drives demolish mode in the real Main scene with mouse events: clicks, boxes, road drags,
## right-click and leaving the mode mid-drag. Needs no window. Each case gets a fresh Main.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_demolish_box_input.gd

## The patch of grass the camera looks at.
const AREA := Vector2i(10, 7)
## How far (screen pixels) a box reaches past the middles it should catch.
const BOX_MARGIN := 14.0

var _failures: int = 0
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _cutter_def: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _pile_def: BuildingDef = load("res://data/buildings/pile.tres")

var _main: Node
var _state: GameState
var _map_view: MapView
var _tool: DemolishTool
var _box: DemolishBox
var _dialog: ConfirmDialog
var _spot: Vector2i
var _mouse := Vector2.ZERO
var _held: int = 0


func _initialize() -> void:
	root.size = Vector2i(1440, 810)
	for case: Callable in [_test_click, _test_box_one, _test_box_many, _test_right_click,
			_test_road_drag, _test_sites, _test_leave_mid_drag]:
		await _fresh_main()
		print("-- %s" % case.get_method())
		await case.call()
		await _release_all()
		_main.queue_free()
		await process_frame
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _fresh_main() -> void:
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	root.content_scale_factor = 1.0   # the points are checked against 100% UI size
	_main.set_process(false)
	_state = _main.game_state
	_map_view = _main.get_node("MapView")
	_tool = _main.get_node("DemolishTool")
	_box = _tool.get_node("DemolishBox")
	_dialog = _main.confirm_dialog
	_spot = TestHelpers.find_grass_area(_state.map, AREA.x, AREA.y)
	var rig: CameraController = _main.get_node("CameraRig")
	var centre := _map_view.footprint_center(_spot, AREA)
	rig.position = Vector3(centre.x, rig.position.y, centre.z)
	await process_frame
	# Headless has no real mouse: get_mouse_position() is wrong in the stretched window. So the
	# camera stands still and the test does the hovering that DemolishTool._process would do.
	rig.set_process(false)
	_tool.set_process(false)
	(_main.get_node("UI/BuildPanel") as BuildPanel).demolish_selected.emit()
	await process_frame
	_check(_tool.is_active(), "(setup) demolish mode is on")


# --- The cases -------------------------------------------------------------------------------

func _test_click() -> void:
	var cutter := _add(_cutter_def, Vector2i(2, 2))
	var at := _cell_point(cutter.grid_position)
	await _move(at)
	_check(_tool.hovered_building() == cutter, "the mouse over a building highlights it")
	await _button(MOUSE_BUTTON_LEFT, true)
	_check(_state.buildings.has(cutter), "the press alone demolishes nothing")
	await _move(at + Vector2(4, 3))   # a shaky hand, below the threshold
	_check(not _tool.is_box_dragging(), "a small wobble is not a box")
	await _button(MOUSE_BUTTON_LEFT, false)
	_check(not _state.buildings.has(cutter), "the release demolishes the clicked building")
	_check(not _dialog.visible and _nothing_red(), "no question, nothing left red")


func _test_box_one() -> void:
	var first := _add(_cutter_def, Vector2i(2, 2))
	var second := _add(_cutter_def, Vector2i(7, 2))
	await _move(_cell_point(first.grid_position))
	await _button(MOUSE_BUTTON_LEFT, true)
	# Starts on one building and ends on empty ground: a box, not a click.
	var rect := _around([first])
	await _move(rect.end)
	await _move(rect.position)
	await _move(rect.end + Vector2(30, 30))
	_check(_tool.is_box_dragging(), "a drag past the threshold draws a box")
	_check(_box_view().visible, "the rectangle is shown")
	_check(_box.mark_count() == 1 and not _highlight().visible, "the building inside turns red")
	_check(_state.buildings.has(first), "nothing goes before the release")
	await _button(MOUSE_BUTTON_LEFT, false)
	_check(not _state.buildings.has(first) and _state.buildings.has(second), "only the boxed building goes")
	_check(not _dialog.visible, "one building needs no question")
	_check(not _box_view().visible and _box.mark_count() == 0, "the box and the red are gone")


func _test_box_many() -> void:
	var first := _add(_cutter_def, Vector2i(2, 2))
	var second := _add(_cutter_def, Vector2i(6, 2))
	var rect := _around([first, second])
	for answer_ok: bool in [false, true]:
		await _drag(rect.position, rect.end)
		_check(_box.mark_count() == 2, "both are red during the drag (%d)" % _box.mark_count())
		await _button(MOUSE_BUTTON_LEFT, false)
		_check(_dialog.visible and _dialog.dialog_text.begins_with("Demolish 2 buildings?"), "two ask first: %s" % _dialog.dialog_text)
		_check(_state.buildings.has(first) and _state.buildings.has(second), "both stand while asked")
		_check(_box.mark_count() == 2, "and stay red (%d)" % _box.mark_count())
		var button := _dialog.get_ok_button() if answer_ok else _dialog.get_cancel_button()
		button.pressed.emit()
		await process_frame
		await process_frame
		var gone := not _state.buildings.has(first) and not _state.buildings.has(second)
		var kept := _state.buildings.has(first) and _state.buildings.has(second)
		_check(gone if answer_ok else kept, "OK removes both" if answer_ok else "Cancel keeps both")
		_check(_box.mark_count() == 0, "nothing stays red after the answer")


func _test_right_click() -> void:
	var first := _add(_cutter_def, Vector2i(2, 2))
	var second := _add(_cutter_def, Vector2i(6, 2))
	var rect := _around([first, second])
	await _drag(rect.position, rect.end)
	_check(_tool.is_box_dragging() and _box.mark_count() == 2, "(setup) a box over two")
	await _button(MOUSE_BUTTON_RIGHT, true)
	await _button(MOUSE_BUTTON_RIGHT, false)
	_check(_tool.is_active(), "right-click during a drag stays in demolish mode")
	_check(not _tool.is_box_dragging() and not _box_view().visible and _box.mark_count() == 0, "and drops the box")
	await _move(rect.end + Vector2(10, 10))
	_check(not _tool.is_box_dragging() and _box.mark_count() == 0, "moving on with the button held starts no new box")
	await _button(MOUSE_BUTTON_LEFT, false)
	_check(_state.buildings.has(first) and _state.buildings.has(second) and not _dialog.visible, "the release demolishes nothing")
	await _button(MOUSE_BUTTON_RIGHT, true)
	await _button(MOUSE_BUTTON_RIGHT, false)
	_check(not _tool.is_active() and _nothing_red(), "a right-click with no drag leaves the mode")


func _test_road_drag() -> void:
	for x in range(2, 6):
		_state.add_road(_road, _spot + Vector2i(x, 4))
	var cutter := _add(_cutter_def, Vector2i(6, 4))
	await _move(_cell_point(_spot + Vector2i(2, 4)))
	_check(_tool.is_road_hovered(), "(setup) the mouse is over the road")
	await _button(MOUSE_BUTTON_LEFT, true)
	_check(_state.road_at(_spot + Vector2i(2, 4)) == null, "pressing on a road removes that tile")
	for x in range(3, 6):
		await _move(_cell_point(_spot + Vector2i(x, 4)))
		_check(_state.road_at(_spot + Vector2i(x, 4)) == null, "dragging removes road tile %d" % x)
		_check(not _tool.is_box_dragging() and not _box_view().visible, "with no box")
	await _move(_cell_point(cutter.grid_position))
	await _button(MOUSE_BUTTON_LEFT, false)
	_check(_state.buildings.has(cutter) and not _dialog.visible, "a road drag leaves buildings alone")
	_state.add_road(_road, _spot + Vector2i(2, 4))
	await _move(_cell_point(_spot + Vector2i(2, 4)))
	_check(_state.road_at(_spot + Vector2i(2, 4)) != null, "after the release, hovering removes no road")


func _test_sites() -> void:
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var site_a := _state.add_construction_site(house, _spot + Vector2i(2, 2))
	var site_b := _state.add_construction_site(house, _spot + Vector2i(6, 2))
	var pile := _add(_pile_def, Vector2i(4, 4))
	var road_cell := _spot + Vector2i(5, 4)
	_state.add_road(_road, road_cell)
	await process_frame
	var rect := _around([site_a, site_b, pile]).expand(_cell_point(road_cell) + Vector2(20, 20))
	await _drag(rect.position, rect.end)
	_check(_box.mark_count() == 2, "only the two sites turn red (%d)" % _box.mark_count())
	await _button(MOUSE_BUTTON_LEFT, false)
	_check(_dialog.visible and _dialog.dialog_text.contains("Unfinished site x2"), "asks about two sites: %s" % _dialog.dialog_text)
	_dialog.get_ok_button().pressed.emit()
	await process_frame
	await process_frame
	_check(not _state.buildings.has(site_a) and not _state.buildings.has(site_b), "the sites go")
	_check(_state.buildings.has(pile), "the pile stays")
	_check(_state.road_at(road_cell) != null, "the road stays")
	_check(_nothing_red(), "nothing left red")


func _test_leave_mid_drag() -> void:
	var first := _add(_cutter_def, Vector2i(2, 2))
	var second := _add(_cutter_def, Vector2i(6, 2))
	var rect := _around([first, second])
	var panel: BuildPanel = _main.get_node("UI/BuildPanel")
	var ways: Dictionary[String, Callable] = {
		"the Demolish button": func() -> void: panel.demolish_selected.emit(),
		"picking a road": func() -> void: panel.road_selected.emit(_road),
	}
	for way in ways:
		if not _tool.is_active():
			panel.demolish_selected.emit()
		await _drag(rect.position, rect.end)
		_check(_box.mark_count() == 2, "(setup) two are red (%d)" % _box.mark_count())
		ways[way].call()
		await process_frame
		_check(not _tool.is_active() and not _tool.is_box_dragging(), "%s ends the mode and the drag" % way)
		_check(_nothing_red() and not _box_view().visible, "%s leaves nothing red" % way)
		await _move(rect.end + Vector2(10, 10))
		await _button(MOUSE_BUTTON_LEFT, false)
		_check(_state.buildings.has(first) and _state.buildings.has(second) and not _dialog.visible, "the late release demolishes nothing")
		_check(_nothing_red(), "still nothing red")


# --- Helpers ---------------------------------------------------------------------------------

func _add(def: BuildingDef, offset: Vector2i) -> PlacedBuilding:
	return _state.add_building(def, _spot + offset)


## Where this tile's middle is on the screen.
func _cell_point(cell: Vector2i) -> Vector2:
	var at := root.get_camera_3d().unproject_position(_map_view.footprint_center(cell, Vector2i.ONE))
	_check_on_screen(at)
	return at


## A screen rectangle around the middles of these buildings.
func _around(buildings: Array) -> Rect2:
	var rect := Rect2()
	for i in buildings.size():
		var building: PlacedBuilding = buildings[i]
		var middle := _map_view.footprint_center(building.grid_position, building.size()) \
				+ Vector3(0.0, building.type.height / 2.0, 0.0)
		var at := root.get_camera_3d().unproject_position(middle)
		rect = Rect2(at, Vector2.ZERO) if i == 0 else rect.expand(at)
	rect = rect.grow(BOX_MARGIN)
	_check_on_screen(rect.position)
	_check_on_screen(rect.end)
	return rect


## Silent unless wrong: a point off the window would make the case meaningless.
func _check_on_screen(at: Vector2) -> void:
	if not Rect2(Vector2.ZERO, Vector2(1440, 810)).has_point(at):
		_check(false, "(setup) %s is on the screen" % at)


## Presses the left button at `from` and moves to `to`, leaving it held.
func _drag(from: Vector2, to: Vector2) -> void:
	await _move(from)
	_check(root.gui_get_hovered_control() == null, "(setup) the drag starts on the map, not a panel")
	await _button(MOUSE_BUTTON_LEFT, true)
	await _move(from.lerp(to, 0.5))
	await _move(to)


func _move(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	event.global_position = to
	event.relative = to - _mouse
	event.button_mask = _held
	_mouse = to
	_hover()
	await _send(event)
	if _held & MOUSE_BUTTON_MASK_LEFT and _tool.is_road_hovered():
		_tool.drag_over_hovered()


func _button(button: MouseButton, pressed: bool) -> void:
	var mask := MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	_held = (_held | mask) if pressed else (_held & ~mask)
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.button_mask = _held
	event.position = _mouse
	event.global_position = _mouse
	await _send(event)


func _hover() -> void:
	if not _tool.is_active() or _tool.is_box_dragging() or _dialog.visible:
		return
	var hit: Variant = (_main.get_node("CameraRig") as CameraController).ground_point_at(_mouse)
	if hit != null:
		_tool.hover_cell(_map_view.world_to_grid(hit as Vector3))


## Into the viewport, in window pixels (the tiny headless window is stretched).
func _send(event: InputEvent) -> void:
	root.push_input(event.xformed_by(root.get_final_transform()))
	await process_frame
	await process_frame


func _release_all() -> void:
	if _held & MOUSE_BUTTON_MASK_LEFT:
		await _button(MOUSE_BUTTON_LEFT, false)
	if _held & MOUSE_BUTTON_MASK_RIGHT:
		await _button(MOUSE_BUTTON_RIGHT, false)


func _box_view() -> Control:
	return _box.get_child(0).get_child(0) as Control


func _highlight() -> MeshInstance3D:
	return _tool.get_node("DemolishHighlight")


## No box marks, and no hover highlight once the mode is off.
func _nothing_red() -> bool:
	return _box.mark_count() == 0 and (_tool.is_active() or not _highlight().visible)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1
