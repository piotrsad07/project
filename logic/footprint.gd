class_name Footprint
extends RefCounted
## Rules for which tiles a building covers when it is rotated.
## Rotation is in degrees clockwise (seen from above): 0, 90, 180 or 270.

const VALID_ROTATIONS: Array[int] = [0, 90, 180, 270]


static func is_valid_rotation(rotation_degrees: int) -> bool:
	return rotation_degrees in VALID_ROTATIONS


## Size after rotating: a quarter turn swaps width and depth (2x3 -> 3x2).
static func rotated_size(size: Vector2i, rotation_degrees: int) -> Vector2i:
	if rotation_degrees == 90 or rotation_degrees == 270:
		return Vector2i(size.y, size.x)
	return size


## Every tile covered by a footprint of `size`, rotated, with its
## top-left tile (after rotating) on `corner`.
static func cells(size: Vector2i, corner: Vector2i, rotation_degrees: int) -> Array[Vector2i]:
	var rotated := rotated_size(size, rotation_degrees)
	var result: Array[Vector2i] = []
	for dy in rotated.y:
		for dx in rotated.x:
			result.append(corner + Vector2i(dx, dy))
	return result


## The next rotation a quarter turn clockwise (steps = 1) or counter-clockwise (steps = -1).
static func turn(rotation_degrees: int, steps: int) -> int:
	return posmod(rotation_degrees + steps * 90, 360)
