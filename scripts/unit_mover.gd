class_name UnitMover
extends Node3D
## Moves this node smoothly along a list of world-space waypoints (3D positions). The walking
## itself is a RouteWalker (in /logic) working on the ground plane (X and Z); this node only
## copies its position and turns the model. Knows nothing about the grid: how fast it goes
## comes from `speed_factor`, a function you give it that says "how fast is it here compared
## with normal?" (1.0 normal, 2.0 twice as fast).
## Used by the debug path tool. Workers walk in the rules instead (Worker.walker) and their
## WorkerAgent only draws them.
##
## Corners: with `corner_radius` above 0 and a `corner_check`, a unit cuts each corner
## along a smooth curve instead of turning on the spot. The last waypoint is never cut.

## Sent once when the last waypoint has been reached.
signal finished

## Speed in metres per second when the factor is 1.0.
@export var base_speed: float = 3.0
## How far before a corner (in metres) the unit starts curving round it. 0 = never round corners.
@export var corner_radius: float = 0.0

## Takes a world position (Vector3) and returns a speed factor (float).
## Without one, the factor is always 1.0.
var speed_factor: Callable = Callable()
## Takes two world positions (from, to) and returns true if walking straight between them
## is safe. A corner is only rounded if the straight cut across it passes this check.
## Without one, no corner is rounded.
var corner_check: Callable = Callable()
## The model that is turned to face the way the unit walks (optional, e.g. a UnitModel).
## Only this child turns; the mover itself keeps its orientation.
var model: Node3D = null
## How eagerly the model turns, in 1/seconds (see Facing). Taken from UnitDef.turn_speed.
var turn_speed: float = 8.0
## The direction the unit is moving in right now (a unit vector), or zero before it moves.
var heading: Vector3 = Vector3.ZERO
## Takes a world position and returns the ground height there (unset = keep the height).
var ground_height: Callable

var _walker: RouteWalker = RouteWalker.new()
var _waypoints: Array[Vector3] = []


func _init() -> void:
	_walker.speed_factor = func(at: Vector2) -> float: return _factor_at(at)
	_walker.corner_check = func(from: Vector2, to: Vector2) -> bool: return _cut_is_clear(from, to)
	_walker.finished.connect(func() -> void: finished.emit())


## Starts walking to each waypoint in turn, from where the unit is now.
func follow(waypoints: Array[Vector3]) -> void:
	_waypoints = waypoints.duplicate()
	_sync_settings()
	var flat: Array[Vector2] = []
	for waypoint in waypoints:
		flat.append(_flat(waypoint))
	_walker.follow(flat)


func is_moving() -> bool:
	return _walker.is_moving()


## Makes the unit turn to look along a direction (the height is ignored). It turns smoothly,
## like any other turn, and only if it has a `model`.
func face(direction: Vector3) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() > 0.0001:
		heading = flat.normalized()
		_walker.heading = _flat(heading)


## The waypoints it still has to reach, in order (empty when it isn't moving).
func upcoming_waypoints() -> Array[Vector3]:
	var left := _walker.upcoming_waypoints().size()
	var result: Array[Vector3] = []
	result.assign(_waypoints.slice(_waypoints.size() - left))
	return result


## Speed right now, in metres per second, at the unit's current position.
func current_speed() -> float:
	if speed_factor.is_valid():
		return base_speed * (speed_factor.call(position) as float)
	return base_speed


func _process(delta: float) -> void:
	advance(delta)


## Moves the unit for `delta` seconds. Time left over after finishing a step is spent on
## the next one, so it never stops or overshoots at a waypoint.
func advance(delta: float) -> void:
	_sync_settings()
	_walker.position = _flat(position)
	_walker.advance(delta)
	position = Vector3(_walker.position.x, position.y, _walker.position.y)
	if ground_height.is_valid():
		position.y = ground_height.call(position) as float
	if _walker.heading != Vector2.ZERO:
		heading = Vector3(_walker.heading.x, 0.0, _walker.heading.y)
	_turn_model(delta)


func _sync_settings() -> void:
	_walker.speed = base_speed
	_walker.corner_radius = corner_radius
	_walker.position = _flat(position)


func _factor_at(at: Vector2) -> float:
	return speed_factor.call(Vector3(at.x, position.y, at.y)) as float if speed_factor.is_valid() else 1.0


func _cut_is_clear(from: Vector2, to: Vector2) -> bool:
	if not corner_check.is_valid():
		return false
	return corner_check.call(Vector3(from.x, position.y, from.y), Vector3(to.x, position.y, to.y)) as bool


func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


## Turns the model toward the current heading a little, never snapping.
func _turn_model(delta: float) -> void:
	if model == null or heading == Vector3.ZERO:
		return
	model.rotation.y = Facing.turn_toward(model.rotation.y, Facing.yaw_for(heading), turn_speed, delta)
