class_name HoverHighlight
extends Node3D
## A gold, see-through highlight in the world for whatever the mouse is over in the Jobs tab.
## Shows either a box over one building or a ring under one worker (never both).
## A worker that is inside its workplace (its model is hidden) gets the building box instead.
## View only: it changes no game rules.

@export var highlight_color: Color = Color(1.0, 0.82, 0.2, 0.45)
## Radius of the ring under a worker, in tiles.
@export var ring_radius_tiles: float = 0.55
## The box is a little bigger than the building so the two surfaces don't flicker.
@export var margin: float = 1.06

const RING_HEIGHT := 0.04
const RING_LIFT := 0.03

var _state: GameState
var _map_view: MapView
var _material: StandardMaterial3D
var _building_box: MeshInstance3D
var _worker_ring: MeshInstance3D
var _building: PlacedBuilding
var _worker: Worker
## The building the box was last placed over (so it isn't rebuilt every frame).
var _boxed: PlacedBuilding


## Builds the box and the ring (both hidden) and listens for demolished buildings.
func setup(state: GameState, map_view: MapView) -> void:
	_state = state
	_map_view = map_view
	_material = StandardMaterial3D.new()
	_material.albedo_color = highlight_color
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_building_box = _make_mesh_node("BuildingHighlight")
	_worker_ring = _make_mesh_node("WorkerHighlight")
	var ring := CylinderMesh.new()
	var radius := ring_radius_tiles * map_view.settings.tile_size
	ring.top_radius = radius
	ring.bottom_radius = radius
	ring.height = RING_HEIGHT
	ring.material = _material
	_worker_ring.mesh = ring
	state.building_removed.connect(_on_building_removed)
	state.building_moved.connect(func(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
		if building != _boxed:
			return
		_boxed = null   # so the box is rebuilt at the new spot
		if building == _building:
			_place_box(building))


## Highlights a building with a box. Null clears everything.
func show_building(building: PlacedBuilding) -> void:
	clear()
	if building == null:
		return
	_building = building
	_place_box(building)


## Follows a worker with a ring (or the workplace box while it is inside). Null clears everything.
func show_worker(worker: Worker) -> void:
	clear()
	if worker == null:
		return
	_worker = worker
	_update_worker()


## Hides the highlight.
func clear() -> void:
	_building = null
	_worker = null
	_building_box.visible = false
	_worker_ring.visible = false


func is_showing() -> bool:
	return _building_box.visible or _worker_ring.visible


func shown_building() -> PlacedBuilding:
	return _building


func shown_worker() -> Worker:
	return _worker


## Where the ring is in the world.
func ring_position() -> Vector3:
	return _worker_ring.position


func _process(_delta: float) -> void:
	if _worker != null:
		_update_worker()


func _make_mesh_node(node_name: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	PhotoMode.mark_overlay(node)
	node.name = node_name
	node.visible = false
	add_child(node)
	return node


func _update_worker() -> void:
	var indoors := _worker.indoor_building()
	if indoors != null:
		_worker_ring.visible = false
		_place_box(indoors)
		return
	_building_box.visible = false
	var ground := _map_view.tile_units_to_world(_worker.walker.position)
	_worker_ring.position = ground + Vector3(0, RING_LIFT, 0)
	_worker_ring.visible = true


func _place_box(building: PlacedBuilding) -> void:
	if building == _boxed and _building_box.visible:
		return   # already there (a worker inside is checked every frame)
	_boxed = building
	var t := _map_view.settings.tile_size
	var size := building.size()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x * t, building.type.height, size.y * t) * margin
	mesh.material = _material
	_building_box.mesh = mesh
	_building_box.position = _map_view.footprint_center(building.grid_position, size) \
		+ Vector3(0, building.type.height / 2.0, 0)
	_building_box.visible = true


func _on_building_removed(building: PlacedBuilding) -> void:
	if building == _building or (_worker != null and building == _worker.workplace):
		clear()
