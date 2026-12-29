class_name PlaceLayoutCommand
extends Command
## "Put this layout here." Buildings the village hasn't unlocked are left out and named. Every
## other building must fit, else nothing is placed. What can't be paid yet becomes a plan;
## road tiles that don't fit or can't be paid are skipped.

var layout: Dictionary
var origin: Vector2i
var as_plan: bool
## Filled in by apply().
var placed: int = 0
var planned: int = 0
var roads_skipped: int = 0
var left_out: PackedStringArray = []


func _init(saved: Dictionary, corner: Vector2i, plan_all: bool = false) -> void:
	layout = saved
	origin = corner
	as_plan = plan_all


static func is_locked(state: GameState, type: BuildingDef) -> bool:
	return state.research.lock_for(type) != null or state.ranks.lock_for(type) != null


## One per building the game still knows: {"type", "position", "rotation", "locked", "fits"}.
static func spots(state: GameState, saved: Dictionary, corner: Vector2i) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in saved["buildings"]:
		var type := Layout.building_of(entry)
		if type == null:
			continue
		var at := corner + Vector2i(int(entry["x"]), int(entry["y"]))
		var locked := is_locked(state, type)
		result.append({"type": type, "position": at, "rotation": int(entry["rotation"]),
				"locked": locked, "fits": not locked and state.can_place(type, at, int(entry["rotation"]))})
	return result


func is_valid(state: GameState) -> bool:
	var open := spots(state, layout, origin).filter(func(spot: Dictionary) -> bool: return not spot["locked"])
	if not open.all(func(spot: Dictionary) -> bool: return spot["fits"]):
		return false
	return not open.is_empty() or layout["roads"].any(func(entry: Dictionary) -> bool:
		var road := Layout.road_of(entry)
		return road != null and state.can_place_road(origin + Vector2i(int(entry["x"]), int(entry["y"])), road))


func apply(state: GameState) -> void:
	for spot in spots(state, layout, origin):
		var type: BuildingDef = spot["type"]
		if spot["locked"]:
			if not left_out.has(type.display_name):
				left_out.append(type.display_name)
			continue
		var as_planned := as_plan or not state.can_afford(type)
		state.add_construction_site(type, spot["position"], spot["rotation"], as_planned)
		placed += 1
		planned += 1 if as_planned else 0
	for entry: Dictionary in layout["roads"]:
		var road := Layout.road_of(entry)
		var cell := origin + Vector2i(int(entry["x"]), int(entry["y"]))
		if road == null or state.road_at(cell) == road:
			continue
		if state.can_place_road(cell, road) and state.stockpile.can_afford(road.cost):
			state.stockpile.spend(road.cost)
			state.add_road(road, cell)
		else:
			roads_skipped += 1
	state.history.forget()


func summary() -> String:
	var parts: PackedStringArray = ["Placed %d buildings" % placed]
	if planned > 0:
		parts.append("%d as plans" % planned)
	if roads_skipped > 0:
		parts.append("%d road tiles skipped" % roads_skipped)
	if not left_out.is_empty():
		parts.append("locked, left out: %s" % ", ".join(left_out))
	return ", ".join(parts)
