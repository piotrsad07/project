class_name EntranceMarkers
extends Node3D
## Debug view: a small gold marker on the entrance tile of every building (the tile workers
## walk to). Hidden at the start; the `debug_entrances` key (E) shows and hides it.

const MARKER_HEIGHT := 0.08
const MARKER_COLOR := Color(1.0, 0.8, 0.1)

var _map_view: MapView
var _markers: Dictionary[PlacedBuilding, MeshInstance3D] = {}
var _mesh: CylinderMesh


func setup(state: GameState, map_view: MapView) -> void:
	_map_view = map_view
	visible = false
	var t := map_view.settings.tile_size
	_mesh = CylinderMesh.new()
	_mesh.top_radius = t * 0.2
	_mesh.bottom_radius = t * 0.2
	_mesh.height = 0.04
	var material := StandardMaterial3D.new()
	material.albedo_color = MARKER_COLOR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mesh.material = material
	state.building_placed.connect(_on_building_placed)
	state.building_removed.connect(_on_building_removed)
	state.building_moved.connect(func(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
		_on_building_removed(building)
		_on_building_placed(building))
	for building in state.buildings:
		_on_building_placed(building)


func _unhandled_input(event: InputEvent) -> void:
	if DebugKeys.pressed(event, &"debug_entrances"):
		visible = not visible


## How many markers exist (one per building).
func marker_count() -> int:
	return _markers.size()


## The marker of a building (null if it has none).
func marker_of(building: PlacedBuilding) -> MeshInstance3D:
	return _markers.get(building)


func _on_building_placed(building: PlacedBuilding) -> void:
	if building.type.drag_line:
		return
	if building.upgrade_of != null:
		return   # same door as the building being upgraded
	var marker := MeshInstance3D.new()
	PhotoMode.mark_overlay(marker)
	marker.name = "Entrance_%d_%d" % [building.grid_position.x, building.grid_position.y]
	marker.mesh = _mesh
	marker.position = _map_view.footprint_center(building.entrance_cell(), Vector2i.ONE) + Vector3(0, MARKER_HEIGHT, 0)
	add_child(marker)
	_markers[building] = marker


func _on_building_removed(building: PlacedBuilding) -> void:
	if _markers.has(building):
		_markers[building].queue_free()
		_markers.erase(building)
