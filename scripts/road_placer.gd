class_name RoadPlacer
extends Node3D
## Lets the player lay roads. Pick a road in the build panel, then click a tile,
## or hold road_draw and drag: an L-shaped preview with its total cost follows the mouse,
## and letting go lays it. The direction dragged first decides where the bend goes.
## road_cancel or build_cancel drops the drag, or leaves road mode when not dragging.

## Sent with a short explanation when a road can't be afforded.
signal placement_problem(message: String)

const VALID_COLOR := Color(0.2, 1.0, 0.3, 0.45)
const BLOCKED_COLOR := Color(1.0, 0.2, 0.2, 0.45)
const PREVIEW_HEIGHT := 0.12
## Where the cost label sits, measured from the mouse.
const LABEL_OFFSET := Vector2(18, 18)

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _road: RoadDef
var _cell: Vector2i
var _start: Vector2i
var _is_dragging: bool = false
## True once the drag has left the start tile, which fixes the first leg.
var _has_direction: bool = false
var _x_first: bool = true
var _mesh: BoxMesh
var _previews: Array[MeshInstance3D] = []
var _valid_material: StandardMaterial3D
var _blocked_material: StandardMaterial3D
var _cost_label: Label
var _warned_cost: bool = false
var _warned_grove := false
var _aids: PlacementAids


func setup(state: GameState, map_view: MapView, camera_rig: CameraController) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_valid_material = _make_material(VALID_COLOR)
	_blocked_material = _make_material(BLOCKED_COLOR)
	PreviewStyle.set_pattern(_blocked_material, PreviewStyle.Pattern.STRIPES)
	_make_cost_label()
	_aids = PlacementAids.new()
	_aids.name = "PlacementAids"
	add_child(_aids)
	_aids.setup(state, map_view)


## The grid and grove ring. Used by tests.
func aids() -> PlacementAids:
	return _aids


## Starts road mode for a road type (called by the build panel).
func start_placing(road: RoadDef) -> void:
	cancel()
	_road = road
	_warned_cost = false
	_warned_grove = false
	_mesh = BoxMesh.new()
	var t := _map_view.settings.tile_size
	_mesh.size = Vector3(t, PREVIEW_HEIGHT, t)
	_update_hover()


func cancel() -> void:
	_road = null
	_is_dragging = false
	_show_preview([], [])
	if _aids != null:
		_aids.hide_all()
	if _cost_label != null:
		_cost_label.visible = false


func is_placing() -> bool:
	return _road != null


## Begins an L at this tile.
func begin_drag(cell: Vector2i) -> void:
	_is_dragging = true
	_has_direction = false
	_start = cell
	drag_to(cell)


## Moves the far end of the L to this tile and redraws the preview and the cost.
func drag_to(cell: Vector2i) -> void:
	_cell = cell
	_update_direction()
	var line := RoadLine.cells(_start, _cell, _x_first)
	var free := RoadLine.buildable(_state, _road, line)
	var cost := RoadLine.total_cost(_road, free.size())
	var affordable := _state.stockpile.can_afford(cost)
	var none: Array[Vector2i] = []
	_show_preview(line, free if affordable else none)
	_show_aids(line)
	_cost_label.text = cost_text(free.size(), cost, affordable)
	_cost_label.visible = true


## Lays the L that is being previewed. Stays in road mode.
func finish_drag() -> void:
	if not _is_dragging:
		return
	_is_dragging = false
	_cost_label.visible = false
	var line := RoadLine.cells(_start, _cell, _x_first)
	if _state.execute(PlaceRoadLineCommand.new(_road, line)):
		return
	var free := RoadLine.buildable(_state, _road, line)
	var cost := RoadLine.total_cost(_road, free.size())
	if not _state.stockpile.can_afford(cost):
		placement_problem.emit(_missing_text(cost))


## The words on the label by the mouse, e.g. "4 tiles: 4 Wood".
static func cost_text(tile_count: int, cost: Dictionary[ResourceDef, int], affordable: bool) -> String:
	var tiles := "1 tile" if tile_count == 1 else "%d tiles" % tile_count
	if tile_count == 0:
		return tiles
	var text := "%s: %s" % [tiles, StockpileService.describe(cost)]
	return text if affordable else text + " (not enough)"


func _process(_delta: float) -> void:
	if not is_placing():
		return
	if not _is_dragging:
		_update_hover()
		return
	var hit: Variant = _mouse_cell()
	if hit != null:
		drag_to(hit as Vector2i)
		_cost_label.position = get_viewport().get_mouse_position() + LABEL_OFFSET
	if not Input.is_action_pressed("road_draw"):
		finish_drag()


func _unhandled_input(event: InputEvent) -> void:
	if not is_placing():
		return
	if event.is_action_pressed("build_cancel") or event.is_action_pressed("road_cancel"):
		if _is_dragging:
			_is_dragging = false
			_cost_label.visible = false
		else:
			cancel()
	elif event.is_action_pressed("road_draw"):
		var hit: Variant = _mouse_cell()
		if hit != null:
			begin_drag(hit as Vector2i)
	else:
		return
	get_viewport().set_input_as_handled()


func _update_direction() -> void:
	if _cell == _start:
		_has_direction = false
	elif not _has_direction:
		_has_direction = true
		var delta := (_cell - _start).abs()
		_x_first = delta.x >= delta.y


## Before a drag: one tile under the mouse, green or red.
func _update_hover() -> void:
	var hit: Variant = _mouse_cell()
	if hit == null:
		_show_preview([], [])
		_aids.hide_all()
		return
	_cell = hit as Vector2i
	var affordable := _state.stockpile.can_afford(_road.cost)
	if not affordable and not _warned_cost:
		placement_problem.emit(_missing_text(_road.cost))
	_warned_cost = not affordable
	var line: Array[Vector2i] = [_cell]
	var valid := affordable and _state.can_place_road(_cell, _road)
	var none: Array[Vector2i] = []
	_show_preview(line, line if valid else none)
	_show_aids(line)


## Grid around the road preview, and the grove ring with a warning if the road enters it.
func _show_aids(line: Array[Vector2i]) -> void:
	var area := Rect2i(line[0], Vector2i.ONE)
	for cell in line:
		area = area.merge(Rect2i(cell, Vector2i.ONE))
	_aids.show_grid(area)
	_aids.show_grove()
	var disturbs := _state.grove.would_disturb(line)
	if disturbs and not _warned_grove:
		placement_problem.emit("This would disturb the sacred grove")
	_warned_grove = disturbs


## The tile under the mouse, or null if the mouse isn't over the ground.
func _mouse_cell() -> Variant:
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		return null
	return _map_view.world_to_grid(hit as Vector3)


## Shows one box per tile of `line`: green for the tiles in `green`, red for the rest.
func _show_preview(line: Array[Vector2i], green: Array[Vector2i]) -> void:
	while _previews.size() < line.size():
		var box := MeshInstance3D.new()
		add_child(box)
		_previews.append(box)
	var lift := Vector3(0, PREVIEW_HEIGHT / 2.0, 0)
	for i in _previews.size():
		var box := _previews[i]
		box.visible = i < line.size()
		if not box.visible:
			continue
		box.mesh = _mesh
		box.transform = _map_view.ground_transform(line[i]).translated(lift)
		box.material_override = _valid_material if line[i] in green else _blocked_material


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func _make_cost_label() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_cost_label = Label.new()
	_cost_label.name = "RoadCostLabel"
	_cost_label.theme_type_variation = &"ChipLabel"
	_cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost_label.visible = false
	layer.add_child(_cost_label)


func _missing_text(cost: Dictionary[ResourceDef, int]) -> String:
	var missing := _state.stockpile.missing(cost)
	var parts: PackedStringArray = []
	for resource in missing:
		parts.append("%d more %s" % [missing[resource], resource.display_name.to_lower()])
	return "Not enough resources for %s: need %s" % [_road.display_name.to_lower(), ", ".join(parts)]
