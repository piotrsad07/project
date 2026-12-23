class_name WellReach
extends RefCounted
## What a well would water: the tiles within FireDef.water_warning_distance of its middle, the
## same straight-line distance "Village needs" warns about. No nodes.


## Tiles whose middle is within `radius` tiles of `centre`, inside `map_rect`.
static func cells(centre: Vector2, radius: float, map_rect: Rect2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var reach := ceili(radius)
	var middle := Vector2i(centre)
	for y in range(middle.y - reach, middle.y + reach + 1):
		for x in range(middle.x - reach, middle.x + reach + 1):
			var cell := Vector2i(x, y)
			if map_rect.has_point(cell) and centre.distance_to(Vector2(cell) + Vector2(0.5, 0.5)) <= radius:
				result.append(cell)
	return result


## The tiles the finished wells reach now. `except` (a well being moved) is left out.
static func existing_cells(state: GameState, radius: float, except: PlacedBuilding = null) -> Array[Vector2i]:
	var found: Dictionary[Vector2i, bool] = {}
	for building in state.buildings:
		if building != except and building.type.gives_water and not building.is_under_construction():
			for cell in cells(building.footprint_centre(), radius, state.map.rect()):
				found[cell] = true
	var result: Array[Vector2i] = []
	result.assign(found.keys())
	return result


## How many burnable buildings a well at `centre` would reach ("reached"), and how many of
## those have no water close now ("dry").
static func count(state: GameState, fire: FireSystem, centre: Vector2, radius: float,
		except: PlacedBuilding = null) -> Dictionary:
	var reached := 0
	var dry := 0
	for building in state.buildings:
		if building == except or not fire.can_catch_fire(building):
			continue
		if centre.distance_to(building.footprint_centre()) > radius:
			continue
		reached += 1
		var distance := fire.water_distance(building)
		if distance < 0.0 or distance > radius:
			dry += 1
	return {"reached": reached, "dry": dry}


## "Reaches 4 buildings that can burn (2 had no water close)".
static func line(counts: Dictionary) -> String:
	var reached: int = counts["reached"]
	var noun := "building that can burn" if reached == 1 else "buildings that can burn"
	var text := "Reaches %d %s" % [reached, noun]
	if counts["dry"] > 0:
		text += " (%d with no water close now)" % counts["dry"]
	return text
