class_name GardensView
extends Node3D
## Draws the kitchen gardens: a patch of earth with a few small plants, coloured after the
## gardener (flowers, vegetables or herbs).

const SOIL_COLOR := Color(0.36, 0.25, 0.16)
const PLANT_COLORS: Dictionary = {
	FreeTimeState.FLOWERS: [Color(0.9, 0.35, 0.45), Color(0.95, 0.8, 0.3), Color(0.6, 0.45, 0.85)],
	FreeTimeState.VEGETABLES: [Color(0.35, 0.6, 0.25), Color(0.72, 0.42, 0.66), Color(0.42, 0.68, 0.3)],
	FreeTimeState.HERBS: [Color(0.45, 0.65, 0.45), Color(0.6, 0.72, 0.5), Color(0.35, 0.55, 0.4)],
}
const PLANT_SPOTS: Array[Vector2] = [Vector2(-0.25, -0.22), Vector2(0.22, -0.25), Vector2(0.0, 0.02),
		Vector2(-0.22, 0.25), Vector2(0.26, 0.22)]

var _state: GameState
var _map_view: MapView
var _materials: Dictionary[Color, StandardMaterial3D] = {}


func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view
	state.free_time.gardens_changed.connect(_redraw)
	_redraw()


func _redraw() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var tile := _map_view.settings.tile_size
	for garden: Dictionary in _state.free_time.gardens.values():
		var centre := _map_view.footprint_center(garden["cell"], Vector2i.ONE)
		_add_box(centre + Vector3(0, 0.04, 0), Vector3(0.82, 0.08, 0.82) * Vector3(tile, 1.0, tile), SOIL_COLOR)
		var colors: Array = PLANT_COLORS.get(garden["style"], PLANT_COLORS[FreeTimeState.FLOWERS])
		for i in PLANT_SPOTS.size():
			var at := PLANT_SPOTS[i] * tile
			_add_box(centre + Vector3(at.x, 0.17, at.y), Vector3(0.14, 0.18, 0.14) * tile, colors[i % colors.size()])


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
