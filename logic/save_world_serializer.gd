class_name SaveWorldSerializer
extends RefCounted
## Map, roads, path wear, growth timers <-> Dictionary.
## Also uses TileGrowthService.export_timers()/import_timers(entries)
## and PathWearSystem.import_counts(entries) (import calls _update_stage so pathfinding and views refresh).
## Dictionary is JSON-safe: only ints, floats, strings, arrays, dictionaries.

## The largest width or height of one world cell a save may ask for.
const MAX_MAP_SIDE: int = 1024

## The untouched map of the last save and what it was made from. Only _changed_tiles reads it:
## it is never handed out, so play cannot change it.
static var _base: MapData
static var _base_key: Array = []

## {"settings": {all MapSettings exports}, "cells": [[cell_x, cell_y], ...] (the owned world cells;
## older saves have none = just the start cell), "scouted": [[cell_x, cell_y], ...], "tiles": [[x, y, tile_int], ...]  (only tiles that differ
## from MapGenerator.generate_world(settings, cells)), "roads": [[x, y, road_id], ...],
## "deposits": [[x, y, amount], ...] (what each deep deposit tile holds), "prospected": [material id, ...],
## "wear": [[x, y, count], ...], "growth": [[x, y, seconds_left], ...],
## "clearing": [[x, y], ...] (tiles marked to be cleared; saves before version 4 have none)}
static func write(state: GameState, settings: MapSettings, wear: PathWearSystem, growth: TileGrowthService) -> Dictionary:
	var wear_list: Array = []
	var counts := wear.counts()
	for cell: Vector2i in counts:
		if counts[cell] > 0.0:
			wear_list.append([cell.x, cell.y, counts[cell]])
	return {
		"generator_version": MapGenerator.GENERATOR_VERSION,
		"settings": _settings_to_dict(settings),
		"cells": _cells_to_list(state.world),
		"scouted": state.world.scouted_cells().map(func(cell: Vector2i) -> Array: return [cell.x, cell.y]),
		"tiles": _changed_tiles(state.map, settings, state.world.owned_cells()),
		"roads": _roads_to_list(state),
		"wear": wear_list,
		"growth": growth.export_timers(),
		"clearing": state.clearing.cells().map(func(cell: Vector2i) -> Array: return [cell.x, cell.y]),
		"deposits": state.underground.export_amounts(),
		"prospected": state.underground.revealed_materials.map(func(id: StringName) -> String: return String(id)),
	}


static func read_settings(data: Dictionary) -> MapSettings:
	var settings := MapSettings.new()
	var saved: Dictionary = data.get("settings", {})
	for entry in _export_properties(settings):
		var key: String = entry["name"]
		if not saved.has(key):
			continue
		if entry["type"] == TYPE_INT:
			settings.set(key, int(saved[key]))
		else:
			settings.set(key, float(saved[key]))
	if not _has_usable_size(settings):
		SaveLoadService.last_error = "This save file is damaged."
		return null
	return settings


static func _has_usable_size(settings: MapSettings) -> bool:
	return settings.width > 0 and settings.width <= MAX_MAP_SIDE \
			and settings.height > 0 and settings.height <= MAX_MAP_SIDE


## Regenerates the map from the saved settings and applies the changed tiles (MapData.set_tile).
## Returns null (and sets SaveLoadService.last_error) if the save was made by another generator version;
## saves without the field (older ones) load as before.
static func read_map(data: Dictionary, settings: MapSettings) -> MapData:
	if data.has("generator_version") and int(data["generator_version"]) != MapGenerator.GENERATOR_VERSION:
		SaveLoadService.last_error = "This save was made with a different map generator and can't be loaded."
		return null
	var map := MapGenerator.generate_world(settings, read_cells(data))
	for entry in data.get("tiles", []):
		var x := int(entry[0])
		var y := int(entry[1])
		var tile := int(entry[2])
		if map.in_bounds(x, y) and MapData.Tile.values().has(tile):   # others are skipped
			map.set_tile(x, y, tile as MapData.Tile)
	return map


## The owned world cells of a save (just the start cell for saves from before world cells).
static func read_cells(data: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [WorldMap.START_CELL]
	for entry in data.get("cells", []):
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		if not cells.has(cell):
			cells.append(cell)
	return cells


## Gives the state the saved owned cells and the settings it needs to merge more. The map was
## already built for them by read_map, so the cells are recorded without growing it again.
static func apply_world(data: Dictionary, state: GameState, settings: MapSettings) -> void:
	state.map_settings = settings
	for cell in read_cells(data):
		if not state.world.owns(cell):
			state.world.merge(cell)
	for entry in data.get("scouted", []):
		state.world.mark_scouted(Vector2i(int(entry[0]), int(entry[1])))
	state.generate_underground()
	state.underground.import_amounts(data.get("deposits", []))
	for id in data.get("prospected", []):
		state.underground.revealed_materials.append(StringName(id))
	_apply_clearing(data.get("clearing", []), state)


static func _apply_clearing(entries: Array, state: GameState) -> void:
	var cells: Array[Vector2i] = []
	for entry in entries:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		if ClearingMarks.can_mark(state.map, cell):
			cells.append(cell)
	state.clearing.add(cells)


## Call after PathfindingService and WorkerSystem exist (road_placed must reach them).
static func apply_roads(data: Dictionary, state: GameState, ctx: SaveContext) -> void:
	for entry in data.get("roads", []):
		var road := ctx.find_road(StringName(entry[2]))
		if road != null:
			state.add_road(road, Vector2i(int(entry[0]), int(entry[1])))


## Call after roads and buildings. Refreshes pathfinding wear speeds.
static func apply_wear(data: Dictionary, wear: PathWearSystem) -> void:
	wear.import_counts(data.get("wear", []))


## Call after tiles are loaded and the growth service exists.
static func apply_growth(data: Dictionary, growth: TileGrowthService) -> void:
	growth.import_timers(data.get("growth", []))


static func _export_properties(settings: MapSettings) -> Array:
	var result: Array = []
	for prop in settings.get_property_list():
		var is_export: bool = (int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 \
				and (int(prop["usage"]) & PROPERTY_USAGE_EDITOR) != 0
		if is_export and (prop["type"] == TYPE_INT or prop["type"] == TYPE_FLOAT):
			result.append(prop)
	return result


static func _settings_to_dict(settings: MapSettings) -> Dictionary:
	var result := {}
	for entry in _export_properties(settings):
		result[entry["name"]] = settings.get(entry["name"])
	return result


static func _cells_to_list(world: WorldMap) -> Array:
	var result: Array = []
	for cell in world.owned_cells():
		result.append([cell.x, cell.y])
	return result


static func _changed_tiles(map: MapData, settings: MapSettings, cells: Array[Vector2i]) -> Array:
	var base := _untouched_map(settings, cells)
	var result: Array = []
	for y in range(base.origin.y, base.origin.y + base.height):
		for x in range(base.origin.x, base.origin.x + base.width):
			var tile := map.get_tile(x, y)
			if tile != base.get_tile(x, y):
				result.append([x, y, int(tile)])
	return result


## Generating is slow (tens of ms a cell), so only again when the cells or settings change.
static func _untouched_map(settings: MapSettings, cells: Array[Vector2i]) -> MapData:
	var key: Array = [_settings_to_dict(settings), settings.world_cell, cells.duplicate()]
	if _base == null or key != _base_key:
		_base = MapGenerator.generate_world(settings, cells)
		_base_key = key
	return _base


static func _roads_to_list(state: GameState) -> Array:
	var result: Array = []
	var area := state.map.rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var road := state.road_at(Vector2i(x, y))
			if road != null:
				result.append([x, y, String(road.id)])
	return result
