class_name WorkerSelector
extends Node3D
## Click a settler in the world (when no other tool is in use) to select them: a gold ring
## follows them (the workplace box while they are inside) and the settler panel opens.
## Right-click or Escape (select_cancel) deselects; a click that hits no settler deselects too
## and is passed on, so the BuildingSelector can still select a building there.
## Left click is select_building. Settlers inside a building can't be clicked (they are hidden);
## select() picks them from elsewhere (the Jobs scroll).

## Sent when the selection changes (null = nothing selected).
signal selection_changed(worker: Worker)
## A settler was double-clicked in the world.
signal double_clicked(worker: Worker)

## How close to a settler's feet a click must land, in tiles. A bit more than the body,
## because the camera looks down at an angle and the click hits the ground behind the head.
@export var pick_radius_tiles: float = 0.8

var _system: WorkerSystem
var _map_view: MapView
var _camera_rig: CameraController
## Asked before each click: true while another tool (placing, demolishing...) uses the mouse.
var _busy_check: Callable
var _selected: Worker
var _ring: HoverHighlight


func setup(state: GameState, system: WorkerSystem, map_view: MapView, camera_rig: CameraController, busy_check: Callable = Callable()) -> void:
	_system = system
	_map_view = map_view
	_camera_rig = camera_rig
	_busy_check = busy_check
	_ring = HoverHighlight.new()
	_ring.name = "SelectedWorkerRing"
	add_child(_ring)
	_ring.setup(state, map_view)
	system.worker_removed.connect(func(gone: Worker) -> void:
		if gone == _selected:
			deselect())


## The selected settler, or null.
func selected() -> Worker:
	return _selected


## The ring under the selected settler. Used by tests.
func ring() -> HoverHighlight:
	return _ring


## Selects this settler (null deselects).
func select(worker: Worker) -> void:
	if worker == null:
		deselect()
		return
	if worker == _selected:
		return
	_selected = worker
	_ring.show_worker(worker)
	selection_changed.emit(worker)


func deselect() -> void:
	if _selected == null:
		return
	_selected = null
	_ring.clear()
	selection_changed.emit(null)


## The visible settler nearest to this ground point within pick_radius_tiles, or null.
func worker_near(ground_point: Vector3) -> Worker:
	var at := _map_view.world_to_tile_units(ground_point)
	var best: Worker = null
	var best_distance := pick_radius_tiles
	for worker in _system.workers:
		if worker.is_indoors():
			continue
		var distance := worker.walker.position.distance_to(at)
		if distance <= best_distance:
			best = worker
			best_distance = distance
	return best


func _unhandled_input(event: InputEvent) -> void:
	if _busy_check.is_valid() and _busy_check.call():
		return
	if event.is_action_pressed("select_cancel") and _selected != null:
		deselect()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("select_building"):
		var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
		var worker: Worker = worker_near(hit as Vector3) if hit != null else null
		if worker == null:
			deselect()
			return
		select(worker)
		if event is InputEventMouseButton and (event as InputEventMouseButton).double_click:
			double_clicked.emit(worker)
		get_viewport().set_input_as_handled()
