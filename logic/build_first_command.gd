class_name BuildFirstCommand
extends Command
## "Build this one first" (or stop doing so). Only one site is first at a time: choosing another
## moves the mark. Choosing a paused site also resumes it.

var cell: Vector2i
var first: bool


func _init(target_cell: Vector2i, make_first: bool) -> void:
	cell = target_cell
	first = make_first


func is_valid(state: GameState) -> bool:
	var site := state.site_at(cell)
	return site != null and not site.is_planned() and site.construction.build_first != first


func apply(state: GameState) -> void:
	var site := state.site_at(cell)
	if first:
		for building in state.buildings:
			if building.is_under_construction():
				building.construction.build_first = false
		site.construction.paused = false
	site.construction.build_first = first
	state.site_orders_changed.emit(site)
