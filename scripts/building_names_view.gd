class_name BuildingNamesView
extends Node3D
## While show_building_names (Alt) is held, every building and site shows its name above it.
## Piles show nothing.

## How far above the roof the name floats, in metres.
@export var gap: float = 1.6

var _state: GameState
var _map_view: MapView


func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view


func _process(_delta: float) -> void:
	set_shown(Input.is_action_pressed("show_building_names"))


## Makes or removes the names. They are made once per hold.
func set_shown(on: bool) -> void:
	if not on:
		for label in get_children():
			remove_child(label)
			label.queue_free()
		return
	if get_child_count() > 0:
		return
	for building in _state.buildings:
		if not building.type.is_pile:
			_add_name(building)


func _add_name(building: PlacedBuilding) -> void:
	var label := Label3D.new()
	label.text = building.display_name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.no_depth_test = true
	label.pixel_size = 0.001
	label.font_size = 30
	label.outline_size = 8
	label.outline_modulate = UiPalette.CLOTH
	PhotoMode.mark_overlay(label)
	label.position = _map_view.footprint_center(building.grid_position, building.size()) \
			+ Vector3(0, building.type.height + gap, 0)
	add_child(label)
