class_name ConstructionSite
extends RefCounted
## The unfinished state of a placed building. While a building has one, it is a construction
## site: it blocks its tiles, but it doesn't produce, store goods, spawn workers or act as a
## warehouse. Its materials are delivered into `materials` (room for exactly the cost). When
## everything is there, a builder works at the entrance for `build_time` seconds.

## The delivered materials. Capacity = the building's cost, so its free room is what the site
## still needs (and no job is bringing yet).
var materials: BuildingStorage
## Seconds of building work needed once all materials are in.
var build_time: float
## Seconds of building work done so far.
var progress: float = 0.0
## The open or claimed BUILD job for this site (null until all materials are in).
var build_job: Job = null
## No deliveries and no building until resumed (PauseSiteCommand).
var paused: bool = false
## The one site the player wants supplied and built before the others (BuildFirstCommand).
var build_first: bool = false
## Only a plan: it holds its spot, but nothing is reserved, brought or built and settlers walk
## across it until StartBuildingCommand (or StartAllPlannedCommand).
var planned: bool = false
## How many builders the player wants here (0 = the type's `max_builders`).
var builder_choice: int = 0

var _cost: Dictionary[ResourceDef, int]


## `cost_ratio` and `time_ratio` take a share of the type's cost and build time (a move is
## cheaper than a new building). Amounts are rounded up.
## `full_cost` replaces the type's cost (rebuilding an upgraded tier costs all its tiers).
func _init(type: BuildingDef, cost_ratio: float = 1.0, time_ratio: float = 1.0,
		full_cost: Dictionary[ResourceDef, int] = {}) -> void:
	_cost = share_of(type.cost if full_cost.is_empty() else full_cost, cost_ratio)
	materials = BuildingStorage.new(_cost)
	build_time = maxf(type.build_time_seconds * time_ratio, 0.0)


## ceil(amount x ratio) of each resource; resources that come to 0 are left out.
static func share_of(full_cost: Dictionary[ResourceDef, int], ratio: float) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in full_cost:
		# The small subtraction allows for floating point error (10 x 0.3 = 3.0000000001).
		var amount := ceili(full_cost[resource] * ratio - 0.000001)
		if amount > 0:
			result[resource] = amount
	return result


## How much of each material is still needed and not delivered (claimed deliveries included).
func still_needed(resource: ResourceDef) -> int:
	return materials.free_space(resource)


## The materials that have actually arrived at the site.
func delivered() -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in materials.resources_inside():
		result[resource] = materials.get_amount(resource)
	return result


## True once every material of the cost is at the site.
func has_all_materials() -> bool:
	for resource in _cost:
		if materials.get_amount(resource) < _cost[resource]:
			return false
	return true


## The materials of the cost, resource -> amount.
func cost() -> Dictionary[ResourceDef, int]:
	return _cost.duplicate()


## 0.0 to 1.0: share of materials delivered.
func delivery_ratio() -> float:
	var needed := 0
	var arrived := 0
	for resource in _cost:
		needed += _cost[resource]
		arrived += mini(materials.get_amount(resource), _cost[resource])
	return 1.0 if needed == 0 else float(arrived) / float(needed)


## 0.0 to 1.0: share of the building work done.
func build_ratio() -> float:
	return 1.0 if build_time <= 0.0 else clampf(progress / build_time, 0.0, 1.0)


## True when the builder has worked long enough.
func is_built() -> bool:
	return progress >= build_time
