class_name BuildingPlacer
extends Node3D
## Shows a see-through preview of the chosen building under the mouse.
## Left-click asks the game state to place it; right-click or Escape cancels;
## holding Shift (build_repeat) while clicking keeps the building chosen, to place another;
## R / Shift+R rotate it (Input Map actions build_rotate_cw / build_rotate_ccw).
## Pointing at a building and pressing Q (build_pick) or middle-clicking it without dragging
## (build_pick_click) chooses its type, turned the same way.
## The preview marks its door tile and shows the walk to the nearest storehouse.
## Around the preview: grid lines, the sacred grove's quiet ring and a well's reach.
## In planning mode (`planning`) a click places a plan, which costs nothing until started.
## The same preview picks the new spot of a finished building (`start_moving`); a move always
## starts at once, planning mode or not.

## Sent with a short explanation when the building can't be afforded.
signal placement_problem(message: String)
## Sent when the player picked a type from a building on the map (Main starts placing it).
signal type_picked(type: BuildingDef)

## A middle click that moves further than this (screen pixels) was a camera drag.
@export var click_slop: float = 8.0

const VALID_COLOR := Color(0.2, 1.0, 0.3, 0.45)
const BLOCKED_COLOR := Color(1.0, 0.2, 0.2, 0.45)
const PLAN_COLOR := Color(0.55, 0.75, 1.0, 0.45)
## The door rules and the walk are path searches, so they are redone only when the preview
## moves or turns, or after this long (the village changes on its own).
const RECHECK_MSEC := 250

## Planning mode: set by Main from the build menu (or the plan_mode key).
var planning: bool = false

var _state: GameState
## The building being moved (null when placing a new one).
var _moving: PlacedBuilding
## Where the middle button went down (INF = not down on the map).
var _click_from := Vector2.INF
var _map_view: MapView
var _camera_rig: CameraController
var _type: BuildingDef
var _grid_position: Vector2i
var _rotation: int = 0
## Last rotation used for each building type id, so the next one starts the same way.
var _last_rotation: Dictionary[StringName, int] = {}
var _preview: BuildingModel
var _preview_material: StandardMaterial3D
## Where a wall drag began (NO_POST = not dragging), and the ghosts of its other pieces.
var _line_from := Worker.NO_POST
var _ghosts: Array[BuildingModel] = []
## Remembers if we already told the player they can't afford it, to avoid repeating.
var _warned_cost: bool = false
var _warned_deposit: bool = false
var _warned_door := false
var _warned_cut_off := false
var _warned_grove := false
var _aids: PlacementAids
var _well_line: String = ""
var _marker: PlacementMarker
var _checked_key: Array = []
var _checked_at: int = 0
var _spot_ok: bool = false
## Tints the work radius while placing a building that has one (woodcutter).
var _radius: WorkRadiusView
## Set by Main; with it the preview says what is left to harvest around the spot.
var workplaces: WorkplaceSystem
## Set by Main; with it a well preview counts the buildings it would water.
var fire: FireSystem


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_preview_material = StandardMaterial3D.new()
	_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_radius = WorkRadiusView.new()
	_radius.name = "PreviewWorkRadius"
	add_child(_radius)
	_radius.setup(map_view)
	_marker = PlacementMarker.new()
	_marker.name = "PlacementMarker"
	add_child(_marker)
	_marker.setup(map_view)
	_aids = PlacementAids.new()
	_aids.name = "PlacementAids"
	add_child(_aids)
	_aids.setup(state, map_view)


## The pattern on the preview (see PreviewStyle). Used by tests.
func preview_pattern() -> PreviewStyle.Pattern:
	return PreviewStyle.pattern_of(_preview_material)


## The door tile and distance text of the preview. Used by tests.
func marker() -> PlacementMarker:
	return _marker


## The grid, grove ring and well reach. Used by tests.
func aids() -> PlacementAids:
	return _aids


## Picks up the type of the building (or construction site) on this tile, with its rotation.
## False if there is none or the build menu doesn't offer it.
func pick_at(cell: Vector2i) -> bool:
	var building := _state.building_at(cell)
	if building == null or building.type.build_category == null or _state.research.lock_for(building.type) != null \
			or _state.ranks.lock_for(building.type) != null:
		return false
	_last_rotation[building.type.id] = building.rotation_degrees
	type_picked.emit(building.type)
	return true


## Starts placement mode for a building type (called by the build panel).
func start_placing(type: BuildingDef) -> void:
	_moving = null
	_start_preview(type, _last_rotation.get(type.id, 0))


## Starts choosing a new spot for a finished building, turned as it stands now.
func start_moving(building: PlacedBuilding) -> void:
	_moving = building
	_start_preview(building.type, building.rotation_degrees)


## The building being moved, or null.
func moving() -> PlacedBuilding:
	return _moving


func _start_preview(type: BuildingDef, start_rotation: int) -> void:
	_remove_preview()
	_type = type
	_rotation = start_rotation
	_warned_cost = false
	_warned_grove = false
	_checked_key = []
	_preview = BuildingModel.create(type, _map_view.settings.tile_size, _preview_material)
	_preview.name = "Preview"
	add_child(_preview)
	_update_preview()


func cancel() -> void:
	_type = null
	_moving = null
	_remove_preview()


func _pick_under(screen_position: Vector2) -> bool:
	var hit: Variant = _camera_rig.ground_point_at(screen_position)
	return hit != null and pick_at(_map_view.world_to_grid(hit as Vector3))


func is_placing() -> bool:
	return _type != null


## Turns the preview a quarter turn: steps = 1 clockwise, -1 counter-clockwise.
func rotate_preview(steps: int) -> void:
	_rotation = Footprint.turn(_rotation, steps)
	_last_rotation[_type.id] = _rotation
	_update_preview()


func _process(_delta: float) -> void:
	if _moving != null and _state.move_problem(_moving) != "":
		cancel()   # it burned down or was demolished meanwhile
	if is_placing():
		_update_preview()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("build_pick"):
		if _pick_under(get_viewport().get_mouse_position()):
			get_viewport().set_input_as_handled()
		return
	# Never marked as handled: the camera needs the release to stop its drag.
	if event.is_action_pressed("build_pick_click"):
		_click_from = (event as InputEventMouse).position
		return
	if event.is_action_released("build_pick_click"):
		var at := (event as InputEventMouse).position
		if at.distance_to(_click_from) < click_slop:
			_pick_under(at)
		_click_from = Vector2.INF
		return
	if not is_placing():
		return
	# exact_match = true so Shift+R doesn't also count as plain R.
	if event.is_action_pressed("build_rotate_ccw", false, true):
		rotate_preview(-1)
	elif event.is_action_pressed("build_rotate_cw", false, true):
		rotate_preview(1)
	elif event.is_action_pressed("build_cancel"):
		cancel()
	elif event.is_action_pressed("build_place"):
		if _type.drag_line and _moving == null:
			_update_preview()
			_line_from = _grid_position
		else:
			_try_place()
	elif event.is_action_released("build_place") and _line_from != Worker.NO_POST:
		place_line(_line_from, _grid_position)
	elif event.is_action_pressed("build_cancel_click"):
		cancel()
	else:
		return
	get_viewport().set_input_as_handled()


## Sends a PlaceBuildingCommand to the game state. Stays in placement mode if blocked.
func _try_place() -> void:
	_update_preview()
	place_at(_grid_position)


## Builds the dragged wall from one tile to another (a plain click is one piece).
func place_line(from: Vector2i, to: Vector2i) -> void:
	_line_from = Worker.NO_POST
	_show_ghosts([])
	var command := PlaceWallLineCommand.new(_type, RoadLine.cells(from, to, _x_first(from, to)), planning)
	if _state.execute(command):
		if Input.is_action_pressed("build_repeat"):
			_update_preview()
		else:
			cancel()
	elif not planning and not _state.can_afford(_type):
		placement_problem.emit(_missing_text())
	else:
		placement_problem.emit("Not enough for the whole line, or no room")


## The longer side of the drag is laid first.
static func _x_first(from: Vector2i, to: Vector2i) -> bool:
	return absi(to.x - from.x) >= absi(to.y - from.y)


func _show_ghosts(cells: Array) -> void:
	while _ghosts.size() > cells.size():
		_ghosts.pop_back().queue_free()
	while _ghosts.size() < cells.size():
		var ghost := BuildingModel.create(_type, _map_view.settings.tile_size, _preview_material)
		add_child(ghost)
		_ghosts.append(ghost)
	for i in cells.size():
		var upright: bool = cells.size() > 1 and cells[i].x == cells[i - 1 if i > 0 else 1].x
		_ghosts[i].position = _map_view.footprint_center(cells[i], Vector2i.ONE)
		_ghosts[i].set_rotation_degrees_cw(90 if upright else 0)


## Places the chosen building with its corner on this tile (a click does this for the tile
## under the mouse).
func place_at(grid_position: Vector2i) -> void:
	if _moving != null:
		_move_to(grid_position)
		return
	var command := PlaceBuildingCommand.new(_type, grid_position, _rotation, planning)
	if _state.execute(command):
		_last_rotation[_type.id] = _rotation
		if Input.is_action_pressed("build_repeat"):
			_update_preview()
		else:
			cancel()
	elif not planning and not _state.can_afford(_type):
		placement_problem.emit(_missing_text())


func _move_to(grid_position: Vector2i) -> void:
	if _state.execute(MoveBuildingCommand.new(_moving.grid_position, grid_position, _rotation)):
		cancel()
	elif not _state.stockpile.can_afford(_cost()):
		placement_problem.emit(_missing_text())


## What the thing in the preview costs: the building, or the share a move takes.
func _cost() -> Dictionary[ResourceDef, int]:
	return _state.move_cost(_moving) if _moving != null else _type.cost


## Moves the preview to the tile under the mouse.
func _update_preview() -> void:
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		_preview.visible = false
		_radius.hide_area()
		_marker.hide_marker()
		_aids.hide_all()
		return
	var size := Footprint.rotated_size(_type.footprint, _rotation)
	var mouse_cell := _map_view.world_to_grid(hit as Vector3)
	# Centre bigger buildings on the mouse instead of hanging off one corner.
	# Whole tiles on purpose: a 3-wide building shifts 1 tile, a 2-wide one shifts 0.
	var centre_offset := Vector2i(int((size.x - 1) / 2.0), int((size.y - 1) / 2.0))
	_grid_position = mouse_cell - centre_offset
	preview_at(_grid_position)


## Shows the preview with its corner on this tile: green or red, the door and the distance.
func preview_at(grid_position: Vector2i) -> void:
	_grid_position = grid_position
	var size := Footprint.rotated_size(_type.footprint, _rotation)
	_preview.position = _map_view.footprint_center(_grid_position, size)
	_preview.set_rotation_degrees_cw(_rotation)
	var planned := planning and _moving == null
	var affordable := planned or _state.stockpile.can_afford(_cost())
	if not affordable and not _warned_cost:
		placement_problem.emit(_missing_text())
	_warned_cost = not affordable
	var key := [_type, _grid_position, _rotation]
	var recheck := key != _checked_key or Time.get_ticks_msec() - _checked_at >= RECHECK_MSEC
	if recheck:
		_checked_key = key
		_checked_at = Time.get_ticks_msec()
		_spot_ok = _state.can_place(_type, _grid_position, _rotation)
	var valid := affordable and _spot_ok
	var lacks := _type.requires_deposit != null and _state.lacks_deposit(_type, _grid_position, _rotation)
	if lacks and not _warned_deposit:
		placement_problem.emit(GameState.deposit_message(_type))
	_warned_deposit = lacks
	_aids.show_grid(Rect2i(_grid_position, size))
	_aids.show_grove()
	if recheck:
		_well_line = _aids.show_wells(_type, _grid_position, _rotation, fire, _moving)
		_check_doors()
	var good := PLAN_COLOR if planned else VALID_COLOR
	_preview_material.albedo_color = good if valid else BLOCKED_COLOR
	var pattern := PreviewStyle.Pattern.DOTS if planned else PreviewStyle.Pattern.PLAIN
	PreviewStyle.set_pattern(_preview_material, pattern if valid else PreviewStyle.Pattern.STRIPES)
	_preview.visible = _line_from == Worker.NO_POST
	if _line_from != Worker.NO_POST:
		_show_ghosts(RoadLine.cells(_line_from, _grid_position, _x_first(_line_from, _grid_position)))
	_radius.show_area(_type, _grid_position, _rotation)


## Warns about its own or another building's door and redraws the door mark and distance.
func _check_doors() -> void:
	var no_way := _state.lacks_door_route(_type, _grid_position, _rotation)
	if no_way and not _warned_door:
		placement_problem.emit("Nobody can reach the door")
	_warned_door = no_way
	var walled_in := _state.doors_cut_off(_type, _grid_position, _rotation)
	if not walled_in.is_empty() and not _warned_cut_off:
		placement_problem.emit("This would wall in the door of %s" % walled_in[0].display_name)
	_warned_cut_off = not walled_in.is_empty()
	var entrance := PlacedBuilding.new(_type, _grid_position, _rotation).entrance_cell()
	var lines: PackedStringArray = [_walk_text()]
	var left := _left_text()
	if left != "":
		lines.append(left)
	if _well_line != "":
		lines.append(_well_line)
	var disturbs := _state.grove.would_disturb(Footprint.cells(_type.footprint, _grid_position, _rotation))
	if disturbs:
		lines.append("In the sacred grove's quiet ring")
		if not _warned_grove:
			placement_problem.emit("This would disturb the sacred grove")
	_warned_grove = disturbs
	_marker.show_at(entrance, not no_way, "\n".join(lines))


## "In the work area: 34 trees" for the spot under the preview ("" if nothing to tell).
func _left_text() -> String:
	if workplaces == null:
		return ""
	var footprint := Footprint.cells(_type.footprint, _grid_position, _rotation)
	var cells := footprint
	if _type.requires_deposit == null:
		cells = TreeService.work_area(_type, _grid_position, _rotation).filter(
				func(cell: Vector2i) -> bool: return not footprint.has(cell))
	return WorkAreaCount.line(_type, cells, workplaces)


## "14 tiles to Storehouse 1", "No storehouse yet" or "No way to a storehouse".
func _walk_text() -> String:
	if _state.stockpile.warehouses().is_empty():
		return "No storehouse yet"
	var walk := _state.nearest_storehouse_walk(_type, _grid_position, _rotation, _moving)
	if walk.is_empty():
		if _state.stockpile.warehouses() == [_moving]:
			return ""   # the only storehouse is the one being moved
		return "No way to a storehouse"
	var tiles := roundi(walk["tiles"])
	var unit := "tile" if tiles == 1 else "tiles"
	return "%d %s to %s" % [tiles, unit, (walk["building"] as PlacedBuilding).display_name]


## E.g. "Not enough resources: need 30 more wood, 10 more stone".
func _missing_text() -> String:
	var missing := _state.stockpile.missing(_cost())
	var parts: PackedStringArray = []
	for resource in missing:
		parts.append("%d more %s" % [missing[resource], resource.display_name.to_lower()])
	return "Not enough resources for %s: need %s" % [_type.display_name, ", ".join(parts)]


func _remove_preview() -> void:
	_line_from = Worker.NO_POST
	_show_ghosts([])
	if _radius != null:
		_radius.hide_area()
	if _marker != null:
		_marker.hide_marker()
	if _aids != null:
		_aids.hide_all()
	if _preview != null:
		_preview.queue_free()
		_preview = null
