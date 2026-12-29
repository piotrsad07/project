class_name Layout
extends RefCounted
## A saved group of buildings and roads, as plain data so it can live in a file shared by all
## villages: {"name": String, "buildings": [{"type": id, "x", "y", "rotation"}],
## "roads": [{"road": id, "x", "y"}]}. Positions count from the layout's top-left tile.
## Buildings are kept at their basic tier.

const ROADS: RoadCatalog = preload("res://data/road_catalog.tres")


## What is inside this tile rectangle (a building counts if its middle is inside).
## {} if there is nothing to save.
static func capture(state: GameState, area: Rect2i) -> Dictionary:
	var buildings: Array = []
	var roads: Array = []
	var bounds := Rect2i()
	for building in state.buildings:
		if building.type.is_pile or building.upgrade_of != null or building.move_of != null \
				or not Rect2(area).has_point(building.footprint_centre()):
			continue
		var type := BuildingTiers.base(building.type)
		if type.build_category == null:
			continue
		buildings.append({"type": String(type.id), "x": building.grid_position.x,
				"y": building.grid_position.y, "rotation": building.rotation_degrees})
		var own := Rect2i(building.grid_position, building.size())
		bounds = own if bounds.size == Vector2i.ZERO else bounds.merge(own)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var road := state.road_at(Vector2i(x, y))
			if road == null or not road.in_build_menu or road.replaces != &"":
				continue
			roads.append({"road": String(road.id), "x": x, "y": y})
			var tile := Rect2i(x, y, 1, 1)
			bounds = tile if bounds.size == Vector2i.ZERO else bounds.merge(tile)
	if buildings.is_empty() and roads.is_empty():
		return {}
	for entry: Dictionary in buildings + roads:
		entry["x"] -= bounds.position.x
		entry["y"] -= bounds.position.y
	return {"name": "", "buildings": buildings, "roads": roads}


## Tiles across and down.
static func size(layout: Dictionary) -> Vector2i:
	var result := Vector2i.ZERO
	for entry: Dictionary in layout["buildings"]:
		var type := building_of(entry)
		if type != null:
			result = result.max(Vector2i(int(entry["x"]), int(entry["y"]))
					+ Footprint.rotated_size(type.footprint, int(entry["rotation"])))
	for entry: Dictionary in layout["roads"]:
		result = result.max(Vector2i(int(entry["x"]) + 1, int(entry["y"]) + 1))
	return result


## The whole layout a quarter turn: steps = 1 clockwise, -1 counter-clockwise.
static func turned(layout: Dictionary, steps: int) -> Dictionary:
	var result := layout
	for i in posmod(steps, 4):
		result = _turned_once(result)
	return result


static func building_of(entry: Dictionary) -> BuildingDef:
	return BuildingTiers.catalog().find(StringName(str(entry["type"])))


static func road_of(entry: Dictionary) -> RoadDef:
	return ROADS.find(StringName(str(entry["road"])))


static func _turned_once(layout: Dictionary) -> Dictionary:
	var height := size(layout).y
	var buildings: Array = []
	for entry: Dictionary in layout["buildings"]:
		var type := building_of(entry)
		if type == null:
			continue
		var own := Footprint.rotated_size(type.footprint, int(entry["rotation"]))
		buildings.append({"type": entry["type"], "x": height - int(entry["y"]) - own.y,
				"y": int(entry["x"]), "rotation": Footprint.turn(int(entry["rotation"]), 1)})
	var roads: Array = []
	for entry: Dictionary in layout["roads"]:
		roads.append({"road": entry["road"], "x": height - 1 - int(entry["y"]), "y": int(entry["x"])})
	return {"name": layout["name"], "buildings": buildings, "roads": roads}
