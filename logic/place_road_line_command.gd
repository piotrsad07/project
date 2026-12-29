class_name PlaceRoadLineCommand
extends Command
## "Lay this road along these tiles."
## Tiles that can't take the road are skipped. All or nothing on cost: if the player can't pay
## for every remaining tile, none is laid.

var road_type: RoadDef
var cells: Array[Vector2i]


func _init(type: RoadDef, line: Array[Vector2i]) -> void:
	road_type = type
	cells = line


func is_valid(state: GameState) -> bool:
	var free := RoadLine.buildable(state, road_type, cells)
	return not free.is_empty() and state.stockpile.can_afford(RoadLine.total_cost(road_type, free.size()))


func apply(state: GameState) -> void:
	var free := RoadLine.buildable(state, road_type, cells)
	state.stockpile.spend(RoadLine.total_cost(road_type, free.size()))
	var paved := {}
	for cell in free:
		var under := state.road_at(cell)
		if under != null:
			paved[cell] = under
		state.add_road(road_type, cell)
	state.history.record_road(road_type, free, paved)
