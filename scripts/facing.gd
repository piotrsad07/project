class_name Facing
extends RefCounted
## Turning rules for a unit's model, with no nodes involved so they are easy to test.
## A model "looks" along its local -Z axis (Godot's forward). Yaw is its rotation around
## the up axis, in radians.


## The yaw that makes a model look along `direction` (ignores height).
static func yaw_for(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


## Moves `current_yaw` toward `target_yaw` for `delta` seconds, never snapping, always the
## short way round (across the +-180 degree line too). `turn_speed` (1/seconds) is how
## eagerly it turns: each second it closes a share of the remaining angle. The share is
## 1 - e^(-turn_speed x delta), so the result is the same at 30 or 144 frames a second.
static func turn_toward(current_yaw: float, target_yaw: float, turn_speed: float, delta: float) -> float:
	var weight := 1.0 - exp(-maxf(turn_speed, 0.0) * delta)
	return lerp_angle(current_yaw, target_yaw, weight)
