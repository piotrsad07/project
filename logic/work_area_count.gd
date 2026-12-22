class_name WorkAreaCount
extends RefCounted
## The one line that tells the player what is left for a workplace: the trees, bushes or stone
## in its work area (its work behaviour counts them), or the coal under a mine shaft. Coal that
## has not been revealed is never counted.


## The line for a building of this type working these tiles (its work area, or for a building
## on a deposit the tiles it stands on). "" if there is nothing to tell.
static func line(type: BuildingDef, cells: Array[Vector2i], context: WorkplaceSystem) -> String:
	if type.requires_deposit != null:
		return _underground_line(type.requires_deposit, cells, context.state.underground)
	if type.work == null or type.work_radius <= 0:
		return ""
	var left := type.work.count_left(cells, context)
	return "" if left == "" else "In the work area: %s" % left


## The line for a finished building.
static func for_building(building: PlacedBuilding, context: WorkplaceSystem) -> String:
	var cells := building.cells() if building.type.requires_deposit != null else building.work_area_cells()
	return line(building.type, cells, context)


static func _underground_line(deposit: DepositDef, cells: Array[Vector2i], underground: UndergroundDeposits) -> String:
	if not underground.covers_revealed(cells, deposit):
		return ""
	var amount := 0
	for cell in underground.usable_cells(cells, deposit):
		amount += underground.amount_at(cell)
	return "Left underground: %d %s" % [amount, deposit.yields.display_name.to_lower()]
