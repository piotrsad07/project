class_name WorkerAgent
extends Node3D
## The visible worker: a capsule drawn where its Worker (in /logic) is, turning toward the way
## it walks, with a small label above it showing its name and state (for debugging).
## It moves nothing itself: the Worker walks in the rules (WorkerSystem.move_workers), and this
## node copies its position every frame.

## Sent when the worker has walked its whole route (after its task dealt with the arrival).
signal finished

const LABEL_HEIGHT_FACTOR := 1.3
const LOG_COLOR := Color(0.45, 0.28, 0.14)

var worker: Worker
## The capsule model (turns toward the heading; the soft body pushes it, see set_body_offset).
var model: Node3D
## How eagerly the model turns, in 1/seconds (see Facing). Taken from UnitDef.turn_speed.
var turn_speed: float = 8.0
## How far the visible body (model and label) is pushed off the worker's real position by
## its soft body (see SoftSeparation and WorkersView). The real position never changes.
var body_offset: Vector3 = Vector3.ZERO
## The direction the worker faces (from the rules), in world space.
var heading: Vector3:
	get:
		return Vector3(worker.walker.heading.x, 0.0, worker.walker.heading.y)
var _service: PathfindingService
var _map_view: MapView
var _label: Label3D
## The log on the shoulder, shown while a woodcutter carries logs home.
var _carried_log: MeshInstance3D


func setup(worker_logic: Worker, _system: WorkerSystem, service: PathfindingService, map_view: MapView) -> void:
	worker = worker_logic
	_service = service
	_map_view = map_view
	turn_speed = worker.type.turn_speed
	_add_body()
	_add_carried_log()
	_add_label()
	_sync_position()
	worker.state_changed.connect(_update_label)
	worker.arrived.connect(func() -> void: finished.emit())


func _process(delta: float) -> void:
	_sync_position()
	_turn_model(delta)


## Walks the worker for `delta` seconds and draws it there. In the game WorkerSystem.move_workers
## does the walking; scene tests that step one worker by hand use this.
func advance(delta: float) -> void:
	worker.walk(delta)
	_sync_position()
	_turn_model(delta)


## Runs the worker's stuck safety net (see Worker.check_stuck) and draws it where it ends up.
func check_stuck() -> void:
	worker.check_stuck(_service)
	_sync_position()


## True while the worker walks a route.
func is_moving() -> bool:
	return worker.is_walking()


## The waypoints the worker still has to reach, in world space.
func upcoming_waypoints() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for point in worker.walker.upcoming_waypoints():
		result.append(_map_view.tile_units_to_world(point))
	return result


## Moves the visible body (model and label) to this offset from the real position.
func set_body_offset(offset: Vector3) -> void:
	body_offset = Vector3(offset.x, 0.0, offset.z)
	model.position = body_offset
	_label.position = Vector3(body_offset.x, _map_view.settings.tile_size * LABEL_HEIGHT_FACTOR, body_offset.z)


## Where the worker is drawn: its real position plus the soft-body offset.
func body_position() -> Vector3:
	return position + body_offset


## The soft body's radius in world units.
func body_radius() -> float:
	return worker.type.body_radius * _map_view.settings.tile_size


## True while a woodcutter carries logs home (the log on its shoulder shows).
func is_carrying_logs() -> bool:
	return worker.carried_amount > 0 and worker.job == null


func _sync_position() -> void:
	position = _map_view.tile_units_to_world(worker.walker.shown_position())


## Turns the model toward the worker's heading a little, never snapping.
func _turn_model(delta: float) -> void:
	if worker.walker.heading == Vector2.ZERO:
		return
	model.rotation.y = Facing.turn_toward(model.rotation.y, Facing.yaw_for(heading), turn_speed, delta)


func _add_body() -> void:
	model = UnitModel.create(worker.type.color, _map_view.settings.tile_size)
	add_child(model)


func _add_label() -> void:
	_label = Label3D.new()
	_label.name = "StateLabel"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.pixel_size = 0.008
	_label.font_size = 36
	_label.outline_size = 10
	_label.position = Vector3(0, _map_view.settings.tile_size * LABEL_HEIGHT_FACTOR, 0)
	add_child(_label)
	_update_label()


## Shows the name and state above the worker, and hides it while it works inside a building.
func _update_label() -> void:
	_label.text = "%s\n%s" % [worker.display_name, worker.state_text()]
	if worker.get("hunger_def") != null:
		_label.text += "\nHunger %d" % int(round(worker.hunger))
	visible = not worker.is_at_work()
	_carried_log.visible = is_carrying_logs()
	if _carried_log.visible and worker.carried_resource != null:
		(_carried_log.mesh.material as StandardMaterial3D).albedo_color = worker.carried_resource.color   # berries look red


## A log (tinted with the carried resource's colour) lying across the right shoulder, part of the model so it turns and sways with it.
func _add_carried_log() -> void:
	var t := _map_view.settings.tile_size
	var mesh := CylinderMesh.new()
	mesh.top_radius = t * 0.07
	mesh.bottom_radius = t * 0.07
	mesh.height = t * 0.6
	var material := StandardMaterial3D.new()
	material.albedo_color = LOG_COLOR
	mesh.material = material
	_carried_log = MeshInstance3D.new()
	_carried_log.name = "CarriedLog"
	_carried_log.mesh = mesh
	_carried_log.position = Vector3(t * 0.2, t * 0.75, 0)
	_carried_log.rotation = Vector3(PI / 2.0, 0, 0)   # lying along the walking direction
	_carried_log.visible = false
	model.add_child(_carried_log)
