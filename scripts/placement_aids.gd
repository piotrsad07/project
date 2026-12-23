class_name PlacementAids
extends Node3D
## Helpers drawn on the ground while the player places something: tile grid lines around the
## spot, the sacred grove's quiet ring and the reach of wells. View only.

## How many tiles of grid are drawn around the thing being placed.
const GRID_MARGIN := 6
const GRID_COLOR := Color(1.0, 1.0, 1.0, 0.3)
const GRID_LIFT := 0.08
const GROVE_COLOR := Color(1.0, 0.85, 0.25, 0.3)
const NEW_REACH_COLOR := Color(0.25, 0.55, 1.0, 0.3)
const OLD_REACH_COLOR := Color(0.25, 0.55, 1.0, 0.14)

var _state: GameState
var _map_view: MapView
var _grid: MeshInstance3D
var _grid_area := Rect2i()
var _grove: WorkRadiusView
var _new_reach: WorkRadiusView
var _old_reach: WorkRadiusView


func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view
	var material := StandardMaterial3D.new()
	material.albedo_color = GRID_COLOR
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_grid = MeshInstance3D.new()
	_grid.name = "GridLines"
	_grid.material_override = material
	_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PhotoMode.mark_overlay(_grid)
	add_child(_grid)
	_grove = _make_tint("GroveRing", 0.01)
	_old_reach = _make_tint("OldWellReach", 0.015)
	_new_reach = _make_tint("NewWellReach", 0.02)
	hide_all()


## Draws the grid on the tiles of `area` and a margin around it.
func show_grid(area: Rect2i) -> void:
	var wanted := area.grow(GRID_MARGIN).intersection(_state.map.rect())
	_grid.visible = true
	if wanted == _grid_area:
		return
	_grid_area = wanted
	_grid.mesh = _grid_mesh(wanted)


## Tints the grove's quiet ring (nothing without a grove at peace).
func show_grove() -> void:
	var cells := _state.grove.quiet_cells()
	if cells.is_empty():
		_grove.hide_area()
	else:
		_grove.show_cells(cells, GROVE_COLOR)


## For a building that gives water: its reach, the other wells' reach and what it would cover.
## Returns the line of text for the preview ("" for other buildings).
func show_wells(type: BuildingDef, grid_position: Vector2i, turn_degrees: int, fire: FireSystem,
		moving: PlacedBuilding = null) -> String:
	var rules := _state.rules.fire if _state.rules != null else null
	if rules == null or not type.gives_water:
		_new_reach.hide_area()
		_old_reach.hide_area()
		return ""
	var radius := float(rules.water_warning_distance)
	var centre := PlacedBuilding.new(type, grid_position, turn_degrees).footprint_centre()
	var fresh := WellReach.cells(centre, radius, _state.map.rect())
	var inside: Dictionary[Vector2i, bool] = {}
	for cell in fresh:
		inside[cell] = true
	_new_reach.show_cells(fresh, NEW_REACH_COLOR)
	var old := WellReach.existing_cells(_state, radius, moving).filter(
			func(cell: Vector2i) -> bool: return not inside.has(cell))
	_old_reach.show_cells(old, OLD_REACH_COLOR)
	if fire == null:
		return ""
	return WellReach.line(WellReach.count(_state, fire, centre, radius, moving))


func hide_all() -> void:
	_grid.visible = false
	_grove.hide_area()
	_new_reach.hide_area()
	_old_reach.hide_area()


## The tiles with grid lines now (empty when hidden). Used by tests.
func grid_area() -> Rect2i:
	return _grid_area if _grid.visible else Rect2i()


## Tinted grove ring tiles. Used by tests.
func grove_tile_count() -> int:
	return _grove.shown_tile_count()


## Tinted tiles of the previewed well's reach. Used by tests.
func reach_tile_count() -> int:
	return _new_reach.shown_tile_count()


func _make_tint(node_name: String, lift: float) -> WorkRadiusView:
	var tint := WorkRadiusView.new()
	tint.name = node_name
	add_child(tint)
	tint.setup(_map_view)
	tint.position.y = lift
	tint.mark_as_overlay()
	return tint


## One line along every tile edge of the area, following the ground.
func _grid_mesh(area: Rect2i) -> ArrayMesh:
	var points := PackedVector3Array()
	for y in range(area.position.y, area.end.y + 1):
		for x in range(area.position.x, area.end.x):
			points.append(_corner(x, y))
			points.append(_corner(x + 1, y))
	for x in range(area.position.x, area.end.x + 1):
		for y in range(area.position.y, area.end.y):
			points.append(_corner(x, y))
			points.append(_corner(x, y + 1))
	var mesh := ArrayMesh.new()
	if points.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	return mesh


func _corner(x: int, y: int) -> Vector3:
	return _map_view.tile_units_to_world(Vector2(x, y)) + Vector3(0, GRID_LIFT, 0)
