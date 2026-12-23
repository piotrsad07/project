class_name RouteView
extends Node3D
## A dotted line on the ground from each shown settler to where they are walking, with a
## bigger mark at the end. It follows the hills and shrinks as they walk. View only.

## Space between two dots, in tiles.
const DOT_SPACING := 0.4
const DOT_SIZE := 0.12
const END_SIZE := 0.4
const DOT_HEIGHT := 0.02
const LIFT := 0.05
const DOT_COLOR := Color(1.0, 0.82, 0.2, 0.85)

var _map_view: MapView
var _dots: MultiMeshInstance3D
var _ends: MultiMeshInstance3D
var _workers: Array[Worker] = []
var _dot_count := 0
var _end_count := 0


func setup(map_view: MapView) -> void:
	_map_view = map_view
	var t := map_view.settings.tile_size
	_dots = _make_layer("RouteDots", DOT_SIZE * t / 2.0)
	_ends = _make_layer("RouteEnds", END_SIZE * t / 2.0)


## Whose routes to draw (empty hides everything).
func show_workers(workers: Array[Worker]) -> void:
	_workers = workers
	refresh()


## How many dots and end marks are drawn. Used by tests.
func dot_count() -> int:
	return _dot_count


func end_count() -> int:
	return _end_count


func _process(_delta: float) -> void:
	if not _workers.is_empty():
		refresh()


func refresh() -> void:
	var dots: Array[Vector3] = []
	var ends: Array[Vector3] = []
	for worker in _workers:
		var waypoints := worker.walker.upcoming_waypoints()
		if waypoints.is_empty() or worker.is_indoors():
			continue
		var points: Array[Vector2] = [worker.walker.shown_position()]
		points.append_array(waypoints)
		_add_dots(points, dots)
		ends.append(_on_ground(points[points.size() - 1]))
	_dot_count = dots.size()
	_end_count = ends.size()
	_fill(_dots, dots)
	_fill(_ends, ends)


## Spaces the dots from the destination backwards, so they stay put while the settler walks.
func _add_dots(points: Array[Vector2], into: Array[Vector3]) -> void:
	var next := DOT_SPACING
	var walked := 0.0
	for i in range(points.size() - 1, 0, -1):
		var from := points[i]
		var to := points[i - 1]
		var length := from.distance_to(to)
		while next <= walked + length:
			into.append(_on_ground(from.lerp(to, (next - walked) / length)))
			next += DOT_SPACING
		walked += length


func _on_ground(tile_units: Vector2) -> Vector3:
	return _map_view.tile_units_to_world(tile_units) + Vector3(0.0, LIFT, 0.0)


func _make_layer(node_name: String, radius: float) -> MultiMeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = DOT_HEIGHT
	mesh.radial_segments = 10
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = DOT_COLOR
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = multimesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PhotoMode.mark_overlay(node)
	add_child(node)
	return node


func _fill(node: MultiMeshInstance3D, spots: Array[Vector3]) -> void:
	node.visible = not spots.is_empty()
	node.multimesh.instance_count = spots.size()
	for i in spots.size():
		node.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
