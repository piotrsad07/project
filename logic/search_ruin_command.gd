class_name SearchRuinCommand
extends Command
## "Search this ruin." Its goods go to the warehouses and the ruin is gone.

var cell: Vector2i


func _init(tile: Vector2i) -> void:
	cell = tile


func is_valid(state: GameState) -> bool:
	return state.is_on_map(cell) and state.map.get_tile(cell.x, cell.y) == MapData.Tile.RUIN


func apply(state: GameState) -> void:
	state.stockpile.add_near(state.rules.ruin_loot.duplicate(), cell)
	state.set_tile(cell, MapData.Tile.GRASS)
