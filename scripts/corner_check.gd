class_name CornerCheck
extends RefCounted
## Builds the "is this straight cut safe?" function a UnitMover needs for rounding corners.
## It uses the same line check as path smoothing, so a unit only cuts a corner where
## path smoothing would also have allowed a straight line.


## Returns a Callable taking two world positions (Vector3) and returning true if the straight
## line between them only touches walkable tiles.
static func make(map_view: MapView, service: PathfindingService) -> Callable:
	return func(from_world: Vector3, to_world: Vector3) -> bool:
		return PathSmoother.is_line_clear(
			map_view.world_to_tile_units(from_world), map_view.world_to_tile_units(to_world), service)
