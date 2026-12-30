class_name RegionPlace
extends RefCounted
## One neighbouring village, or the rival hamlet, as the region remembers it. Pure data.

var id: int = 0
var name: String = ""
var surname: String = ""
## World cell it lies in, and the tile inside that cell.
var cell: Vector2i
var spot: Vector2i
var people: int = 0
## How well it is doing, 0 to 1.
var fortune: float = 0.5
var wants: Array[StringName] = []
var sells: Array[StringName] = []
## What its people think of this village (0 = nothing yet).
var opinion: int = 0
## A good it has run low on ("" = none) and the day that ends.
var short_of: StringName = &""
var short_until: int = 0
## The day it was founded (0 = before the game) and died out (0 = alive).
var founded: int = 0
var died: int = 0
var hamlet: bool = false


func alive() -> bool:
	return died == 0


## Days of travel from the start cell.
func days_away() -> int:
	return maxi(absi(cell.x), absi(cell.y))


func to_dictionary() -> Dictionary:
	return {
		"id": id, "name": name, "surname": surname, "cell": [cell.x, cell.y], "spot": [spot.x, spot.y],
		"people": people, "fortune": fortune, "wants": wants.map(func(g: StringName) -> String: return String(g)),
		"sells": sells.map(func(g: StringName) -> String: return String(g)), "opinion": opinion,
		"short_of": String(short_of), "short_until": short_until, "founded": founded, "died": died,
		"hamlet": hamlet,
	}


static func from_dictionary(data: Dictionary) -> RegionPlace:
	var place := RegionPlace.new()
	place.id = int(data.get("id", 0))
	place.name = str(data.get("name", ""))
	place.surname = str(data.get("surname", ""))
	place.cell = _cell(data.get("cell", []))
	place.spot = _cell(data.get("spot", []))
	place.people = int(data.get("people", 0))
	place.fortune = float(data.get("fortune", 0.5))
	for good: Variant in data.get("wants", []):
		place.wants.append(StringName(str(good)))
	for good: Variant in data.get("sells", []):
		place.sells.append(StringName(str(good)))
	place.opinion = int(data.get("opinion", 0))
	place.short_of = StringName(str(data.get("short_of", "")))
	place.short_until = int(data.get("short_until", 0))
	place.founded = int(data.get("founded", 0))
	place.died = int(data.get("died", 0))
	place.hamlet = bool(data.get("hamlet", false))
	return place


static func _cell(value: Variant) -> Vector2i:
	return Vector2i(int(value[0]), int(value[1])) if value is Array and value.size() == 2 else Vector2i.ZERO
