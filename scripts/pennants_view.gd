class_name PennantsView
extends Node3D
## A small pennant over the door of every house where a child has been born, in a colour of the
## family living there.

const POLE_COLOR := Color(0.3, 0.2, 0.12)
const FLAG_COLORS: Array[Color] = [Color(0.72, 0.16, 0.16), Color(0.16, 0.34, 0.68),
		Color(0.86, 0.66, 0.16), Color(0.2, 0.5, 0.28), Color(0.52, 0.26, 0.6), Color(0.88, 0.45, 0.14)]
const POLE_HEIGHT := 1.5

var _state: GameState
var _system: WorkerSystem
var _map_view: MapView
var _materials: Dictionary[Color, StandardMaterial3D] = {}


func setup(state: GameState, system: WorkerSystem, map_view: MapView) -> void:
	_state = state
	_system = system
	_map_view = map_view
	system.ties.houses.changed.connect(_redraw)
	state.building_removed.connect(func(_building: PlacedBuilding) -> void: _redraw())
	state.building_moved.connect(func(_building: PlacedBuilding, _old: Array[Vector2i]) -> void: _redraw())
	_redraw()


## How many pennants fly. Used by tests.
func count() -> int:
	return int(get_child_count() / 2.0)


func _redraw() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var tile := _map_view.settings.tile_size
	for house in _state.buildings:
		if not house.type.is_house() or not HouseMemory.has_birth(house):
			continue
		# Beside the door, on the corner of the doorstep.
		var at := _map_view.footprint_center(house.entrance_cell(), Vector2i.ONE) + Vector3(0.38, 0, -0.38) * tile
		_add_box(at + Vector3(0, POLE_HEIGHT / 2.0, 0) * tile, Vector3(0.06, POLE_HEIGHT, 0.06) * tile, POLE_COLOR)
		_add_box(at + Vector3(0.18, POLE_HEIGHT - 0.14, 0) * tile, Vector3(0.34, 0.22, 0.03) * tile, _color_of(house))


func _color_of(house: PlacedBuilding) -> Color:
	var family := _system.family.house_family(house)
	return FLAG_COLORS[absi(hash(family)) % FLAG_COLORS.size()]


func _add_box(at: Vector3, size: Vector3, color: Color) -> void:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[color] = material
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _materials[color]
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
