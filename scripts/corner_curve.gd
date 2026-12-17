class_name CornerCurve
extends RefCounted
## A smooth curve that cuts a corner: from `start` (before the corner) to `end` (after it),
## bending toward `control` (the corner itself). It is a quadratic Bezier curve, which always
## stays inside the triangle start-control-end, so it can never swing wide of the corner.
## You walk along it by distance, so the speed stays even.

## How many pieces the curve is cut into to measure distances along it.
const SAMPLES := 64

var start: Vector3
var control: Vector3
var end: Vector3
## Total length of the curve.
var length: float = 0.0
## Distance along the curve at each sample point (SAMPLES + 1 values).
var _distances: PackedFloat32Array = PackedFloat32Array()


func _init(curve_start: Vector3, corner: Vector3, curve_end: Vector3) -> void:
	start = curve_start
	control = corner
	end = curve_end
	_distances.append(0.0)
	var previous := start
	for i in range(1, SAMPLES + 1):
		var point := _point_at_t(float(i) / SAMPLES)
		length += previous.distance_to(point)
		_distances.append(length)
		previous = point


## The position after walking `distance` along the curve (0 = start, length = end).
func point_at(distance: float) -> Vector3:
	return _point_at_t(_t_at(distance))


## The direction of travel (a unit vector) after walking `distance` along the curve.
func direction_at(distance: float) -> Vector3:
	var t := _t_at(distance)
	var slope := 2.0 * (1.0 - t) * (control - start) + 2.0 * t * (end - control)
	return slope.normalized()


func _point_at_t(t: float) -> Vector3:
	var inverse := 1.0 - t
	return inverse * inverse * start + 2.0 * inverse * t * control + t * t * end


## The curve parameter (0 to 1) for a distance along the curve, by interpolating the samples.
func _t_at(distance: float) -> float:
	if distance <= 0.0:
		return 0.0
	if distance >= length:
		return 1.0
	for i in range(1, _distances.size()):
		if distance <= _distances[i]:
			var piece := _distances[i] - _distances[i - 1]
			var fraction := (distance - _distances[i - 1]) / piece if piece > 0.0 else 0.0
			return (float(i - 1) + fraction) / SAMPLES
	return 1.0
