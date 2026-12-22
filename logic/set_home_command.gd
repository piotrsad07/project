class_name SetHomeCommand
extends Command
## "This settler lives in that house now." With a free bed they simply move; in a full house
## they trade places with `swap_with`. A settler the player placed is never moved by the game
## while the house stands. Children under 16 follow a parent when no other parent stays behind,
## if the new house has child beds. A husband or wife stays until the player moves them too.

var worker: Worker
var house: PlacedBuilding
## The resident who takes the worker's old bed (null = the house has a free bed).
var swap_with: Worker
## Filled by apply: children who could not follow because there was no free child bed.
var children_left: Array[Worker] = []

var _system: WorkerSystem


func _init(system: WorkerSystem, settler: Worker, new_home: PlacedBuilding, other: Worker = null) -> void:
	_system = system
	worker = settler
	house = new_home
	swap_with = other


func is_valid(state: GameState) -> bool:
	if worker == null or house == null or house == worker.home or not _system.workers.has(worker):
		return false
	if not state.buildings.has(house) or not house.type.is_house() or house.is_under_construction():
		return false
	if swap_with == null:
		return _system.has_free_bed(house, worker.is_child())
	return swap_with != worker and swap_with.home == house and swap_with.is_child() == worker.is_child()


func apply(_state: GameState) -> void:
	var old_home := worker.home
	var followers := _followers(worker, house)
	var swap_followers := _followers(swap_with, old_home)
	_keep_partner(worker)
	_keep_partner(swap_with)
	var movers: Array[Worker] = [worker]
	if swap_with != null:
		movers.append(swap_with)
	movers.append_array(followers)
	movers.append_array(swap_followers)
	for mover in movers:
		mover.home = null
	_place(worker, house)
	_place(swap_with, old_home)
	for child in followers:
		_house_child(child, house, old_home)
	for child in swap_followers:
		_house_child(child, old_home, house)
	_system.settle_homeless()
	for mover in movers:
		mover.revalidate()   # someone already at home walks to the new one
		mover.state_changed.emit()


func _place(settler: Worker, new_home: PlacedBuilding) -> void:
	if settler == null:
		return
	settler.home = new_home
	settler.home_chosen = new_home != null


## The children who go with this parent when they leave for `target`.
func _followers(parent: Worker, target: PlacedBuilding) -> Array[Worker]:
	var result: Array[Worker] = []
	if parent == null or parent.home == null or target == null or parent.is_child():
		return result
	for child in _system.workers_of(parent.home):
		if not child.is_child() or not parent.settler_id in [child.mother_id, child.father_id]:
			continue
		if not _other_parent_stays(child, parent):
			result.append(child)
	return result


func _other_parent_stays(child: Worker, parent: Worker) -> bool:
	var other_id := child.father_id if child.mother_id == parent.settler_id else child.mother_id
	var other := _system.worker_by_id(other_id)
	return other != null and other.home == parent.home and other != worker and other != swap_with


## A husband or wife left behind counts as placed too, so the game doesn't send them after.
func _keep_partner(settler: Worker) -> void:
	if settler == null or settler.home == null:
		return
	var partner := _system.worker_by_id(settler.partner_id)
	if partner != null and partner.home == settler.home:
		partner.home_chosen = true


func _house_child(child: Worker, target: PlacedBuilding, old_home: PlacedBuilding) -> void:
	if _system.has_free_bed(target, true):
		child.home = target
		return
	children_left.append(child)
	if old_home != null and _system.has_free_bed(old_home, true):
		child.home = old_home
