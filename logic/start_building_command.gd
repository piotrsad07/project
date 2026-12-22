class_name StartBuildingCommand
extends Command
## "Start building the plan on this tile." Valid only when the materials can be afforded, nobody
## stands on the spot and the door can be reached (see GameState.start_problem).

var cell: Vector2i


func _init(target_cell: Vector2i) -> void:
	cell = target_cell


func is_valid(state: GameState) -> bool:
	var site := state.site_at(cell)
	return site != null and site.is_planned() and state.start_problem(site) == ""


func apply(state: GameState) -> void:
	state.start_site(state.site_at(cell))
