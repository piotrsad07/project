class_name DemolishMany
extends RefCounted
## Which of the buildings caught in a demolish box go, and in what order.


## Leaves out piles, upgrade sites (they go with their building) and the move sites of
## buildings that are caught too. Warehouses come last, so refunds gather where they stood.
static func targets(caught: Array[PlacedBuilding]) -> Array[PlacedBuilding]:
	var others: Array[PlacedBuilding] = []
	var warehouses: Array[PlacedBuilding] = []
	for building in caught:
		if building.type.is_pile or building.upgrade_of != null:
			continue
		if building.move_of != null and building.move_of in caught:
			continue
		if building.is_warehouse():
			warehouses.append(building)
		else:
			others.append(building)
	others.append_array(warehouses)
	return others


## A tile where this building is the one standing (a move site may overlap its building).
static func cell_of(state: GameState, building: PlacedBuilding) -> Vector2i:
	for cell in building.cells():
		if state.building_at(cell) == building:
			return cell
	return building.grid_position
