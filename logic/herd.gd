class_name Herd
extends RefCounted
## The animals living in one pen. PlacedBuilding.herd holds it, so it goes when the pen goes.

var type: AnimalDef
var count: int = 0
## Days in a row without enough feed.
var hungry_days: int = 0
## Seconds of herder work done today.
var care: float = 0.0
## The best herder's yield multiplier today (from the Animal handling skill).
var care_yield: float = 1.0
## Part of a product not yet whole, carried over to the next day.
var pending: float = 0.0


func _init(animal: AnimalDef) -> void:
	type = animal
	count = animal.start_count


func to_dictionary() -> Dictionary:
	return {"count": count, "hungry_days": hungry_days, "care": care, "care_yield": care_yield, "pending": pending}


func read(data: Dictionary) -> void:
	count = clampi(int(data.get("count", count)), 0, type.max_count)
	hungry_days = int(data.get("hungry_days", 0))
	care = float(data.get("care", 0.0))
	care_yield = float(data.get("care_yield", 1.0))
	pending = float(data.get("pending", 0.0))


## Where the animals stand, in tile units. The one place that decides positions.
static func spots(building: PlacedBuilding, amount: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var area := Vector2(building.size())
	var columns := maxi(1, ceili(sqrt(float(amount))))
	var rows := maxi(1, ceili(float(amount) / columns))
	for i in amount:
		var place := Vector2((i % columns + 0.5) / columns, (int(float(i) / columns) + 0.5) / rows)
		result.append(Vector2(building.grid_position) + area * place)
	return result
