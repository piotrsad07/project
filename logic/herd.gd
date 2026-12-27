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
## Part of a load of manure not yet whole.
var manure_pending: float = 0.0
## Settlers who ride a horse from here (RideHorseCommand). Saved on the worker.
var riders: Array[Worker] = []


func _init(animal: AnimalDef) -> void:
	type = animal
	count = animal.start_count


func to_dictionary() -> Dictionary:
	return {"count": count, "hungry_days": hungry_days, "care": care, "care_yield": care_yield, "pending": pending,
			"manure_pending": manure_pending}


func read(data: Dictionary) -> void:
	count = clampi(int(data.get("count", count)), 0, type.max_count)
	hungry_days = int(data.get("hungry_days", 0))
	care = float(data.get("care", 0.0))
	care_yield = float(data.get("care_yield", 1.0))
	pending = float(data.get("pending", 0.0))
	manure_pending = float(data.get("manure_pending", 0.0))


## True for horses.
func is_mount() -> bool:
	return type.mount_speed > 0.0


## True if a horse is left for one more rider.
func has_free_mount() -> bool:
	return is_mount() and riders.size() < count


## True if the horses were fed, so they can be ridden today.
func can_be_ridden() -> bool:
	return is_mount() and count > 0 and hungry_days == 0


func add_rider(worker: Worker, stable: PlacedBuilding) -> void:
	riders.append(worker)
	worker.mount = stable
	worker.refresh_move_speed()


func remove_rider(worker: Worker) -> void:
	riders.erase(worker)
	worker.mount = null
	worker.refresh_move_speed()


## Where a ridden horse is, in tile units (positions of animals are decided in this file only).
static func ridden_spot(worker: Worker) -> Vector2:
	return worker.walker.shown_position()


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
