class_name SoftSeparation
extends RefCounted
## The "soft body" of units, worked out on the ground plane (x and z). Units closer than
## twice their radius are each pushed half the overlap away from each other. Only the visible
## model is moved by the result: the unit's own position, tile and route never change.

## Most a model is pushed off its own position, as a share of the radius.
const MAX_PUSH_FACTOR := 1.0


## The offset each unit's model should have, for units standing at `centres` with soft
## bodies of `radius` (world units). `is_open` is a Callable(Vector3) -> bool that says
## whether a world position may be stood on; an offset is shortened (to nothing if need be)
## so the model never ends up over a spot that isn't open.
static func target_offsets(centres: Array[Vector3], radius: float, is_open: Callable) -> Array[Vector3]:
	var offsets: Array[Vector3] = []
	var squares := _sort_into_squares(centres, radius * 2.0)
	for i in centres.size():
		var push := Vector3.ZERO
		for j in _near(squares, centres[i], radius * 2.0):
			if i != j:
				push += _push_between(centres[i], centres[j], radius, i, j)
		push = push.limit_length(radius * MAX_PUSH_FACTOR)
		offsets.append(_fit(centres[i], push, is_open))
	return offsets


## The units by ground square, `side` wide: two units can only overlap from neighbouring squares.
static func _sort_into_squares(centres: Array[Vector3], side: float) -> Dictionary:
	var squares := {}
	for i in centres.size():
		var square := _square_of(centres[i], side)
		if not squares.has(square):
			squares[square] = PackedInt32Array()
		var members: PackedInt32Array = squares[square]
		members.append(i)
		squares[square] = members
	return squares


## The units in the nine squares around `centre`.
static func _near(squares: Dictionary, centre: Vector3, side: float) -> PackedInt32Array:
	var result := PackedInt32Array()
	var middle := _square_of(centre, side)
	for y in range(middle.y - 1, middle.y + 2):
		for x in range(middle.x - 1, middle.x + 2):
			result.append_array(squares.get(Vector2i(x, y), PackedInt32Array()))
	return result


static func _square_of(centre: Vector3, side: float) -> Vector2i:
	if side <= 0.0:
		return Vector2i.ZERO
	return Vector2i(floori(centre.x / side), floori(centre.z / side))


## How far unit i is pushed away from unit j (zero if they don't overlap).
static func _push_between(a: Vector3, b: Vector3, radius: float, i: int, j: int) -> Vector3:
	var diff := Vector3(a.x - b.x, 0.0, a.z - b.z)
	var distance := diff.length()
	var overlap := radius * 2.0 - distance
	if overlap <= 0.0:
		return Vector3.ZERO
	var direction := diff / distance if distance > 0.0001 else _tie_direction(i, j)
	return direction * overlap / 2.0


## Two units on exactly the same spot: the lower index goes one way, the other the opposite way.
static func _tie_direction(i: int, j: int) -> Vector3:
	return Vector3(-1, 0, 0) if i < j else Vector3(1, 0, 0)


## The push, shortened until centre + push is open (zero if nothing fits).
static func _fit(centre: Vector3, push: Vector3, is_open: Callable) -> Vector3:
	var scaled := push
	for attempt in 3:
		if scaled == Vector3.ZERO or not is_open.is_valid() or is_open.call(centre + scaled):
			return scaled
		scaled *= 0.5
	return Vector3.ZERO
