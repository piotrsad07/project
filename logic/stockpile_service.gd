class_name StockpileService
extends RefCounted
## The one place that knows how much of each resource the player has: the goods stored in
## piles on the ground, in the
## warehouses (`is_pile` and `is_warehouse` buildings) and in the workplaces that made them (see
## PlacedBuilding.offers). There is no separate counter: it reads the buildings' own storage, so a
## delivery by a worker changes the total at once.
##
## Not counted: a workshop's ingredients, goods already promised
## to a pickup job, goods a worker is carrying, and a woodcutter's own log pile (until it lets go).
## Building costs are paid from here, piles first (they are only temporary storage), then
## warehouses, then workplaces. Refunds and added goods only go into warehouses. All checks are all or nothing.
## A "cost" or "amounts" is a Dictionary like {wood_def: 30, stone_def: 10}.

## Sent when any total may have changed: a delivery, a spend, an add, goods promised or
## released, or a warehouse placed or removed. One command sends it once, however many
## warehouses it touches.
signal changed
## Goods were paid out of the stores (building costs, fuel, tools, feasts and so on).
signal spent(cost: Dictionary[ResourceDef, int])

var _warehouses: Array[PlacedBuilding] = []
## Piles of goods on the ground (demolished warehouses, the starting pile, log piles).
var _piles: Array[PlacedBuilding] = []
## Finished workplaces that make something.
var _producers: Array[PlacedBuilding] = []
## Unfinished construction sites. Their missing materials are reserved (see total()).
var _sites: Array[PlacedBuilding] = []
## While above 0, changes are collected and announced once at the end.
var _batch_depth: int = 0
var _changed_while_batching: bool = false


## Called by GameState for every new building. A construction site is not a warehouse (even
## if it will become one): its materials are reserved instead (see total()).
func on_building_placed(building: PlacedBuilding) -> void:
	if _warehouses.has(building):
		return   # an upgraded warehouse is already counted
	if building.is_planned():
		return   # a plan reserves nothing until it is started
	if building.is_under_construction():
		_sites.append(building)
	elif building.type.is_warehouse:
		_warehouses.append(building)
	elif building.type.is_pile:
		_piles.append(building)
		building.owner_changed.connect(_on_storage_changed)
	elif building.type.output != null:
		if _producers.has(building):
			return
		_producers.append(building)
	else:
		return
	building.storage.changed.connect(_on_storage_changed)
	_announce()


## Called by GameState for every removed building.
func on_building_removed(building: PlacedBuilding) -> void:
	if not _warehouses.has(building) and not _piles.has(building) and not _sites.has(building) \
			and not _producers.has(building):
		return
	_warehouses.erase(building)
	_piles.erase(building)
	_producers.erase(building)
	_sites.erase(building)
	building.storage.changed.disconnect(_on_storage_changed)
	if building.owner_changed.is_connected(_on_storage_changed):
		building.owner_changed.disconnect(_on_storage_changed)
	_announce()


## Called by GameState when a site has become the real building: its reservation ends (the
## materials were used up) and a finished warehouse starts counting.
func on_construction_finished(building: PlacedBuilding, site: ConstructionSite) -> void:
	_begin()
	if _sites.has(building):
		_sites.erase(building)
		site.materials.changed.disconnect(_on_storage_changed)
		_announce()
	on_building_placed(building)
	_end()


## Every building stock can lie in, in the order goods are taken: piles, warehouses, workplaces.
## Ask PlacedBuilding.offers() which goods count in each.
func sources() -> Array[PlacedBuilding]:
	return _piles + _warehouses + _producers


## The piles on the ground, oldest first.
func piles() -> Array[PlacedBuilding]:
	return _piles.duplicate()


## The warehouses, in the order they were built.
func warehouses() -> Array[PlacedBuilding]:
	return _warehouses.duplicate()


## How much of a resource the player has: what the sources hold that no job has
## claimed, minus what construction sites still need and no worker is bringing yet (those
## goods are reserved for the sites). Once a worker claims a delivery to a site, the goods are
## promised at the warehouse instead, so they are never counted out twice. Never below 0.
func total(resource: ResourceDef) -> int:
	var sum := 0
	for source in sources():
		if source.offers(resource):
			sum += source.storage.available_to_take(resource)
	return maxi(sum - reserved_for_sites(resource), 0)


## How full the storehouses are for this good, 0 to 100 (rounded down). -1 = no storehouse
## has room for it at all. Piles have no limit and don't count.
func fullness_percent(resource: ResourceDef) -> int:
	var held := 0
	var room := 0
	for warehouse in _warehouses:
		var inside := warehouse.storage.get_amount(resource)
		held += inside
		# A switched-off good has no more room than what is still inside.
		room += warehouse.storage.capacity_of(resource) if warehouse.storage.accepts(resource) else inside
	if room <= 0:
		return -1
	return mini(int(held * 100.0 / room), 100)


## How much of a resource construction sites still need that no worker has claimed yet.
func reserved_for_sites(resource: ResourceDef) -> int:
	var sum := 0
	for site in _sites:
		sum += site.construction.still_needed(resource)
	return sum


## The construction sites, oldest first.
func sites() -> Array[PlacedBuilding]:
	return _sites.duplicate()


## True if there is at least this much of every resource in the cost.
func can_afford(cost: Dictionary[ResourceDef, int]) -> bool:
	return missing(cost).is_empty()


## How much of each resource is short, e.g. {wood_def: 20}. Empty if affordable.
func missing(cost: Dictionary[ResourceDef, int]) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in cost:
		var short: int = cost[resource] - total(resource)
		if short > 0:
			result[resource] = short
	return result


## Takes the cost out of the piles first, then the warehouses (the first ones first). All or nothing: if anything
## is short, or an amount is negative, nothing changes, nothing is sent, and it returns false.
func spend(cost: Dictionary[ResourceDef, int]) -> bool:
	if not _all_non_negative(cost) or not can_afford(cost):
		return false
	_begin()
	for resource in cost:
		var left: int = cost[resource]
		for source in sources():
			if left <= 0:
				break
			if source.offers(resource):
				left -= source.storage.remove_available(resource, left)
	_end()
	spent.emit(cost)
	return true


## How much of each amount would fit in the warehouses' free room right now.
func room_for(amounts: Dictionary[ResourceDef, int]) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in amounts:
		var room := 0
		for warehouse in _warehouses:
			room += warehouse.storage.free_space(resource)
		var fits := mini(amounts[resource], room)
		if fits > 0:
			result[resource] = fits
	return result


## True if all of it fits in the warehouses.
func can_store(amounts: Dictionary[ResourceDef, int]) -> bool:
	var fits := room_for(amounts)
	for resource in amounts:
		if amounts[resource] > 0 and fits.get(resource, 0) < amounts[resource]:
			return false
	return true


## Puts goods into warehouses that have room (the first ones first). Whatever doesn't fit is
## not stored: it is returned, so the caller can decide what happens to it.
func add(amounts: Dictionary[ResourceDef, int]) -> Dictionary[ResourceDef, int]:
	return _add_into(amounts, _warehouses)


## Like add(), but fills the warehouse whose entrance is nearest to `cell` first (straight-line
## distance), then the next nearest, and so on.
func add_near(amounts: Dictionary[ResourceDef, int], cell: Vector2i) -> Dictionary[ResourceDef, int]:
	var ordered: Array[PlacedBuilding] = _warehouses.duplicate()
	ordered.sort_custom(func(a: PlacedBuilding, b: PlacedBuilding) -> bool:
		return (a.entrance_cell() - cell).length_squared() < (b.entrance_cell() - cell).length_squared())
	return _add_into(amounts, ordered)


func _add_into(amounts: Dictionary[ResourceDef, int], stores: Array[PlacedBuilding]) -> Dictionary[ResourceDef, int]:
	var leftover: Dictionary[ResourceDef, int] = {}
	if not _all_non_negative(amounts):
		return amounts.duplicate()
	_begin()
	for resource in amounts:
		var left: int = amounts[resource]
		for warehouse in stores:
			if left <= 0:
				break
			left -= warehouse.storage.deposit(resource, left)
		if left > 0:
			leftover[resource] = left
	_end()
	return leftover


## Text such as "50 wood, 20 stone" for a list of amounts (or "free" if empty).
static func describe(amounts: Dictionary[ResourceDef, int]) -> String:
	var parts: PackedStringArray = []
	for resource in amounts:
		parts.append("%d %s" % [amounts[resource], resource.display_name.to_lower()])
	return ", ".join(parts) if not parts.is_empty() else "free"


func _begin() -> void:
	_batch_depth += 1


func _end() -> void:
	_batch_depth -= 1
	if _batch_depth == 0 and _changed_while_batching:
		_changed_while_batching = false
		changed.emit()


func _on_storage_changed() -> void:
	_announce()


func _announce() -> void:
	if _batch_depth > 0:
		_changed_while_batching = true
	else:
		changed.emit()


static func _all_non_negative(amounts: Dictionary[ResourceDef, int]) -> bool:
	for resource in amounts:
		if amounts[resource] < 0:
			return false
	return true
