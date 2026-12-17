class_name WeightedGrid
extends AStarGrid2D
## An AStarGrid2D whose distance guess respects tile weights below 1.
## Plain A* guesses "at least 1 per tile", which is wrong when a road weighs 0.89
## and can make it return a slightly dearer route. Here the guess is scaled by
## `min_weight`, the cheapest weight any tile can have, so routes stay the cheapest.

## Set this to the lowest tile weight on the map (and lower it if a cheaper tile appears).
var min_weight: float = 1.0


## Eight-direction distance in tiles, times the cheapest weight. Never too high.
func _estimate_cost(from_id: Vector2i, end_id: Vector2i) -> float:
	var distance := (end_id - from_id).abs()
	var straight := maxi(distance.x, distance.y)
	var diagonal := mini(distance.x, distance.y)
	return (straight + (sqrt(2.0) - 1.0) * diagonal) * min_weight
