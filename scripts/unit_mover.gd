class_name UnitMover
extends Node3D
## Moves this node smoothly along a list of world-space waypoints (3D positions).
## It walks in straight lines between them and knows nothing about the grid:
## how fast it goes comes from `speed_factor`, a function you give it that says
## "how fast is it here compared with normal?" (1.0 normal, 2.0 twice as fast).
## Kept apart from the pathfinding rules in /logic on purpose.

## Sent once when the last waypoint has been reached.
signal finished

## Speed in metres per second when the factor is 1.0.
@export var base_speed: float = 3.0

## Takes a world position (Vector3) and returns a speed factor (float).
## Without one, the factor is always 1.0.
var speed_factor: Callable = Callable()

var _waypoints: Array[Vector3] = []
var _next_index: int = 0
var _is_moving: bool = false


## Starts walking to each waypoint in turn, from where the unit is now.
func follow(waypoints: Array[Vector3]) -> void:
	_waypoints = waypoints.duplicate()
	_next_index = 0
	_is_moving = not _waypoints.is_empty()


func is_moving() -> bool:
	return _is_moving


## Speed right now, in metres per second, at the unit's current position.
func current_speed() -> float:
	if speed_factor.is_valid():
		return base_speed * (speed_factor.call(position) as float)
	return base_speed


func _process(delta: float) -> void:
	advance(delta)


## Moves the unit for `delta` seconds. Time left over after reaching a waypoint
## is spent on the next leg, so it never stops or overshoots at a waypoint.
func advance(delta: float) -> void:
	var time_left := delta
	while _is_moving and time_left > 0.0:
		var speed := current_speed()
		if speed <= 0.0:
			return
		var target := _waypoints[_next_index]
		var distance := position.distance_to(target)
		var reach := speed * time_left
		if reach < distance:
			position += (target - position) / distance * reach
			return
		position = target
		time_left -= distance / speed
		_next_index += 1
		if _next_index >= _waypoints.size():
			_is_moving = false
			finished.emit()
