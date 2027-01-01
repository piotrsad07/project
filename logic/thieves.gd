class_name Thieves
extends RefCounted
## Thieves in the night: some stored goods and silver are gone by morning. The richer and the
## weaker the village, the likelier; nothing is scaled to match it. Numbers: RegionDef. No nodes.

var def: RegionDef = load("res://data/region.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()


func on_new_day() -> void:
	var worth := wealth()
	if _system.workers.is_empty() or _state.clock.day() < def.theft_from_day or worth < def.theft_min_wealth:
		return
	if rng.randf() < chance(worth):
		rob()


## Silver worth of everything in the stores and the treasury.
func wealth() -> float:
	var total := float(_state.treasury.silver)
	for resource in _catalog.resources:
		total += resource.silver_value * _state.stockpile.total(resource)
	return total


func chance(worth: float) -> float:
	var adults := _system.workers.filter(func(worker: Worker) -> bool: return not worker.is_child()).size()
	var guard := clampf(1.0 - adults * def.theft_guard_per_adult, def.theft_min_guard, 1.0)
	var watched := _state.buildings.any(func(building: PlacedBuilding) -> bool:
		return building.type.warns_weather and not building.is_under_construction())
	var tempting := RegionSystem.temptation(1, clampf(worth / def.theft_rich_wealth, 0.0, 1.0))
	return def.theft_chance * tempting * guard * (def.theft_watchtower if watched else 1.0) \
			* (def.theft_guards if not _system.guards.guards().is_empty() else 1.0)


## Takes a share of the most valuable pile of goods and of the silver.
func rob() -> void:
	var best: ResourceDef = null
	for resource in _catalog.resources:
		if best == null or resource.silver_value * _state.stockpile.total(resource) \
				> best.silver_value * _state.stockpile.total(best):
			best = resource
	var taken: PackedStringArray = []
	var amount := ceili(_state.stockpile.total(best) * def.theft_share) if best != null else 0
	if amount > 0:
		var goods: Dictionary[ResourceDef, int] = {best: amount}
		if _state.stockpile.spend(goods):
			taken.append(StockpileService.describe(goods))
	var silver := int(_state.treasury.silver * def.theft_share)
	if silver > 0 and _state.treasury.pay(silver):
		taken.append("%d silver" % silver)
	if taken.is_empty():
		return
	var line := "Thieves came in the night and took %s" % " and ".join(taken)
	_state.chronicle.add(&"hardship", line)
	_state.messages.add(&"region", line)
