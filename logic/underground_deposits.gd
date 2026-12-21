class_name UndergroundDeposits
extends RefCounted
## Deep deposits (coal) under the map, kept apart from the tiles. Each tile holds an amount; the
## deposits are made from the seed and the world position (MapGenerator.deposit_cells), so
## neighbouring world cells line up. A deposit is hidden until its material is revealed
## (prospecting research later; the debug key for now). A building that `requires_deposit`
## (the mine shaft) can only stand on revealed deposit tiles and draws its goods from them.

## Fired when a material was revealed (its id, e.g. "coal").
signal revealed(material_id: StringName)

## What each deposit tile still holds.
var amounts: Dictionary[Vector2i, int] = {}
## What kind each deposit tile is.
var kinds: Dictionary[Vector2i, DepositDef] = {}
## Ids of the materials that were revealed.
var revealed_materials: Array[StringName] = []


## Makes the deposits of one area of the world (a world cell) from the map settings.
func add_area(settings: MapSettings, area: Rect2i) -> void:
	for cell in MapGenerator.deposit_cells(settings, area):
		if not amounts.has(cell):
			amounts[cell] = settings.deep_deposit.amount
			kinds[cell] = settings.deep_deposit


func amount_at(cell: Vector2i) -> int:
	return amounts.get(cell, 0)


func is_revealed(deposit: DepositDef) -> bool:
	return deposit != null and deposit.yields != null and deposit.yields.id in revealed_materials


## Shows every deposit of this material. False if it was already shown.
func reveal(material_id: StringName) -> bool:
	if material_id in revealed_materials:
		return false
	revealed_materials.append(material_id)
	revealed.emit(material_id)
	return true


## Revealed deposit tiles of this kind (within `cells`) that still hold something.
func usable_cells(cells: Array[Vector2i], deposit: DepositDef) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not is_revealed(deposit):
		return result
	for cell in cells:
		if amount_at(cell) > 0 and kinds[cell].yields == deposit.yields:
			result.append(cell)
	return result


## True if one of these tiles is a revealed deposit of this kind (it may be used up: the
## shaft may stand on it, it just finds nothing).
func covers_revealed(cells: Array[Vector2i], deposit: DepositDef) -> bool:
	if not is_revealed(deposit):
		return false
	for cell in cells:
		if kinds.has(cell) and kinds[cell].yields == deposit.yields:
			return true
	return false


## Takes up to `wanted` from the deposit tiles under `cells`; returns how much was taken.
func draw(cells: Array[Vector2i], deposit: DepositDef, wanted: int) -> int:
	var taken := 0
	for cell in usable_cells(cells, deposit):
		var part := mini(wanted - taken, amounts[cell])
		amounts[cell] -= part
		taken += part
		if taken >= wanted:
			break
	return taken


## Every revealed deposit tile that still holds something (the map draws a marker on each).
func visible_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in amounts:
		if amounts[cell] > 0 and is_revealed(kinds[cell]):
			result.append(cell)
	return result


## [[x, y, amount], ...] for saving.
func export_amounts() -> Array:
	var list: Array = []
	for cell in amounts:
		list.append([cell.x, cell.y, amounts[cell]])
	return list


## Puts saved amounts back (tiles the save does not list keep what the generator made).
func import_amounts(list: Array) -> void:
	for entry in list:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		if amounts.has(cell):
			amounts[cell] = maxi(int(entry[2]), 0)
