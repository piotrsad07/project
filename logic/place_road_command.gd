class_name PlaceRoadCommand
extends Command
## "Put one tile of this road here."
## Only valid on a free grass tile (water for a bridge) when the player can pay; applying it pays the cost.

var road_type: RoadDef
var cell: Vector2i


func _init(type: RoadDef, tile: Vector2i) -> void:
	road_type = type
	cell = tile


func is_valid(state: GameState) -> bool:
	return state.can_place_road(cell, road_type) and state.stockpile.can_afford(road_type.cost)


func apply(state: GameState) -> void:
	state.stockpile.spend(road_type.cost)
	var under := state.road_at(cell)
	state.add_road(road_type, cell)
	var laid: Array[Vector2i] = [cell]
	if road_type.replaces == &"":   # undo would leave bare ground where the old road was
		state.history.record_road(road_type, laid, {cell: under} if under != null else {})
