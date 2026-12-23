class_name WorkRadiusView
extends Node3D
## Tints the tiles inside a building's work radius (where its woodcutters look for trees).
## Used for a selected building and for the placement preview.

const TINT := Color(0.95, 0.85, 0.3, 0.28)
## Height above the ground, so the tint doesn't flicker against the grass.
const LIFT := 0.03

var _map_view: MapView
var _tiles: MultiMeshInstance3D
var _material: StandardMaterial3D
var _shown_tiles: Array[Vector2i] = []


func setup(map_view: MapView) -> void:
	_map_view = map_view
	var t := map_view.settings.tile_size
	var plane := PlaneMesh.new()
	plane.size = Vector2(t * 0.96, t * 0.96)
	_material = StandardMaterial3D.new()
	_material.albedo_color = TINT
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plane.material = _material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = plane
	_tiles = MultiMeshInstance3D.new()
	_tiles.name = "WorkRadiusTiles"
	_tiles.multimesh = multimesh
	_tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tiles)
	hide_area()


## Shows the work radius of a building of this type placed here (hides it if it has none).
func show_area(type: BuildingDef, grid_position: Vector2i, turn_degrees: int) -> void:
	if type != null and type.field_help_radius > 0:
		_show_reach(type, grid_position, turn_degrees)
		return
	if type == null or type.work_radius <= 0:
		hide_area()
		return
	_show_tiles(TreeService.work_area(type, grid_position, turn_degrees), TINT)


## Shows a building's work area: its chosen rectangle, or the default circle if none was chosen.
func show_building_area(building: PlacedBuilding) -> void:
	if building != null and building.type.field_help_radius > 0:
		_show_reach(building.type, building.grid_position, building.rotation_degrees)
		return
	if building == null or building.type.work_radius <= 0:
		hide_area()
		return
	_show_tiles(building.work_area_cells(), TINT)


## Shows a rectangle of tiles in a colour (the preview while the player drags a work area).
func show_rect(rect: Rect2i, color: Color) -> void:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	_show_tiles(cells, color)


## Shows any set of tiles in a colour.
func show_cells(cells: Array[Vector2i], color: Color) -> void:
	_show_tiles(cells, color)


## Photo mode then hides the tint.
func mark_as_overlay() -> void:
	PhotoMode.mark_overlay(_tiles)


## The colour the tiles are drawn in right now. Used by tests.
func tint() -> Color:
	return _material.albedo_color


## The tiles whose fields a helper (apiary) would reach, left out where the map ends.
func _show_reach(type: BuildingDef, grid_position: Vector2i, turn_degrees: int) -> void:
	var cells := Pollination.reach_cells(type, grid_position, turn_degrees)
	_show_tiles(cells.filter(_map_view.map.rect().has_point), TINT)


func _show_tiles(area: Array[Vector2i], color: Color) -> void:
	_material.albedo_color = color
	if area == _shown_tiles and visible:
		return
	_shown_tiles = area
	var multimesh := _tiles.multimesh
	multimesh.instance_count = area.size()
	for i in area.size():
		multimesh.set_instance_transform(i, _map_view.ground_transform(area[i]).translated(Vector3(0, LIFT, 0)))
	visible = true


func hide_area() -> void:
	visible = false
	_shown_tiles = []


## How many tiles are tinted right now (0 when hidden). Used by tests.
func shown_tile_count() -> int:
	return _shown_tiles.size() if visible else 0
