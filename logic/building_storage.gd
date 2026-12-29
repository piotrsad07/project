class_name BuildingStorage
extends RefCounted
## What one building holds. Capacity per resource comes from the building's `storage` data.
## Jobs reserve goods (so two jobs never promise the same wood) and space (so two jobs
## never promise the same free room). Amounts are whole numbers, never below zero.

## Sent whenever an amount changes, or goods are promised to / released from a job
## (that changes what is available to take).
signal changed

var _capacity: Dictionary[ResourceDef, int] = {}
var _amounts: Dictionary[ResourceDef, int] = {}
## Goods that are inside but already promised to a job that will carry them away.
var _reserved_out: Dictionary[ResourceDef, int] = {}
## Room that is free but already promised to a job that will bring goods here.
var _reserved_in: Dictionary[ResourceDef, int] = {}
## Goods the player switched off for this storehouse (a set: the value is always true).
var _refused: Dictionary[ResourceDef, bool] = {}


func _init(capacity: Dictionary[ResourceDef, int] = {}) -> void:
	_capacity = capacity.duplicate()


## New capacities (the building was upgraded). Goods and job promises stay.
func set_capacity(capacity: Dictionary[ResourceDef, int]) -> void:
	_capacity = capacity.duplicate()
	changed.emit()


## True if this building can hold this resource at all.
func can_hold(resource: ResourceDef) -> bool:
	return capacity_of(resource) > 0


func capacity_of(resource: ResourceDef) -> int:
	# Better qualities share the plain good's numbers.
	return _capacity.get(QualityGoods.base_of(resource), 0)


## How much is inside (including goods promised to jobs).
func get_amount(resource: ResourceDef) -> int:
	return _amounts.get(resource, 0)


## Goods inside that no job has claimed yet.
func available_to_take(resource: ResourceDef) -> int:
	return get_amount(resource) - _reserved_out.get(resource, 0)


## True unless the player switched this good off.
func accepts(resource: ResourceDef) -> bool:
	return not _refused.has(resource)


## Switches a good on or off. Goods already inside stay and can still be taken.
func set_accepted(resource: ResourceDef, accepted: bool) -> void:
	if accepts(resource) == accepted:
		return
	if accepted:
		_refused.erase(resource)
	else:
		_refused[resource] = true
	changed.emit()


## The goods that are switched off.
func refused() -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	result.assign(_refused.keys())
	return result


## Room left that no job has claimed yet. A switched-off good has no room.
func free_space(resource: ResourceDef) -> int:
	if _refused.has(resource):
		return 0
	return maxi(capacity_of(resource) - get_amount(resource) - _reserved_in.get(resource, 0), 0)


## Adds goods made here (e.g. by production). Adds as much as fits and returns how much that was.
func add_produced(resource: ResourceDef, amount: int) -> int:
	var added := clampi(amount, 0, free_space(resource))
	if added > 0:
		_amounts[resource] = get_amount(resource) + added
		changed.emit()
	return added


## Promises `amount` of goods already inside to a job. False (and no change) if there isn't that much free.
func reserve_take(resource: ResourceDef, amount: int) -> bool:
	if amount <= 0 or amount > available_to_take(resource):
		return false
	_reserved_out[resource] = _reserved_out.get(resource, 0) + amount
	changed.emit()
	return true


## Promises `amount` of free room to a job. False (and no change) if there isn't that much room.
func reserve_space(resource: ResourceDef, amount: int) -> bool:
	if amount <= 0 or amount > free_space(resource):
		return false
	_reserved_in[resource] = _reserved_in.get(resource, 0) + amount
	return true


## A worker picks up goods that were promised to its job.
func take_reserved(resource: ResourceDef, amount: int) -> void:
	_reserved_out[resource] = maxi(_reserved_out.get(resource, 0) - amount, 0)
	_amounts[resource] = maxi(get_amount(resource) - amount, 0)
	changed.emit()


## A worker delivers goods into room that was promised to its job.
func receive_reserved(resource: ResourceDef, amount: int) -> void:
	_reserved_in[resource] = maxi(_reserved_in.get(resource, 0) - amount, 0)
	_amounts[resource] = get_amount(resource) + amount
	changed.emit()


## Gives back a promise of goods without taking them (the job was cancelled).
func cancel_reserved_take(resource: ResourceDef, amount: int) -> void:
	_reserved_out[resource] = maxi(_reserved_out.get(resource, 0) - amount, 0)
	changed.emit()


## Gives back a promise of room (the job was cancelled).
func cancel_reserved_space(resource: ResourceDef, amount: int) -> void:
	_reserved_in[resource] = maxi(_reserved_in.get(resource, 0) - amount, 0)


## Puts goods back that a worker had picked up but couldn't deliver. They are not
## promised to any job any more. May go a little over capacity if production
## refilled the room in the meantime; production just waits until it drops again.
func put_back(resource: ResourceDef, amount: int) -> void:
	_amounts[resource] = get_amount(resource) + amount
	changed.emit()


## Adds goods that fit (never into room promised to a job). Returns how much was added.
## The same as add_produced; this name is for goods that were not produced here.
func deposit(resource: ResourceDef, amount: int) -> int:
	return add_produced(resource, amount)


## Takes goods that no job has claimed. Returns how much was taken (at most `amount`).
func remove_available(resource: ResourceDef, amount: int) -> int:
	var taken := clampi(amount, 0, available_to_take(resource))
	if taken > 0:
		_amounts[resource] = get_amount(resource) - taken
		changed.emit()
	return taken


## Every resource that is inside right now (at least 1), in no particular order.
func resources_inside() -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	for resource in _amounts:
		if _amounts[resource] > 0:
			result.append(resource)
	return result


## True if nothing is inside.
func is_empty() -> bool:
	return resources_inside().is_empty()
