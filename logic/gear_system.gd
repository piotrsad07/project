class_name GearSystem
extends RefCounted
## What a settler is given to carry: a weapon, a shield and ammunition. The player picks the
## weapon, shield and armour (SetGearCommand); quivers fill themselves. Goods come from and go back to
## the stores. Nothing is used up in a fight yet. No nodes.

const WEAPON := &"weapon"
const SHIELD := &"shield"
const ARMOUR := &"armour"
const SLOTS: Array[StringName] = [WEAPON, SHIELD, ARMOUR]


## The best quality of a plain good in store, or null. Goods kept for trade are left alone.
static func best_in_store(state: GameState, base: ResourceDef) -> ResourceDef:
	for good in QualityGoods.best_first(base):
		if not state.market.is_for_trade(good) and state.stockpile.total(good) > 0:
			return good
	return null


## What the settler wears or carries in this slot (the slot names are the Worker fields).
static func held_in(worker: Worker, slot: StringName) -> ResourceDef:
	return worker.get(slot)


## Whether this settler may be given this plain good now (null = take the slot's item back).
static func can_set(state: GameState, worker: Worker, slot: StringName, good: ResourceDef) -> bool:
	if worker == null or worker.is_child() or not slot in SLOTS:
		return false
	var held := held_in(worker, slot)
	if good == null:
		return held != null
	if good.gear_slot != slot or QualityGoods.base_of(held) == good:
		return false
	if worker.carries_banner and (slot == SHIELD or good.two_handed):
		return false
	if slot == SHIELD and (worker.weapon == null or worker.weapon.two_handed):
		return false
	return best_in_store(state, good) != null


static func set_gear(state: GameState, worker: Worker, slot: StringName, good: ResourceDef) -> void:
	var taken: ResourceDef = null
	if good != null:
		taken = best_in_store(state, good)
		state.stockpile.spend({taken: 1} as Dictionary[ResourceDef, int])
	if slot != WEAPON:
		_give_back(state, worker, held_in(worker, slot), 1)
		worker.set(slot, taken)
	else:
		if worker.ammo_good() != null and (taken == null or taken.ammo != worker.ammo_good()):
			_return_ammo(state, worker)
		_give_back(state, worker, worker.weapon, 1)
		worker.weapon = taken
		if taken == null or taken.two_handed:
			_give_back(state, worker, worker.shield, 1)
			worker.shield = null
	worker.state_changed.emit()


## Gives one grown settler the village banner (or takes it back). It fills the shield hand,
## so a shield or a two-handed weapon goes back to the stores.
static func set_banner(state: GameState, workers: Array[Worker], worker: Worker, on: bool) -> void:
	if on:
		for other in workers:
			if other.carries_banner:
				other.carries_banner = false
				other.state_changed.emit()
		if worker.weapon != null and worker.weapon.two_handed:
			set_gear(state, worker, WEAPON, null)
		_give_back(state, worker, worker.shield, 1)
		worker.shield = null
	worker.carries_banner = on
	worker.state_changed.emit()


## Everyone with a bow or crossbow takes what their quiver is short of.
static func refill(state: GameState, workers: Array[Worker]) -> void:
	for worker in workers:
		var good := worker.ammo_good()
		if good == null or worker.ammo_count >= worker.weapon.quiver_size or state.market.is_for_trade(good):
			continue
		var amount := mini(worker.weapon.quiver_size - worker.ammo_count, state.stockpile.total(good))
		if amount > 0 and state.stockpile.spend({good: amount} as Dictionary[ResourceDef, int]):
			worker.ammo_count += amount
			worker.state_changed.emit()


## Everything goes back to the stores (the settler is leaving the village).
static func return_all(state: GameState, worker: Worker) -> void:
	_return_ammo(state, worker)
	_give_back(state, worker, worker.weapon, 1)
	_give_back(state, worker, worker.shield, 1)
	_give_back(state, worker, worker.armour, 1)
	worker.weapon = null
	worker.shield = null
	worker.armour = null


static func _return_ammo(state: GameState, worker: Worker) -> void:
	_give_back(state, worker, worker.ammo_good(), worker.ammo_count)
	worker.ammo_count = 0


## Into the nearest storehouse; what doesn't fit is left in a pile beside the settler.
static func _give_back(state: GameState, worker: Worker, good: ResourceDef, amount: int) -> void:
	if good == null or amount <= 0:
		return
	state.store_or_pile({good: amount} as Dictionary[ResourceDef, int], worker.tile)
