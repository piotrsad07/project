class_name ClearingMarksView
extends Node3D
## An orange marker floating over every tree or stump marked to be cleared.

const MARK_COLOR := Color(1.0, 0.55, 0.05)
const MARK_SIZE := 0.35
## Height of the marker above the ground: over a tree's leaves, or just over a stump.
const TREE_LIFT := 2.45
const STUMP_LIFT := 0.65

var _state: GameState
var _map_view: MapView
var _markers: MultiMeshInstance3D
var _dirty: bool = false


func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * MARK_SIZE
	var material := StandardMaterial3D.new()
	material.albedo_color = MARK_COLOR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	_markers = MultiMeshInstance3D.new()
	PhotoMode.mark_overlay(_markers)
	_markers.multimesh = multimesh
	_markers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_markers)
	state.clearing.changed.connect(_queue_redraw)
	state.tile_changed.connect(func(_cell: Vector2i) -> void: _queue_redraw())
	_redraw()


## How many markers are drawn. Used by tests.
func marker_count() -> int:
	return _markers.multimesh.instance_count


func _queue_redraw() -> void:
	_dirty = true


## Many marks can change in one frame, so the markers are redrawn at most once per frame.
func _process(_delta: float) -> void:
	if _dirty:
		_redraw()


func _redraw() -> void:
	_dirty = false
	var cells := _state.clearing.cells()
	_markers.multimesh.instance_count = cells.size()
	var tilt := Basis(Vector3(1, 0, 1).normalized(), PI / 4.0)   # a box on its corner
	for i in cells.size():
		var lift := TREE_LIFT if _state.map.get_tile(cells[i].x, cells[i].y) == MapData.Tile.TREE else STUMP_LIFT
		var origin := _map_view.ground_transform(cells[i]).origin + Vector3(0, lift, 0)
		_markers.multimesh.set_instance_transform(i, Transform3D(tilt, origin))
