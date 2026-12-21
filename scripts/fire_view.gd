class_name FireView
extends Node3D
## Draws flames on burning buildings and a bucket above each settler carrying water.
## It only reads the rules. Every 3D position comes from _flame_point / _bucket_point, so real
## ground height can be added in one place.

const FLAME_COLOR := Color(1.0, 0.45, 0.05, 0.9)
const BUCKET_COLOR := Color(0.25, 0.55, 0.95)
const FLAME_PLACES: Array[Vector2] = [Vector2(-0.25, -0.2), Vector2(0.25, 0.15), Vector2(-0.05, 0.28)]
const BUCKET_HEIGHT := 1.6

var _system: WorkerSystem
var _map_view: MapView
var _flames: Dictionary[PlacedBuilding, Node3D] = {}
var _buckets: Dictionary[Worker, MeshInstance3D] = {}
var _time: float = 0.0


func setup(system: WorkerSystem, map_view: MapView) -> void:
	_system = system
	_map_view = map_view


## The flames drawn on a building (null if none). Used by tests.
func flames_of(building: PlacedBuilding) -> Node3D:
	return _flames.get(building)


func _process(delta: float) -> void:
	_time += delta
	_show_flames()
	_show_buckets()


func _show_flames() -> void:
	var burning := _system.fire.burning()
	for building: PlacedBuilding in _flames.keys():
		if not burning.has(building):
			_flames[building].queue_free()
			_flames.erase(building)
	for building in burning:
		if not _flames.has(building):
			_flames[building] = _make_flames(building)
			add_child(_flames[building])
		var flicker := 1.0 + 0.15 * sin(_time * 12.0 + building.grid_position.x)
		_flames[building].scale = Vector3.ONE * (0.5 + building.flames) * flicker


func _show_buckets() -> void:
	var carriers := _system.workers.filter(func(worker: Worker) -> bool:
		return worker.state == Worker.State.TO_FIRE or worker.state == Worker.State.DOUSING)
	for worker: Worker in _buckets.keys():
		if not carriers.has(worker):
			_buckets[worker].queue_free()
			_buckets.erase(worker)
	for worker: Worker in carriers:
		if not _buckets.has(worker):
			_buckets[worker] = _make_bucket()
			add_child(_buckets[worker])
		_buckets[worker].position = _bucket_point(worker)


func _flame_point(building: PlacedBuilding) -> Vector3:
	return _map_view.footprint_center(building.grid_position, building.size()) + Vector3(0, building.type.height, 0)


func _bucket_point(worker: Worker) -> Vector3:
	return _map_view.tile_units_to_world(worker.walker.shown_position()) + Vector3(0, BUCKET_HEIGHT, 0)


func _make_flames(building: PlacedBuilding) -> Node3D:
	var root := Node3D.new()
	root.position = _flame_point(building)
	var material := StandardMaterial3D.new()
	material.albedo_color = FLAME_COLOR
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var width := building.type.footprint.x * _map_view.settings.tile_size
	for place in FLAME_PLACES:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.3
		cone.height = 0.9
		cone.material = material
		var flame := MeshInstance3D.new()
		flame.mesh = cone
		flame.position = Vector3(place.x * width, 0.45, place.y * width)
		root.add_child(flame)
	return root


func _make_bucket() -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.15
	mesh.height = 0.3
	var material := StandardMaterial3D.new()
	material.albedo_color = BUCKET_COLOR
	mesh.material = material
	var bucket := MeshInstance3D.new()
	bucket.mesh = mesh
	return bucket
