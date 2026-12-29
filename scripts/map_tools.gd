class_name MapTools
extends RefCounted
## The things the mouse does on the map (place, move, lay roads, demolish, work area, fields,
## clearing), the building and settler selectors and the box that selects several settlers.
## Only one tool runs at a time.

var work_area_tool: WorkAreaTool
var field_tool: FieldTool
var fields_view: FieldsView
var clearing_tool: ClearingTool
var upgrade_tool: UpgradeTool
var layout_tool: LayoutTool
## The saved layouts, shared by every village.
var layouts := LayoutBook.new()
var building_selector: BuildingSelector
var worker_selector: WorkerSelector
## Box select, the group and its "Put to work at...", and walking routes.
var group_controls: GroupControls

## The node the tools are added to (Main).
var _host: Node
var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _message_label: MessageLabel
var _placer: BuildingPlacer
var _road_placer: RoadPlacer
var _demolish_tool: DemolishTool
var _debug_path: DebugPathTool


func _init(host: Node, state: GameState, map_view: MapView, camera_rig: CameraController,
		message_label: MessageLabel) -> void:
	_host = host
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_message_label = message_label


## Takes the tools that are already in the scene.
func setup(placer: BuildingPlacer, road_placer: RoadPlacer, demolish_tool: DemolishTool,
		debug_path: DebugPathTool) -> void:
	_placer = placer
	_road_placer = road_placer
	_demolish_tool = demolish_tool
	_debug_path = debug_path


## Makes the work area, field and clearing tools.
func add_tools(workers: WorkerSystem) -> void:
	_add_work_area_tool(workers)
	_add_field_tool()
	_add_clearing_tool()
	_add_upgrade_and_layout_tools()


## Made in code rather than in the scene: added last, they get clicks first, so they step aside
## while a tool uses the mouse. The settler selector comes second, so a settler standing in front
## of a building is picked before the building. Selecting one drops the other.
func add_selectors(workers: WorkerSystem) -> void:
	building_selector = BuildingSelector.new()
	building_selector.name = "BuildingSelector"
	_host.add_child(building_selector)
	building_selector.setup(_state, _map_view, _camera_rig, is_active)
	worker_selector = WorkerSelector.new()
	worker_selector.name = "WorkerSelector"
	_host.add_child(worker_selector)
	worker_selector.setup(_state, workers, _map_view, _camera_rig, is_active)
	worker_selector.selection_changed.connect(func(worker: Worker) -> void:
		if worker != null:
			building_selector.deselect())
	building_selector.selection_changed.connect(func(building: PlacedBuilding) -> void:
		if building != null:
			worker_selector.deselect()
		# A different selection ends the work area and field tools.
		if work_area_tool.is_active():
			work_area_tool.cancel()
		if field_tool.is_active():
			field_tool.cancel())
	_add_kind_highlight()
	_add_group_controls(workers)


## True while a tool is using the mouse.
func is_active() -> bool:
	return _placer.is_placing() or _road_placer.is_placing() or _demolish_tool.is_active() \
		or _debug_path.is_active() or work_area_tool.is_active() \
		or field_tool.is_active() or clearing_tool.is_active() \
		or upgrade_tool.is_active() or layout_tool.is_active() \
		or (group_controls != null and group_controls.is_picking())


## Ends every mouse tool and the selection.
func stop_all() -> void:
	_cancel_tools()
	_deselect()
	if group_controls != null:
		group_controls.box().cancel()


## Starts placing a building.
func place(type: BuildingDef) -> void:
	_cancel_tools(_placer)
	_deselect()
	_placer.start_placing(type)


func lay_road(road: RoadDef) -> void:
	_cancel_tools(_road_placer)
	_deselect()
	_road_placer.start_placing(road)


## The Demolish tab or card toggles demolish mode.
func toggle_demolish() -> void:
	if _demolish_tool.is_active():
		_demolish_tool.cancel()
		return
	_cancel_tools()
	_deselect()
	_demolish_tool.start()


## The Clear land tab or card toggles clearing mode.
func toggle_clearing() -> void:
	if clearing_tool.is_active():
		clearing_tool.cancel()
		return
	stop_all()
	clearing_tool.start()
	_message_label.show_message("Drag over trees and stumps. Right-click or Esc to cancel")


## The Upgrade tab or card toggles upgrade mode.
func toggle_upgrade() -> void:
	if upgrade_tool.is_active():
		upgrade_tool.cancel()
		return
	stop_all()
	upgrade_tool.start()
	_message_label.show_message("Click or drag over buildings. Right-click or Esc to cancel")


func save_layout() -> void:
	stop_all()
	layout_tool.start_capture()
	_message_label.show_message("Drag a rectangle over buildings and roads. Right-click or Esc to cancel")


func place_layout(layout_name: String) -> void:
	var layout := layouts.find(layout_name)
	if layout.is_empty():
		return
	stop_all()
	layout_tool.planning = _placer.planning
	layout_tool.start_placing(layout)


func rebuild_burnt() -> void:
	var command := RebuildBurntCommand.new(_placer.planning)
	if _state.execute(command):
		_message_label.show_message(command.summary())
	else:
		_message_label.show_message("Something stands on every burnt spot")


func set_planning(on: bool) -> void:
	_placer.planning = on
	_message_label.show_message("Planning mode on: buildings wait until you start them" if on else "Planning mode off")


func start_all_planned() -> void:
	var command := StartAllPlannedCommand.new()
	_state.execute(command)
	_message_label.show_message(command.summary(_state))


## "Move" (button or X): picks a new spot for the selected building.
func start_move() -> void:
	var building := building_selector.selected()
	if building == null or building.type.is_pile:
		return
	var problem := _state.move_problem(building)
	if problem != "":
		_message_label.show_message("Can't move %s: %s" % [building.display_name, problem.to_lower()])
		return
	stop_all()
	_placer.start_moving(building)
	_message_label.show_message("Click the new spot for %s. Right-click or Esc to cancel" % building.display_name)


## "Set work area" (button or G): works on the selected building, if it has a work radius.
func start_work_area() -> void:
	var building := building_selector.selected()
	if building == null or building.type.work_radius <= 0:
		return
	_cancel_tools(work_area_tool)
	if work_area_tool.start(building):
		_message_label.show_message("Drag a rectangle on the map. Right-click or Esc to cancel")


## "Add field" (F) or "Remove field" (Shift+F): works on the selected farmhouse.
func start_fields(mode: FieldTool.Mode) -> void:
	var building := building_selector.selected()
	if building == null or building.type.max_field_distance <= 0:
		return
	_cancel_tools(field_tool)
	if field_tool.start(building, mode):
		_message_label.show_message("Drag a rectangle on the map. Right-click or Esc to cancel")


## Cancels every tool but `keep` (which restarts itself).
func _cancel_tools(keep: Node = null) -> void:
	for tool: Node in [_placer, _road_placer, _demolish_tool, work_area_tool, clearing_tool, field_tool,
			upgrade_tool, layout_tool]:
		if tool != keep:
			tool.call(&"cancel")


func _deselect() -> void:
	building_selector.deselect()
	worker_selector.deselect()
	group_controls.clear()


## Tints the other buildings of the selected one's kind.
func _add_kind_highlight() -> void:
	var highlight := KindHighlightView.new()
	highlight.name = "KindHighlight"
	_host.add_child(highlight)
	highlight.setup(_state, _map_view)
	building_selector.selection_changed.connect(highlight.show_kind_of)


## Added after the selectors, so it sees a click first (it leaves it to them unless picking).
func _add_group_controls(workers: WorkerSystem) -> void:
	group_controls = GroupControls.new()
	group_controls.name = "GroupControls"
	_host.add_child(group_controls)
	group_controls.setup(_state, workers, _map_view, _camera_rig, worker_selector, building_selector, is_active)
	group_controls.message.connect(_message_label.show_message)
	_camera_rig.edge_held = func() -> bool:
		return group_controls.box().is_dragging() or _demolish_tool.is_box_dragging() \
				or upgrade_tool.is_box_dragging()


func _add_work_area_tool(workers: WorkerSystem) -> void:
	work_area_tool = WorkAreaTool.new()
	work_area_tool.name = "WorkAreaTool"
	_host.add_child(work_area_tool)
	work_area_tool.setup(_state, _map_view, _camera_rig)
	work_area_tool.workplaces = workers.workplaces
	_placer.workplaces = workers.workplaces
	_placer.fire = workers.fire
	work_area_tool.message.connect(_message_label.show_message)


func _add_clearing_tool() -> void:
	var marks_view := ClearingMarksView.new()
	marks_view.name = "ClearingMarksView"
	_host.add_child(marks_view)
	marks_view.setup(_state, _map_view)
	clearing_tool = ClearingTool.new()
	clearing_tool.name = "ClearingTool"
	_host.add_child(clearing_tool)
	clearing_tool.setup(_state, _map_view, _camera_rig)
	clearing_tool.message.connect(_message_label.show_message)


func _add_upgrade_and_layout_tools() -> void:
	upgrade_tool = UpgradeTool.new()
	upgrade_tool.name = "UpgradeTool"
	_host.add_child(upgrade_tool)
	upgrade_tool.setup(_state, _map_view, _camera_rig)
	upgrade_tool.message.connect(_message_label.show_message)
	layout_tool = LayoutTool.new()
	layout_tool.name = "LayoutTool"
	_host.add_child(layout_tool)
	layout_tool.setup(_state, _map_view, _camera_rig)
	layout_tool.message.connect(_message_label.show_message)


func _add_field_tool() -> void:
	fields_view = FieldsView.new()
	fields_view.name = "FieldsView"
	_host.add_child(fields_view)
	fields_view.setup(_state, _map_view)
	field_tool = FieldTool.new()
	field_tool.name = "FieldTool"
	_host.add_child(field_tool)
	field_tool.setup(_state, _map_view, _camera_rig)
	field_tool.message.connect(_message_label.show_message)
