class_name RankService
extends RefCounted
## The village's rank: what the next one asks for, when it is reached and what is still locked.
## Without a catalog (most tests) nothing is locked and there are no goals.

## Sent when the rank is different (reached, or read from a save).
signal changed
## Sent when the village grows into a higher rank during play.
signal promoted(rank: RankDef)

## Game seconds between two checks of the next rank.
const CHECK_SECONDS := 1.0

var catalog: RankCatalog:
	set(value):
		catalog = value
		if catalog != null and catalog.index_of(current_id) < 0 and not catalog.ranks.is_empty():
			current_id = catalog.ranks[0].id
## The id of the rank reached, "" before there is a catalog.
var current_id: StringName = &""
var _state: GameState
var _accumulated := 0.0


func _init(state: GameState) -> void:
	_state = state


func current() -> RankDef:
	return null if catalog == null or _index() < 0 else catalog.ranks[_index()]


## The rank to grow into, or null at the highest one.
func next() -> RankDef:
	if catalog == null or _index() + 1 >= catalog.ranks.size():
		return null
	return catalog.ranks[_index() + 1]


## For any feature that opens at a rank: `state.ranks.has_reached(&"village")`.
## True for "" and without a catalog.
func has_reached(rank_id: StringName) -> bool:
	if catalog == null or rank_id == &"":
		return true
	var wanted := catalog.index_of(rank_id)
	return wanted >= 0 and _index() >= wanted


## The rank this building waits for, or null if it may be placed.
func lock_for(type: BuildingDef) -> RankDef:
	if catalog == null:
		return null
	for i in range(_index() + 1, catalog.ranks.size()):
		if type in catalog.ranks[i].unlocks_buildings:
			return catalog.ranks[i]
	return null


func tick(delta: float, system: WorkerSystem) -> void:
	_accumulated += delta
	if _accumulated < CHECK_SECONDS:
		return
	_accumulated = 0.0
	check(system)


## Moves up as long as the next rank has everything it asks for.
func check(system: WorkerSystem) -> void:
	while next() != null and _meets(next(), system):
		current_id = next().id
		changed.emit()
		promoted.emit(current())


## What a rank asks for, as {"text": the full line, "goal": a short one, "met": bool}.
func requirements(rank: RankDef, system: WorkerSystem) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var settlers := system.workers.size()
	if rank.min_settlers > 0:
		result.append(_need("%d settlers (%d now)" % [rank.min_settlers, settlers],
				"%d of %d settlers" % [settlers, rank.min_settlers], settlers >= rank.min_settlers))
	if rank.everyone_housed:
		var homeless := system.workers.filter(func(worker: Worker) -> bool: return worker.home == null).size()
		result.append(_need("Nobody homeless (%d now)" % homeless, "house %d more" % homeless, homeless == 0))
	if rank.min_meals > 0:
		var meals := int(_meals(system.hunger_def))
		result.append(_need("%d meals stored (%d now)" % [rank.min_meals, meals],
				"%d of %d meals" % [meals, rank.min_meals], meals >= rank.min_meals))
	if rank.min_happiness > 0 and system.happiness.def() != null:
		var mood := HappinessSystem.average_of(system.workers)
		result.append(_need("Average happiness %d (%d now)" % [rank.min_happiness, mood],
				"happiness %d of %d" % [mood, rank.min_happiness], mood >= rank.min_happiness))
	for type in rank.needs_buildings:
		var built := _state.buildings.any(func(building: PlacedBuilding) -> bool:
			return building.type == type and not building.is_under_construction())
		result.append(_need("A finished %s" % type.display_name, "build a %s" % type.display_name, built))
	return result


func _meets(rank: RankDef, system: WorkerSystem) -> bool:
	return requirements(rank, system).all(func(need: Dictionary) -> bool: return need["met"])


## The one line that says what to do next, or "" when there is nothing left.
func goal_text(system: WorkerSystem) -> String:
	if catalog == null:
		return ""
	var rank := next()
	if rank == null:
		return "" if _state.life.won else catalog.final_goal_text
	for need in requirements(rank, system):
		if not need["met"]:
			return "%s: %s" % [rank.display_name, need["goal"]]
	return ""


func write() -> String:
	return String(current_id)


## Puts the saved rank back.
func read(saved: String) -> void:
	current_id = StringName(saved)
	if catalog != null and _index() < 0 and not catalog.ranks.is_empty():
		current_id = catalog.ranks[0].id
	changed.emit()


## For saves made before ranks: the highest rank whose needs are met now, or that something
## already built, planned or switched on belongs to. Silent: nobody is "promoted".
func adopt(system: WorkerSystem) -> void:
	if catalog == null:
		return
	var best := 0
	for i in range(1, catalog.ranks.size()):
		if _meets(catalog.ranks[i], system):
			best = i
		if _state.buildings.any(func(b: PlacedBuilding) -> bool: return b.type in catalog.ranks[i].unlocks_buildings):
			best = i
	var life := _state.rules.life if _state.rules != null else null
	if life != null and not _state.life.charter.is_empty():
		best = maxi(best, catalog.index_of(life.charter_rank))
	current_id = catalog.ranks[best].id
	changed.emit()


func _index() -> int:
	return -1 if catalog == null else catalog.index_of(current_id)


func _meals(hunger: HungerDef) -> float:
	if hunger == null or catalog.resources == null:
		return 0.0
	var total := 0.0
	for resource in catalog.resources.resources:
		if resource.food_value > 0.0:
			total += SettlementSummary.meals_from(_state.stockpile, resource, hunger)
	return total


func _need(text: String, goal: String, met: bool) -> Dictionary:
	return {"text": text, "goal": goal, "met": met}
