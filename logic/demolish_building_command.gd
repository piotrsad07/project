class_name DemolishBuildingCommand
extends Command
## "Demolish the building standing on this tile."
## Only valid if a building stands there (roads, trees, empty tiles and piles of goods do
## nothing), and it isn't burning (that would save its goods from the fire). Applying it removes the building and pays back part of its cost into the
## warehouses. The share is `refund_ratio` of the active GameRulesDef, rounded down for each
## resource. Goods stored in a demolished warehouse fall on the ground as a pile (the pile
## type is `GameRulesDef.pile_type`), together with any refund that no warehouse has room for.
## Goods stored in other buildings (such as a woodcutter) are lost.
## A building with a running upgrade also gives back 100% of the upgrade materials delivered.
## A building being moved cancels the move and gives back 100% of the move materials.
## A construction site gives back 100% of the materials delivered to it, into the nearest
## warehouse first (what doesn't fit becomes a pile), and its jobs are cancelled.

## Allowance for floating point error, so e.g. 0.29 x 100 (28.999999...) still counts as 29.
const ROUNDING_TOLERANCE := 0.000001

var cell: Vector2i
## The pile this command left behind, filled in by apply() (null if none).
var pile: PlacedBuilding = null
## What apply() gave back (before any of it landed in a pile).
var refund: Dictionary[ResourceDef, int] = {}


func _init(target_cell: Vector2i) -> void:
	cell = target_cell


func is_valid(state: GameState) -> bool:
	var building := state.building_at(cell)
	return building != null and not building.type.is_pile and not building.is_burning()


func apply(state: GameState) -> void:
	var building := state.building_at(cell)
	var goods: Dictionary[ResourceDef, int] = {}
	if building.is_under_construction():
		# A site gives back everything delivered so far, into the nearest warehouse first.
		# Its jobs are cancelled by the worker system (goods on the way go back where they came from).
		refund = building.construction.delivered()
		state.remove_building(building)
		goods = state.stockpile.add_near(refund, building.entrance_cell())
	else:
		# A running upgrade is dropped first and its delivered materials come back in full.
		var delivered: Dictionary[ResourceDef, int] = {}
		if building.upgrade_site != null:
			delivered = building.upgrade_site.construction.delivered()
			state.remove_building(building.upgrade_site)
		if building.move_site != null:
			_merge(delivered, building.move_site.construction.delivered())
			state.remove_building(building.move_site)
		# Removing first: cancelled hauls put their goods back before we count.
		state.remove_building(building)
		goods = _stored_goods(building)
		# The refund goes into the warehouses that are left; what doesn't fit lands on the ground.
		refund = refund_for(building.type.cost, state.rules.refund_ratio)
		_merge(refund, delivered)
		_merge(goods, state.stockpile.add(refund))
	if goods.is_empty() or state.rules.pile_type == null:
		return
	pile = state.add_pile(state.rules.pile_type, pile_tile(building), pile_rotation(building, state.rules.pile_type), goods)


## What the refund would be at this ratio: floor(amount x ratio) of each resource.
## Resources that would refund 0 are left out.
static func refund_for(cost: Dictionary[ResourceDef, int], ratio: float) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in cost:
		var amount := floori(cost[resource] * ratio + ROUNDING_TOLERANCE)
		if amount > 0:
			result[resource] = amount
	return result


## Everything a demolished warehouse holds (goods promised to jobs included: those jobs end).
func _stored_goods(building: PlacedBuilding) -> Dictionary[ResourceDef, int]:
	var goods: Dictionary[ResourceDef, int] = {}
	if not building.type.is_warehouse:
		return goods
	for resource in building.storage.resources_inside():
		goods[resource] = building.storage.get_amount(resource)
	return goods


func _merge(into: Dictionary[ResourceDef, int], more: Dictionary[ResourceDef, int]) -> void:
	for resource in more:
		into[resource] = into.get(resource, 0) + more[resource]


## The pile goes on the tile of the old door, so its entrance is the old entrance tile.
static func pile_tile(building: PlacedBuilding) -> Vector2i:
	return building.entrance_cell() - building.door_direction()


## The turn that makes the pile's door face the way the old door did.
static func pile_rotation(building: PlacedBuilding, pile_type: BuildingDef) -> int:
	for rotation in Footprint.VALID_ROTATIONS:
		if Footprint.rotate_direction(pile_type.door_direction(), rotation) == building.door_direction():
			return rotation
	return 0
