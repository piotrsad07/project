class_name BattleMarksView
extends Node3D
## Scorched ground and grave crosses where settlers fought, fading with age.

const SCORCH_COLOR := Color(0.12, 0.09, 0.07)
const CROSS_COLOR := Color(0.5, 0.35, 0.2)

var _state: GameState
var _map_view: MapView
var _days := 1


func setup(state: GameState, days: int, map_view: MapView) -> void:
	_state = state
	_days = maxi(days, 1)
	_map_view = map_view
	state.saga.changed.connect(_build)
	_build()


func _build() -> void:
	for child in get_children():
		child.queue_free()
	var tile := _map_view.settings.tile_size
	for mark in _state.saga.marks:
		var left := clampf(1.0 - float(_state.clock.day() - mark.z) / _days, 0.2, 1.0)
		var cell := Vector2i(mark.x, mark.y)
		if mark.w == 0:
			_add(Vector3(0.9, 0.02, 0.9) * tile, Color(SCORCH_COLOR, 0.6 * left), cell, 0.02 * tile)
		else:
			_add(Vector3(0.1, 0.7, 0.1) * tile, Color(CROSS_COLOR, left), cell, 0.35 * tile)
			_add(Vector3(0.4, 0.1, 0.1) * tile, Color(CROSS_COLOR, left), cell, 0.5 * tile)


func _add(size: Vector3, color: Color, cell: Vector2i, lift: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = _map_view.footprint_center(cell, Vector2i.ONE) + Vector3(0.0, lift, 0.0)
	add_child(node)
