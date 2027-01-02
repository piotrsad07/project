class_name CameraJumps
extends RefCounted
## Takes the camera to things: buildings, tiles and settlers, opening their panels, following
## one settler, and news
## lines the player can click to go there.

## Set by Main once the selectors exist.
var selector: WorkerSelector
var building_selector: BuildingSelector
var _camera_rig: CameraController
var _map_view: MapView
var _message_label: MessageLabel
var _workers: WorkerSystem
var _scrolls: ScrollStack


func _init(camera_rig: CameraController, map_view: MapView, message_label: MessageLabel,
		workers: WorkerSystem, scrolls: ScrollStack) -> void:
	_camera_rig = camera_rig
	_map_view = map_view
	_message_label = message_label
	_workers = workers
	_scrolls = scrolls


## Glides the camera to the middle of a building.
func to_building(building: PlacedBuilding) -> void:
	_camera_rig.focus_on(_map_view.footprint_center(building.grid_position, building.size()))


## Glides the camera to the middle of one tile.
func to_cell(cell: Vector2i) -> void:
	_camera_rig.focus_on(_map_view.footprint_center(cell, Vector2i(1, 1)))


## Glides the camera to a worker, or to its workplace while it is inside (it can't be seen then).
func to_worker(worker: Worker) -> void:
	_camera_rig.focus_on(world_position(worker))


## The one "jump to this settler" call: rolls up an open scroll, selects them (their panel
## opens) and glides there. False if they are no longer in the village, or a letter is waiting.
func jump_to(worker: Worker) -> bool:
	if worker == null or not _workers.workers.has(worker):
		return false
	if not _scrolls.can_replace():
		return false
	_scrolls.close()
	selector.select(worker)
	if not _camera_rig.is_following():
		to_worker(worker)
	return true


## The one "open this building" call: rolls up an open scroll, selects it (its panel opens)
## and glides there. False for a pile, a building that is gone, or while a letter is waiting.
func open_building(building: PlacedBuilding, buildings: Array[PlacedBuilding]) -> bool:
	if building == null or building.type.is_pile or not buildings.has(building):
		return false
	if not _scrolls.can_replace():
		return false
	_scrolls.close()
	building_selector.select_cell(building.grid_position)
	to_building(building)
	return true


## Stay on the selected settler, or let go.
func toggle_follow() -> void:
	if _camera_rig.is_following():
		_camera_rig.cancel_focus()
		_message_label.show_message("Stopped following")
	elif selector.selected() == null:
		_message_label.show_message("Click a settler first, then press %s to follow them" % KeyBindings.label(&"follow_settler"))
	else:
		start_following(selector.selected())


func start_following(worker: Worker) -> void:
	_follow(worker)
	_message_label.show_message("Following %s" % worker.display_name)


## Following moves over to the newly picked settler, and ends with no selection.
func on_selection_changed(worker: Worker) -> void:
	if not _camera_rig.is_following():
		return
	if worker == null:
		_camera_rig.cancel_focus()
	else:
		_follow(worker)


## Where the camera looks for a settler: their feet, or the building they are inside.
func world_position(worker: Worker) -> Vector3:
	var inside := worker.indoor_building()
	if inside != null:
		return _map_view.footprint_center(inside.grid_position, inside.size())
	return _map_view.tile_units_to_world(worker.walker.position)


## News about a settler: clicking it jumps to them, or to the spot if they are gone.
## With no settler it is a plain message.
func settler_news(text: String, who: Worker = null) -> void:
	if who == null:
		_message_label.show_message(text)
		return
	_message_label.show_message(text, func() -> void:
		if not jump_to(who):
			to_worker(who))


## News about a building: clicking it glides there.
func building_news(text: String, where: PlacedBuilding) -> void:
	_message_label.show_message(text, to_building.bind(where))


func _follow(worker: Worker) -> void:
	_camera_rig.follow(world_position.bind(worker))
