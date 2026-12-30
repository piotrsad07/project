class_name NatureState
extends RefCounted
## What the living world remembers, saved with the game. Rules: NatureSystem and
## ExpeditionSystem. No nodes.

signal changed

## Wild animals taken lately (fades by the day).
var hunted: float = 0.0
## The day the herds come back (0 = they are here).
var herds_back_day: int = 0
## Old field tile -> the day it was given up.
var fallow: Dictionary[Vector2i, int] = {}
## Your own burnt ruins: tile -> {resource id: amount} still lying there.
var own_ruins: Dictionary[Vector2i, Dictionary] = {}
## Dead villages already searched (place ids).
var searched_places: Array[int] = []
var travellers_closed: bool = false
var flood_year: int = 0
## Villages the plague has still to pass through (ids, farthest first) and the day of the next.
var plague_route: Array[int] = []
var plague_next_day: int = 0
var plague_year: int = 0
## Days it still waits at your gates, and days it still stays inside.
var plague_gate_days: int = 0
var plague_days: int = 0


func herds_away() -> bool:
	return herds_back_day > 0


func set_travellers_closed(closed: bool) -> void:
	travellers_closed = closed
	changed.emit()


func to_dictionary() -> Dictionary:
	var ruins: Array = []
	for cell in own_ruins:
		ruins.append([cell.x, cell.y, own_ruins[cell]])
	return {
		"hunted": hunted, "herds_back_day": herds_back_day,
		"fallow": fallow.keys().map(func(cell: Vector2i) -> Array: return [cell.x, cell.y, fallow[cell]]),
		"own_ruins": ruins, "searched_places": searched_places, "closed": travellers_closed,
		"flood_year": flood_year, "plague_route": plague_route, "plague_next_day": plague_next_day,
		"plague_year": plague_year, "plague_gate_days": plague_gate_days, "plague_days": plague_days,
	}


func read(data: Dictionary) -> void:
	hunted = float(data.get("hunted", 0.0))
	herds_back_day = int(data.get("herds_back_day", 0))
	fallow.clear()
	for entry: Array in data.get("fallow", []):
		fallow[Vector2i(int(entry[0]), int(entry[1]))] = int(entry[2])
	own_ruins.clear()
	for entry: Array in data.get("own_ruins", []):
		own_ruins[Vector2i(int(entry[0]), int(entry[1]))] = entry[2]
	searched_places.clear()
	for id: Variant in data.get("searched_places", []):
		searched_places.append(int(id))
	travellers_closed = bool(data.get("closed", false))
	flood_year = int(data.get("flood_year", 0))
	plague_route.clear()
	for id: Variant in data.get("plague_route", []):
		plague_route.append(int(id))
	plague_next_day = int(data.get("plague_next_day", 0))
	plague_year = int(data.get("plague_year", 0))
	plague_gate_days = int(data.get("plague_gate_days", 0))
	plague_days = int(data.get("plague_days", 0))
	changed.emit()
