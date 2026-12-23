class_name PlaceOfferedRoadCommand
extends PlaceRoadLineCommand
## "Yes, lay the road you offered from my new building's door."
## Works like any road drag, but the building placed just before stays undoable: the first
## undo takes back the road, the second the building.


func apply(state: GameState) -> void:
	var site := state.history.placed_site()
	super.apply(state)
	state.history.keep_earlier_site(site)
