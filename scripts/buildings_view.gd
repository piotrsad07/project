class_name BuildingsView
extends Node3D
## Draws a placeholder box for every building in the game state.

var _map_view: MapView


## Starts listening to the game state for new buildings.
func setup(state: GameState, map_view: MapView) -> void:
	_map_view = map_view
	state.building_placed.connect(_on_building_placed)
	for building in state.buildings:
		_on_building_placed(building)


## Size of a building's box: its footprint (with a small gap) and its height.
static func box_size(type: BuildingType, tile_size: float) -> Vector3:
	return Vector3(type.footprint.x * tile_size - 0.2, type.height, type.footprint.y * tile_size - 0.2)


func _on_building_placed(building: PlacedBuilding) -> void:
	var size := box_size(building.type, _map_view.settings.tile_size)
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = building.type.color
	mesh.material = material
	var box := MeshInstance3D.new()
	box.name = "%s_%d_%d" % [building.type.id, building.grid_position.x, building.grid_position.y]
	box.mesh = mesh
	box.position = _map_view.footprint_center(building.grid_position, building.type.footprint)
	box.position.y = size.y / 2.0
	add_child(box)
