class_name PauseSiteCommand
extends Command
## "Pause (or resume) the construction site on this tile." A paused site gets no new deliveries
## and no building work; what is already there stays. Pausing also takes it off first place.

var cell: Vector2i
var pause: bool


func _init(target_cell: Vector2i, should_pause: bool) -> void:
	cell = target_cell
	pause = should_pause


func is_valid(state: GameState) -> bool:
	var site := state.site_at(cell)
	return site != null and not site.is_planned() and site.construction.paused != pause


func apply(state: GameState) -> void:
	var site := state.site_at(cell)
	site.construction.paused = pause
	if pause:
		site.construction.build_first = false
	state.site_orders_changed.emit(site)
