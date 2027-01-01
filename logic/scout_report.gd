class_name ScoutReport
extends RefCounted
## What a world cell holds, as scouts report it: tiles of each resource, from the map generator.
## Deep deposits are listed only once their material was prospected. No nodes.

const TILES: Dictionary[MapData.Tile, String] = {
	MapData.Tile.TREE: "trees", MapData.Tile.STONE: "stone", MapData.Tile.BERRY_BUSH: "berry bushes",
	MapData.Tile.CLAY: "clay", MapData.Tile.SAND: "sand", MapData.Tile.WATER: "water",
	MapData.Tile.MOUNTAIN: "mountain", MapData.Tile.RUIN: "ruins",
}


## {name: number of tiles}, only what is there.
static func of(state: GameState, cell: Vector2i) -> Dictionary[String, int]:
	var settings := state.map_settings.duplicate() as MapSettings
	settings.world_cell = cell
	var land := MapGenerator.generate(settings)
	var counts: Dictionary[MapData.Tile, int] = {}
	for y in land.height:
		for x in land.width:
			var tile := land.get_tile(x, y)
			counts[tile] = counts.get(tile, 0) + 1
	var result: Dictionary[String, int] = {}
	for tile in TILES:
		if counts.has(tile):
			result[TILES[tile]] = counts[tile]
	var deep := settings.deep_deposit
	if state.underground.is_revealed(deep):
		var area := Rect2i(MapGenerator.world_origin(settings), Vector2i(settings.width, settings.height))
		var found := MapGenerator.deposit_cells(settings, area).size()
		if found > 0:
			result[String(deep.yields.id)] = found
	return result


static func describe(state: GameState, cell: Vector2i) -> String:
	var report := of(state, cell)
	var parts: PackedStringArray = []
	for name in report:
		parts.append("%s %d" % [name, report[name]])
	return "Scouted: %s" % (", ".join(parts) if not parts.is_empty() else "bare ground")
