class_name RouteWalker
extends RefCounted
## Walks smoothly along a list of waypoints (2D points): straight runs between them, and with
## `corner_radius` above 0 and a `corner_check`, a curve across each corner instead of turning
## on the spot. The last waypoint is never cut. Knows nothing about grids or nodes: the units are
## whatever the caller uses (tiles for workers in the rules, metres for the debug walker).
## How fast it goes comes from `speed` times `speed_factor` (1.0 normal, 2.0 twice as fast).

## Sent once when the last waypoint has been reached (advance() also returns true then).
signal finished

## Corners that turn less than this (in radians, about 6 degrees) are not worth rounding.
const MIN_TURN_TO_ROUND := 0.1

## Units per second when the factor is 1.0.
var speed: float = 1.0
## How far before a corner the walker starts curving round it. 0 = never round corners.
var corner_radius: float = 0.0
## Takes a position (Vector2) and returns a speed factor (float). Without one it is always 1.0.
var speed_factor: Callable = Callable()
## Takes two positions (from, to) and returns true if walking straight between them is safe.
## A corner is only rounded if the straight cut across it passes this check. Without one, no
## corner is rounded.
var corner_check: Callable = Callable()
## Where the walker is now.
var position: Vector2 = Vector2.ZERO
## Where it was before the last advance() (for drawing between two simulation slices).
var previous_position: Vector2 = Vector2.ZERO
## How far a drawn frame is into the time since that last advance, 0 to 1 (1 = show `position`).
## Set by the game each frame from GameClock.slice_fraction(); the rules never read it.
var blend: float = 1.0
## The direction it is moving in (a unit vector), or zero before it moves.
var heading: Vector2 = Vector2.ZERO

var _waypoints: Array[Vector2] = []
## Index of the first waypoint not passed yet.
var _next_index: int = 0
## What to do, in order: straight runs and corner curves. Each is a Dictionary with "to" (end of
## a straight run) or "curve" (a RouteCurve), and "passes" (the waypoint index that counts as
## passed once it is done).
var _steps: Array[Dictionary] = []
var _step_index: int = 0
var _curve_distance: float = 0.0
var _is_moving: bool = false


## Starts walking to each waypoint in turn, from where it is now. An empty list stops it.
func follow(waypoints: Array[Vector2]) -> void:
	previous_position = position
	_waypoints = waypoints.duplicate()
	_next_index = 0
	_step_index = 0
	_curve_distance = 0.0
	_is_moving = not _waypoints.is_empty()
	_steps = _plan_steps()


func stop() -> void:
	follow([])


func is_moving() -> bool:
	return _is_moving


## Turns to look along a direction (zero changes nothing).
func face(direction: Vector2) -> void:
	if direction.length() > 0.0001:
		heading = direction.normalized()


## The waypoints it still has to reach, in order (empty when it isn't moving).
func upcoming_waypoints() -> Array[Vector2]:
	var result: Array[Vector2] = []
	if _is_moving:
		result.assign(_waypoints.slice(_next_index))
	return result


## Speed right now at the current position.
func current_speed() -> float:
	if speed_factor.is_valid():
		return speed * (speed_factor.call(position) as float)
	return speed


## Moves for `delta` seconds. Time left over after finishing a step is spent on the next one,
## so it never stops or overshoots at a waypoint. True if it reached the last waypoint now.
func advance(delta: float) -> bool:
	previous_position = position
	var time_left := delta
	while _is_moving and time_left > 0.0:
		var current := current_speed()
		if current <= 0.0:
			return false
		var step := _steps[_step_index]
		var distance_left := _distance_left_in(step)
		var reach := current * time_left
		if reach < distance_left:
			_move_along(step, reach)
			return false
		_move_along(step, distance_left)
		time_left -= distance_left / current
		if _finish_step(step):
			return true
	return false


## Turns the waypoints into straight runs and corner curves.
func _plan_steps() -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for i in _waypoints.size():
		var corner := _waypoints[i]
		var before := position if i == 0 else _waypoints[i - 1]
		var curve := _make_curve(before, corner, _waypoints[i + 1]) if i < _waypoints.size() - 1 else null
		if curve != null:
			steps.append({"to": curve.start, "passes": i})
			steps.append({"curve": curve, "passes": i + 1})
		else:
			steps.append({"to": corner, "passes": i + 1})
	return steps


## A curve that cuts the corner at `corner`, or null if it should be walked exactly.
func _make_curve(before: Vector2, corner: Vector2, after: Vector2) -> RouteCurve:
	if corner_radius <= 0.0 or not corner_check.is_valid():
		return null
	var leg_in := corner - before
	var leg_out := after - corner
	if leg_in.length() < 0.0001 or leg_out.length() < 0.0001:
		return null
	if absf(leg_in.angle_to(leg_out)) < MIN_TURN_TO_ROUND:
		return null
	# Never cut more than half of a leg, so neighbouring corners can't overlap.
	var radius := minf(corner_radius, minf(leg_in.length(), leg_out.length()) * 0.5)
	var curve_start := corner - leg_in.normalized() * radius
	var curve_end := corner + leg_out.normalized() * radius
	if not (corner_check.call(curve_start, curve_end) as bool):
		return null
	return RouteCurve.new(curve_start, corner, curve_end)


func _distance_left_in(step: Dictionary) -> float:
	if step.has("curve"):
		return (step["curve"] as RouteCurve).length - _curve_distance
	return position.distance_to(step["to"] as Vector2)


func _move_along(step: Dictionary, distance: float) -> void:
	if step.has("curve"):
		var curve := step["curve"] as RouteCurve
		_curve_distance += distance
		position = curve.point_at(_curve_distance)
		heading = curve.direction_at(_curve_distance)
		return
	var target := step["to"] as Vector2
	var to_target := target - position
	if to_target.length() < 0.0001:
		position = target
		return
	heading = to_target.normalized()
	position = target if distance >= to_target.length() else position + heading * distance


## Ends a step. True if that was the last one (it has arrived).
func _finish_step(step: Dictionary) -> bool:
	if step.has("curve"):
		position = (step["curve"] as RouteCurve).end
		_curve_distance = 0.0
	else:
		position = step["to"] as Vector2
	_next_index = step["passes"] as int
	_step_index += 1
	if _step_index < _steps.size():
		return false
	_is_moving = false
	finished.emit()
	return true


## The position to DRAW: the simulation moves in slices (0.05 s), a frame is shorter, so the
## picture is blended between where the walker was and where it is now. Standing still or
## `blend` = 1 gives the exact `position`.
func shown_position() -> Vector2:
	if not _is_moving or blend >= 1.0:
		return position
	return previous_position.lerp(position, clampf(blend, 0.0, 1.0))
