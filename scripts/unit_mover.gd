class_name UnitMover
extends Node3D
## Moves this node smoothly along a list of world-space waypoints (3D positions).
## It walks in straight lines between them and knows nothing about the grid:
## how fast it goes comes from `speed_factor`, a function you give it that says
## "how fast is it here compared with normal?" (1.0 normal, 2.0 twice as fast).
## Kept apart from the pathfinding rules in /logic on purpose.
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

## Corners that turn less than this (in radians, about 6 degrees) are not worth rounding.
const MIN_TURN_TO_ROUND := 0.1

var _waypoints: Array[Vector3] = []
## Index of the first waypoint not passed yet.
var _next_index: int = 0
## What to do, in order: straight runs and corner curves. Each is a Dictionary with
## "to" (end of a straight run) or "curve" (a CornerCurve), and "passes" (the waypoint
## index that counts as passed once it is done).
var _steps: Array[Dictionary] = []
var _step_index: int = 0
var _curve_distance: float = 0.0
var _is_moving: bool = false


## Starts walking to each waypoint in turn, from where the unit is now.
func follow(waypoints: Array[Vector3]) -> void:
	_waypoints = waypoints.duplicate()
	_next_index = 0
	_step_index = 0
	_curve_distance = 0.0
	_is_moving = not _waypoints.is_empty()
	_steps = _plan_steps()


func is_moving() -> bool:
	return _is_moving


## Makes the unit turn to look along a direction (the height is ignored). It turns smoothly,
## like any other turn, and only if it has a `model`.
func face(direction: Vector3) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() > 0.0001:
		heading = flat.normalized()


## The waypoints it still has to reach, in order (empty when it isn't moving).
func upcoming_waypoints() -> Array[Vector3]:
	var result: Array[Vector3] = []
	if _is_moving:
		result.assign(_waypoints.slice(_next_index))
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
	_move(delta)
	_turn_model(delta)


## The movement part of advance().
func _move(delta: float) -> void:
	var time_left := delta
	while _is_moving and time_left > 0.0:
		var speed := current_speed()
		if speed <= 0.0:
			return
		var step := _steps[_step_index]
		var distance_left := _distance_left_in(step)
		var reach := speed * time_left
		if reach < distance_left:
			_move_along(step, reach)
			return
		_move_along(step, distance_left)
		time_left -= distance_left / speed
		_finish_step(step)


## Turns the waypoints into straight runs and corner curves.
func _plan_steps() -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var start := position
	for i in _waypoints.size():
		var corner := _waypoints[i]
		var before := start if i == 0 else _waypoints[i - 1]
		var curve := _make_curve(before, corner, _waypoints[i + 1]) if i < _waypoints.size() - 1 else null
		if curve != null:
			steps.append({"to": curve.start, "passes": i})
			steps.append({"curve": curve, "passes": i + 1})
		else:
			steps.append({"to": corner, "passes": i + 1})
	return steps


## A curve that cuts the corner at `corner`, or null if it should be walked exactly.
func _make_curve(before: Vector3, corner: Vector3, after: Vector3) -> CornerCurve:
	if corner_radius <= 0.0 or not corner_check.is_valid():
		return null
	var leg_in := corner - before
	var leg_out := after - corner
	if leg_in.length() < 0.0001 or leg_out.length() < 0.0001:
		return null
	if leg_in.angle_to(leg_out) < MIN_TURN_TO_ROUND:
		return null
	# Never cut more than half of a leg, so neighbouring corners can't overlap.
	var radius := minf(corner_radius, minf(leg_in.length(), leg_out.length()) * 0.5)
	var curve_start := corner - leg_in.normalized() * radius
	var curve_end := corner + leg_out.normalized() * radius
	if not (corner_check.call(curve_start, curve_end) as bool):
		return null
	return CornerCurve.new(curve_start, corner, curve_end)


func _distance_left_in(step: Dictionary) -> float:
	if step.has("curve"):
		return (step["curve"] as CornerCurve).length - _curve_distance
	return position.distance_to(step["to"] as Vector3)


func _move_along(step: Dictionary, distance: float) -> void:
	if step.has("curve"):
		var curve := step["curve"] as CornerCurve
		_curve_distance += distance
		position = curve.point_at(_curve_distance)
		heading = curve.direction_at(_curve_distance)
		return
	var target := step["to"] as Vector3
	var to_target := target - position
	if to_target.length() < 0.0001:
		position = target
		return
	heading = to_target.normalized()
	position = target if distance >= to_target.length() else position + heading * distance


func _finish_step(step: Dictionary) -> void:
	if step.has("curve"):
		position = (step["curve"] as CornerCurve).end
		_curve_distance = 0.0
	else:
		position = step["to"] as Vector3
	_next_index = step["passes"] as int
	_step_index += 1
	if _step_index >= _steps.size():
		_is_moving = false
		finished.emit()


## Turns the model toward the current heading a little, never snapping.
func _turn_model(delta: float) -> void:
	if model == null or heading == Vector3.ZERO:
		return
	model.rotation.y = Facing.turn_toward(model.rotation.y, Facing.yaw_for(heading), turn_speed, delta)
