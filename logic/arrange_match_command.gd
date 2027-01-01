class_name ArrangeMatchCommand
extends Command
## "Arrange a match": ask a friendly neighbour for a partner for this settler.

var _matches: MatchSystem
var place: int
var settler_id: int


func _init(matches: MatchSystem, place_id: int, unmarried_id: int) -> void:
	_matches = matches
	place = place_id
	settler_id = unmarried_id


func is_valid(_state: GameState) -> bool:
	return _matches.problem(place, settler_id).is_empty()


func apply(_state: GameState) -> void:
	_matches.ask(place, settler_id)
