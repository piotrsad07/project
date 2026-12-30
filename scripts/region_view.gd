class_name RegionView
extends Node3D
## What the world around the village looks like on the map: travellers walking across it and
## the rival hamlet's houses and claim posts. Click a traveller to see where they are going.

signal clicked(text: String)

const TRAVELLER_COLOR := Color(0.55, 0.55, 0.62)
const POST_COLOR := Color(0.7, 0.25, 0.2)
const MESSENGER_COLOR := Color(0.85, 0.7, 0.2)
## Walking speed of a traveller, in tiles a second at normal speed.
const WALK_SPEED := 1.6
## Where the hamlet's houses stand, from the middle of its claim.
const HOUSE_SPOTS: Array[Vector2i] = [Vector2i(-3, -1), Vector2i(1, -3), Vector2i(1, 2)]

## How close to their feet a click must land, in tiles.
@export var pick_radius_tiles: float = 0.8

var _state: GameState
var _map_view: MapView
var _camera_rig: CameraController
var _pathfinding: PathfindingService
var _busy_check: Callable
var _hamlet := Node3D.new()
var _claim_shown := Vector3i(-1, -1, -1)
## {"model": UnitModel, "path": [Vector2i], "at": Vector2, "text": String}
var _walkers: Array[Dictionary] = []


func setup(system: RegionSystem, state: GameState, map_view: MapView, camera_rig: CameraController,
		pathfinding: PathfindingService, busy_check: Callable) -> void:
	_state = state
	_map_view = map_view
	_camera_rig = camera_rig
	_pathfinding = pathfinding
	_busy_check = busy_check
	add_child(_hamlet)
	state.region.changed.connect(_refresh_hamlet)
	system.traveller_passing.connect(_on_traveller)
	_refresh_hamlet()


func traveller_count() -> int:
	return _walkers.size()


func _process(delta: float) -> void:
	if _state == null or _state.clock.paused:
		return
	for walker in _walkers.duplicate():
		_step(walker, delta * _state.clock.speed * WALK_SPEED)


func _step(walker: Dictionary, distance: float) -> void:
	var path: Array = walker["path"]
	var at: Vector2 = walker["at"]
	while distance > 0.0 and not path.is_empty():
		var target := Worker.tile_centre(path[0])
		var gap := at.distance_to(target)
		if gap <= distance:
			at = target
			distance -= gap
			path.pop_front()
		else:
			at = at.move_toward(target, distance)
			distance = 0.0
	walker["at"] = at
	var model: UnitModel = walker["model"]
	model.position = _map_view.tile_units_to_world(at)
	if path.is_empty():
		model.queue_free()
		_walkers.erase(walker)


func _on_traveller(person: String, from_place: String, to_place: String) -> void:
	_walk(_crossing(), TRAVELLER_COLOR, "%s, on the way from %s to %s" % [person, from_place, to_place])


## The lord's messenger walks in from the edge of the map to the village and leaves the news.
func show_messenger(text: String) -> void:
	_walk(_way_in(), MESSENGER_COLOR, text)


func _walk(path: Array[Vector2i], colour: Color, text: String) -> void:
	if path.is_empty():
		return
	var model := UnitModel.create(colour, _map_view.settings.tile_size)
	add_child(model)
	var walker := {"model": model, "path": path, "at": Worker.tile_centre(path[0]), "text": text}
	_walkers.append(walker)
	_step(walker, 0.001)


## A walkable way from one side of the map to the other ([] if a few tries find none).
func _crossing() -> Array[Vector2i]:
	var area := _state.map.rect()
	for _attempt in 12:
		var from := Vector2i(area.position.x, randi_range(area.position.y, area.end.y - 1))
		var to := Vector2i(area.end.x - 1, randi_range(area.position.y, area.end.y - 1))
		if randf() < 0.5:
			var swap := from
			from = to
			to = swap
		var path := _pathfinding.find_path(from, to)
		if not path.is_empty():
			return path
	return []


## From the map edge to a door of the first building; across the map if there is none.
func _way_in() -> Array[Vector2i]:
	var area := _state.map.rect()
	for building in _state.buildings:
		for cell in building.cells():
			for side: Vector2i in [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
				var path := _pathfinding.find_path(Vector2i(area.position.x, cell.y), cell + side)
				if not path.is_empty():
					return path
	return _crossing()


func _refresh_hamlet() -> void:
	var region := _state.region
	var claim := Vector3i(region.claim_centre.x, region.claim_centre.y, region.claim_radius)
	if claim == _claim_shown:
		return
	_claim_shown = claim
	for child in _hamlet.get_children():
		child.queue_free()
	if region.claim_radius <= 0:
		return
	var house: BuildingDef = load("res://data/buildings/house.tres")
	for offset in HOUSE_SPOTS:
		var model := BuildingModel.create(house, _map_view.settings.tile_size)
		_hamlet.add_child(model)
		model.position = _map_view.tile_units_to_world(Vector2(region.claim_centre + offset) + Vector2.ONE)
	var post := BoxMesh.new()
	post.size = Vector3(0.15, 0.9, 0.15)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = POST_COLOR
	post.material = paint
	for i in 24:
		var spot := Vector2(region.claim_centre) + Vector2.from_angle(TAU * i / 24.0) * region.claim_radius
		if _state.is_on_map(Vector2i(spot.floor())):
			var mesh := MeshInstance3D.new()
			mesh.mesh = post
			_hamlet.add_child(mesh)
			mesh.position = _map_view.tile_units_to_world(spot) + Vector3(0, 0.45, 0)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("select_building") or _walkers.is_empty():
		return
	if _busy_check.is_valid() and _busy_check.call():
		return
	var hit: Variant = _camera_rig.ground_point_at(get_viewport().get_mouse_position())
	if hit == null:
		return
	var ground := _map_view.world_to_tile_units(hit as Vector3)
	for walker in _walkers:
		if ground.distance_to(walker["at"]) <= pick_radius_tiles:
			get_viewport().set_input_as_handled()
			clicked.emit(walker["text"])
			return
