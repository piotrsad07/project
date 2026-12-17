class_name BuildingsView
extends Node3D
## Draws a placeholder model for every building in the game state.

var _map_view: MapView
## The model drawn for each building, so it can be removed again.
var _models: Dictionary[PlacedBuilding, Node3D] = {}


## Starts listening to the game state for new buildings.
func setup(state: GameState, map_view: MapView) -> void:
	_map_view = map_view
	state.building_placed.connect(_on_building_placed)
	state.building_removed.connect(_on_building_removed)
	for building in state.buildings:
		_on_building_placed(building)


func _on_building_placed(building: PlacedBuilding) -> void:
	var model := BuildingModel.create(building.type, _map_view.settings.tile_size)
	model.name = "%s_%d_%d" % [building.type.id, building.grid_position.x, building.grid_position.y]
	model.position = _map_view.footprint_center(building.grid_position, building.size())
	model.set_rotation_degrees_cw(building.rotation_degrees)
	add_child(model)
	_models[building] = model


func _on_building_removed(building: PlacedBuilding) -> void:
	if _models.has(building):
		_models[building].queue_free()
		_models.erase(building)
