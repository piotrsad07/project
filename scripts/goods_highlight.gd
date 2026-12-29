class_name GoodsHighlight
extends KindHighlightView
## "Show where": boxes over the buildings holding a good and rings under the settlers carrying it,
## until a right-click or Esc (select_cancel). Follows the goods as they move. View only.

const RING_RADIUS_TILES := 0.55
const RING_HEIGHT := 0.04

var _workers: WorkerSystem
var _good: ResourceDef
var _rings: Array[MeshInstance3D] = []


func set_workers(workers: WorkerSystem) -> void:
	_workers = workers


## Starts highlighting this good (null stops).
func show_good(good: ResourceDef) -> void:
	_good = good
	_refresh()
	_process(0.0)


func shown_good() -> ResourceDef:
	return _good


## Settlers ringed now. Used by tests.
func ring_count() -> int:
	return _rings.filter(func(ring: MeshInstance3D) -> bool: return ring.visible).size()


func _unhandled_input(event: InputEvent) -> void:
	if _good != null and event.is_action_pressed("select_cancel"):
		show_good(null)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	var holding: Array[Worker] = []
	if _good != null:
		if GoodsHolders.buildings(_state, _good) != _shown:
			_refresh()
		holding = GoodsHolders.carriers(_workers.workers, _good)
	while _rings.size() < holding.size():
		_rings.append(_make_ring())
	for i in _rings.size():
		_rings[i].visible = i < holding.size()
		if i < holding.size():
			_rings[i].position = _map_view.tile_units_to_world(holding[i].walker.position) \
				+ Vector3(0, RING_HEIGHT, 0)


## Rebuilds the building boxes. The rings are kept in a separate list, so they are made again.
func _refresh() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_rings.clear()
	_shown = []
	if _good == null:
		return
	_shown = GoodsHolders.buildings(_state, _good)
	for building in _shown:
		_add_box(building)


func _make_ring() -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = RING_RADIUS_TILES * _map_view.settings.tile_size
	mesh.bottom_radius = mesh.top_radius
	mesh.height = RING_HEIGHT
	mesh.material = _material
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	PhotoMode.mark_overlay(ring)
	add_child(ring)
	return ring
