class_name SearchRuinCommand
extends Command
## "Search this ruin." Its goods go to the warehouses (what no warehouse takes is left in a
## pile nearby) and the ruin is gone.

var cell: Vector2i


func _init(tile: Vector2i) -> void:
	cell = tile


func is_valid(state: GameState) -> bool:
	return state.is_on_map(cell) and state.map.get_tile(cell.x, cell.y) == MapData.Tile.RUIN


func apply(state: GameState) -> void:
	var loot := state.rules.ruin_loot
	if cell == state.visitors.cache and state.rules.visitors != null:
		loot = state.rules.visitors.cache_loot
		state.treasury.add(state.rules.visitors.cache_silver)
		state.messages.add(&"people", "The cache from the map: goods and %d silver" % state.rules.visitors.cache_silver)
		state.visitors.cache = VisitorState.NO_CACHE
	var leftover := state.stockpile.add_near(loot.duplicate(), cell)
	state.set_tile(cell, MapData.Tile.GRASS)
	if leftover.is_empty() or state.rules.pile_type == null:
		return
	var spot: Variant = state.find_building_spot(state.rules.pile_type, cell)
	if spot != null:
		state.add_pile(state.rules.pile_type, spot as Vector2i, 0, leftover)
