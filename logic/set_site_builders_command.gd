class_name SetSiteBuildersCommand
extends Command
## "This many settlers may build at the site on this tile at once." At least 1, at most
## GameRulesDef.max_builders_per_site (or the type's own `max_builders`, if higher).

var cell: Vector2i
var builders: int


func _init(target_cell: Vector2i, count: int) -> void:
	cell = target_cell
	builders = count


func is_valid(state: GameState) -> bool:
	var site := state.site_at(cell)
	return site != null and builders >= 1 and builders != site.builder_limit() \
			and builders <= maxi(state.rules.max_builders_per_site, site.type.max_builders)


func apply(state: GameState) -> void:
	var site := state.site_at(cell)
	site.construction.builder_choice = builders
	state.site_orders_changed.emit(site)
