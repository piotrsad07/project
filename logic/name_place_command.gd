class_name NamePlaceCommand
extends Command
## "Call this spot by a name." An empty name removes it.

const MAX_LENGTH := 24

var cell: Vector2i
var place_name: String


func _init(tile: Vector2i, new_name: String) -> void:
	cell = tile
	place_name = new_name.strip_edges().left(MAX_LENGTH)


func is_valid(state: GameState) -> bool:
	return state.is_on_map(cell)


func apply(state: GameState) -> void:
	if place_name.is_empty():
		state.life.places.erase(cell)
	else:
		state.life.places[cell] = place_name
