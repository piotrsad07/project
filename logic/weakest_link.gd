class_name WeakestLink
extends RefCounted
## Why a good runs short: follows the chain back from the building that waits for it (bakery,
## mill, farm) to the first thing that is actually wrong, e.g. "No flour: Farmhouse has no
## workers". A new cause goes into _maker_cause (something wrong where the good is made) or
## _carry_cause (the good exists but doesn't arrive). Only reads the game; no nodes.


class Finding extends RefCounted:
	## The missing good (null for the food line, which is about all foods).
	var good: ResourceDef
	## What is wrong, e.g. "Mill has no workers".
	var cause: String = ""
	## The building to look at.
	var building: PlacedBuilding

	## "No flour: Mill has no workers"
	func text() -> String:
		var what := "Low food" if good == null else "No %s" % good.display_name.to_lower()
		return "%s: %s" % [what, cause]


## The cause when every storehouse has the good switched off (%s = the good).
const NO_STORE_TAKES := "no storehouse takes %s"
## The cause when the good is in store but the player's reserve keeps workshops off it.
const KEPT_BACK := "your reserve keeps it back"
## A shortage not asked about for this many game hours is over; the next one starts fresh.
const FORGET_HOURS := 0.5

var _state: GameState
var _system: WorkerSystem
var _catalog: BuildingCatalog
## Game hours a building must go without a good, with its maker working, to call the maker slow.
var _slow_after_hours: float
## "building id:good id" -> [game hours when first short, game hours when last seen short]
var _short: Dictionary[String, Array] = {}


func _init(state: GameState, system: WorkerSystem, catalog: BuildingCatalog, slow_after_hours: float = 24.0) -> void:
	_state = state
	_system = system
	_catalog = catalog
	_slow_after_hours = slow_after_hours


## Why this building (site, workshop or pen) waits for goods, or null if it doesn't, or the
## goods are simply on their way.
func for_building(building: PlacedBuilding) -> Finding:
	for good in _wanted_by(building):
		var found := _trace(good, building, [])
		if found != null:
			found.good = good if found.good == null else found.good
			return found
	return null


## Why food runs short: the first food maker with something wrong, or null if they all work.
func for_food(foods: Array[ResourceDef]) -> Finding:
	var made := false
	var first: Finding = null
	for food in foods:
		for maker in _makers(food):
			made = true
			var cause := _maker_cause(maker, food, [food])
			if cause == null:
				return null   # some food is being made: it is only slow
			if first == null:
				first = cause
	if not made:
		first = _finding("nothing makes food", null)
	if first != null:
		first.good = null
	return first


## The goods the building is waiting for right now.
func _wanted_by(building: PlacedBuilding) -> Array[ResourceDef]:
	var wanted: Array[ResourceDef] = []
	var site := building.construction
	if building.is_under_construction():
		if building.can_be_worked_on():
			for good in site.cost():
				if site.still_needed(good) > 0:
					wanted.append(good)
		return wanted
	if _state.orders.is_stopped(building):
		return wanted
	var herd := building.herd
	if herd != null:
		var looked_after := herd.type.product == null or not _state.assigned_workers(building).is_empty()
		if herd.type.feed != null and herd.count > 0 and looked_after \
				and building.storage.available_to_take(herd.type.feed) < herd.type.feed_per_day:
			wanted.append(herd.type.feed)
		return wanted
	var production := building.type.production
	if production == null or _state.assigned_workers(building).is_empty():
		return wanted
	for good in production.inputs:
		var inside := 0
		for accepted in [good] + good.substitutes:
			inside += building.storage.available_to_take(accepted)
		if inside < production.inputs[good]:
			wanted.append(good)
	return wanted


## The weakest link on the way of `good` to `asker`, or null if it is on its way.
## `seen` holds the goods already followed, so a circle of recipes ends.
func _trace(good: ResourceDef, asker: PlacedBuilding, seen: Array) -> Finding:
	var accepted: Array = [good] + good.substitutes
	for job in _jobs():
		if job.type == Job.Type.HAUL and job.target == asker and job.resource in accepted:
			return null if job.claimed_by != null or _has_carrier() \
					else _finding("nobody free to carry it", asker)
	var held_in: PlacedBuilding = null
	for store in _state.buildings:
		if store.is_owned_pile() or not (store.type.is_pile or store.is_warehouse()):
			continue
		for resource: ResourceDef in accepted:
			if _system.board.unrequested_goods(store, resource) > 0:
				if _is_held_back(asker, resource):
					held_in = store
					continue
				return null if _has_carrier() else _finding("nobody free to carry it", store)
	if held_in != null:
		return _finding(KEPT_BACK, held_in)
	var found_maker := false
	var first: Finding = null
	var working: PlacedBuilding = null
	for resource: ResourceDef in accepted:
		for maker in _makers(resource):
			found_maker = true
			var cause := _maker_cause(maker, resource, seen + [good])
			if cause == null:
				working = maker
			elif first == null:
				first = cause
	if not found_maker:
		return _not_made(good, asker)
	if working == null:
		return first
	# Somebody makes it: the gap between two deliveries is normal, a long wait is not.
	# A farm waits for its crop and a workshop for its own inputs, so neither is "slow".
	if working.type.work is FarmWork or not _wanted_by(working).is_empty():
		_short.erase(_short_key(asker, good))
		return null
	return _slow_cause(working) if _is_long_short(asker, good) else null


## True if `asker` is a workshop and all of the stored `resource` is inside the reserve.
## Sites and pens may use it anyway.
func _is_held_back(asker: PlacedBuilding, resource: ResourceDef) -> bool:
	var production := asker.type.production
	if asker.is_under_construction() or asker.herd != null or production == null:
		return false
	return _state.reserves.of(resource) > 0 and _state.reserves.spare(_state.stockpile, resource) <= 0


func _jobs() -> Array[Job]:
	return _system.board.open_jobs() + _system.board.claimed_jobs()


## Grown-ups without work of their own and storehouse haulers carry goods.
func _has_carrier() -> bool:
	return _system.workers.any(func(worker: Worker) -> bool:
		if worker.is_child() or worker.is_elder():
			return false
		return not worker.has_own_work() or worker.workplace.type.work is HaulJobsWork)


func _short_key(asker: PlacedBuilding, good: ResourceDef) -> String:
	return "%d:%s" % [asker.get_instance_id(), good.id]


## True once `asker` has been short of the good for _slow_after_hours without a break.
func _is_long_short(asker: PlacedBuilding, good: ResourceDef) -> bool:
	var now := _state.clock.total_hours
	var key := _short_key(asker, good)
	if not _short.has(key) or now - (_short[key][1] as float) > FORGET_HOURS:
		_short[key] = [now, now]
	_short[key][1] = now
	return now - (_short[key][0] as float) >= _slow_after_hours


## Finished buildings that make the good now (a farm only the crop it sows).
func _makers(good: ResourceDef) -> Array[PlacedBuilding]:
	var makers: Array[PlacedBuilding] = []
	for building in _state.buildings:
		if building.is_under_construction():
			continue
		if building.herd != null:
			if building.herd.type.product == good:
				makers.append(building)
		elif good in WorkOrders.goods_made(building):
			makers.append(building)
	return makers


## Nothing standing makes it: say what would.
func _not_made(good: ResourceDef, asker: PlacedBuilding) -> Finding:
	var locked: Finding = null
	var missing: Finding = null
	for building in _state.buildings:
		if building.is_under_construction() and _type_makes(building.type, good):
			return _finding("%s is not built yet" % building.display_name, building)
		if not building.is_under_construction() and building.type.work is FarmWork \
				and _type_makes(building.type, good):
			return _finding("no farm grows it", building)
	for type in _catalog.buildings:
		if not _type_makes(type, good):
			continue
		var research := _state.research.lock_for(type)
		if research == null and missing == null:
			missing = _finding("no %s built" % type.display_name, asker)
		elif research != null and locked == null:
			locked = _finding("research %s first" % research.display_name, asker)
	if missing != null:
		return missing
	return locked if locked != null else _finding("nothing here makes it", asker)


## True if the type makes the good or something that stands in for it.
func _type_makes(type: BuildingDef, good: ResourceDef) -> bool:
	for resource: ResourceDef in [good] + good.substitutes:
		if type.output == resource or resource in type.extra_outputs \
				or (type.herd != null and type.herd.product == resource):
			return true
	return false


## What keeps this maker from making the good, or null if it is working.
func _maker_cause(maker: PlacedBuilding, good: ResourceDef, seen: Array) -> Finding:
	var title := maker.display_name
	if maker.is_burning():
		return _finding("%s is on fire" % title, maker)
	if maker.work_paused:
		return _finding("%s is paused" % title, maker)
	if _state.orders.is_stopped(maker):
		return _finding("%s is at its limit" % title, maker)
	var herd := maker.herd
	if herd != null and herd.count <= 0:
		return _finding("%s has no animals" % title, maker)
	var workers := _state.assigned_workers(maker)
	var needs_workers := maker.type.worker_slots > 0 and (herd == null or herd.type.product != null)
	if needs_workers and workers.is_empty():
		if maker.worker_places() == 0:
			return _finding("%s has its worker places closed" % title, maker)
		return _finding("%s has no workers" % title, maker)
	if not workers.is_empty() and workers.all(func(worker: Worker) -> bool: return worker.is_ill()):
		return _finding("%s workers are ill" % title, maker)
	if not workers.is_empty() and workers.all(func(worker: Worker) -> bool: return worker.hunger_status != ""):
		return _finding("%s workers are hungry" % title, maker)
	var waiting := maker.storage.available_to_take(good)
	var load_size := maker.type.haul_load if maker.type.haul_load > 0 else _system.job_size
	if waiting >= load_size or _is_full(maker):
		return _pickup_cause(maker, good)
	var wanted := _wanted_by(maker)
	for input in wanted:
		if not input in seen:
			var further := _trace(input, maker, seen)
			if further != null:
				further.good = null   # the text names the good the first building waits for
				return further
	if not wanted.is_empty():
		return null   # its inputs are on the way
	if _nothing_left(maker):
		return _finding("nothing left near %s" % title, maker)
	var status := maker.status
	if herd == null and status != "" and not status.begins_with("Needs ") and status != "Output full":
		return _finding("%s, %s" % [title, status.left(1).to_lower() + status.substr(1)], maker)
	return null


## The maker has a load waiting (or no room left): what keeps it from being fetched, or null
## if it is about to be.
func _pickup_cause(maker: PlacedBuilding, good: ResourceDef) -> Finding:
	var posted := false
	for job in _jobs():
		if job.type == Job.Type.HAUL and job.source == maker and job.resource == good:
			if job.claimed_by != null:
				return null
			posted = true
	if _state.stockpile.warehouses().is_empty():
		return _finding("no storehouse built", maker)
	var stores := _state.stockpile.warehouses()
	if not posted and not stores.any(func(store: PlacedBuilding) -> bool: return store.storage.accepts(good)):
		return _finding(NO_STORE_TAKES % good.display_name.to_lower(), maker)
	if not posted and not _has_store_room(good):
		return _finding("storehouses are full", maker)
	if not _has_carrier():
		return _finding("nobody free to carry it", maker)
	return null


## The makers work, so they are just too few.
func _slow_cause(maker: PlacedBuilding) -> Finding:
	if _state.free_slots(maker) > 0:
		return _finding("%s needs more workers" % maker.display_name, maker)
	if maker.closed_places > 0:
		return _finding("%s has closed worker places" % maker.display_name, maker)
	return _finding("%s can't keep up" % maker.display_name, maker)


## No room for another cycle of what it makes.
func _is_full(maker: PlacedBuilding) -> bool:
	if maker.status == "Output full":
		return true
	var output := maker.type.output
	return output != null and maker.storage.can_hold(output) and maker.storage.free_space(output) <= 0


func _has_store_room(good: ResourceDef) -> bool:
	return _state.stockpile.warehouses().any(func(store: PlacedBuilding) -> bool:
		return store.storage.accepts(good) and _system.board.unrequested_room(store, good) > 0)


## A woodcutter with no tree, or a quarry with no rock, in its work area.
func _nothing_left(maker: PlacedBuilding) -> bool:
	var work := maker.type.work
	if not (work is ChopTreesWork or work is MineDepositWork):
		return false
	var parts := work.count_left(maker.work_area_cells(), _system.workplaces).split(", ")
	return Array(parts).all(func(part: String) -> bool: return part.begins_with("0 "))


func _finding(cause: String, building: PlacedBuilding) -> Finding:
	var finding := Finding.new()
	finding.cause = cause
	finding.building = building
	return finding
