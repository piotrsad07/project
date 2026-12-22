class_name WorkAreaCount
extends RefCounted
## The one line that tells the player what is left for a workplace: the trees, bushes or stone
## in its work area (its work behaviour counts them), the coal under a mine shaft, or a farm's
## tired field tiles. Coal that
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
	var farm := building.type.work as FarmWork
	if farm != null and farm.tires_soil():
		return _soil_line(building, context.state.fields)
	var cells := building.cells() if building.type.requires_deposit != null else building.work_area_cells()
	return line(building.type, cells, context)


## "Tired soil: 8 of 24 tiles (wheat)", or "" with no tired tile.
static func _soil_line(building: PlacedBuilding, fields: FieldService) -> String:
	var cells := fields.cells_of(building)
	var tired := 0
	var crops: PackedStringArray = []
	for cell in cells:
		if not fields.is_tired(cell):
			continue
		tired += 1
		var id := String(fields.tired_crop(cell))
		if not crops.has(id):
			crops.append(id)
	if tired == 0:
		return ""
	return "Tired soil: %d of %d tiles (%s)" % [tired, cells.size(), ", ".join(crops)]


static func _underground_line(deposit: DepositDef, cells: Array[Vector2i], underground: UndergroundDeposits) -> String:
	if not underground.covers_revealed(cells, deposit):
		return ""
	var amount := 0
	for cell in underground.usable_cells(cells, deposit):
		amount += underground.amount_at(cell)
	return "Left underground: %d %s" % [amount, deposit.yields.display_name.to_lower()]
