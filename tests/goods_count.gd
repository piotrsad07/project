extends RefCounted
## Test helper (not a test). Counts every good in the village (buildings, building sites,
## settlers' hands, meals being eaten) and tells when the total changed without a reason:
## everything the daily ledger records as made, used or rotted is a reason, and a test adds
## others with `allow` (a demolish refund, goods a command hands out).


## The game's own ledger, which also keeps a running total that never starts a new day.
class Ledger extends DailyLedger:
	var net: Dictionary = {}

	func record(kind: String, resource: ResourceDef, amount: int) -> void:
		super.record(kind, resource, amount)
		if amount > 0:
			net[resource.id] = net.get(resource.id, 0) + (amount if kind == DailyLedger.MADE else -amount)

	func take_back(kind: String, resource: ResourceDef, amount: int) -> void:
		super.take_back(kind, resource, amount)
		if amount > 0:
			net[resource.id] = net.get(resource.id, 0) + (-amount if kind == DailyLedger.MADE else amount)


var _state: GameState
var _system: WorkerSystem
var _ledger: Ledger
var _allowed: Dictionary = {}
var _aid_day: int = 0


func watch(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	_ledger = Ledger.new(state)
	_ledger.read(state.ledger.to_dictionary())
	state.ledger = _ledger
	_allowed = {}
	_aid_day = state.region.aid_day
	_allowed = drift()


## Good id -> how much more (or less) there is than the reasons explain. Empty = all is well.
func drift() -> Dictionary:
	# Neighbours' aid comes from outside the village, so nothing records it as made.
	if _state.region.aid_day != _aid_day:
		_aid_day = _state.region.aid_day
		var region: RegionDef = load("res://data/region.tres")
		allow({&"bread": region.aid_bread})
		if not _state.burnt.is_empty():
			allow({&"plank": region.aid_planks})
	var result := held(_state, _system)
	for id: StringName in _ledger.net:
		result[id] = result.get(id, 0) - _ledger.net[id]
	for id: StringName in _allowed:
		result[id] = result.get(id, 0) - _allowed[id]
	for id: StringName in result.keys():
		if result[id] == 0:
			result.erase(id)
	return result


## A known reason for the total to change: `way` 1 = goods came in, -1 = they left.
func allow(amounts: Dictionary, way: int = 1) -> void:
	for key: Variant in amounts:
		var id: StringName = key.id if key is ResourceDef else key
		_allowed[id] = _allowed.get(id, 0) + way * amounts[key]


## Good id -> amount. A meal being eaten is out of the store but not yet recorded as used, so
## it counts unless `meals` is false (a save counts it as eaten).
static func held(state: GameState, system: WorkerSystem, meals: bool = true) -> Dictionary:
	var result := {}
	for building in state.buildings:
		var stores: Array[BuildingStorage] = [building.storage]
		if building.construction != null and building.construction.materials != building.storage:
			stores.append(building.construction.materials)
		for storage in stores:
			if storage == null:
				continue
			for resource in storage.resources_inside():
				result[resource.id] = result.get(resource.id, 0) + storage.get_amount(resource)
	for worker in system.workers:
		if worker.carried_amount > 0:
			var id := worker.carried_resource.id
			result[id] = result.get(id, 0) + worker.carried_amount
		# Weapons and shields in hand: a settler who dies gives them back to the stores.
		for gear: ResourceDef in [worker.weapon, worker.shield]:
			if gear != null:
				result[gear.id] = result.get(gear.id, 0) + 1
		if worker.ammo_count > 0 and worker.ammo_good() != null:
			var ammo := worker.ammo_good().id
			result[ammo] = result.get(ammo, 0) + worker.ammo_count
		if worker.ration != null:
			var packed := worker.ration.id
			result[packed] = result.get(packed, 0) + worker.ration_units
		var meal := worker.task as EatTask
		if meals and meal != null and meal._taken:
			var food: StringName = meal._choice["resource"].id
			result[food] = result.get(food, 0) + meal._units
	return result
