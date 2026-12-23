class_name KindHighlightView
extends Node3D
## While a building is selected, tints every other building of the same kind (upgrade tiers
## and construction sites included). View only.

const TINT := Color(1.0, 0.82, 0.2, 0.4)
## The box is a little bigger than the building so the two surfaces don't flicker.
const MARGIN := 1.1

var _state: GameState
var _map_view: MapView
var _material := StandardMaterial3D.new()
var _selected: PlacedBuilding
var _shown: Array[PlacedBuilding] = []


func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view
	_material.albedo_color = TINT
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var changed := func() -> void: _refresh.call_deferred()
	state.building_placed.connect(changed.unbind(1))
	state.building_removed.connect(changed.unbind(1))
	state.building_moved.connect(changed.unbind(2))
	state.construction_finished.connect(changed.unbind(2))


## The selected building (null clears the tint).
func show_kind_of(building: PlacedBuilding) -> void:
	_selected = building
	_refresh()


## The buildings tinted now. Used by tests.
func shown() -> Array[PlacedBuilding]:
	return _shown


func _refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_shown = []
	if _selected == null or not _state.buildings.has(_selected):
		return
	for building in _state.buildings:
		# An upgrade or a move in progress is a second entry for a building already counted.
		if building == _selected or building.upgrade_of != null or building.move_of != null:
			continue
		if not building.type.is_pile and BuildingKind.same(building.type, _selected.type):
			_shown.append(building)
			_add_box(building)


func _add_box(building: PlacedBuilding) -> void:
	var t := _map_view.settings.tile_size
	var size := building.size()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x * t, building.type.height, size.y * t) * MARGIN
	mesh.material = _material
	var box := MeshInstance3D.new()
	box.mesh = mesh
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.position = _map_view.footprint_center(building.grid_position, size) \
		+ Vector3(0.0, building.type.height / 2.0, 0.0)
	PhotoMode.mark_overlay(box)
	add_child(box)
